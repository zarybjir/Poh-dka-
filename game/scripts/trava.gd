class_name Trava
extends Node3D
## Porost a kmeny z výšky očí: tráva, kapradí a byliny kolem chodce a skutečná kůra na nejbližších stromech.
## Všechno se postaví při načítání, za chůze se jen posouvají díly a mění seznam kmenů.

const DIR := "res://models/pobyt/"
const KMENU := 26.0
var w: World
var c: Chodec
var mats: Array[ShaderMaterial] = []
var _druhy: Array[Dictionary] = [] # {cell, dilek, n, dosah, hust, druh, dily = [{n, mm, at}]}
var _prace: Array[Dictionary] = []  # díly, které čekají na spočítání
var _hotovo: Array[Dictionary] = []
var _uloha := -1
var _zamek := Mutex.new()
var _sum := FastNoiseLite.new()
var _km: Array[MultiMesh] = []
var _km_n: Array[MultiMeshInstance3D] = []
var _km_at := Vector3(1e9, 0, 0)
var _fronta: Array[Vector2i] = []
var _zive := {}
var _zmena := false
var on := false

func setup(sv: World, ch: Chodec) -> void:
	w = sv
	c = ch
	visible = false
	if DisplayServer.get_name() == "headless": return
	_sum.noise_type = FastNoiseLite.TYPE_VALUE
	_sum.fractal_type = FastNoiseLite.FRACTAL_NONE
	_sum.frequency = 1.0
	var q := w.quality
	var hu: float = [0.45, 0.35, 0.29, 0.25][q]
	_kruh(_steblo(7, 3), 0, hu, 12, Vector2(0.0, hu * 48.0), Vector4(1.0, 0.42, 0.0, 1.0), "")
	_kruh(_steblo(5, 2), 0, hu * 2.4, 12, Vector2(hu * 41.0, hu * 2.4 * 47.0), Vector4(1.0, 0.36, 0.0, 1.35), "")
	var r := (load(DIR + "rostliny.glb") as PackedScene).instantiate()
	#           díl, textura, buňka, trsů na stranu dílku, dosah, hustota louka/les/skvrny/velikost
	var L := [["kapradi_a", "kapradi", 1.15, 6, 26.0, Vector4(0.02, 0.75, 9.0, 1.15)], ["kapradi_b", "kapradi", 2.3, 4, 26.0, Vector4(0.0, 0.8, 11.0, 1.1)],
		["kapradi_c", "kapradi", 1.4, 5, 22.0, Vector4(0.03, 0.55, 6.0, 1.0)], ["stavel_a", "stavel", 0.34, 10, 9.0, Vector4(0.05, 0.75, 3.0, 1.2)],
		["stavel_b", "stavel", 0.42, 8, 9.0, Vector4(0.10, 0.55, 2.0, 1.2)], ["plevel_a", "plevel", 0.9, 6, 14.0, Vector4(0.45, 0.10, 4.0, 1.0)],
		["plevel_b", "plevel", 0.8, 6, 12.0, Vector4(0.35, 0.12, 3.0, 1.0)], ["kopriva_a", "kopriva", 1.0, 6, 18.0, Vector4(0.30, 0.35, 13.0, 1.0)], ["kopriva_b", "kopriva", 0.9, 6, 14.0, Vector4(0.30, 0.35, 12.0, 1.0)]]
	for l: Array in L:
		var m := r.find_child(l[0], true, false) as MeshInstance3D
		if m: _kruh(m.mesh, 1, l[2] * (1.0 if q >= 2 else 1.3), l[3], Vector2(0.0, l[4]), l[5], l[1])
	r.free()
	for k in 4:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/kmen.gdshader")
		w.register(m)
		var t: String = ["kura_smrk", "kura_borovice", "kura_list", "kura_list"][k]
		m.set_shader_parameter("t_a", load(DIR + t + "_col.webp"))
		m.set_shader_parameter("t_n", load(DIR + t + "_nrm.webp"))
		m.set_shader_parameter("seda", [0.62, 0.25, 0.75, 0.6][k])
		m.set_shader_parameter("barva", [Vector3(0.82, 0.78, 0.72), Vector3(1.0, 0.95, 0.9), Vector3(0.80, 0.82, 0.78), Vector3.ONE][k])
		m.set_shader_parameter("briza", k == 3)
		m.set_shader_parameter("snowy", 1.0 if w.winter > 0.5 else 0.0)
		m.set_shader_parameter("konec", KMENU)
		mats.append(m)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _kmen()
		mm.instance_count = 160
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		n.custom_aabb = AABB(Vector3(-13000, -500, -13000), Vector3(26000, 6000, 26000))
		add_child(n)
		_km.append(mm)
		_km_n.append(n)

func _kruh(mesh: Mesh, druh: int, cell: float, dilek: int, dosah: Vector2, hust: Vector4, tex: String) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/trava.gdshader")
	w.register(m)
	var tm: ShaderMaterial = w.terrain.mat
	for k in ["t_albedo", "winter", "podzim"]: m.set_shader_parameter(k, tm.get_shader_parameter(k))
	m.set_shader_parameter("druh", druh)
	m.set_shader_parameter("dosah", dosah)
	m.set_shader_parameter("hust", hust)
	m.set_shader_parameter("wind", clampf(w.weather.wind / 5.0, 0.3, 2.0))
	if tex != "":
		m.set_shader_parameter("t_a", load(DIR + tex + "_col.webp"))
		m.set_shader_parameter("t_n", load(DIR + tex + "_nrm.webp"))
	mats.append(m)
	var n := 2 * int(ceilf(dosah.y / (cell * dilek))) + 1 # i z kraje prostředního dílku je okolí pokryté
	var g := {cell = cell, dilek = dilek, n = n, dosah = dosah, hust = hust, druh = druh, s = _druhy.size() * 101, dily = [], stred = Vector2i(1 << 30, 0)}
	for i in n * n:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = dilek * dilek
		mm.visible_instance_count = 0
		var x := MultiMeshInstance3D.new()
		x.multimesh = mm
		x.material_override = m
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x.visible = false
		add_child(x)
		g.dily.append({g = g, n = x, mm = mm, at = Vector2i(1 << 30, 0)})
	_druhy.append(g)

func _nah(a: int, b: int, s: int) -> float: return float(hash(Vector3i(a, b, s)) & 0xFFFFF) / 1048576.0
func _vn(x: float, z: float) -> float: return _sum.get_noise_2d(x, z) * 0.5 + 0.5

## Spočítá jeden dílek; běží i ve vedlejším vlákně, proto jen čte mapy a nesahá na uzly
func _spocti(d: Dictionary, at: Vector2i, st: Array) -> Dictionary:
	var g: Dictionary = d.g
	var k: int = g.dilek
	var ce: float = g.cell
	var hu: Vector4 = g.hust
	var trava: bool = g.druh == 0
	var reg := w.region
	var b := PackedFloat32Array()
	b.resize(k * k * 20)
	var n := 0
	var lo := 1e9
	var hi := -1e9
	for j in k:
		for i in k:
			var ci := at.x * k + i
			var cj := at.y * k + j
			var hd := _nah(ci, cj, g.s)
			if hd > maxf(hu.x, hu.y): continue
			var x := (ci + 0.5 + (_nah(ci, cj, g.s + 1) - 0.5) * 0.95) * ce
			var z := (cj + 0.5 + (_nah(ci, cj, g.s + 2) - 0.5) * 0.95) * ce
			if maxf(absf(x), absf(z)) > 11400.0: continue
			var m := reg.mask(x, z)
			# na štěrku u vody řídne, v cestě a na kamení chybí
			var f := (1.0 - smoothstep(0.45, 0.475, m.b)) * (1.0 - smoothstep(0.36, 0.46, m.a))
			if f <= 0.0: continue
			var sk := _vn(x / 5.7, z / 5.7) * 0.6 + _vn(x / 1.9 + 7.0, z / 1.9) * 0.4
			if hu.z > 0.01: f *= smoothstep(0.50, 0.62, _vn(x / hu.z + 3.0, z / hu.z) * 0.7 + sk * 0.3)
			if hd > f * maxf(hu.x, hu.y): continue
			var y := c.teren(x, z)
			var sx := (c.teren(x + 0.7, z) - y) / 0.7
			var sz := (c.teren(x, z + 0.7) - y) / 0.7
			var ny := 1.0 / sqrt(1.0 + sx * sx + sz * sz)
			var les := smoothstep(0.25, 0.6, m.r * smoothstep(0.68, 0.79, ny))
			if trava: f *= lerpf(smoothstep(0.18, 0.42, sk) * 0.6 + 0.4, smoothstep(0.42, 0.66, sk), les)
			f *= 1.0 - smoothstep(-120.0, 20.0, y - w.snezna)
			var ho := hu.x * f * (1.0 - les) * smoothstep(0.62, 0.78, ny)
			var hl := hu.y * f * les
			if hd >= ho + hl: continue
			if reg.rany != null and reg.rany.any and reg.rany.odstup(x, z) < 1.6: continue
			if not st.is_empty() and _ve_stavbe(st, x, z): continue
			var a := _nah(ci, cj, g.s + 3)
			var h := _nah(ci, cj, g.s + 4)
			var sxz: float
			var sy: float
			if trava:
				sxz = lerpf(0.6, 1.1, h) * hu.w
				sy = lerpf(lerpf(0.13, 0.34, h) * (0.7 + 0.9 * sk), lerpf(0.10, 0.24, h), les) * hu.w
			else:
				sxz = lerpf(0.65, 1.2, h * h) * hu.w
				sy = sxz
			# natočení a naklonění podle svahu, aby stál na zemi celý trs
			var co := cos(a * TAU) * sxz
			var si := sin(a * TAU) * sxz
			var o := n * 20
			b[o] = co
			b[o + 2] = -si
			b[o + 3] = x
			b[o + 4] = co * sx + si * sz
			b[o + 5] = sy
			b[o + 6] = -si * sx + co * sz
			b[o + 7] = y - 0.01
			b[o + 8] = si
			b[o + 10] = co
			b[o + 11] = z
			b[o + 12] = les
			b[o + 13] = smoothstep(0.93, 0.98, ny)
			b[o + 14] = a
			b[o + 15] = h
			b[o + 16] = hd
			b[o + 17] = ho
			b[o + 18] = hl
			b[o + 19] = _vn(x / 2.3 + 11.0, z / 2.3) * 0.5 + _nah(ci, cj, g.s + 5) * 0.5
			lo = minf(lo, y)
			hi = maxf(hi, y)
			n += 1
	return {d = d, at = at, b = b, n = n, lo = lo, hi = hi}

func _ve_stavbe(st: Array, x: float, z: float) -> bool:
	for s: Dictionary in st: if Vector2(x, z).distance_to(s.at) < float(s.rad) * 0.72: return true
	return false

func _pouzij(v: Dictionary) -> void:
	var d: Dictionary = v.d
	if d.at != v.at: return # mezitím se hráč posunul dál
	var x: MultiMeshInstance3D = d.n
	x.visible = v.n > 0
	if v.n == 0: return
	var mm: MultiMesh = d.mm
	mm.buffer = v.b
	mm.visible_instance_count = v.n
	var s: float = d.g.cell * d.g.dilek
	x.custom_aabb = AABB(Vector3(v.at.x * s - 0.9, v.lo - 0.8, v.at.y * s - 0.9), Vector3(s + 1.8, v.hi - v.lo + 3.0, s + 1.8))

func _ve_vlakne() -> void:
	while true:
		_zamek.lock()
		var p: Dictionary = _prace.pop_back() if not _prace.is_empty() else {}
		_zamek.unlock()
		if p.is_empty(): return
		var v := _spocti(p.d, p.at, p.st)
		_zamek.lock()
		_hotovo.append(v)
		_zamek.unlock()

func _pockej() -> void:
	if _uloha >= 0:
		WorkerThreadPool.wait_for_task_completion(_uloha)
		_uloha = -1

func _exit_tree() -> void:
	_zamek.lock()
	_prace.clear()
	_zamek.unlock()
	_pockej()

## Po nové stavbě nebo kráteru se porost v okolí spočítá znovu
## Poražený strom hned zmizí ze seznamu kmenů
func skacen() -> void: _zmena = true

func obnov() -> void: for g in _druhy: g.stred = Vector2i(1 << 30, 0)

func _porost(p: Vector3, hned: bool) -> void:
	var nove: Array[Dictionary] = []
	var st := c.stavby.duplicate() # vlákno dostane vlastní seznam staveb
	for g in _druhy:
		var s: float = g.cell * g.dilek
		var t := Vector2i(floori(p.x / s), floori(p.z / s))
		if t == g.stred: continue
		var vse: bool = g.stred.x == 1 << 30
		g.stred = t
		var r: int = g.n / 2
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				var q := t + Vector2i(i, j)
				var d: Dictionary = g.dily[posmod(q.y, g.n) * g.n + posmod(q.x, g.n)]
				if d.at == q and not vse: continue
				d.at = q
				nove.append({d = d, at = q, l = i * i + j * j, st = st})
	if not nove.is_empty():
		nove.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.l > b.l) # nejbližší na konec, bere se odzadu
		_zamek.lock()
		_prace.append_array(nove)
		_zamek.unlock()
	if hned:
		_pockej()
		_ve_vlakne()
	elif _uloha >= 0 and WorkerThreadPool.is_task_completed(_uloha): _pockej()
	if _uloha < 0 and not _prace.is_empty(): _uloha = WorkerThreadPool.add_task(_ve_vlakne, false, "porost")
	for i in 1000000 if hned else 3:
		_zamek.lock()
		var v: Dictionary = _hotovo.pop_front() if not _hotovo.is_empty() else {}
		_zamek.unlock()
		if v.is_empty(): break
		_pouzij(v)

## Trs stébel: v UV.x je strana stébla, v UV.y výška, šířku přidá shader podle vzdálenosti
func _steblo(n: int, kr: int) -> ArrayMesh:
	var g := RandomNumberGenerator.new()
	g.seed = 5 + n
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var id := PackedInt32Array()
	for b in n:
		var a := TAU * (b + g.randf() * 0.8) / n
		var r := g.randf_range(0.01, 0.10)
		var o := Vector3(cos(a) * r, 0, sin(a) * r)
		var u := a + g.randf_range(-0.9, 0.9)
		var dir := Vector3(cos(u), 0, sin(u))
		var ohyb := g.randf_range(0.05, 0.20)
		var vy := g.randf_range(0.6, 1.0)
		for k in kr + 1:
			var t := float(k) / kr
			var p := o + dir * ohyb * t * t + Vector3(0, vy * t * (1.0 - 0.18 * t), 0)
			var nn := (Vector3(0, ohyb * t * 2.0, 0) - dir * vy).normalized()
			if k == kr:
				v.append(p)
				nr.append(nn)
				uv.append(Vector2(0.5, 1.0))
			else:
				for s: float in [0.0, 1.0]:
					v.append(p)
					nr.append(nn)
					uv.append(Vector2(s, t))
		var z := v.size() - (kr * 2 + 1)
		for k in kr - 1: id.append_array([z + k * 2, z + k * 2 + 1, z + k * 2 + 2, z + k * 2 + 1, z + k * 2 + 3, z + k * 2 + 2])
		id.append_array([z + kr * 2 - 2, z + kr * 2 - 1, z + kr * 2])
	return _sit(v, nr, uv, id)

func _sit(v: PackedVector3Array, nr: PackedVector3Array, uv: PackedVector2Array, id: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Kmen o poloměru 1 u paty: kořenové náběhy a mírně nepravidelný průřez
func _kmen() -> ArrayMesh:
	const N := 18
	var ys := [-0.7, 0.0, 0.18, 0.45, 0.9, 2.0, 4.0, 6.5, 9.0]
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var id := PackedInt32Array()
	for j in ys.size():
		var y: float = ys[j]
		for i in N + 1:
			var a := TAU * i / N
			var kor := exp(-maxf(y + 0.1, 0.0) * 3.2) # kořenové náběhy
			var r := (1.0 - 0.035 * maxf(y, 0.0)) * (1.0 + kor * (0.55 + 0.45 * sin(a * 5.0 + 1.0)) + 0.035 * sin(a * 3.0 + y))
			v.append(Vector3(cos(a) * r, y, sin(a) * r))
			nr.append(Vector3(cos(a), kor * 0.5, sin(a)).normalized())
			uv.append(Vector2(float(i) / N, y))
	for j in ys.size() - 1:
		for i in N:
			var k := j * (N + 1) + i
			id.append_array([k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1])
	var m := SurfaceTool.new()
	m.create_from(_sit(v, nr, uv, id), 0)
	m.generate_tangents()
	return m.commit()

func zapni(ano: bool) -> void:
	on = ano
	visible = ano
	_km_at = Vector3(1e9, 0, 0)
	w.terrain.mat.set_shader_parameter("pesky", 1.0 if ano else 0.0)
	if w.forest and w.forest.mm_mat: w.forest.mm_mat.set_shader_parameter("pesky", 1.0 if ano else 0.0)
	obnov()
	w.oko = 1.0

## Podíl korun nad hlavou v okolí místa, 0 volné nebe
func stin(p: Vector3) -> float:
	var s := 0.0
	for i in 6: s += smoothstep(0.25, 0.7, w.region.mask(p.x + cos(i * 1.047) * 7.0, p.z + sin(i * 1.047) * 7.0).r)
	return s / 6.0

func krok(p: Vector3, hned := false) -> void:
	if not on or _druhy.is_empty(): return
	for m in mats: m.set_shader_parameter("cam_pos", p)
	w.oko = lerpf(1.0, 2.3, stin(p)) # oko si pod stromy přivykne šeru
	_porost(p, hned)
	_kmeny(p, hned)

## Seznam kmenů se obnovuje po kouscích, aby žádný snímek nezdržel
func _kmeny(p: Vector3, hned: bool) -> void:
	var f := w.forest
	if f.spec.is_empty(): return
	if p.distance_squared_to(_km_at) > 9.0 and _fronta.is_empty():
		_km_at = p
		_zmena = true
		var h := Region.NEAR * 0.5
		var ci := int((p.x + h) / f.CELL)
		var cj := int((p.z + h) / f.CELL)
		var r := int(ceilf(KMENU / f.CELL)) + 1
		var nove := {}
		for j in range(cj - r, cj + r + 1):
			for i in range(ci - r, ci + r + 1):
				var k := Vector2i(i, j)
				if _zive.has(k): nove[k] = _zive[k]
				else: _fronta.append(k)
		_zive = nove
	var n := 0
	while not _fronta.is_empty() and (n < 14 or hned):
		var k: Vector2i = _fronta.pop_back()
		_zive[k] = c.strom(k.x, k.y)
		n += 1
	if not _zmena or not _fronta.is_empty(): return
	_zmena = false
	var kol := [0, 0, 0, 0]
	for k: Vector2i in _zive:
		var t: Dictionary = _zive[k]
		if t.is_empty(): continue
		if not c.stoji(t): continue
		var m := [0, 0, 0, 2, 3, 1][t.sp] as int
		if kol[m] >= 160: continue
		var r: float = Chodec.KMEN[t.sp] * t.s
		var y := c.zem(t.p.x, t.p.z)
		_km[m].set_instance_transform(kol[m], Transform3D(Basis(Vector3.UP, t.yaw).scaled(Vector3(r, 1.0, r)), Vector3(t.p.x, y, t.p.z)))
		kol[m] += 1
	for m in 4: _km[m].visible_instance_count = kol[m]
