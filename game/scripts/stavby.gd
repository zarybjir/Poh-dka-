class_name Stavby
## Tvar staveb na břehu: ohniště, přístřešek a srub po částech. Z tábora si je bere Tabor, překážky z nich používá Chodec.

const DIR := "res://models/pobyt/"
const KL := 0.12          # poloměr klády
const SX := 2.1           # polovina srubu do šířky, dveře jsou vepředu (+Z)
const SZ := 1.8
const POD := 0.24         # výška podlahy nad terénem
const RADA := 0.222       # výška jedné řady klád
const RAD := 10
const DVERE := 0.48
const HREBEN := 1.15      # o kolik je hřeben nad stěnou

static var _m := {}

static func uvolni() -> void:
	_m.clear()
	_sady.clear()
	_modely.clear()

# ---------- modely nálezů ----------
static var _sady := {}
static var _modely := {}
static func _sada(k: String) -> Node:
	if not _sady.has(k): _sady[k] = load(DIR + k + ".glb")
	return (_sady[k] as PackedScene).instantiate()

## Model z predmety.glb nebo nalezy.glb; materiál se převádí jen jednou
static func model(w: World, jm: String) -> MeshInstance3D:
	if not _modely.has(jm):
		for k: String in ["nalezy", "predmety"]:
			var s := _sada(k)
			var z := s.find_child(jm, true, false) as MeshInstance3D
			if z:
				Mats.convert(z, w)
				var ma := []
				for i in z.mesh.get_surface_count(): ma.append(z.get_surface_override_material(i))
				_modely[jm] = [z.mesh, ma]
			s.free()
			if _modely.has(jm): break
	var n := MeshInstance3D.new()
	n.mesh = _modely[jm][0]
	for i in n.mesh.get_surface_count(): n.set_surface_override_material(i, _modely[jm][1][i])
	return n

## Balvan v barvě místní skály; vevnitř v jeskyni má vlastní odstín
static func balvan(w: World, jm: String, velikost: float, odstin := Vector3.ZERO) -> MeshInstance3D:
	var b := model(w, jm)
	var o := odstin if odstin != Vector3.ZERO else w.barva_skaly * 0.20
	var k := "balvan%s%s" % [jm, o]
	if not _modely.has(k):
		var m := (b.get_surface_override_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter("paint", Color(o.x, o.y, o.z).linear_to_srgb())
		m.set_shader_parameter("paint_mix", 0.88)
		w.register(m)
		_modely[k] = m
	for i in b.mesh.get_surface_count(): b.set_surface_override_material(i, _modely[k])
	var s := b.mesh.get_aabb().size
	b.scale = Vector3.ONE * velikost / maxf(s.x, maxf(s.y, s.z))
	return b

## Vlastní model s barvou ve vrcholech (tools/pobyt/jeskynni.py)
static func nalez(w: World, jm: String, o := {}) -> MeshInstance3D:
	if not _modely.has(jm):
		var s := _sada("jeskynni")
		_modely[jm] = [(s.find_child(jm, true, false) as MeshInstance3D).mesh]
		s.free()
	var n := MeshInstance3D.new()
	n.mesh = _modely[jm][0]
	n.material_override = nalez_mat(w, jm + str(o.get("barva", "")), o)
	return n

static func nalez_mat(w: World, k: String, o := {}) -> ShaderMaterial:
	k = "n:" + k
	if not _m.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/nalez.gdshader")
		for q: String in o: m.set_shader_parameter(q, o[q])
		w.register(m)
		_m[k] = m
	return _m[k]

static func barva(w: World, k: String, c: Color, drsnost: float, zar := Vector3.ZERO) -> ShaderMaterial:
	k = "b:" + k
	if not _m.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/lit.gdshader")
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("roughness", drsnost)
		if zar != Vector3.ZERO:
			m.set_shader_parameter("emission", zar)
			m.set_shader_parameter("t_e", Mats._white())
		w.register(m)
		_m[k] = m
	return _m[k]

static func _koule(r_: float, c: Vector3, m: Material, z := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r_
	s.height = r_ * 2.0
	s.radial_segments = 14
	s.rings = 8
	n.mesh = s
	n.material_override = m
	n.position = c
	n.scale = z
	return n

## Drobná věc ležící v jeskyni nebo po události
static func vec(w: World, id: String) -> Node3D:
	var n := Node3D.new()
	match id:
		"bedna": n.add_child(model(w, "bedna"))
		"kamen":
			var k := model(w, "kamen_a")
			k.scale = Vector3.ONE * 1.3
			n.add_child(k)
		"uhli", "med_ruda", "zel_ruda", "zlato":
			var q: Dictionary = Jeskyne.RUDY[id]
			for i in 3:
				var k := nalez(w, "ruda_kusy", {barva = q.b, kov = q.k, drsnost = q.d * 1.2})
				k.transform = Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3.ONE * (0.42 - i * 0.08)), Vector3(cos(i * 2.2) * 0.09, 0.0, sin(i * 2.2) * 0.09))
				n.add_child(k)
		"krystal":
			var k := Jeskyne.ruda(w, "krystal")
			k.scale = Vector3.ONE * 0.6
			n.add_child(k)
		"meteorit":
			var k := model(w, "meteorit")
			k.position.y = 0.05
			n.add_child(k)
		"klic_j":
			var s := Sit.new()
			for i in 10:
				var a := Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0)) * 0.026
				var b := Vector3(cos(TAU * (i + 1) / 10.0), 0, sin(TAU * (i + 1) / 10.0)) * 0.026
				kl(s, s, a, b, 0.0045, -1.0, 6)
			kl(s, s, Vector3(0.026, 0, 0), Vector3(0.14, 0, 0), 0.005, -1.0, 6)
			for x: float in [0.105, 0.128]: kv(s, Vector3(x, 0, 0.016), Vector3(0.005, 0.004, 0.014))
			var m := MeshInstance3D.new()
			m.mesh = s.hotovo()
			m.material_override = nalez_mat(w, "klic", {barva = Vector3(0.75, 0.52, 0.22), kov = 1.0, drsnost = 0.45})
			m.scale = Vector3.ONE * 1.25
			m.position.y = 0.03
			var p := model(w, "bedna")
			p.scale = Vector3.ONE * 0.55
			n.add_child(p)
			m.position.y = 0.55 * p.mesh.get_aabb().end.y + 0.01
			n.add_child(m)
		"pavucina":
			for i in 3: n.add_child(_koule(0.07 - i * 0.012, Vector3(cos(i * 2.1) * 0.08, 0.05, sin(i * 2.1) * 0.08), barva(w, "hedvabi", Color(0.72, 0.71, 0.66), 0.6), Vector3(1, 0.7, 1.3)))
		"jil": for i in 3: n.add_child(_koule(0.10 - i * 0.02, Vector3(cos(i * 2.1) * 0.10, 0.02, sin(i * 2.1) * 0.10), barva(w, "jil", Color(0.42, 0.27, 0.18), 0.45), Vector3(1.2, 0.6, 1)))
		"houba":
			for i in 5:
				var u := i * 1.9
				var o := Vector3(cos(u), 0, sin(u)) * 0.05 * i * 0.5
				n.add_child(_koule(0.012, o + Vector3(0, 0.03, 0), barva(w, "trn", Color(0.6, 0.62, 0.5), 0.7), Vector3(1, 3.0, 1)))
				n.add_child(_koule(0.035, o + Vector3(0, 0.07, 0), barva(w, "klobouk", Color(0.35, 0.62, 0.50), 0.5, Vector3(0.03, 0.16, 0.11) / maxf(w.base_exposure, 0.3)), Vector3(1, 0.5, 1)))
		"provaz":
			var s := Sit.new()
			for j in 3: for i in 16:
				var f := func(k: float) -> Vector3: return Vector3(cos(k), 0.02 + 0.022 * j + 0.004 * sin(k * 3.0), sin(k)) * Vector3(0.12, 1, 0.12)
				kl(s, s, f.call(TAU * i / 16.0), f.call(TAU * (i + 1) / 16.0), 0.011, -1.0, 6, 0.0)
			var m := MeshInstance3D.new()
			m.mesh = s.hotovo()
			m.material_override = barva(w, "provaz", Color(0.62, 0.52, 0.34), 0.9)
			n.add_child(m)
		"kost":
			var s := Sit.new()
			for i in 5:
				var b := Basis(Vector3.UP, i * 1.3)
				var a := b * Vector3(-0.16, 0.02 + i * 0.012, 0.03 * i)
				var e := b * Vector3(0.15, 0.02 + i * 0.012, 0.02 * i)
				kl(s, s, a, e, 0.012, 0.010, 7)
			var m := MeshInstance3D.new()
			m.mesh = s.hotovo()
			m.material_override = barva(w, "kost", Color(0.78, 0.72, 0.60), 0.6)
			n.add_child(m)
		_: n.add_child(model(w, "kamen_b"))
	return n

static func _mat(w: World, k: String) -> ShaderMaterial:
	if _m.has(k): return _m[k]
	if k == "zelezo": return nalez_mat(w, "zelezo", {barva = Vector3(0.16, 0.13, 0.115), kov = 0.75, drsnost = 0.62})
	if k == "hlina": return barva(w, "hlina", Color(0.40, 0.25, 0.16), 0.9)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lit.gdshader")
	var t: Array = {kura = ["kura_smrk", Color(1.0, 0.86, 0.72), 0.92], loupana = ["prkna", Color(1.45, 1.22, 0.95), 0.8], prkna = ["prkna", Color(1.15, 1.02, 0.86), 0.85], rez = ["prkna", Color(2.0, 1.65, 1.15), 0.8], vydreva = ["prkna", Color.WHITE, 0.9], vydreva_c = ["prkna", Color(1.3, 1.3, 1.3), 0.9], vydreva_p = ["prkna", Color(0.8, 0.8, 0.8), 0.9]}[k]
	if k.begins_with("vydreva"): # staré zašedlé dřevo ve štole
		m.set_shader_parameter("paint", Color(0.62, 0.55, 0.46))
		m.set_shader_parameter("paint_mix", 0.72)
	m.set_shader_parameter("t_a", load(DIR + t[0] + "_col.webp"))
	m.set_shader_parameter("t_n", load(DIR + t[0] + "_nrm.webp"))
	m.set_shader_parameter("col", t[1])
	m.set_shader_parameter("roughness", t[2])
	m.set_shader_parameter("snowy", 1.0 if w.winter > 0.5 else 0.0)
	w.register(m)
	_m[k] = m
	return m

class Sit:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var i := PackedInt32Array()
	func hotovo() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var s := SurfaceTool.new()
		s.create_from(m, 0)
		s.generate_tangents()
		return s.commit()

## Kláda od a do b; plášť jde do sítě p, řezy na koncích do r
static func kl(p: Sit, r: Sit, a: Vector3, b: Vector3, ra := KL, rb := -1.0, seg := 10, sem := 0.0) -> void:
	if rb < 0.0: rb = ra
	var o := (b - a).normalized()
	var x := o.cross(Vector3.UP if absf(o.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(o)
	var L := a.distance_to(b)
	var kr := maxi(1, int(L / 0.9))
	var z := p.v.size()
	for j in kr + 1:
		var t := float(j) / kr
		var c := a.lerp(b, t) + (x * sin(t * 5.0 + sem) + y * cos(t * 4.0 + sem * 1.7)) * ra * 0.06
		var q := lerpf(ra, rb, t) * (1.0 + 0.05 * sin(sem * 3.0 + t * 9.0))
		for i in seg + 1:
			var u := TAU * i / seg
			var n := x * cos(u) + y * sin(u)
			p.v.append(c + n * q)
			p.n.append(n)
			p.u.append(Vector2(float(i) / seg + sem * 0.37, t * L / 1.1 + sem))
	for j in kr: for i in seg:
		var k := z + j * (seg + 1) + i
		p.i.append_array([k, k + seg + 1, k + 1, k + 1, k + seg + 1, k + seg + 2])
	for e in 2:
		var c := a if e == 0 else b
		var n := -o if e == 0 else o
		var q := ra if e == 0 else rb
		var s := r.v.size()
		r.v.append(c)
		r.n.append(n)
		r.u.append(Vector2(0.5, 0.5))
		for i in seg + 1:
			var u := TAU * i / seg
			r.v.append(c + (x * cos(u) + y * sin(u)) * q)
			r.n.append(n)
			r.u.append(Vector2(0.5 + cos(u) * 0.06, 0.5 + sin(u) * 0.06))
		for i in seg: r.i.append_array([s, s + 1 + i, s + 2 + i] if e == 0 else [s, s + 2 + i, s + 1 + i])

## Kvádr se středem c, polovičními rozměry h a natočením b; vlákna dřeva jdou po delší straně
static func kv(p: Sit, c: Vector3, h: Vector3, b := Basis.IDENTITY, sem := 0.0) -> void:
	for f: Array in [[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD], [Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]:
		var n: Vector3 = f[0]
		var s: Vector3 = f[1]
		var t: Vector3 = f[2]
		var ls := absf(s.dot(h))
		var lt := absf(t.dot(h))
		var z := p.v.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.v.append(c + b * ((n + s * q.x + t * q.y) * h))
			p.n.append((b * n).normalized())
			var uv := Vector2(q.y * lt, q.x * ls) if ls > lt else Vector2(q.x * ls, q.y * lt)
			p.u.append(uv * 0.8 + Vector2(sem, sem * 1.7))
		var kv_ := s.cross(t).dot(n) > 0.0
		p.i.append_array([z, z + 2, z + 1, z, z + 3, z + 2] if kv_ else [z, z + 1, z + 2, z, z + 2, z + 3])

static func _uzel(w: World, casti: Dictionary) -> Node3D:
	var n := Node3D.new()
	for k: String in casti:
		var s: Sit = casti[k]
		if s.v.is_empty(): continue
		var m := MeshInstance3D.new()
		m.mesh = s.hotovo()
		m.material_override = _mat(w, k)
		n.add_child(m)
	return n

static func chvoji(w: World) -> ShaderMaterial:
	if _m.has("chvoji"): return _m.chvoji
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/bylina.gdshader")
	m.set_shader_parameter("t_a", load(DIR + "kapradi_col.webp"))
	m.set_shader_parameter("t_n", load(DIR + "kapradi_nrm.webp"))
	m.set_shader_parameter("barva", Vector3(1.0, 0.86, 0.50))
	m.set_shader_parameter("wind", 0.25)
	w.register(m)
	_m.chvoji = m
	return m

static func _hromada(w: World, mista: Array) -> MultiMeshInstance3D:
	var r := (load(DIR + "rostliny.glb") as PackedScene).instantiate()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = (r.find_child("kapradi_b", true, false) as MeshInstance3D).mesh
	r.free()
	mm.instance_count = mista.size()
	for i in mista.size(): mm.set_instance_transform(i, mista[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = chvoji(w)
	return n

static func _luzko(w: World, c: Vector3, sem: int) -> Node3D:
	var g := RandomNumberGenerator.new()
	g.seed = sem
	var l := []
	for i in 16: l.append(Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3(0.62, 0.38, 0.62)), c + Vector3(g.randf_range(-0.28, 0.28), 0.0, -0.8 + 1.6 * i / 15.0)))
	return _hromada(w, l)

# ---------- přístřešek ----------
static func pristresek(w: World) -> Node3D:
	var k := Sit.new()
	var r := Sit.new()
	var g := RandomNumberGenerator.new()
	g.seed = 4
	# dvě vidlice, hřebenová tyč a šikmé větve; otevřená strana je +Z
	for s: float in [-1.0, 1.0]:
		kl(k, r, Vector3(1.25 * s, -0.3, 0.55), Vector3(1.12 * s, 1.52, 0.42), 0.045, 0.036, 8, s)
		kl(k, r, Vector3(1.12 * s, 1.25, 0.42), Vector3(1.30 * s, 1.62, 0.34), 0.03, 0.022, 8, s + 3.0)
	kl(k, r, Vector3(-1.42, 1.50, 0.42), Vector3(1.42, 1.53, 0.42), 0.042, 0.034, 8, 2.0)
	for i in 13:
		var x := lerpf(-1.28, 1.28, i / 12.0) + g.randf_range(-0.03, 0.03)
		kl(k, r, Vector3(x + g.randf_range(-0.06, 0.06), -0.12, -1.35), Vector3(x, 1.62 + g.randf_range(0.0, 0.12), 0.50), 0.026, 0.018, 6, i * 0.7)
	for i in 3: kl(k, r, Vector3(-1.35, 0.33 + 0.4 * i, -0.90 + 0.42 * i), Vector3(1.35, 0.35 + 0.4 * i, -0.90 + 0.42 * i), 0.018, 0.014, 6, i * 1.3)
	var n := _uzel(w, {kura = k, rez = r})
	var l := []
	var sk := Basis(Vector3.RIGHT, -0.73 - PI * 0.0)
	for j in 6: for i in 8:
		var t := (j + 0.4) / 6.0
		var c := Vector3(lerpf(-1.2, 1.2, i / 7.0) + g.randf_range(-0.1, 0.1), lerpf(0.0, 1.56, t) + 0.05, lerpf(-1.33, 0.44, t))
		l.append(Transform3D(sk * Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3(0.72, 0.42, 0.72)), c))
	n.add_child(_hromada(w, l))
	n.add_child(_luzko(w, Vector3(0.0, 0.0, -0.25), 9))
	return n

# ---------- srub ----------
static func srub(w: World, cast: int) -> Node3D:
	var k := Sit.new()
	var r := Sit.new()
	var p := Sit.new()
	var n := Node3D.new()
	var g := RandomNumberGenerator.new()
	g.seed = 11
	var pr := 0.26 # přesah v rozích
	if cast >= 1:
		for s: float in [-1.0, 1.0]:
			kl(k, r, Vector3(-SX - pr, POD - 0.16, SZ * s), Vector3(SX + pr, POD - 0.16, SZ * s), KL * 1.1, -1.0, 10, s)
			kl(k, r, Vector3(SX * s, POD - 0.05, -SZ - pr), Vector3(SX * s, POD - 0.05, SZ + pr), KL * 1.1, -1.0, 10, s + 5.0)
		for i in 14: kv(p, Vector3(-SX + 0.15 + (2.0 * SX - 0.3) * (i + 0.5) / 14.0, POD - 0.025, 0.0), Vector3((SX - 0.15) / 14.0 - 0.004, 0.025, SZ - 0.06), Basis(Vector3.UP, g.randf_range(-0.004, 0.004)), i * 0.23)
		kv(p, Vector3(0.0, POD - 0.14, SZ + 0.34), Vector3(0.5, 0.05, 0.16), Basis.IDENTITY, 0.6)
		# schod u dveří a kameny pod rohy
		var ks := (load(DIR + "predmety.glb") as PackedScene).instantiate()
		var km: MeshInstance3D = ks.find_child("kamen_b", true, false)
		for x: float in [-SX, 0.0, SX]: for z: float in [-SZ, SZ]:
			var m := MeshInstance3D.new()
			m.mesh = km.mesh
			m.transform = Transform3D(Basis(Vector3.UP, x * 3.0 + z).scaled(Vector3(2.9, 4.2, 2.9)), Vector3(x, -0.12, z))
			Mats.convert(m, w)
			n.add_child(m)
		ks.free()
	var radu := 0 if cast < 2 else (5 if cast == 2 else RAD)
	for j in radu:
		var y := POD + 0.06 + j * RADA
		for s: float in [-1.0, 1.0]:
			var q := KL * g.randf_range(0.93, 1.04)
			if s > 0.0 and y - POD < 1.84: # vepředu je otvor dveří
				kl(k, r, Vector3(-SX - pr, y, SZ), Vector3(-DVERE, y, SZ), q, -1.0, 10, j * 1.3)
				kl(k, r, Vector3(DVERE, y, SZ), Vector3(SX + pr, y, SZ), q, -1.0, 10, j * 1.7)
			else: kl(k, r, Vector3(-SX - pr, y, SZ * s), Vector3(SX + pr, y, SZ * s), q, -1.0, 10, j * 1.1 + s)
			var yb := y + RADA * 0.5
			q = KL * g.randf_range(0.93, 1.04)
			if s > 0.0 and j in [4, 5, 6]: # okno na boku
				kl(k, r, Vector3(SX, yb, -SZ - pr), Vector3(SX, yb, -0.34), q, -1.0, 10, j * 0.9)
				kl(k, r, Vector3(SX, yb, 0.34), Vector3(SX, yb, SZ + pr), q, -1.0, 10, j * 0.6)
			else: kl(k, r, Vector3(SX * s, yb, -SZ - pr), Vector3(SX * s, yb, SZ + pr), q, -1.0, 10, j * 0.8 + s)
	if cast >= 3:
		# zárubně a rám okna
		for s: float in [-1.0, 1.0]:
			kv(p, Vector3(DVERE * s, POD + 0.93, SZ), Vector3(0.035, 0.93, 0.13), Basis.IDENTITY, s)
			kv(p, Vector3(SX, POD + 1.28, 0.34 * s), Vector3(0.13, 0.36, 0.03), Basis.IDENTITY, s + 2.0)
		kv(p, Vector3(0.0, POD + 1.87, SZ), Vector3(DVERE + 0.05, 0.035, 0.13))
		for s: float in [-1.0, 1.0]: kv(p, Vector3(SX, POD + 1.28 + 0.35 * s, 0.0), Vector3(0.13, 0.03, 0.36))
	var vr := POD + 0.06 + RAD * RADA # horní hrana stěn
	if cast >= 4:
		# štíty z kratších klád, hřeben podél Z, krokve
		var st := 5
		for j in st:
			var y := vr + j * RADA
			var x := (SX + 0.12) * (1.0 - (y - vr + 0.10) / HREBEN)
			for s: float in [-1.0, 1.0]: if x > 0.15: kl(k, r, Vector3(-x, y, SZ * s), Vector3(x, y, SZ * s), KL * 0.96, -1.0, 10, j * 2.1 + s)
		kl(k, r, Vector3(0.0, vr + HREBEN - 0.10, -SZ - 0.55), Vector3(0.0, vr + HREBEN - 0.10, SZ + 0.75), KL * 0.95, -1.0, 10, 4.0)
		for s: float in [-1.0, 1.0]: for i in 7:
			var z := lerpf(-SZ - 0.45, SZ + 0.65, i / 6.0)
			kl(k, r, Vector3((SX + 0.5) * s, vr - 0.18, z), Vector3(0.05 * s, vr + HREBEN + 0.05, z), 0.05, 0.04, 8, i * 0.9 + s)
	if cast >= 5:
		var l := []
		for s: float in [-1.0, 1.0]:
			var a := Vector3((SX + 0.55) * s, vr - 0.12, 0.10)
			var b := Vector3(0.0, vr + HREBEN + 0.12, 0.10)
			var d := (b - a).normalized()
			var nn := Vector3(-d.y * s, d.x * s, 0.0) * 1.0
			if nn.y < 0.0: nn = -nn
			var bs := Basis(d, nn, d.cross(nn))
			var L := a.distance_to(b)
			for i in 11: kv(p, a + d * L * (i + 0.5) / 11.0 + nn * 0.02, Vector3(L / 22.0 + 0.012, 0.014, SZ + 0.78), bs * Basis(Vector3.BACK, 0.04), i * 0.31 + s)
			for j in 9: for i in 15:
				var c := a + d * L * (j + 0.35) / 9.0 + nn * 0.05
				c.z += lerpf(-SZ - 0.62, SZ + 0.62, i / 14.0) + g.randf_range(-0.09, 0.09)
				l.append(Transform3D(bs * Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3(0.66, 0.34, 0.66)), c))
		kl(k, r, Vector3(0.0, vr + HREBEN + 0.20, -SZ - 0.72), Vector3(0.0, vr + HREBEN + 0.20, SZ + 0.85), 0.07, -1.0, 8, 8.0)
		n.add_child(_hromada(w, l))
	if cast >= 6:
		# dveře otevřené dovnitř, lavice s lůžkem, police
		var o := Basis(Vector3.UP, 1.75)
		var z0 := Vector3(-DVERE + 0.05, POD + 0.92, SZ - 0.12)
		for i in 5: kv(p, z0 + o * Vector3(0.09 + 0.176 * i, 0.0, 0.0), Vector3(0.085, 0.90, 0.018), o, i * 0.41)
		for y: float in [-0.6, 0.6]: kv(p, z0 + o * Vector3(0.44, y, 0.030), Vector3(0.43, 0.06, 0.014), o, y)
		kv(p, Vector3(-SX + 0.62, POD + 0.36, -0.45), Vector3(0.44, 0.03, 1.02), Basis.IDENTITY, 0.9)
		for z: float in [-1.35, 0.45]: for x: float in [-SX + 0.25, -SX + 0.98]: kl(k, r, Vector3(x, POD, z), Vector3(x, POD + 0.34, z), 0.05, -1.0, 8, z + x)
		n.add_child(_luzko(w, Vector3(-SX + 0.62, POD + 0.38, -0.45), 21))
		kv(p, Vector3(-0.35, POD + 1.45, -SZ + 0.24), Vector3(0.65, 0.018, 0.12), Basis.IDENTITY, 0.2)
	if cast >= 7:
		var q := RandomNumberGenerator.new()
		q.seed = 14
		var kde := Vector3(1.35, POD, -SZ + 0.42)
		# kamenný krb v rohu: boky, zadní stěna, překlad a komín skrz střechu
		var L := []
		for y in 5:
			for s: float in [-1.0, 1.0]: for z: float in [-0.12, 0.14]: L.append([Vector3(0.42 * s, 0.10 + 0.19 * y, z), 0.30])
			for x: float in [-0.2, 0.05, 0.28]: L.append([Vector3(x, 0.10 + 0.19 * y, -0.22), 0.27])
		for x: float in [-0.42, -0.14, 0.14, 0.42]: L.append([Vector3(x, 1.05, 0.02), 0.36])
		for y in 13: for x: float in [-0.17, 0.17]: for z: float in [-0.18, 0.08]: L.append([Vector3(x * (1.25 - 0.02 * y), 1.24 + 0.175 * y, z), 0.32])
		for x: Array in L:
			var m := model(w, "kamen_a" if q.randf() < 0.5 else "kamen_b")
			var bb := m.mesh.get_aabb().size
			m.transform = Transform3D(Basis(Vector3.UP, q.randf() * TAU).scaled(Vector3.ONE * float(x[1]) * q.randf_range(0.95, 1.1) / maxf(bb.x, maxf(bb.y, bb.z))), kde + (x[0] as Vector3) - Vector3(0, 0.1, 0))
			n.add_child(m)
	n.add_child(_uzel(w, {kura = k, rez = r, prkna = p}))
	return n

# ---------- dílna, sklad a ochrana ----------
static func stul(w: World) -> Node3D:
	var k := Sit.new()
	var r := Sit.new()
	var p := Sit.new()
	for x: float in [-0.72, 0.72]: for z: float in [-0.26, 0.26]: kl(k, r, Vector3(x * 1.05, -0.2, z * 1.1), Vector3(x, 0.80, z), 0.052, 0.046, 8, x + z)
	for z: float in [-0.26, 0.26]: kl(k, r, Vector3(-0.76, 0.28, z), Vector3(0.76, 0.28, z), 0.032, -1.0, 8, z)
	for i in 4: kv(p, Vector3(0, 0.84, -0.27 + 0.18 * i), Vector3(0.92, 0.030, 0.085), Basis(Vector3.UP, 0.006 * (i - 1.5)), i * 0.3)
	# svěrák z klínů, špalek a nářadí na desce
	kl(k, r, Vector3(-0.62, 0.87, 0.10), Vector3(-0.62, 1.02, 0.10), 0.09, 0.085, 10, 2.0)
	kv(p, Vector3(0.55, 0.90, 0.22), Vector3(0.16, 0.035, 0.05), Basis(Vector3.UP, 0.2), 0.8)
	var n := _uzel(w, {kura = k, rez = r, prkna = p})
	for q: Array in [["sekera", Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.05, 0.89, -0.10))], ["nuz", Transform3D(Basis(Vector3.UP, -0.7) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.45, 0.885, -0.16))]]:
		var m := model(w, q[0])
		m.transform = q[1]
		n.add_child(m)
	return n

static func pec(w: World) -> Node3D:
	var n := Node3D.new()
	var g := RandomNumberGenerator.new()
	g.seed = 6
	# komín z hlíny obložený kamenem, vepředu ústí
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pr := [[0.0, 0.52], [0.35, 0.50], [0.75, 0.40], [1.05, 0.27], [1.35, 0.22], [1.38, 0.17], [1.1, 0.16], [0.6, 0.18]]
	for j in pr.size() - 1: for i in 20:
		var f := func(jj: int, ii: int) -> Vector3:
			var u := TAU * ii / 20.0
			var q: float = float(pr[jj][1]) * (1.0 + 0.05 * sin(u * 3.0 + jj * 1.7) + 0.03 * sin(u * 7.0 + jj))
			return Vector3(cos(u) * q, float(pr[jj][0]) - 0.05, sin(u) * q)
		var a: Vector3 = f.call(j, i)
		var b: Vector3 = f.call(j, i + 1)
		var c: Vector3 = f.call(j + 1, i + 1)
		var d: Vector3 = f.call(j + 1, i)
		for v: Vector3 in [a, b, c, a, c, d]: t.add_vertex(v)
	t.index()
	t.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = t.commit()
	m.material_override = _mat(w, "hlina")
	n.add_child(m)
	for j in 3: for i in 11 - j * 2:
		var u := TAU * (i + 0.5 * (j % 2)) / (11 - j * 2)
		if j < 2 and absf(wrapf(u - PI * 0.5, -PI, PI)) < 0.36: continue
		var k := model(w, "kamen_a" if g.randf() < 0.5 else "kamen_b")
		var bb := k.mesh.get_aabb().size
		k.transform = Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3.ONE * g.randf_range(0.27, 0.33) / maxf(bb.x, maxf(bb.y, bb.z))), Vector3(cos(u) * (0.52 - j * 0.045), 0.02 + j * 0.20, sin(u) * (0.52 - j * 0.045)))
		n.add_child(k)
	var o := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.27, 0.30)
	o.mesh = q
	o.name = "Usti"
	o.position = Vector3(0, 0.17, 0.515)
	var um := ShaderMaterial.new()
	um.shader = load("res://shaders/vyhen.gdshader")
	um.set_shader_parameter("jas", 0.9 / maxf(w.base_exposure, 0.3))
	w.register(um)
	o.material_override = um
	n.add_child(o)
	return n

static func udirna(w: World) -> Node3D:
	var k := Sit.new()
	var r := Sit.new()
	var p := Sit.new()
	for x: float in [-0.42, 0.42]: for z: float in [-0.36, 0.36]: kl(k, r, Vector3(x, -0.2, z), Vector3(x, 1.55, z), 0.042, 0.036, 8, x + z)
	for i in 6:
		var y := 0.55 + i * 0.165
		for z: float in [-0.39, 0.39]: if z < 0.0 or i > 2: kv(p, Vector3(0, y, z), Vector3(0.46, 0.078, 0.012), Basis.IDENTITY, i * 0.3 + z)
		for x: float in [-0.45, 0.45]: kv(p, Vector3(x, y, 0), Vector3(0.012, 0.078, 0.40), Basis.IDENTITY, i * 0.2 + x)
	for s: float in [-1.0, 1.0]: for i in 3: kv(p, Vector3(s * (0.10 + 0.19 * i), 1.80 - 0.135 * i, 0), Vector3(0.12, 0.012, 0.52), Basis(Vector3.BACK, -0.60 * s), i * 0.4)
	for i in 3: kl(k, r, Vector3(-0.44, 1.35, -0.2 + 0.2 * i), Vector3(0.44, 1.35, -0.2 + 0.2 * i), 0.013, -1.0, 6, i)
	return _uzel(w, {kura = k, rez = r, prkna = p})

static func past(w: World) -> Node3D:
	var k := Sit.new()
	var r := Sit.new()
	# ohnutý prut se smyčkou nad drobným plůtkem
	var P: Array[Vector3] = []
	for i in 11:
		var t := i / 10.0
		P.append(Vector3(0, sin(t * 2.3) * 0.72, -0.55 + 0.95 * t - 0.1 * t * t))
	for i in 10: kl(k, r, P[i], P[i + 1], 0.016 * (1.0 - i * 0.07), 0.016 * (1.0 - (i + 1) * 0.07), 7)
	for i in 5: for s: float in [-1.0, 1.0]: kl(k, r, Vector3(s * (0.14 + 0.05 * i), -0.08, 0.32 + 0.06 * i), Vector3(s * (0.13 + 0.05 * i), 0.24, 0.33 + 0.06 * i), 0.010, -1.0, 6, i)
	var o := P[10]
	for i in 12: kl(r, r, o + Vector3(cos(TAU * i / 12.0) * 0.07, -0.42 + sin(TAU * i / 12.0) * 0.07, 0), o + Vector3(cos(TAU * (i + 1) / 12.0) * 0.07, -0.42 + sin(TAU * (i + 1) / 12.0) * 0.07, 0), 0.0035, -1.0, 5)
	kl(r, r, o, o + Vector3(0, -0.35, 0), 0.0035, -1.0, 5)
	return _uzel(w, {kura = k, rez = r})

static func sberac(w: World) -> Node3D:
	var k := Sit.new()
	var r := Sit.new()
	for i in 4:
		var u := TAU * (i + 0.5) / 4.0
		kl(k, r, Vector3(cos(u) * 0.80, -0.2, sin(u) * 0.80), Vector3(cos(u) * 0.72, 1.35, sin(u) * 0.72), 0.036, 0.03, 8, i)
		var v := TAU * (i + 1.5) / 4.0
		kl(k, r, Vector3(cos(u) * 0.74, 1.30, sin(u) * 0.74), Vector3(cos(v) * 0.74, 1.30, sin(v) * 0.74), 0.024, -1.0, 7, i + 2.0)
	var n := _uzel(w, {kura = k, rez = r})
	# prověšená kůže se svádí do vědra
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 10: for i in 10:
		var f := func(a: float, b: float) -> Vector3:
			var x := a / 5.0 - 1.0
			var z := b / 5.0 - 1.0
			return Vector3(x * 0.54, 1.30 - 0.36 * (1.0 - maxf(absf(x), absf(z))) - 0.05 * (1.0 - x * x) * (1.0 - z * z), z * 0.54)
		for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: t.add_vertex(f.call(i + v.x, j + v.y))
	t.index()
	t.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = t.commit()
	m.material_override = nalez_mat(w, "kuze", {barva = Vector3(0.30, 0.19, 0.11), drsnost = 0.85})
	n.add_child(m)
	n.add_child(model(w, "vedro"))
	return n

static func palisada(w: World) -> Node3D:
	var k := Sit.new()
	var r := Sit.new()
	var g := RandomNumberGenerator.new()
	g.seed = 9
	for i in 13:
		var x := -1.45 + 2.9 * i / 12.0
		var h := g.randf_range(1.65, 1.9)
		var o := Vector3(g.randf_range(-0.03, 0.03), 0, g.randf_range(-0.03, 0.03))
		kl(k, r, Vector3(x, -0.7, 0), Vector3(x, h, 0) + o, 0.112, 0.10, 9, i * 0.8)
		kl(r, r, Vector3(x, h, 0) + o, Vector3(x, h + 0.30, 0) + o, 0.10, 0.012, 9, i * 0.8)
	for y: float in [0.45, 1.35]: kl(k, r, Vector3(-1.5, y, -0.15), Vector3(1.5, y, -0.15), 0.045, -1.0, 8, y)
	return _uzel(w, {kura = k, rez = r})

static func lampa(w: World) -> Node3D:
	var k := Sit.new()
	var r := Sit.new()
	kl(k, r, Vector3(0, -0.3, 0), Vector3(0, 2.05, 0), 0.050, 0.042, 8)
	kl(k, r, Vector3(0, 1.92, 0), Vector3(0.36, 2.02, 0), 0.026, 0.020, 7, 1.0)
	kl(r, r, Vector3(0.32, 2.0, 0), Vector3(0.32, 1.84, 0), 0.004, -1.0, 5)
	var n := _uzel(w, {kura = k, rez = r})
	var l := model(w, "lucerna")
	l.position = Vector3(0.32, 1.55, 0)
	n.add_child(l)
	var p := _koule(0.016, Vector3(0.32, 1.64, 0), barva(w, "plaminek", Color(1, 0.6, 0.2), 1.0, Vector3(4.0, 1.9, 0.6) / maxf(w.base_exposure, 0.3)), Vector3(1, 1.8, 1))
	p.name = "Plamen"
	n.add_child(p)
	return n

static func stavba(w: World, t: String, cast := 0) -> Node3D:
	match t:
		"pristresek": return pristresek(w)
		"srub": return srub(w, cast)
		"stul": return stul(w)
		"pec": return pec(w)
		"udirna": return udirna(w)
		"past": return past(w)
		"sberac": return sberac(w)
		"palisada": return palisada(w)
		"lampa": return lampa(w)
	var n := Node3D.new()
	n.add_child(model(w, "bedna"))
	return n

## Překážky v osách stavby: obdélníky [x0, z0, x1, z1]
static func zdi(t: String, cast: int) -> Array:
	if t == "ohen": return [[-0.42, -0.42, 0.42, 0.42]]
	match t:
		"stul": return [[-0.95, -0.38, 0.95, 0.38]]
		"pec": return [[-0.50, -0.50, 0.50, 0.50]]
		"udirna": return [[-0.45, -0.40, 0.45, 0.40]]
		"truhla": return [[-0.44, -0.22, 0.44, 0.22]]
		"sberac": return [[-0.25, -0.25, 0.25, 0.25]]
		"palisada": return [[-1.55, -0.14, 1.55, 0.14]]
		"past": return []
		"lampa": return [[-0.05, -0.05, 0.05, 0.05]]
	if t == "pristresek": return [[-1.35, -1.4, 1.35, -0.75], [-1.33, 0.36, -1.13, 0.62], [1.13, 0.36, 1.33, 0.62]]
	if cast < 2: return []
	var q := KL + 0.02
	var l := [[-SX - q, -SZ - q, SX + q, -SZ + q], [-SX - q, -SZ, -SX + q, SZ], [SX - q, -SZ, SX + q, SZ], [-SX, SZ - q, -DVERE, SZ + q], [DVERE, SZ - q, SX, SZ + q]]
	if cast >= 6: l.append([-SX, -SZ, -SX + 1.08, 0.6])
	if cast >= 7: l.append([0.78, -SZ, 1.95, -SZ + 0.72])
	return l

static func podlaha(t: String, cast: int) -> Array:
	return [-SX, -SZ, SX, SZ + 0.12, POD] if t == "srub" and cast >= 1 else []

static func polomer(t: String) -> float: return {ohen = 0.75, pristresek = 1.7, srub = 3.0, stul = 1.05, pec = 0.75, udirna = 0.7, truhla = 0.6, sberac = 0.95, palisada = 1.6, past = 0.6, lampa = 0.4}[t]
