class_name Tabor
extends Node3D
## Život na břehu: co leží na zemi, kácení, stavby, oheň, vaření a nářadí v ruce. Pravidla a zásoby má Pobyt, chůzi Chodec.

const BUNKA := 3.0       # rozestup míst, kde může něco ležet
const DOHLED := 27.0
const DOSAH := 2.3
const DRUHY := ["klacek", "klacek2", "kamen", "kamen2", "kapradi", "vlakno", "bobule", "houba", "poleno", "sip", "parez", "bylina", "jil"]
const V_RUCE := ["", "nuz", "sekera", "luk", "ostep", "krumpac", "lopata", "lucerna", "pochoden"]
const DRTI := 240.0      # jak dlouho se udí
var r: Rybar
var w: World
var c: Chodec
var reg := ""
var cil := {}            # na co se hráč dívá: {t, text, p, …}
var stavim := ""         # stavba, pro kterou se vybírá místo
var ruka := ""
var tetiva := 0.0        # natažení luku
var hot := false         # nejbližší oheň hoří a hřeje
var u_ohne := 0.0
var kryt := 0.0
var mokro := 0.0
var u_lampy := false
var _mm := {}
var _zive := {}          # buňka -> nález nebo {}
var _fronta: Array[Vector2i] = []
var _at := Vector3(1e9, 0, 0)
var _zmena := false
var _volne: Array[Dictionary] = [] # polena, šípy a klacky, které vznikly při hře
var _st: Array[Dictionary] = []    # postavené: {d = uložený záznam, n = uzel, …}
var _duch: Node3D
var _duch_ok := false
var _duch_t := Transform3D.IDENTITY
var _cil_t := 0.0
var _pr: Node3D          # nářadí v ruce
var _nar := {}
var _mach := 0.0         # postup máchnutí, 0 = klid
var _zasah := false
var _seky := {}          # strom -> počet zásahů
var _padaji: Array[Dictionary] = []
var _sipy: Array[Dictionary] = []
var _t := 0.0
var _pochoden := 0.0
var _svetlo: OmniLight3D
var _obsah := Vector2i(-1, 0)
var _model_ohne: Dictionary = {}
var _pr0 := Vector2.ZERO
var _sit_polena: ArrayMesh
var _sit_sipu: ArrayMesh
var _svetlo2: OmniLight3D
var _volne0: Array[Dictionary] = []
var _stan_t := 0.0
var _rozbor := {}        # stavba, kterou hráč rozebírá: počet úderů

func setup(x: Rybar) -> void:
	r = x
	w = x.w
	c = x.chodec
	reg = w.region.id
	Stavby.uvolni()
	c.stavby.clear()
	var hl := DisplayServer.get_name() == "headless"
	if not hl: _sestav()
	for d: Dictionary in Pobyt.stavby(reg): _pridej_stavbu(d)
	_pokaceno()
	_vyber(str(Pobyt.st().v_ruce))
	visible = false

func _exit_tree() -> void: Stavby.uvolni()

# ---------- modely ----------
func _sestav() -> void:
	var pr := (load(Stavby.DIR + "predmety.glb") as PackedScene).instantiate()
	Mats.convert(pr, w, {snowy = 1.0 if w.winter > 0.5 else 0.0})
	var ro := (load(Stavby.DIR + "rostliny.glb") as PackedScene).instantiate()
	var s := Stavby.Sit.new()
	var e := Stavby.Sit.new()
	Stavby.kl(s, e, Vector3(-0.62, 0.11, 0), Vector3(0.62, 0.11, 0), 0.115, 0.105, 12, 1.0)
	_sit_polena = _spoj(s, e)
	s = Stavby.Sit.new()
	e = Stavby.Sit.new()
	Stavby.kl(e, e, Vector3(0, 0, 0.36), Vector3(0, 0, -0.36), 0.0042, -1.0, 6)
	for i in 3:
		var b := Basis(Vector3.BACK, TAU * i / 3.0)
		Stavby.kv(s, b * Vector3(0, 0.014, 0.29), Vector3(0.0008, 0.011, 0.045), b)
	Stavby.kv(s, Vector3(0, 0, -0.375), Vector3(0.0035, 0.009, 0.020), Basis(Vector3.RIGHT, 0.0))
	_sit_sipu = _spoj(s, e)
	_sit_sipu.surface_set_material(_sit_sipu.get_surface_count() - 1, _hladky(Color(0.34, 0.25, 0.15), 0.75))
	for k: String in DRUHY:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var n := MultiMeshInstance3D.new()
		match k:
			"klacek", "klacek2", "kamen", "kamen2", "parez":
				var z := pr.find_child({klacek = "klacek_a", klacek2 = "klacek_b", kamen = "kamen_a", kamen2 = "kamen_b", parez = "parez"}[k], true, false) as MeshInstance3D
				mm.mesh = z.mesh
				n.material_override = z.get_surface_override_material(0)
			"kapradi", "vlakno", "bobule", "bylina":
				var z := ro.find_child({kapradi = "kapradi_b", vlakno = "kopriva_a", bobule = "plevel_a", bylina = "plevel_a"}[k], true, false) as MeshInstance3D
				mm.mesh = z.mesh if not k in ["bobule", "bylina"] else (_s_plody(z.mesh) if k == "bobule" else _s_kvety(z.mesh))
				var m := ShaderMaterial.new()
				m.shader = load("res://shaders/bylina.gdshader")
				var t: String = {kapradi = "kapradi", vlakno = "kopriva", bobule = "plevel", bylina = "plevel"}[k]
				m.set_shader_parameter("t_a", load(Stavby.DIR + t + "_col.webp"))
				m.set_shader_parameter("t_n", load(Stavby.DIR + t + "_nrm.webp"))
				m.set_shader_parameter("barva", Vector3(1.15, 1.15, 1.0))
				m.set_shader_parameter("wind", clampf(w.weather.wind / 5.0, 0.3, 2.0))
				w.register(m)
				if k in ["bobule", "bylina"]:
					n.multimesh = mm
					(mm.mesh as ArrayMesh).surface_set_material(0, m)
				else: n.material_override = m
			"houba":
				mm.mesh = _houba()
			"jil": mm.mesh = _hrouda()
			"poleno": mm.mesh = _sit_polena
			"sip": mm.mesh = _sit_sipu
		mm.instance_count = 90
		mm.visible_instance_count = 0
		n.multimesh = mm
		n.custom_aabb = AABB(Vector3(-13000, -1500, -13000), Vector3(30000, 7500, 26000))
		n.visibility_range_end = 0.0
		add_child(n)
		_mm[k] = mm
	# ohniště: kámen, dřevo a plameny jako vzor, stavby si dělají kopie
	_model_ohne = {kruh = (pr.find_child("ohniste", true, false) as MeshInstance3D).duplicate(), klacek = (pr.find_child("klacek_a", true, false) as MeshInstance3D).duplicate()}
	_naradi(pr)
	pr.free()
	ro.free()
	_svetlo = OmniLight3D.new()
	_svetlo.light_color = Color(1.0, 0.56, 0.24)
	_svetlo.omni_range = 11.0
	_svetlo.omni_attenuation = 1.3
	_svetlo.visible = false
	add_child(_svetlo)
	_svetlo2 = _svetlo.duplicate()
	add_child(_svetlo2)

func _spoj(a: Stavby.Sit, b: Stavby.Sit) -> ArrayMesh:
	var m := a.hotovo()
	m.surface_set_material(0, Stavby._mat(w, "kura"))
	var q := b.hotovo()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q.surface_get_arrays(0))
	m.surface_set_material(1, Stavby._mat(w, "rez"))
	return m

func _hladky(barva: Color, drsnost: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lit.gdshader")
	m.set_shader_parameter("col", barva)
	m.set_shader_parameter("roughness", drsnost)
	w.register(m)
	return m

func _s_plody(z: Mesh) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, z.surface_get_arrays(0))
	var k := SphereMesh.new()
	k.radius = 0.0085
	k.height = 0.019
	k.radial_segments = 9
	k.rings = 5
	var s := SurfaceTool.new()
	var g := RandomNumberGenerator.new()
	g.seed = 3
	for i in 11: s.append_from(k, 0, Transform3D(Basis(), Vector3(g.randf_range(-0.09, 0.09), g.randf_range(0.045, 0.10), g.randf_range(-0.09, 0.09))))
	s.commit(m)
	m.surface_set_material(1, _hladky(Color(0.62, 0.045, 0.035), 0.35))
	return m

## Řebříček: ploché bílé květy nad listy
func _s_kvety(z: Mesh) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, z.surface_get_arrays(0))
	var k := SphereMesh.new()
	k.radius = 0.006
	k.height = 0.006
	k.radial_segments = 6
	k.rings = 3
	var st := CylinderMesh.new()
	st.top_radius = 0.0013
	st.bottom_radius = 0.002
	st.height = 0.30
	st.radial_segments = 5
	st.rings = 1
	var s := SurfaceTool.new()
	var t := SurfaceTool.new()
	var g := RandomNumberGenerator.new()
	g.seed = 8
	for i in 5:
		var o := Vector3(g.randf_range(-0.10, 0.10), g.randf_range(0.24, 0.31), g.randf_range(-0.10, 0.10))
		t.append_from(st, 0, Transform3D(Basis(), o - Vector3(0, 0.15, 0)))
		for j in 26:
			var u := j * 2.4
			var q := sqrt(j / 26.0) * 0.038
			s.append_from(k, 0, Transform3D(Basis(), o + Vector3(cos(u) * q, -q * q * 4.0 + g.randf_range(-0.002, 0.002), sin(u) * q)))
	s.commit(m)
	m.surface_set_material(1, _hladky(Color(0.80, 0.78, 0.70), 0.7))
	t.commit(m)
	m.surface_set_material(2, _hladky(Color(0.20, 0.27, 0.10), 0.7))
	return m

func _hrouda() -> ArrayMesh:
	var k := SphereMesh.new()
	k.radius = 0.12
	k.height = 0.24
	k.radial_segments = 14
	k.rings = 8
	var s := SurfaceTool.new()
	for q: Array in [[Vector3(0, 0.01, 0), Vector3(1.3, 0.55, 1.0)], [Vector3(0.14, 0.0, 0.08), Vector3(0.8, 0.42, 0.9)], [Vector3(-0.12, 0.0, 0.10), Vector3(0.7, 0.36, 0.6)], [Vector3(0.02, 0.0, -0.15), Vector3(0.6, 0.30, 0.7)]]: s.append_from(k, 0, Transform3D(Basis(Vector3.UP, (q[0] as Vector3).x * 9.0).scaled(q[1]), q[0]))
	var m := s.commit()
	m.surface_set_material(0, _hladky(Color(0.42, 0.27, 0.18), 0.45))
	return m

func _houba() -> ArrayMesh:
	var m := ArrayMesh.new()
	for q: Array in [[[0.0, 0.020, 0.012, 0.022, 0.030, 0.018, 0.055, 0.015], Color(0.72, 0.62, 0.46)], [[0.050, 0.004, 0.046, 0.036, 0.056, 0.047, 0.070, 0.041, 0.082, 0.024, 0.088, 0.001], Color(0.33, 0.17, 0.075)]]:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pr: Array = q[0]
		var nn := pr.size() / 2
		for h: Array in [[Vector3.ZERO, 1.0, 0.0], [Vector3(0.075, 0, 0.03), 0.62, 0.2]]:
			var b := Basis(Vector3.BACK, h[2]).scaled(Vector3.ONE * float(h[1]))
			for j in nn - 1: for i in 14:
				var f := func(jj: int, ii: int) -> Vector3: return (h[0] as Vector3) + b * Vector3(cos(TAU * ii / 14.0) * float(pr[jj * 2 + 1]), float(pr[jj * 2]), sin(TAU * ii / 14.0) * float(pr[jj * 2 + 1]))
				var a: Vector3 = f.call(j, i)
				var bb: Vector3 = f.call(j, i + 1)
				var cc: Vector3 = f.call(j + 1, i + 1)
				var dd: Vector3 = f.call(j + 1, i)
				for v: Vector3 in [a, bb, cc, a, cc, dd]: s.add_vertex(v)
		s.index()
		s.generate_normals()
		s.commit(m)
		m.surface_set_material(m.get_surface_count() - 1, _hladky(q[1], 0.6))
	return m

# ---------- nálezy ----------
static func _h(a: int, b: int, s: int) -> float: return float(hash(Vector3i(a, b, s)) & 0xFFFFF) / 1048576.0

func _nalez(i: int, j: int) -> Dictionary:
	var x := (i + 0.5 + (_h(i, j, 1) - 0.5) * 0.9) * BUNKA
	var z := (j + 0.5 + (_h(i, j, 2) - 0.5) * 0.9) * BUNKA
	if maxf(absf(x), absf(z)) > 11300.0: return {}
	var m := w.region.mask(x, z)
	if m.g > 0.3 or w.region.is_water(x, z): return {}
	var u := _h(i, j, 3)
	var zima := w.winter > 0.5
	var L: Array
	if m.r > 0.35: L = [["klacek", 0.22], ["kamen", 0.05]] if zima else [["klacek", 0.20], ["kapradi", 0.15], ["houba", 0.05], ["bobule", 0.07], ["kamen", 0.05], ["vlakno", 0.07], ["bylina", 0.02]]
	elif m.b > 0.40: L = [["kamen", 0.32], ["klacek", 0.09], ["jil", 0.05]]
	else: L = [["kamen", 0.05], ["klacek", 0.03]] if zima else [["vlakno", 0.13], ["kamen", 0.06], ["bobule", 0.05], ["klacek", 0.03], ["bylina", 0.05]]
	var id := ""
	for q: Array in L:
		u -= q[1]
		if u < 0.0:
			id = q[0]
			break
	if id == "": return {}
	var kl := "%s:%d:%d" % [reg, i, j]
	if Pobyt.sebrano(kl): return {}
	var y := c.zem(x, z)
	if y > w.snezna and id != "kamen": return {}
	var g := Vector2(c.zem(x + 0.5, z) - y, c.zem(x, z + 0.5) - y) * 2.0
	if g.length() > 0.9 or not c.kmen(x, z, 0.15).is_empty(): return {}
	if w.buildings and w.buildings.hit_test(Vector3(x, y + 0.5, z)): return {}
	for s in _st: if Vector2(s.d.x - x, s.d.z - z).length() < Stavby.polomer(s.d.t) + 0.4: return {}
	return _vec(id, Vector3(x, y, z), _h(i, j, 4), kl, g)

func _vec(id: String, p: Vector3, h: float, kl := "", g := Vector2.ZERO) -> Dictionary:
	var nn := Vector3(-g.x, 1.0, -g.y).normalized()
	var b := Basis(Vector3.UP, h * TAU)
	if id in ["klacek", "kamen", "poleno"]: b = Basis(Quaternion(Vector3.UP, nn)) * b
	var k := id
	if h > 0.5 and _dva(id): k = id + "2"
	var s := 0.8 + 0.5 * fposmod(h * 7.3, 1.0)
	if id in ["poleno", "sip"]: s = 1.0
	if id == "vlakno": s *= 1.25
	return {id = id, k = k, p = p, b = b.scaled(Vector3.ONE * s), kl = kl}

static func _dva(id: String) -> bool: return id == "klacek" or id == "kamen"

func _nalezy(hned: bool) -> void:
	if c.jesk: return
	if c.p.distance_squared_to(_at) > 6.0 and _fronta.is_empty():
		_at = c.p
		_zmena = true
		var ci := int(floorf(c.p.x / BUNKA))
		var cj := int(floorf(c.p.z / BUNKA))
		var n := int(DOHLED / BUNKA)
		var nove := {}
		for j in range(cj - n, cj + n + 1): for i in range(ci - n, ci + n + 1):
			if Vector2(i - ci, j - cj).length() > n: continue
			var k := Vector2i(i, j)
			if _zive.has(k): nove[k] = _zive[k]
			else: _fronta.append(k)
		_zive = nove
	var q := 0
	while not _fronta.is_empty() and (q < 10 or hned):
		var k: Vector2i = _fronta.pop_back()
		_zive[k] = _nalez(k.x, k.y)
		q += 1
	if not _zmena or not _fronta.is_empty(): return
	_zmena = false
	_kresli()

func _kresli() -> void:
	if _mm.is_empty(): return
	var n := {}
	for k: String in DRUHY: n[k] = 0
	var L: Array = _zive.values()
	L.append_array(_volne)
	for t: Array in Pobyt.st().get("pokaceno", {}).get(reg, []) if c.jesk == null else []:
		if Vector2(t[0] - c.p.x, t[1] - c.p.z).length() < 60.0:
			var s: float = Chodec.KMEN[int(t[2])] * float(t[3]) / 0.36
			L.append({k = "parez", p = Vector3(t[0], c.zem(t[0], t[1]) - 0.02, t[1]), b = Basis(Vector3.UP, t[0]).scaled(Vector3(s, 0.9, s))})
	for x: Dictionary in L:
		if x.is_empty() or n[x.k] >= 90: continue
		(_mm[x.k] as MultiMesh).set_instance_transform(n[x.k], Transform3D(x.b, x.p))
		n[x.k] += 1
	for k: String in DRUHY: (_mm[k] as MultiMesh).visible_instance_count = n[k]

# ---------- stavby ----------
func _pridej_stavbu(d: Dictionary) -> void:
	var s := {d = d, n = null}
	_st.append(s)
	_postav_uzel(s)
	_prekazky()

func _postav_uzel(s: Dictionary) -> void:
	var d: Dictionary = s.d
	if s.n: (s.n as Node3D).queue_free()
	var n: Node3D
	if DisplayServer.get_name() == "headless": n = Node3D.new()
	elif d.t == "ohen": n = _ohen(s)
	else: n = Stavby.stavba(w, d.t, int(d.get("cast", 0)))
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, d.yaw), Vector3(d.x, d.y, d.z))
	s.n = n

func _prekazky() -> void:
	if r.trava: r.trava.obnov()
	c.stavby.clear()
	for s in _st:
		var d: Dictionary = s.d
		c.stavby.append({at = Vector2(d.x, d.z), cs = Vector2(cos(d.yaw), sin(d.yaw)), y = float(d.y), zdi = Stavby.zdi(d.t, int(d.get("cast", 0))), zem = Stavby.podlaha(d.t, int(d.get("cast", 0))), rad = Stavby.polomer(d.t) + 0.5})
	if r.jesk and not r.jesk.vchod_zdi.is_empty(): c.stavby.append(r.jesk.vchod_zdi)
	if r.taj: c.stavby.append_array(r.taj.zdi())
	if r.uda: c.stavby.append_array(r.uda.zdi())

func _ohen(s: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.add_child(_model_ohne.kruh.duplicate())
	var drevo := Node3D.new()
	n.add_child(drevo)
	for i in 6:
		var k: MeshInstance3D = _model_ohne.klacek.duplicate()
		var u := TAU * i / 6.0 + 0.3
		k.transform = Transform3D(Basis(Vector3.UP, u) * Basis(Vector3.RIGHT, 0.95) * Basis.from_scale(Vector3(0.75, 0.58, 0.75)), Vector3(sin(u) * -0.14, 0.18, cos(u) * -0.14))
		drevo.add_child(k)
	var pl := []
	for i in 5:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.62, 0.95)
		qm.center_offset = Vector3(0, 0.475, 0)
		q.mesh = qm
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.extra_cull_margin = 2.0
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/plamen.gdshader")
		m.set_shader_parameter("cislo", float(i))
		m.set_shader_parameter("jas", 0.62 / maxf(w.base_exposure, 0.05))
		w.register(m)
		q.material_override = m
		var u := TAU * i / 5.0
		q.transform = Transform3D(Basis().scaled(Vector3.ONE * [1.0, 0.8, 0.7, 0.85, 0.65][i]), Vector3(cos(u) * 0.12 * float(i > 0), 0.08, sin(u) * 0.12 * float(i > 0)))
		n.add_child(q)
		pl.append(q)
	var kour := r.sim.fx.puffs(r.sim.fx.m_smoke, 14, 4.5, 0.18, 1.5, 0.7, {one = false, expl = 0.0, dir = Vector3.UP, spread = 9.0, grav = Vector3(w.wind.x * 0.05, 0.35, w.wind.z * 0.05), alpha = 0.16, box = 12.0, damp = 0.1})
	kour.get_parent().remove_child(kour)
	n.add_child(kour)
	kour.position = Vector3(0, 0.7, 0)
	kour.emitting = false
	s.pl = pl
	s.kour = kour
	s.drevo = drevo
	s.kusy = {}
	return n

func ohne() -> Array: return _st.filter(func(s: Dictionary) -> bool: return s.d.t == "ohen")

func _krok_ohne(dt: float) -> void:
	u_ohne = 0.0
	var bl := {}
	var bd := 1e9
	for s in ohne():
		var d: Dictionary = s.d
		if float(d.hori) > 0.0:
			d.hori = maxf(float(d.hori) - dt, 0.0)
			if float(d.hori) <= 0.0: r.hud.zprava("Oheň dohořel", Style.INK, 3.0)
			for k: Dictionary in d.pec:
				var p0 := float(k.t)
				k.t = p0 + dt
				if p0 < 25.0 and k.t >= 25.0:
					r.hud.zprava("%s: hotovo" % Pobyt.nazev(k.id), Style.GRN, 3.5)
					Sfx.play("ui_select", -6.0)
				elif p0 < 150.0 and k.t >= 150.0:
					r.hud.zprava("%s: spáleno" % Pobyt.nazev(k.id), Style.INK, 3.5)
			d.pec = d.pec.filter(func(k: Dictionary) -> bool: return float(k.t) < 150.0)
			var q := Vector2(d.x - c.p.x, d.z - c.p.z).length()
			u_ohne = maxf(u_ohne, smoothstep(5.0, 1.6, q))
			if q < bd:
				bd = q
				bl = s
		if s.has("pl"): _obraz_ohne(s, dt)
	hot = bd < 30.0
	if _svetlo == null: return
	var poch := ruka == "pochoden"
	_svetlo.visible = hot or poch
	var luc := ruka == "lucerna"
	if poch or luc:
		_svetlo.visible = true
		_svetlo.global_position = r.seat.cam.global_transform * (Vector3(0.28, 0.12, -0.55) if poch else Vector3(0.26, -0.16, -0.62))
	elif hot: _svetlo.global_position = Vector3(bl.d.x, bl.d.y + 0.95, bl.d.z)
	_svetlo.shadow_enabled = c.jesk != null and (poch or luc)
	_svetlo.light_color = Color(1.0, 0.56, 0.24) if not luc else Color(1.0, 0.79, 0.55)
	_svetlo.omni_range = 11.0 if c.jesk == null else (15.0 if luc else 13.0)
	var bl_ := 0.84 + 0.10 * sin(_t * 11.0) + 0.08 * sin(_t * 17.3 + 1.0) + 0.05 * sin(_t * 29.0)
	if luc: bl_ = 0.97 + 0.03 * sin(_t * 7.0)
	_svetlo.light_energy = bl_ * (2.0 if luc else 1.5 if poch else 1.15 * clampf(float(bl.d.hori) / 40.0, 0.25, 1.0) if hot else 0.0) / maxf(w.base_exposure, 0.3)
	Sfx.ohen(clampf(1.0 - bd / 18.0, 0.0, 1.0) if hot else (0.18 if poch else 0.0))
	_krok_staveb(dt)

## Lampy, udírna a sběrač; pro výrobu se zjišťuje, u jaké stanice hráč stojí
func _krok_staveb(dt: float) -> void:
	_stan_t -= dt
	if _stan_t > 0.0: return
	_stan_t = 0.25
	var u := {}
	var la := {}
	var lm := 1e9
	u_lampy = false
	for s in _st:
		var d: Dictionary = s.d
		var q := Vector2(d.x - c.p.x, d.z - c.p.z).length()
		match str(d.t):
			"ohen": if q < 3.6 and float(d.hori) > 0.0: u.ohen = true
			"srub": if q < 3.4 and int(d.cast) >= 7: u.ohen = true
			"stul": if q < 4.0: u.stul = true
			"pec":
				if q < 4.0: u.pec = true
				if d.has("zar"): d.zar = maxf(float(d.zar) - 0.25, 0.0)
				if s.n and s.n.has_node("Usti"): ((s.n.get_node("Usti") as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("zar", clampf(float(d.get("zar", 0.0)) / 12.0, 0.0, 1.0))
			"sberac": d.l = minf(float(d.get("l", 0.0)) + 0.25 * (0.05 * float(w.weather.rain) + 0.006), 6.0)
			"lampa":
				if q < lm:
					lm = q
					la = d
				if q < 7.0: u_lampy = true
	Pobyt.u_ceho = u
	if _svetlo2 == null: return
	_svetlo2.visible = lm < 70.0
	if _svetlo2.visible:
		_svetlo2.global_position = Vector3(la.x, la.y + 1.70, la.z) + Vector3(cos(la.yaw), 0, -sin(la.yaw)) * 0.32
		_svetlo2.light_color = Color(1.0, 0.70, 0.38)
		_svetlo2.light_energy = 0.9 / maxf(w.base_exposure, 0.3)

func _obraz_ohne(s: Dictionary, _dt: float) -> void:
	var h := float(s.d.hori)
	var on := h > 0.0
	for q: MeshInstance3D in s.pl:
		q.visible = on
		if on: (q.material_override as ShaderMaterial).set_shader_parameter("sila", clampf(h / 60.0, 0.12, 1.0))
	if s.kour.emitting != on: s.kour.emitting = on
	s.drevo.visible = h > 0.0 or s.d.pec.size() > 0
	# kusy jídla na klaccích kolem ohně
	var chci := {}
	for i in s.d.pec.size(): chci[i] = s.d.pec[i]
	for i in 4:
		var k: MeshInstance3D = s.kusy.get(i)
		if k == null:
			k = MeshInstance3D.new()
			var e := SphereMesh.new()
			e.radius = 0.045
			e.height = 0.17
			e.radial_segments = 14
			e.rings = 8
			k.mesh = e
			k.material_override = _hladky(Color(0.6, 0.3, 0.25), 0.5)
			var t := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.006
			cy.bottom_radius = 0.008
			cy.height = 0.75
			t.mesh = cy
			t.material_override = Stavby._mat(w, "kura")
			t.position = Vector3(0, -0.30, 0)
			k.add_child(t)
			var u := TAU * i / 4.0 + 0.5
			k.transform = Transform3D(Basis(Vector3.UP, u) * Basis(Vector3.RIGHT, -0.52), Vector3(sin(u) * 0.17, 0.62, cos(u) * 0.17))
			s.n.add_child(k)
			s.kusy[i] = k
		k.visible = chci.has(i)
		if k.visible:
			var p := clampf(float(chci[i].t) / 25.0, 0.0, 1.0)
			var spal := clampf((float(chci[i].t) - 60.0) / 90.0, 0.0, 1.0)
			var syr := Color(0.72, 0.42, 0.36) if chci[i].id != "houba" else Color(0.62, 0.50, 0.36)
			(k.material_override as ShaderMaterial).set_shader_parameter("col", syr.lerp(Color(0.38, 0.17, 0.06), p).lerp(Color(0.03, 0.025, 0.02), spal))

# ---------- výběr místa pro stavbu ----------
func stav(id: String) -> void:
	stavim = id
	_vyber("")
	if _duch: _duch.queue_free()
	_duch = null
	if DisplayServer.get_name() == "headless": return
	_duch = (_model_ohne.kruh as Node3D).duplicate() if id == "ohen" else Stavby.stavba(w, id, 1)
	add_child(_duch)

func zrus() -> void:
	stavim = ""
	if _duch: _duch.queue_free()
	_duch = null

func _misto() -> void:
	var ra := Stavby.polomer(stavim)
	var f := Vector2(sin(r.yaw), -cos(r.yaw))
	var q := Vector2(c.p.x, c.p.z) + f * (ra + 1.0)
	var ya := -r.yaw
	if stavim == "palisada": # další díl hradby navazuje na konec předchozího
		q = Vector2(c.p.x, c.p.z) + f * 1.9
		for s in _st:
			if s.d.t != "palisada": continue
			for k: float in [-1.5, 1.5]:
				var e := Vector2(s.d.x + cos(s.d.yaw) * k, s.d.z - sin(s.d.yaw) * k)
				var u := q - e
				if u.length() < 2.4 and u.length() > 0.2 and u.normalized().dot((e - Vector2(s.d.x, s.d.z)).normalized()) > -0.2:
					q = e + u.normalized() * 1.5
					ya = -u.angle()
	var lo := 1e9
	var hi := -1e9
	_duch_ok = true
	for i in 9:
		var o := q + (Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / 8.0) * ra * 0.85)
		var y := c.zem(o.x, o.y)
		lo = minf(lo, y)
		hi = maxf(hi, y)
		if w.region.is_water(o.x, o.y): _duch_ok = false
	if hi - lo > {ohen = 0.35, pristresek = 0.7, srub = 0.75, palisada = 1.5, past = 0.5}.get(stavim, 0.4): _duch_ok = false
	if _duch_ok and not c.kmen(q.x, q.y, ra * 0.9).is_empty(): _duch_ok = false
	if _duch_ok and w.buildings and w.buildings.hit_test(Vector3(q.x, c.zem(q.x, q.y) + 1.0, q.y)): _duch_ok = false
	for s in _st:
		var mez: float = 1.4 if stavim == "palisada" and s.d.t == "palisada" else ra + Stavby.polomer(s.d.t) + 0.3
		if Vector2(s.d.x, s.d.z).distance_to(q) < mez: _duch_ok = false
	var y0 := hi - 0.12 if stavim == "srub" else c.zem(q.x, q.y) - 0.02
	# vchod a otevřená strana míří k hráči
	_duch_t = Transform3D(Basis(Vector3.UP, ya), Vector3(q.x, y0, q.y))
	if _duch:
		_duch.global_transform = _duch_t
		for m: GeometryInstance3D in _duch.find_children("*", "GeometryInstance3D", true, false) + ([_duch] if _duch is GeometryInstance3D else []): m.transparency = 0.45 if _duch_ok else 0.82

func potvrd() -> void:
	if not _duch_ok:
		r.hud.zprava("Tady stavba nestojí rovně nebo překáží strom", Style.INK, 2.5)
		Sfx.play("ui_error")
		return
	if not Pobyt.zaplat(Pobyt.recept(stavim).z):
		zrus()
		return
	var d := {t = stavim, x = _duch_t.origin.x, y = _duch_t.origin.y, z = _duch_t.origin.z, yaw = _duch_t.basis.get_euler().y}
	if stavim == "ohen":
		d.hori = 240.0
		d.pec = []
	if stavim == "srub": d.cast = 1
	if stavim == "past": d.od = float(Pobyt.st().cas) + randf_range(200.0, 520.0)
	if stavim == "udirna": d.nal = {}
	if stavim == "truhla": d.veci = {}
	Pobyt.stavby(reg).append(d)
	var jm := stavim
	zrus()
	Sfx.play("stavba")
	await _zatmi(0.7 if jm != "ohen" else 0.35)
	_pridej_stavbu(d)
	_zive.clear()
	_at = Vector3(1e9, 0, 0)
	r.hud.zprava("%s: hotovo" % Pobyt.nazev(jm) if jm != "srub" else "Srub: %s hotov" % (Pobyt.SRUB[0].n as String).to_lower(), Style.GRN, 3.0)
	Game.store()

func _zatmi(t: float) -> void:
	r._prechod = 1.0
	r.hud.tma(true)
	await get_tree().create_timer(t, false).timeout
	r.hud.tma(false)
	r._prechod = 0.0

# ---------- co má hráč před sebou ----------
func _zamer() -> void:
	cil = {}
	var f := Vector2(sin(r.yaw), -cos(r.yaw))
	var bs := 1e9
	var o := Vector2(c.p.x, c.p.z)
	if c.jesk:
		_zamer_jeskyne(o, f)
		return
	for x: Dictionary in _zive.values() + _volne:
		if x.is_empty(): continue
		var d := Vector2(x.p.x, x.p.z) - o
		var l := d.length()
		if l > DOSAH or absf(x.p.y - c.p.y) > 1.6: continue
		var u := absf(f.angle_to(d)) if l > 0.35 else 0.0
		if u > 0.85: continue
		var s := l + u * 1.6
		if s < bs:
			bs = s
			cil = {t = "nalez", x = x, text = "Sebrat: %s" % Pobyt.nazev(x.id), p = x.p}
	for s in _st:
		var d: Dictionary = s.d
		var v := Vector2(d.x, d.z) - o
		var dos: float = {ohen = 2.4, pristresek = 2.4, srub = 3.6}.get(d.t, 2.1)
		if v.length() > dos: continue
		var u := absf(f.angle_to(v)) if v.length() > 0.9 else 0.0
		if d.t == "srub" and v.length() < 2.4: u = 0.0
		if u > 1.0: continue
		var z := _co_se_stavbou(s)
		if z.is_empty(): continue
		var k := v.length() * 0.5 + u * 1.6 + (0.9 if d.t == "srub" else 0.0)
		if k < bs:
			bs = k
			cil = z
	for x: Dictionary in [r.jesk.cil(o, f), r.taj.cil(o, f), r.uda.cil(o, f)]:
		if x.is_empty(): continue
		var k := Vector2(x.p.x, x.p.z).distance_to(o) * 0.5
		if k < bs:
			bs = k
			cil = x
	var zv := r.zver.ulovek()
	if not zv.is_empty() and (cil.is_empty() or cil.t == "nalez"):
		var nuz := Pobyt.nastroj("nuz")
		cil = {t = "zver", z = zv, p = zv.p, ok = nuz, akce = "porcuj" if nuz else "", text = "Naporcovat: %s" % str(zv.q.n).to_lower() if nuz else "%s: k porcování je potřeba nůž" % zv.q.n}
	if not cil.is_empty(): return
	if r.od_clunu() < 7.0 and absf(f.angle_to(Vector2(r.clun.global_position.x, r.clun.global_position.z) - o)) < 0.7:
		cil = {t = "clun", text = "Do člunu", p = r.clun.global_position}
		return
	var k := c.kmen(c.p.x + f.x * 1.1, c.p.z + f.y * 1.1, 0.55)
	if not k.is_empty() and Pobyt.nastroj("sekera") and ruka != "sekera":
		cil = {t = "strom", text = "Vzít sekeru", p = k[0]}
		return
	if ruka == "sekera" and not k.is_empty(): return
	if ruka == "nuz" and not k.is_empty():
		var kl := "%s:p:%d:%d" % [reg, k[2].x, k[2].y]
		if not Pobyt.sebrano(kl): cil = {t = "smola", text = "Nabrat pryskyřici", p = k[0], kl = kl}
		return
	for d: float in [0.0, 0.8, 1.5]:
		var q := o + f * d
		if w.region.is_water(q.x, q.y) and r.sklon < -0.12:

			var slana := _slana(q)
			cil = {t = "voda", text = "Slaná voda" if slana else "Napít se", p = Vector3(q.x, c.p.y, q.y), slana = slana}
			return

func _zamer_jeskyne(o: Vector2, f: Vector2) -> void:
	cil = c.jesk.cil(o, f)
	var zv := r.zver.ulovek()
	if not zv.is_empty() and (cil.is_empty() or c.jesk.tady.is_empty() or cil.p.distance_to(c.p) > 1.4):
		var nuz := Pobyt.nastroj("nuz")
		cil = {t = "zver", z = zv, p = zv.p, ok = nuz, akce = "porcuj" if nuz else "", text = "Naporcovat: %s" % str(zv.q.n).to_lower() if nuz else "%s: k porcování je potřeba nůž" % zv.q.n}
	if not cil.is_empty(): return
	for x in _volne:
		var d := Vector2(x.p.x, x.p.z) - o
		if d.length() < DOSAH and (d.length() < 0.4 or absf(f.angle_to(d)) < 0.9):
			cil = {t = "nalez", x = x, text = "Sebrat: %s" % Pobyt.nazev(x.id), p = x.p}
			return
	for d: float in [0.0, 0.8, 1.5]:
		var q := o + f * d
		if c.je_voda(q.x, q.y) and r.sklon < -0.12:
			cil = {t = "voda", text = "Napít se", p = Vector3(q.x, c.p.y, q.y), slana = false}
			return

func _slana(q: Vector2) -> bool:
	var best := 1e18
	var druh := ""
	for l: Dictionary in Dno.seznam(reg):
		var d := Vector2(l.spot[0], l.spot[1]).distance_squared_to(q)
		if d < best:
			best = d
			druh = str(l.kind)
	return druh == "more"

func _co_se_stavbou(s: Dictionary) -> Dictionary:
	var d: Dictionary = s.d
	var o := {t = d.t, s = s, p = Vector3(d.x, d.y + 0.5, d.z)}
	match str(d.t):
		"ohen":
			var hot_: Array = d.pec.filter(func(k: Dictionary) -> bool: return float(k.t) >= 25.0)
			if not hot_.is_empty():
				o.akce = "vezmi"
				o.text = "Vzít: %s" % Pobyt.nazev(Pobyt.VECI[hot_[0].id].pec)
			elif float(d.hori) <= 0.0:
				o.akce = "priloz"
				o.text = "Zapálit: 1× klacek" if Pobyt.mam("klacek") > 0 else ("Zapálit: 1× kláda" if Pobyt.mam("poleno") > 0 else "Chybí klacek na zapálení")
			elif _syrove() != "" and d.pec.size() < 4 and float(d.hori) > 25.0:
				o.akce = "pec"
				o.text = "Péct: %s" % Pobyt.nazev(_syrove())
			elif float(d.hori) < 1500.0 and Pobyt.mam("klacek") + Pobyt.mam("poleno") > 0:
				o.akce = "priloz"
				o.text = "Přiložit: %s   ·   hoří ještě %d min" % ["klacek" if Pobyt.mam("klacek") > 0 else "kláda", int(ceilf(float(d.hori) / 60.0))]
			else:
				o.akce = ""
				o.text = "Hoří ještě %d min" % int(ceilf(float(d.hori) / 60.0))
		"pristresek":
			o.akce = "spi"
			o.text = "Odpočinout si"
		"stul", "pec":
			o.akce = "vyroba"
			o.text = "Pracovat u stolu" if d.t == "stul" else "Tavit v peci"
		"truhla":
			o.akce = "truhla"
			var n := 0
			for k: String in d.get("veci", {}): n += int(d.veci[k])
			o.text = "Truhla na zásoby   ·   %d věcí" % n if n > 0 else "Truhla na zásoby: prázdná"
		"past":
			var ma := float(d.get("od", 0.0)) <= float(Pobyt.st().cas)
			o.akce = "past" if ma else ""
			o.ok = ma
			o.text = "Vybrat oko: zajíc" if ma else "Oko je zatím prázdné"
		"sberac":
			o.akce = "napij" if float(d.get("l", 0.0)) >= 1.0 else ""
			o.ok = o.akce != ""
			o.text = "Napít se dešťové vody   ·   %d l" % int(d.get("l", 0.0)) if o.ok else "Sběrač se teprve plní"
		"udirna":
			var nal: Dictionary = d.get("nal", {})
			var n := 0
			for k: String in nal: n += int(nal[k])
			if n > 0:
				var zb := DRTI - (float(Pobyt.st().cas) - float(d.od))
				o.akce = "" if zb > 0.0 else "vezmi_u"
				o.ok = zb <= 0.0
				o.text = "Udí se %d porcí, ještě %d min" % [n, int(ceilf(zb / 60.0))] if zb > 0.0 else "Vzít uzené   ×%d" % n
			else:
				var ma := mini(Pobyt.mam("maso") + Pobyt.mam("ryba"), 6)
				o.akce = "naloz" if ma > 0 and Pobyt.mam("klacek") > 0 else ""
				o.ok = o.akce != ""
				o.text = "Naložit do udírny: %d porcí, 1× klacek" % ma if o.ok else "Udírna: chybí syrové maso, ryba nebo klacek"
		"lampa", "palisada": return {}
		"srub":
			var n := int(d.cast)
			if n < Pobyt.SRUB.size():
				o.akce = "stavba"
				o.text = "%s: %s" % [Pobyt.SRUB[n].n, potreba(Pobyt.SRUB[n].z)]
				o.ok = Pobyt.staci(Pobyt.SRUB[n].z)
			else:
				o.akce = "spi"
				o.text = "Vyspat se"
	return o

static func potreba(z: Dictionary) -> String:
	var l := PackedStringArray()
	for k: String in z: l.append("%s %d/%d" % [Pobyt.nazev(k).to_lower(), Pobyt.mam(k), int(z[k])])
	return ", ".join(l)

func _syrove() -> String:
	for k: String in ["maso", "ryba", "houba"]: if Pobyt.mam(k) > 0: return k
	return ""

## Stisk „sebrat / použít“
func akce() -> void:
	if cil.is_empty(): return
	match str(cil.t):
		"nalez": _seber(cil.x)
		"clun": r.do_clunu()
		"strom": _vyber("sekera")
		"smola":
			Pobyt.seber(cil.kl)
			r.hud.zprava("Pryskyřice  +%d   ·   %d" % [Pobyt.pridej("pryskyrice", 1), Pobyt.mam("pryskyrice")], Style.INK, 1.8)
			Sfx.play("sber_list", -4.0)
		"zver":
			if not cil.ok: return
			var z: Dictionary = cil.z
			cil = {}
			Sfx.play("sber_list")
			await _zatmi(1.6)
			if not is_inside_tree() or not r.zver.L.any(func(q: Dictionary) -> bool: return is_same(q, z)): return
			r.hud.zprava(r.zver.porcuj(z), Style.INK, 4.0)
			Game.store()
		"voda":
			if cil.slana:
				r.hud.zprava("Mořská voda žízeň nezažene. Pitná je v kanystru na člunu.", Style.INK, 4.0)
				return
			Pobyt.st().voda = minf(float(Pobyt.st().voda) + 30.0, 100.0)
			Sfx.play("piti")
		"jesk": r.jesk.akce(cil)
		"taj": r.taj.akce(cil)
		"uda": r.uda.akce(cil)
		_: if cil.has("s"): _akce_stavby(cil.s, cil.akce)
	_cil_t = 0.0

func _seber(x: Dictionary) -> void:
	var n := 1
	if x.id in ["vlakno", "kapradi"]: n = 4 if Pobyt.nastroj("nuz") else 2
	elif x.id == "bobule": n = 3
	elif x.id in ["bylina", "jil"]: n = 2
	elif x.id == "klacek" and _h(int(x.p.x * 10.0), int(x.p.z * 10.0), 9) > 0.6: n = 2
	var k := Pobyt.pridej(x.id, n)
	if k == 0:
		r.hud.zprava("%s: batoh je plný" % Pobyt.nazev(x.id), Style.INK, 2.0)
		Sfx.play("ui_error")
		return
	r.hud.zprava("%s  +%d   ·   %d" % [Pobyt.nazev(x.id), k, Pobyt.mam(x.id)], Style.INK, 1.6)
	Sfx.play("sber_drevo" if x.id in ["klacek", "poleno", "sip", "sip_z"] else ("sber_kamen" if x.id == "kamen" else "sber_list"), -4.0)
	if x.kl != "": Pobyt.seber(x.kl)
	_volne.erase(x)
	for q: Vector2i in _zive: if is_same(_zive[q], x): _zive[q] = {}
	_kresli()

func _akce_stavby(s: Dictionary, a: String) -> void:
	var d: Dictionary = s.d
	match a:
		"vyroba":
			MenuPobyt.obor = "naradi" if d.t == "stul" else "tavba"
			r.sim.get_parent().open_page("pobyt")
		"truhla":
			MenuPobyt.bedna = d
			r.sim.get_parent().open_page("pobyt_truhla")
		"past":
			d.od = float(Pobyt.st().cas) + randf_range(240.0, 600.0)
			Sfx.play("sber_list")
			var t := PackedStringArray()
			for q: String in ["maso", "kuze", "kost"]: if q != "kuze" or randf() < 0.6: t.append("%s +%d" % [Pobyt.nazev(q).to_lower(), Pobyt.pridej(q, 1)])
			r.hud.zprava("Z oka:   " + "   ·   ".join(t), Style.GRN, 3.0)
		"napij":
			d.l = float(d.l) - 1.0
			Pobyt.st().voda = minf(float(Pobyt.st().voda) + 30.0, 100.0)
			Sfx.play("piti")
		"naloz":
			Pobyt.uber("klacek")
			d.nal = {}
			var mi := 6
			for q: String in ["maso", "ryba"]:
				var n := mini(Pobyt.mam(q), mi)
				if n > 0:
					Pobyt.uber(q, n)
					d.nal[q] = n
					mi -= n
			d.od = float(Pobyt.st().cas)
			Sfx.play("zapaleni")
			Game.store()
		"vezmi_u":
			var n := 0
			for q: String in d.nal: n += int(d.nal[q])
			var k := Pobyt.pridej("uzene", n)
			d.nal = {} if k >= n else {maso = n - k}
			r.hud.zprava("Uzené  +%d" % k if k > 0 else "Uzené: batoh je plný", Style.GRN, 2.5)
			Sfx.play("sber_list")
			Game.store()
		"priloz":
			var k := "klacek" if Pobyt.mam("klacek") > 0 else "poleno"
			if not Pobyt.uber(k):
				Sfx.play("ui_error")
				return
			Sfx.play("zapaleni" if float(d.hori) <= 0.0 else "prilozit")
			d.hori = minf(float(d.hori) + (180.0 if k == "klacek" else 900.0), 3600.0)
		"pec":
			var k := _syrove()
			if Pobyt.uber(k): d.pec.append({id = k, t = 0.0})
			Sfx.play("prilozit", -6.0, 1.3)
		"vezmi":
			for k: Dictionary in d.pec:
				if float(k.t) < 25.0: continue
				var h: String = Pobyt.VECI[k.id].pec
				if Pobyt.pridej(h) == 0:
					r.hud.zprava("%s: batoh je plný" % Pobyt.nazev(h), Style.INK, 2.0)
					return
				d.pec.erase(k)
				r.hud.zprava("%s  +1" % Pobyt.nazev(h), Style.GRN, 2.0)
				Sfx.play("sber_list")
				break
		"stavba":
			var n := int(d.cast)
			if not Pobyt.zaplat(Pobyt.SRUB[n].z):
				r.hud.zprava("Chybí suroviny: %s" % potreba(Pobyt.SRUB[n].z), Style.INK, 3.5)
				Sfx.play("ui_error")
				return
			d.cast = n + 1
			Sfx.play("stavba")
			await _zatmi(1.0)
			_postav_uzel(s)
			_prekazky()
			_ven_ze_zdi()
			r.hud.zprava("Srub: %s hotovo" % (Pobyt.SRUB[n].n as String).to_lower() if n + 1 < Pobyt.SRUB.size() else "Srub je dokončený", Style.GRN, 4.0)
			Game.store()
		"spi":
			if float(Pobyt.st().sila) > 92.0:
				r.hud.zprava("Odpočinek teď není potřeba", Style.INK, 2.0)
				return
			await _zatmi(1.8)
			Pobyt.spanek(1.0 if d.t == "srub" else 0.7)
			r.hud.zprava("Odpočatá noha jde dál" if d.t != "srub" else "Noc ve srubu za sebou, den %d" % int(Pobyt.st().dny), Style.GRN, 3.5)
			Game.store()

## Po dostavění zdi nesmí hráč zůstat uvnitř klád
func _ven_ze_zdi() -> void:
	for i in 40:
		if not c.ve_zdi(c.p.x, c.p.z): return
		var u := i * 2.4
		var q := Vector2(c.p.x, c.p.z) + Vector2.from_angle(u) * (0.15 + i * 0.05)
		if not c.ve_zdi(q.x, q.y): c.p = Vector3(q.x, c.zem(q.x, q.y), q.y)

# ---------- nářadí ----------
func _naradi(pr: Node) -> void:
	_pr = Node3D.new()
	_pr.top_level = true
	add_child(_pr)
	var rs := Mats.scena("res://models/rybareni/ruce.glb").instantiate() as Node3D
	var vz: Material = null
	if r.udice._ruce: vz = (r.udice._ruce.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_surface_override_material(0)
	var prava := rs.find_child("Prava", true, false) as MeshInstance3D
	for id: String in V_RUCE:
		if id == "": continue
		var n := Node3D.new()
		n.visible = false
		_pr.add_child(n)
		var h := MeshInstance3D.new()
		h.mesh = prava.mesh
		if vz: h.material_override = vz
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.name = "Ruka"
		n.add_child(h)
		_nar[id] = n
		match id:
			"nuz", "sekera":
				var q := (pr.find_child(id, true, false) as MeshInstance3D).duplicate() as MeshInstance3D
				# násada modelu je svislá: nahoru patří dopředu, ostří dolů
				q.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0, 0, -0.17 if id == "sekera" else -0.06))
				n.add_child(q)
			"lopata":
				var q := Stavby.model(w, "lopata")
				var bb := q.mesh.get_aabb()
				var v := 1.05 / maxf(bb.size.y, maxf(bb.size.x, bb.size.z))
				q.transform = _podel(bb, v)
				n.add_child(q)
			"krumpac", "ostep":
				var q := Stavby.nalez(w, id)
				q.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), Vector3(0, 0, -0.18 if id == "krumpac" else -0.35))
				n.add_child(q)
			"lucerna":
				var q := Stavby.model(w, "lucerna")
				var bb := q.mesh.get_aabb()
				q.scale = Vector3.ONE * 0.27 / bb.size.y
				q.position = Vector3(0, -0.30, 0)
				n.add_child(q)
				n.add_child(Stavby._koule(0.012, Vector3(0, -0.30 + 0.27 * 0.42, 0), Stavby.barva(w, "plaminek", Color(1, 0.6, 0.2), 1.0, Vector3(4.0, 1.9, 0.6) / maxf(w.base_exposure, 0.3)), Vector3(1, 1.7, 1)))
			"pochoden":
				var a := Stavby.Sit.new()
				var b := Stavby.Sit.new()
				Stavby.kl(a, b, Vector3(0, 0, 0.12), Vector3(0, 0, -0.40), 0.015, 0.020, 8, 2.0)
				Stavby.kl(a, b, Vector3(0, 0, -0.36), Vector3(0, 0, -0.50), 0.036, 0.042, 10, 5.0)
				var q := MeshInstance3D.new()
				q.mesh = _spoj(a, b)
				n.add_child(q)
				var pl := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(0.20, 0.36)
				qm.center_offset = Vector3(0, 0.15, 0)
				pl.mesh = qm
				var m := ShaderMaterial.new()
				m.shader = load("res://shaders/plamen.gdshader")
				m.set_shader_parameter("jas", 1.5 / maxf(w.base_exposure, 0.05))
				w.register(m)
				pl.material_override = m
				pl.position = Vector3(0, 0, -0.47)
				pl.name = "Plamen"
				n.add_child(pl)
			"luk":
				var a := Stavby.Sit.new()
				var b := Stavby.Sit.new()
				var P: Array[Vector3] = []
				for i in 13:
					var t := lerpf(-1.0, 1.0, i / 12.0)
					P.append(Vector3(0, 0.17 * t * t - 0.03 * pow(absf(t), 6.0), 0.66 * t))
				for i in 12:
					var q0 := 0.014 * (1.0 - 0.6 * pow(absf(lerpf(-1.0, 1.0, i / 12.0)), 1.5))
					var q1 := 0.014 * (1.0 - 0.6 * pow(absf(lerpf(-1.0, 1.0, (i + 1) / 12.0)), 1.5))
					Stavby.kl(a, b, P[i], P[i + 1], q0, q1, 8, 0.2)
				var q := MeshInstance3D.new()
				q.mesh = _spoj(a, b)
				n.add_child(q)
				var tv := MeshInstance3D.new()
				tv.name = "Tetiva"
				tv.mesh = ImmediateMesh.new()
				tv.material_override = _hladky(Color(0.62, 0.56, 0.42), 0.8)
				tv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(tv)
				var si := MeshInstance3D.new()
				si.name = "Sip"
				si.mesh = _sit_sipu
				n.add_child(si)
				var h2 := h.duplicate() as MeshInstance3D
				h2.name = "Ruka2"
				n.add_child(h2)
	rs.free()

## Nástroj s násadou v nejdelší ose: ta míří dopředu, těžší konec (kov) napřed
static func _podel(bb: AABB, v: float) -> Transform3D:
	var k := bb.get_longest_axis_index()
	var b := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)) if k == 1 else (Basis() if k == 2 else Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)))
	return Transform3D(b.scaled(Vector3.ONE * v), -(b * bb.get_center()) * v + Vector3(0, 0, -0.22))

func _vyber(id: String) -> void:
	if id != "" and id != "pochoden" and not Pobyt.nastroj(id): id = ""
	if id == "pochoden" and _pochoden <= 0.0:
		if Pobyt.uber("pochoden"):
			_pochoden = 360.0
			Sfx.play("zapaleni", -6.0, 1.2)
		else: id = ""
	ruka = id
	Pobyt.st().v_ruce = id if id != "pochoden" else ""
	tetiva = 0.0
	_mach = 0.0
	for k: String in _nar: (_nar[k] as Node3D).visible = k == id

func dalsi(d: int) -> void:
	var L := [""]
	for k: String in ["nuz", "sekera", "luk", "ostep", "krumpac", "lopata", "lucerna"]: if Pobyt.nastroj(k): L.append(k)
	if Pobyt.mam("pochoden") > 0 or _pochoden > 0.0: L.append("pochoden")
	if L.size() < 2:
		r.hud.zprava("Nářadí se vyrábí v batohu", Style.INK, 2.5)
		return
	_vyber(L[posmod(L.find(ruka) + d, L.size())])
	Sfx.play("ui_move", -6.0)

func ovladej(dt: float, i: Dictionary) -> void:
	if stavim != "":
		_misto()
		if i.a or i.rt_: potvrd()
		elif i.b: zrus()
		return
	if i.xb: akce()
	if i.lb: dalsi(-1)
	if i.rb: dalsi(1)
	if i.up:
		var j := Pobyt.nejlepsi_jidlo()
		if j == "": r.hud.zprava("V batohu není nic k jídlu", Style.INK, 2.0)
		else:
			Pobyt.snez(j)
			r.hud.zprava("Snědeno: %s" % Pobyt.nazev(j).to_lower(), Style.INK, 2.0)
			Sfx.play("jidlo")
	if i.get("dn", false):
		var j := Pobyt.nejlepsi_lek()
		if j == "": r.hud.zprava("V batohu není obvaz ani mast", Style.INK, 2.0)
		elif float(Pobyt.st().zdravi) > 97.0: r.hud.zprava("Ošetření teď není potřeba", Style.INK, 2.0)
		else:
			Pobyt.snez(j)
			r.hud.zprava("Použito: %s   ·   zdraví %d" % [Pobyt.nazev(j).to_lower(), int(Pobyt.st().zdravi)], Style.GRN, 2.5)
			Sfx.play("sber_list")
	match ruka:
		"sekera", "nuz", "ostep", "krumpac", "lopata":
			if i.rt > 0.4 and _mach <= 0.0:
				_mach = 0.001
				_zasah = false
				Sfx.play("mach", -10.0, 1.0 if ruka == "sekera" else 1.4)
		"luk":
			var chce := maxf(i.lt, i.rt) > 0.35 and Pobyt.sipy() != ""
			if maxf(i.lt, i.rt) > 0.35 and Pobyt.sipy() == "" and i.rt_: r.hud.zprava("Chybí šípy", Style.INK, 2.0)
			if chce:
				if tetiva <= 0.0: Sfx.play("luk_napnuti", -6.0)
				tetiva = minf(tetiva + dt / (0.9 if Pobyt.stupen("luk") < 2 else 0.62), 1.0)
			elif tetiva > 0.0:
				if tetiva > 0.35: _vystrel()
				tetiva = 0.0

func _vystrel() -> void:
	var mun := Pobyt.sipy()
	if mun == "" or not Pobyt.uber(mun): return
	var cb := r.seat.cam.global_transform
	var n := MeshInstance3D.new()
	if _sit_sipu: n.mesh = _sit_sipu
	n.top_level = true
	add_child(n)
	var v := (-cb.basis.z + cb.basis.y * 0.031).normalized() * lerpf(20.0, 57.0, tetiva) * (1.32 if Pobyt.stupen("luk") > 1 else 1.0)
	_sipy.append({n = n, p = cb.origin + cb.basis * Vector3(0.05, -0.08, -0.5), v = v, t = 0.0, mun = mun})
	if mun == "sip_o" and not _nar.is_empty():
		var pl := (_nar.pochoden.get_node("Plamen") as Node3D).duplicate() as Node3D
		pl.position = Vector3(0, 0, -0.34)
		n.add_child(pl)
	Sfx.play("luk_vystrel")

func _krok_sipu(dt: float) -> void:
	for i in range(_sipy.size() - 1, -1, -1):
		var s: Dictionary = _sipy[i]
		var a: Vector3 = s.p
		s.v = s.v * (1.0 - 0.06 * dt) + Vector3(0, -9.81 * dt, 0)
		s.p = a + s.v * dt
		s.t += dt
		var zas := r.zver.sip(a, s.p, s.v, s.mun)
		if zas.is_finite():
			s.n.queue_free()
			_sipy.remove_at(i)
			continue
		var kde := _naraz(a, s.p)
		if kde.is_finite():
			s.n.queue_free()
			_sipy.remove_at(i)
			Sfx.play3d("sip_zem", kde, -6.0)
			if s.mun == "sip_o": # ohnivý šíp zapálí připravené ohniště
				for q in ohne(): if Vector2(q.d.x - kde.x, q.d.z - kde.z).length() < 1.3 and float(q.d.hori) <= 0.0:
					q.d.hori = 240.0
					Sfx.play3d("zapaleni", kde)
			elif c.je_voda(kde.x, kde.z): r.kruh(kde, 0.4)
			elif _h(int(s.t * 1000.0), i, 5) < 0.85:
				var x := _vec("sip", kde, 0.0)
				x.id = s.mun
				x.b = Basis.looking_at(s.v.normalized(), Vector3.UP if absf(s.v.normalized().y) < 0.98 else Vector3.RIGHT)
				_volne.append(x)
				_kresli()
			continue
		if s.t > 7.0:
			s.n.queue_free()
			_sipy.remove_at(i)
			continue
		s.n.global_transform = Transform3D(Basis.looking_at(s.v.normalized(), Vector3.UP if absf(s.v.normalized().y) < 0.98 else Vector3.RIGHT), s.p)

## Kde úsečka letu narazí do země, hladiny nebo kmene
func _naraz(a: Vector3, b: Vector3) -> Vector3:
	var n := maxi(1, int(a.distance_to(b) / 0.35))
	for i in n:
		var q := a.lerp(b, (i + 1.0) / n)
		var y := c.zem(q.x, q.z)
		if c.je_voda(q.x, q.z): y = c.hladina(q.x, q.z)
		if c.jesk and (c.jesk.volno(q.x, q.z) < 0.03 or q.y > c.jesk.strop(q.x, q.z)): return q
		if q.y <= y: return Vector3(q.x, y, q.z)
		var k := c.kmen(q.x, q.z, 0.0)
		if not k.is_empty() and q.y - y < 9.0: return q
	return Vector3.INF

# ---------- kácení ----------
func _sekni() -> void:
	var f := Vector2(sin(r.yaw), -cos(r.yaw))
	var s := Pobyt.stupen(ruka)
	if r.zver.sek({sekera = [0.0, 48.0, 70.0, 110.0], nuz = [0.0, 30.0, 60.0, 60.0], ostep = [0.0, 50.0, 80.0, 105.0], krumpac = [0.0, 36.0, 50.0, 50.0], lopata = [0.0, 30.0, 30.0, 30.0]}[ruka][s], 3.1 if ruka == "ostep" else 1.9, 0.38 if ruka == "ostep" else 0.7): return
	var o := Vector2(c.p.x, c.p.z)
	if ruka == "krumpac":
		if c.jesk: c.jesk.kopni(o, f, s)
		else: r.uda.kopni(o, f, s)
		return
	if ruka == "lopata":
		r.taj.kopej(o, f)
		return
	if ruka != "sekera" or c.jesk: return
	var k := []
	for d: float in [0.7, 1.1, 1.5]:
		k = c.kmen(c.p.x + f.x * d, c.p.z + f.y * d, 0.30)
		if not k.is_empty(): break
	if k.is_empty():
		_rozeber(o, f)
		return
	var kl: Vector2i = k[2]
	var n := int(_seky.get(kl, 0)) + s
	_seky[kl] = n
	Sfx.play("seknuti", -2.0, randf_range(0.93, 1.07))
	r.klepnuti = 1.0
	var mist := Vector3(k[0].x - f.x * float(k[1]), r.seat.cam.global_position.y - 0.55, k[0].z - f.y * float(k[1]))
	if DisplayServer.get_name() != "headless":
		var q := r.sim.fx.puffs(r.sim.fx.m_snow if w.winter < 0.5 else r.sim.fx.m_dark, 5, 0.5, 0.03, 0.10, 1.5, {dir = Vector3(-f.x, 0.6, -f.y), spread = 40.0, grav = Vector3(0, -7.0, 0), alpha = 0.7, box = 4.0})
		q.global_position = mist
		q.emitting = true
	var treba := 4 + int(round(float(k[1]) / 0.06))
	if n < treba: return
	_seky.erase(kl)
	_skacej(k, f)

## Sekera rozebere vlastní stavbu: po čtvrtém úderu se vrátí polovina surovin
func _rozeber(o: Vector2, f: Vector2) -> void:
	for s in _st:
		var d: Dictionary = s.d
		var v := Vector2(d.x, d.z) - o
		if d.t == "srub" or v.length() > Stavby.polomer(d.t) + 1.1 or absf(f.angle_to(v)) > 0.9: continue
		if not is_same(_rozbor.get("d"), d): _rozbor = {d = d, n = 0}
		_rozbor.n += 1
		Sfx.play("seknuti", -4.0)
		r.klepnuti = 0.8
		if _rozbor.n < 4:
			r.hud.zprava("%s: rozebrat, ještě %d×" % [Pobyt.nazev(d.t), 4 - int(_rozbor.n)], Style.INK, 1.8)
			return
		var z: Dictionary = Pobyt.recept(d.t).z
		for k: String in z: Pobyt.pridej(k, int(z[k]) / 2)
		for k: String in d.get("veci", {}): Pobyt.pridej(k, int(d.veci[k]))
		Pobyt.stavby(reg).erase(d)
		if s.n: s.n.queue_free()
		_st.erase(s)
		_rozbor = {}
		_prekazky()
		Sfx.play("stavba")
		r.hud.zprava("%s: rozebráno, polovina surovin zpět" % Pobyt.nazev(d.t), Style.INK, 3.0)
		Game.store()
		return

func _skacej(k: Array, f: Vector2) -> void:
	var t: Dictionary = k[3]
	var d: Dictionary = Pobyt.st().get("pokaceno", {})
	Pobyt.st().pokaceno = d
	if not d.has(reg): d[reg] = []
	d[reg].append([t.p.x, t.p.z, int(t.sp), float(t.s)])
	if d[reg].size() > 32: d[reg].pop_front()
	_pokaceno()
	r.trava.skacen()
	# padá od hráče, trochu do strany
	var u := f.rotated(randf_range(-0.35, 0.35))
	var z := {t = 0.0, u = u, x = t, y = c.zem(t.p.x, t.p.z), n = null, uhel = 0.02, w = 0.0}
	if DisplayServer.get_name() != "headless" and not w.forest.tri_mesh.is_empty():
		var n := MeshInstance3D.new()
		n.mesh = w.forest.tri_mesh[int(t.sp)]
		n.material_override = w.forest.mm_mat
		n.top_level = true
		n.extra_cull_margin = 60.0
		add_child(n)
		z.n = n
	_padaji.append(z)
	Sfx.play("strom_pad")
	_kresli()

func _krok_padu(dt: float) -> void:
	for i in range(_padaji.size() - 1, -1, -1):
		var z: Dictionary = _padaji[i]
		z.t += dt
		var t: Dictionary = z.x
		var osa := Vector3(z.u.y, 0, -z.u.x) * -1.0
		if z.uhel < 1.53:
			z.w = z.w + dt * (0.09 + 1.15 * sin(z.uhel))
			z.uhel = minf(z.uhel + z.w * dt, 1.53)
			if z.uhel >= 1.53:
				Sfx.play("strom_dopad")
				r.klepnuti = 2.0
				z.dopad = z.t
				_naklad(z)
		if z.n:
			var o := Vector3(t.p.x + z.u.x * 0.75, z.y + 0.35, t.p.z + z.u.y * 0.75)
			(z.n as Node3D).global_transform = Transform3D(Basis(osa, z.uhel) * Basis(Vector3.UP, t.yaw).scaled(Vector3.ONE * t.s), o)
		if z.has("dopad") and z.t - z.dopad > 3.0:
			if z.n: z.n.queue_free()
			_padaji.remove_at(i)

## Z padlého stromu zůstanou klády a větve
func _naklad(z: Dictionary) -> void:
	var t: Dictionary = z.x
	var n := clampi(int(round(float(t.s) * 5.0)), 2, 5)
	var pr := Pobyt.pridej("pryskyrice", randi_range(1, 3))
	if pr > 0: r.hud.zprava("Pryskyřice  +%d" % pr, Style.INK, 2.0)
	for i in n + 3:
		var d := 1.8 + i * 1.5
		var x: float = t.p.x + z.u.x * d + randf_range(-0.4, 0.4)
		var q: float = t.p.z + z.u.y * d + randf_range(-0.4, 0.4)
		if w.region.is_water(x, q): continue
		var y := c.zem(x, q)
		var g := Vector2(c.zem(x + 0.5, q) - y, c.zem(x, q + 0.5) - y) * 2.0
		_volne.append(_vec("poleno" if i < n else "klacek", Vector3(x, y, q), fposmod((-atan2(z.u.y, z.u.x) + randf_range(-0.3, 0.3)) / TAU, 1.0), "", g))
	_kresli()

func _pokaceno() -> void:
	var L: Array = Pobyt.st().get("pokaceno", {}).get(reg, [])
	c.pokaceno = L
	var f := w.forest
	if f == null or f.mm_mat == null: return
	var v := PackedVector4Array()
	v.resize(32)
	for i in mini(L.size(), 32): v[i] = Vector4(L[i][0], L[i][1], 0, 0)
	for m: ShaderMaterial in [f.m1, f.m2, f.mm_mat]:
		if m == null: continue
		m.set_shader_parameter("pokac", v)
		m.set_shader_parameter("pokacu", mini(L.size(), 32))

# ---------- krok a obraz ----------
## Při načítání se všechno jednou vykreslí, aby první oheň nebo sekera hru nezdržely
var _w: Array[Node3D] = []
func warm(at: Vector3) -> void:
	if _mm.is_empty(): return
	visible = true
	for k: String in _mm:
		(_mm[k] as MultiMesh).set_instance_transform(0, Transform3D(Basis(), at))
		(_mm[k] as MultiMesh).visible_instance_count = 1
	var s := {d = {t = "ohen", x = at.x, y = at.y, z = at.z, yaw = 0.0, hori = 60.0, pec = [{id = "ryba", t = 1.0}]}}
	s.n = _ohen(s)
	_w = [s.n, Stavby.srub(w, 7), Stavby.pristresek(w)]
	for t: String in ["stul", "pec", "udirna", "truhla", "past", "sberac", "palisada", "lampa"]: _w.append(Stavby.stavba(w, t))
	for n in _w:
		add_child(n)
		n.global_position = at
	_obraz_ohne(s, 0.0)
	_svetlo.visible = true
	_svetlo.global_position = at
	_pr.visible = true
	_pr.global_position = at
	for k: String in _nar: (_nar[k] as Node3D).visible = true

func ready_() -> void:
	for n in _w: n.queue_free()
	_w.clear()
	if _svetlo:
		_svetlo.visible = false
		_svetlo2.visible = false
	for k: String in _mm: (_mm[k] as MultiMesh).visible_instance_count = 0
	_vyber(ruka)
	zapni(false)

func zapni(ano: bool) -> void:
	visible = ano
	_at = Vector3(1e9, 0, 0)
	cil = {}
	if ano: _nalezy(true)
	else:
		zrus()
		Sfx.ohen(0.0)
	if _pr: _pr.visible = ano

func do_jeskyne(ano: bool) -> void:
	zrus()
	cil = {}
	_fronta.clear()
	_zive.clear()
	if ano:
		_volne0 = _volne
		_volne = []
	else:
		_volne = _volne0
		_volne0 = []
		_at = Vector3(1e9, 0, 0)
		_nalezy(true)
	for s in _st: if s.n: s.n.visible = not ano
	_kresli()

func teplota() -> float:
	if c.jesk: return -3.0 if c.jesk.tady.druh == "led" else 9.0
	var t: float = float({geiranger = 16.0, fitzroy = 15.0, zion = 34.0, yosemite = 30.0, newyork = 22.0, dubaj = 33.0}.get(reg, 21.0)) - 6.5 * c.p.y / 1000.0
	if w.moon: t -= 7.0
	if w.winter > 0.5: t -= 13.0
	return t - 3.0 * float(w.weather.over) - 2.0 * float(w.weather.rain)

func krok(dt: float) -> void:
	_t += dt
	_nalezy(false)
	_cil_t -= dt
	if _cil_t <= 0.0:
		_cil_t = 0.08
		if stavim == "": _zamer()
		else: cil = {}
	_krok_ohne(dt)
	_krok_sipu(dt)
	_krok_padu(dt)
	if _mach > 0.0:
		_mach += dt / ({nuz = 0.42, ostep = 0.5, krumpac = 0.66}.get(ruka, 0.62) as float)
		if _mach > 0.45 and not _zasah:
			_zasah = true
			_sekni()
		if _mach >= 1.0: _mach = 0.0
	if ruka == "pochoden":
		_pochoden -= dt
		if _pochoden <= 0.0:
			r.hud.zprava("Pochodeň dohořela", Style.INK, 2.5)
			_vyber("")
	# promočení, přístřeší a potřeby
	kryt = 0.0
	for s in _st:
		var q := Vector2(s.d.x - c.p.x, s.d.z - c.p.z).length()
		if s.d.t == "srub" and int(s.d.cast) >= 5 and q < 2.3: kryt = 1.0
		elif s.d.t == "pristresek" and q < 1.6: kryt = maxf(kryt, 0.6)
	if c.jesk: kryt = 0.6
	var dest := float(w.weather.rain) * (1.0 - w.winter) * (1.0 - kryt) * (0.0 if c.jesk or Pobyt.nastroj("plast") else 1.0)
	if c.voda > 0.55: mokro = minf(mokro + dt / 5.0, 1.0)
	elif c.voda > 0.12: mokro = minf(mokro + dt / 40.0, maxf(mokro, 0.35))
	if dest > 0.1: mokro = minf(mokro + dt * dest / 150.0, 1.0)
	else: mokro = maxf(mokro - dt / lerpf(260.0, 45.0, u_ohne), 0.0)
	var nam := 0.0
	if c.vel.length() > 0.4: nam = 1.0 if c.bezi else 0.3
	if _mach > 0.0: nam = 1.0
	var var_ := Pobyt.krok(dt, {teplota = teplota(), mokro = mokro, u_ohne = maxf(u_ohne, 0.12 if ruka == "pochoden" else 0.0), kryt = kryt, namaha = nam})
	if var_ != "":
		r.hud.zprava(var_, Style.ACC, 4.0)
		Sfx.play("ui_error", -8.0)
	if float(Pobyt.st().zdravi) <= 0.0: _vycerpan()

func _vycerpan() -> void:
	Pobyt.probuzeni()
	zrus()
	r._prechod = 1.0
	r.hud.tma(true)
	await get_tree().create_timer(1.6, false).timeout
	if not is_inside_tree(): return
	r._prechod = 0.0
	r.zver.konec()
	if c.jesk:
		c.jesk.konec()
		do_jeskyne(false)
	r.do_clunu(true)
	r.hud.zprava("Síly došly. Rybář se probral v člunu, část zásob chybí.", Style.ACC, 7.0)
	Game.store()

## Nářadí v ruce podle kamery
func obraz(cb: Transform3D, dt: float) -> void:
	if _pr == null: return
	_pr0 = _pr0.lerp(Vector2(sin(c._faze * PI), absf(cos(c._faze * PI))) * c._houp, 1.0 - exp(-dt * 12.0))
	var o := Vector3(0.24 + _pr0.x * 0.008, -0.30 - _pr0.y * 0.010, -0.46)
	var e := Vector3(0.75, 0.10, 0.0) # sklon násady vzhůru, natočení, naklonění
	var m := _mach
	match ruka:
		"sekera", "krumpac", "lopata":
			# nápřah vzad za rameno, seknutí šikmo dolů do kmene, návrat
			var np := smoothstep(0.0, 0.28, m) * (1.0 - smoothstep(0.30, 0.45, m))
			var se := smoothstep(0.30, 0.45, m) * (1.0 - smoothstep(0.55, 1.0, m))
			e += Vector3(0.75 * np - 0.95 * se, 0.25 * np + 0.30 * se, -0.55 * np + 0.75 * se)
			o += Vector3(0.06 * np - 0.16 * se, 0.13 * np + 0.02 * se, 0.08 * np - 0.16 * se)
		"nuz":
			e = Vector3(0.25, 0.25, 0.0)
			var b := sin(clampf(m * 1.6, 0.0, 1.0) * PI)
			o += Vector3(-0.10 * b, 0.05 * b, -0.22 * b)
		"ostep":
			o = Vector3(0.22 + _pr0.x * 0.008, -0.24 - _pr0.y * 0.010, -0.36)
			e = Vector3(0.05, 0.05, 0.0)
			var b := smoothstep(0.22, 0.45, m) * (1.0 - smoothstep(0.5, 0.95, m)) - 0.35 * smoothstep(0.0, 0.2, m) * (1.0 - smoothstep(0.22, 0.4, m))
			o += Vector3(-0.12 * b, 0.05 * b, -0.62 * b)
		"lucerna":
			o = Vector3(0.25 + _pr0.x * 0.010, -0.16 - _pr0.y * 0.010, -0.56)
			e = Vector3(0.05 * sin(_t * 2.1) * c._houp, 0.1, 0.07 * _pr0.x)
		"pochoden":
			o = Vector3(0.27 + _pr0.x * 0.008, -0.27 - _pr0.y * 0.01, -0.50)
			e = Vector3(1.15, 0.12, -0.12)
		"luk":
			_obraz_luku(cb)
			return
	_pr.global_transform = cb * Transform3D(Basis(Vector3.UP, e.y) * Basis(Vector3.RIGHT, e.x) * Basis(Vector3.BACK, e.z), o)

func _obraz_luku(cb: Transform3D) -> void:
	var n: Node3D = _nar.luk
	var t := smoothstep(0.0, 1.0, tetiva)
	# luk drží levá ruka: svislý, při míření se zvedne před oči
	var o := Vector3(-0.17, -0.27, -0.52).lerp(Vector3(-0.055, -0.115, -0.60), t) + Vector3(_pr0.x * 0.007, -_pr0.y * 0.008, 0)
	var b := Basis(Vector3.BACK, lerpf(-0.55, -0.16, t)) * Basis(Vector3.RIGHT, PI * 0.5)
	_pr.global_transform = cb * Transform3D(b, o)
	# v osách luku: -Z nahoru, +Y k očím
	var p := Vector3(0, 0.145 + 0.40 * t, 0)
	(n.get_node("Ruka") as Node3D).transform = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	var im := (n.get_node("Tetiva") as MeshInstance3D).mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(0, 0.14, 0.655 * s)
		var x := Vector3(0.0006, 0, 0)
		for v: Vector3 in [a - x, a + x, p + x, a - x, p + x, p - x, a - x, p + x, a + x, a - x, p - x, p + x]:
			im.surface_set_normal(Vector3.UP)
			im.surface_add_vertex(v)
	im.surface_end()
	var ma := Pobyt.sipy() != ""
	var si := n.get_node("Sip") as Node3D
	si.visible = ma
	si.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0.014, p.y - 0.36, -0.02))
	var h := n.get_node("Ruka2") as Node3D
	h.visible = ma and t > 0.02
	h.transform = Transform3D(Basis(Vector3.UP, 0.25), p + Vector3(0.012, 0.01, 0.0))
