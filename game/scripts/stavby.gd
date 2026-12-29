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

static func uvolni() -> void: _m.clear()

static func _mat(w: World, k: String) -> ShaderMaterial:
	if _m.has(k): return _m[k]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lit.gdshader")
	var t: Array = {kura = ["kura_smrk", Color(1.0, 0.86, 0.72), 0.92], loupana = ["prkna", Color(1.45, 1.22, 0.95), 0.8], prkna = ["prkna", Color(1.15, 1.02, 0.86), 0.85], rez = ["prkna", Color(2.0, 1.65, 1.15), 0.8]}[k]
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
		kv(p, Vector3(0.5, POD + 1.45, -SZ + 0.24), Vector3(0.75, 0.018, 0.12), Basis.IDENTITY, 0.2)
	n.add_child(_uzel(w, {kura = k, rez = r, prkna = p}))
	return n

## Překážky v osách stavby: obdélníky [x0, z0, x1, z1]
static func zdi(t: String, cast: int) -> Array:
	if t == "ohen": return [[-0.42, -0.42, 0.42, 0.42]]
	if t == "pristresek": return [[-1.35, -1.4, 1.35, -0.75], [-1.33, 0.36, -1.13, 0.62], [1.13, 0.36, 1.33, 0.62]]
	if cast < 2: return []
	var q := KL + 0.02
	var l := [[-SX - q, -SZ - q, SX + q, -SZ + q], [-SX - q, -SZ, -SX + q, SZ], [SX - q, -SZ, SX + q, SZ], [-SX, SZ - q, -DVERE, SZ + q], [DVERE, SZ - q, SX, SZ + q]]
	if cast >= 6: l.append([-SX, -SZ, -SX + 1.08, 0.6])
	return l

static func podlaha(t: String, cast: int) -> Array:
	return [-SX, -SZ, SX, SZ + 0.12, POD] if t == "srub" and cast >= 1 else []

static func polomer(t: String) -> float: return {ohen = 0.75, pristresek = 1.7, srub = 3.0}[t]
