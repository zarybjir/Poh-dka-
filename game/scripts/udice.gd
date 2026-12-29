class_name Udice
extends Node3D
## Prut v rukou, naviják, vlasec a to, co na něm visí.

const RUK := 0.25 # délka rukojeti před navijákem, od které se blank ohýbá
var w: World
var delka := 2.4
var ohyb := Vector3.ZERO
var klika := 0.0
var _mat: ShaderMaterial
var _blank: MeshInstance3D
var _ruk: Node3D
var _nav: Node3D
var _ruce: Node3D
var _rotor: Node3D
var _klika: Node3D
var _knof: Node3D
var _leva: Node3D
var _leva_b := Basis.IDENTITY
var _list: Node3D
var _r0 := Basis.IDENTITY
var _k0 := Basis.IDENTITY
var _nav_id := ""
var _prut_id := ""
var _vl: MeshInstance3D
var _vm: ImmediateMesh
var _vmat: ShaderMaterial
var nastraha: Node3D
var splavek: Node3D
var _na_id := ""
var _navl := {}

const BARVY := {cestovni = Color(0.05, 0.07, 0.10), splavkovy = Color(0.03, 0.06, 0.04), muskarsky = Color(0.10, 0.12, 0.05), spin_tezky = Color(0.025, 0.025, 0.03), kaprovy = Color(0.04, 0.045, 0.05), jig = Color(0.10, 0.02, 0.02), troling = Color(0.02, 0.05, 0.12)}

func setup(world: World) -> void:
	w = world
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/prut.gdshader")
	_mat.set_shader_parameter("roughness", 0.32)
	_mat.set_shader_parameter("vc", 1.0)
	w.register(_mat)
	_blank = MeshInstance3D.new()
	_blank.material_override = _mat
	_blank.extra_cull_margin = 4.0
	add_child(_blank)
	_ruk = _model("rukojet", self)
	_ruce = _model("ruce", self)
	if _ruce:
		_leva = _ruce.find_child("Leva", true, false)
		if _leva: _leva_b = _leva.transform.basis
	_vm = ImmediateMesh.new()
	_vl = MeshInstance3D.new()
	_vl.mesh = _vm
	_vl.top_level = true
	_vl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vl.extra_cull_margin = 500.0
	_vmat = ShaderMaterial.new()
	_vmat.shader = load("res://shaders/vlasec.gdshader")
	_vmat.set_shader_parameter("svetlo", (w.sun_col * 0.22 + w.amb * 0.8))
	_vl.material_override = _vmat
	add_child(_vl)
	# všechny nástrahy předem, výměna na vodě pak hru nezastaví
	for id: String in Vybava.NASTRAHY: _navl[id] = _nastraha(id)
	splavek = _model("splavek", self)
	if splavek == null: splavek = Node3D.new()
	if splavek.get_parent() == null: add_child(splavek)
	splavek.top_level = true
	splavek.scale = Vector3.ONE * 1.35
	splavek.visible = false

func _model(n: String, to: Node3D) -> Node3D:
	var f := "res://models/rybareni/%s.glb" % n
	if not ResourceLoader.exists(f): return null
	var x := Mats.scena(f).instantiate() as Node3D
	to.add_child(x)
	Mats.convert(x, w)
	return x

const ODVOZENE := {nymfa = ["muska", Color(0.55, 0.5, 0.35), 0.8], streamer = ["muska", Color(1.0, 0.55, 0.35), 1.8], chobotnice = ["guma", Color(1.6, 0.55, 0.9), 1.5]}
func _nastraha(id: String) -> Node3D:
	var m: String = Vybava.NASTRAHY[id].m
	var o: Array = ODVOZENE.get(m, [m, Color.WHITE, 1.0])
	var n := Node3D.new()
	add_child(n)
	n.top_level = true
	n.visible = false
	var f := "res://models/rybareni/%s.glb" % o[0]
	if ResourceLoader.exists(f):
		var x := Mats.scena(f).instantiate() as Node3D
		n.add_child(x)
		x.scale = Vector3.ONE * float(o[2]) * (1.6 if id in ["guma_vel", "wobler_hl"] else 1.0)
		for q: ShaderMaterial in Mats.convert(x, w): q.set_shader_parameter("col", o[1])
	else:
		# zrna kukuřice nebo kulička z těsta
		for i in (3 if id == "kukurice" else 1):
			var mi := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.0055 if id == "kukurice" else 0.010
			s.height = s.radius * 2.0
			s.radial_segments = 14
			s.rings = 8
			mi.mesh = s
			var mt := ShaderMaterial.new()
			mt.shader = load("res://shaders/lit.gdshader")
			mt.set_shader_parameter("col", Color(0.85, 0.55, 0.05) if id == "kukurice" else Color(0.45, 0.20, 0.08))
			mt.set_shader_parameter("roughness", 0.45)
			w.register(mt)
			mi.material_override = mt
			mi.position = Vector3(0, -0.010 * i, 0.003 * (i % 2))
			n.add_child(mi)
	return n

const VINUTI := [Color(0.75, 0.6, 0.3), Color(0.70, 0.22, 0.10), Color(0.16, 0.42, 0.72), Color(0.95, 0.76, 0.30)]
const OCKA := [Color(0.62, 0.64, 0.66), Color(0.36, 0.38, 0.40), Color(0.16, 0.17, 0.19), Color(0.80, 0.66, 0.40)]

## Vymění prut, naviják a nástrahu podle vybavení
func obnov() -> void:
	var s := Vybava.st()
	# vylepšené díly jsou na prutu vidět: tmavší uhlíkový blank, jiné vinutí a očka
	var sb := Vybava.stupen("prut", s.prut, "blank")
	var so := Vybava.stupen("prut", s.prut, "ocka")
	var pid := "%s%d%d" % [s.prut, sb, so]
	if pid != _prut_id:
		_prut_id = pid
		var p: Dictionary = Vybava.PRUTY[s.prut]
		delka = float(p.d) - 0.45
		_blank.mesh = _tvar(delka, 0.0050 + 0.0022 * clampf(float(p.zat) / 30.0, 0.0, 1.6), (BARVY.get(s.prut, Color(0.04, 0.04, 0.05)) as Color).lerp(Color(0.012, 0.013, 0.016), sb * 0.25), VINUTI[sb], OCKA[so])
		_mat.set_shader_parameter("delka", delka)
	var nm: String = Vybava.NAVIJAKY[s.navijak].model
	if nm != _nav_id:
		_nav_id = nm
		if _nav: _nav.queue_free()
		_nav = _model(nm, self)
		if _nav:
			_nav.position = Vector3(0, -0.0106, 0)
			_knof = _nav.find_child("Knoflik", true, false)
			_rotor = _nav.find_child("Rotor", true, false)
			_klika = _nav.find_child("Klika", true, false)
			if _rotor: _r0 = _rotor.transform.basis
			if _klika: _k0 = _klika.transform.basis
	if s.nastraha != _na_id:
		_na_id = s.nastraha
		for id: String in _navl: (_navl[id] as Node3D).visible = false
		nastraha = _navl[_na_id]
		_list = nastraha.find_child("List", true, false)
	var vl: Dictionary = Vybava.vlasec()
	_vmat.set_shader_parameter("barva", Color(0.88, 0.75, 0.25) if float(vl.pr) < 0.5 else Color(0.86, 0.92, 0.90))
	_vmat.set_shader_parameter("sirka", 0.0009 + 0.00002 * float(vl.kg))

## Zužující se blank s očky; počátek na konci rukojeti, špička na -Z
func _tvar(L: float, r0: float, c: Color, vin: Color, cc: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 26
	var S := 8
	var ring := func(z: float, r: float, y: float, col: Color) -> void:
		for k in S:
			var a := TAU * k / S
			st.set_normal(Vector3(cos(a), sin(a), 0))
			st.set_color(col)
			st.set_uv(Vector2(float(k) / S, z))
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r + y, -z))
	var n := 0
	var spoj := func(a: int, b: int) -> void:
		for k in S:
			var q := (k + 1) % S
			for i: int in [a + k, b + k, a + q, a + q, b + k, b + q]: st.add_index(i)
	for i in N + 1:
		var t := float(i) / N
		ring.call(t * L, lerpf(r0, 0.0009, pow(t, 0.85)), 0.0, c.linear_to_srgb() if i % 9 != 0 else vin)
		if i > 0: spoj.call(n, n + S)
		if i > 0: n += S
	n += S
	# očka: kroužky pod blankem, ke špičce menší
	for g in 8:
		var t := 1.0 - pow(1.0 - (g + 1) / 8.0, 1.35) * 0.93
		var R := lerpf(0.017, 0.0035, pow(t, 0.8))
		var z := t * L
		var M := 14
		var y0 := -lerpf(r0, 0.0009, pow(t, 0.85)) - R * 1.25 if g < 7 else -R
		for i in M:
			var a := TAU * i / M
			for k in 4:
				var b := TAU * k / 4.0
				var rr := R + cos(b) * R * 0.13
				st.set_normal(Vector3(cos(a) * cos(b), sin(a) * cos(b), sin(b)))
				st.set_color(cc)
				st.set_uv(Vector2.ZERO)
				st.add_vertex(Vector3(cos(a) * rr, sin(a) * rr + y0, -z + sin(b) * R * 0.13))
		for i in M:
			var i2 := (i + 1) % M
			for k in 4:
				var k2 := (k + 1) % 4
				for q: int in [i * 4 + k, i * 4 + k2, i2 * 4 + k, i2 * 4 + k, i * 4 + k2, i2 * 4 + k2]: st.add_index(n + q)
		n += M * 4
	return st.commit()

## Bod na ohnutém prutu, t = 0..1; stejný výpočet jako ve shaderu prut
func bod(t: float) -> Vector3:
	var A := ohyb.length()
	var o := Vector3(0, 0, -RUK)
	if A < 1e-4: return global_transform * (o + Vector3(0, 0, -t * delka))
	var q := ohyb / A
	var c := Vector3.ZERO
	var ds := t / 10.0
	for i in 10:
		var u := (i + 0.5) * ds
		var a := A * u * u * (0.35 + 0.65 * u)
		c += (Vector3(0, 0, -1) * cos(a) + q * sin(a)) * ds * delka
	return global_transform * (o + c)

func spicka() -> Vector3: return bod(1.0)

## Natočí prut a ohne ho směrem k bodu, kam vlasec táhne; sila 0..1 podle nosnosti prutu
func drz(ruka: Vector3, smer: Vector3, nahoru: Vector3, k_bodu: Vector3, sila: float, dt: float) -> void:
	global_transform = Transform3D(Basis.looking_at(smer, nahoru), ruka)
	var l := global_transform.basis.inverse() * (k_bodu - (ruka + smer * (RUK + delka * 0.7)))
	l.z = 0.0
	var cil := l.normalized() * 1.75 * (1.0 - exp(-sila * 2.4)) if l.length() > 0.01 else Vector3.ZERO
	ohyb = ohyb.lerp(cil, 1.0 - exp(-dt * 14.0))
	_mat.set_shader_parameter("ohyb", ohyb)
	_blank.position = Vector3(0, 0, -RUK)

func toc(v: float, dt: float) -> void:
	klika = fposmod(klika + v * dt, TAU * 100.0)
	if _rotor: _rotor.transform.basis = _r0 * Basis(Vector3.FORWARD, klika * 5.0)
	if _klika: _klika.transform.basis = _k0 * Basis(Vector3.RIGHT, klika)
	# levá ruka drží knoflík kliky a obíhá s ním
	if _leva and _knof: _leva.position = _leva.get_parent_node_3d().global_transform.affine_inverse() * _knof.global_position
	if _list: _list.rotation.y += (4.0 + v * 6.0) * dt

func ruce(on: bool) -> void: if _ruce: _ruce.visible = on

## Vlasec od špičky do bodu; prover = o kolik metrů volně visí, konec se ztrácí pod vodou
func vlasec(do: Vector3, prover: float, hlad: float, na: bool) -> void:
	_vm.clear_surfaces()
	_vl.visible = na
	if not na: return
	_vl.global_transform = Transform3D(Basis.IDENTITY, global_position) # výpočet blízko počátku drží přesnost
	var o := global_position
	var P: Array[Vector3] = []
	# po očkách prutu
	for g in 8: P.append(bod(1.0 - pow(1.0 - (g + 1) / 8.0, 1.35) * 0.93))
	var a := P[-1]
	var n := 22
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(do, t)
		p.y -= prover * 4.0 * t * (1.0 - t)
		if p.y < hlad and do.y <= hlad + 0.3: p.y = maxf(p.y, hlad + 0.004)
		P.append(p)
	_vm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in P.size():
		var d := (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized()
		for s: float in [-1.0, 1.0]:
			_vm.surface_set_normal(d)
			_vm.surface_set_uv(Vector2(s, 0.0))
			_vm.surface_add_vertex(P[i] - o)
	_vm.surface_end()
