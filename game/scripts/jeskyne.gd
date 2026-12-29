class_name Jeskyne
extends Node3D
## Jeskyně ve skále: vchody v krajině, vnitřek s vlastním světlem, chůze a cesty pod zemí, truhla, mříž, rudné žíly a padající kameny.
## Vnitřek leží mimo mapu krajiny (KDE), vstup je přechod přes tmu. Tvar jeskyní dělá tools/pobyt/jeskyne.py, místa vchodů tests/mista_pobytu.gd.

const KDE := Vector3(15000.0, -1000.0, 0.0)
const DIR := "res://pobyt/"
const OBNOVA := 5400.0     # za jak dlouho se vrátí ruda a obyvatelé, v sekundách pobytu
const RUDY := {
	uhli = {b = Vector3(0.022, 0.022, 0.026), k = 0.0, d = 0.55},
	med_ruda = {b = Vector3(0.62, 0.30, 0.17), k = 0.75, d = 0.8},
	zel_ruda = {b = Vector3(0.33, 0.19, 0.13), k = 0.45, d = 0.9},
	zlato = {b = Vector3(1.0, 0.68, 0.22), k = 1.0, d = 0.6},
	krystal = {b = Vector3(0.5, 0.4, 0.9), k = 0.0, d = 0.3},
}
## Co se kde těží; skrytá komora má vždy zlato a krystaly
const ZILY := {krapnik = ["med_ruda", "zel_ruda", "krystal", "med_ruda"], stola = ["uhli", "zel_ruda", "uhli", "med_ruda", "zel_ruda"], led = ["krystal", "zel_ruda", "med_ruda", "krystal"]}
const VECI := {krapnik = ["krystal", "pavucina", "jil", "houba", "kamen", "med_ruda"], stola = ["bedna", "uhli", "bedna", "provaz", "zel_ruda", "kamen"], led = ["krystal", "bedna", "kamen", "zel_ruda", "kost"]}
const HLIDA := {krapnik = "pavouk", stola = "pavouk", led = "vlk_b"}
const SEF := {krapnik = "kralovna", stola = "medved_j", led = "vlk_a"}

static var _mista := {}
var r: Rybar
var w: World
var c: Chodec
var uvnitr := false
var tady := {}             # záznam jeskyně, ve které hráč je
var hl := {}
var blizko := {}           # nejbližší jeskyně na povrchu
var blizko_m := 1e9
var nac := false
var vchod_zdi := {}        # překážky u vchodu pro chodce na povrchu
var veci: Array[Dictionary] = []
var zily: Array[Dictionary] = []
var pasti: Array[Dictionary] = []
var bloky: Array[Dictionary] = []   # mříž a zátka: {a, b, r}
var truhla := {}
var mat: ShaderMaterial
var _hlad: ShaderMaterial
var _vchod_m: ShaderMaterial
var _venek: Node3D
var _venek_id := ""
var _vnitrek: Node3D
var _vol := PackedByteArray()
var _pod := PackedFloat32Array()
var _str := PackedByteArray()
var _dl := PackedByteArray()
var _nx := 0
var _nz := 0
var _lo := Vector3.ZERO
var _K := 0.25
var _nav := PackedInt32Array()
var _nav2 := PackedInt32Array()
var _fr := PackedInt32Array()
var _fi := 0
var _mx := 0
var _mz := 0
var _t := 0.0
var _hledej := 0.0
var _kapka := 2.0
var _nety := {}
var _odkud := Vector3.ZERO
var _odkud_kam := 0.0
var _artefakt: Node3D
var _artefakt_t := 0.0
var _svetla: Array[OmniLight3D] = []
var _rng := RandomNumberGenerator.new()

static func mista(reg: String) -> Dictionary:
	if _mista.is_empty(): _mista = JSON.parse_string(FileAccess.get_file_as_string(DIR + "mista.json"))
	return _mista.get(reg, {jeskyne = [], tajemstvi = []})

func setup(x: Rybar) -> void:
	r = x
	w = x.w
	c = x.chodec
	_rng.randomize()
	if DisplayServer.get_name() == "headless" or mista(w.region.id).jeskyne.is_empty(): return
	World._load_layers()
	mat = _skalni("jeskyne")
	_hlad = ShaderMaterial.new()
	_hlad.shader = load("res://shaders/jezirko.gdshader")
	w.register(_hlad)
	_vchod_m = _skalni("vchod")

func _skalni(s: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % s)
	w.register(m)
	for q: Array in [["t_sk_a", World._sk_a], ["t_sk_n", World._sk_n], ["t_det_a", World._det_a], ["t_det_n", World._det_n], ["sk_mean", World._sk_mean]]: m.set_shader_parameter(q[0], q[1])
	return m

## Uložený stav jeskyně
func stav() -> Dictionary: return Pobyt.jeskyne(str(tady.id))

# ---------- načtení ----------
static func _nacti(druh: String, n: int, kreslit: bool) -> Dictionary:
	var f := FileAccess.get_file_as_bytes(DIR + "jeskyne/%s%d.zst" % [druh, n])
	var b := f.slice(4).decompress(f.decode_u32(0), FileAccess.COMPRESSION_ZSTD)
	var h := b.decode_u32(0)
	var o := {hl = JSON.parse_string(b.slice(8, 8 + h).get_string_from_utf8()), site = []}
	var k := 8 + h
	for d: Array in o.hl.dily:
		var nv := int(d[0])
		var ni := int(d[1])
		if kreslit:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = b.slice(k, k + nv * 12).to_vector3_array()
			a[Mesh.ARRAY_NORMAL] = b.slice(k + nv * 12, k + nv * 24).to_vector3_array()
			a[Mesh.ARRAY_TEX_UV] = b.slice(k + nv * 24, k + nv * 32).to_vector2_array()
			a[Mesh.ARRAY_INDEX] = b.slice(k + nv * 32, k + nv * 32 + ni * 4).to_int32_array()
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			o.site.append(m)
		k += nv * 32 + ni * 4
	var q := int(o.hl.nx) * int(o.hl.nz)
	o.vol = b.slice(k, k + q)
	o.pod = b.slice(k + q, k + q * 5).to_float32_array()
	o.str = b.slice(k + q * 5, k + q * 6)
	o.dl = b.slice(k + q * 6, k + q * 8)
	return o

func _pouzij(o: Dictionary) -> void:
	hl = o.hl
	_vol = o.vol
	_pod = o.pod
	_str = o.str
	_dl = o.dl
	_nx = int(hl.nx)
	_nz = int(hl.nz)
	_K = float(hl.K)
	_lo = Vector3(hl.lo[0], hl.lo[1], hl.lo[2]) + KDE
	_mx = _nx / 2
	_mz = _nz / 2
	_nav.resize(_mx * _mz)
	_nav.fill(1 << 20)
	_fr.clear()
	_fi = 0

# ---------- chůze pod zemí ----------
func _i(x: float, z: float) -> int:
	var i := int(roundf((x - _lo.x) / _K))
	var k := int(roundf((z - _lo.z) / _K))
	return -1 if i < 0 or k < 0 or i >= _nx or k >= _nz else k * _nx + i

func zem(x: float, z: float) -> float:
	var u := clampf((x - _lo.x) / _K, 0.0, _nx - 1.001)
	var v := clampf((z - _lo.z) / _K, 0.0, _nz - 1.001)
	var i := int(u)
	var o := int(v) * _nx + i
	u -= i
	v -= int(v)
	return lerpf(lerpf(_pod[o], _pod[o + 1], u), lerpf(_pod[o + _nx], _pod[o + _nx + 1], u), v) + KDE.y

## Vzdálenost od stěny, 0 = skála
func volno(x: float, z: float) -> float:
	var u := clampf((x - _lo.x) / _K, 0.0, _nx - 1.001)
	var v := clampf((z - _lo.z) / _K, 0.0, _nz - 1.001)
	var i := int(u)
	var o := int(v) * _nx + i
	u -= i
	v -= int(v)
	var d := lerpf(lerpf(_vol[o], _vol[o + 1], u), lerpf(_vol[o + _nx], _vol[o + _nx + 1], u), v) * 0.02
	for q in bloky: d = minf(d, Geometry2D.get_closest_point_to_segment(Vector2(x, z), q.a, q.b).distance_to(Vector2(x, z)) - float(q.r))
	return d
func strop(x: float, z: float) -> float:
	var i := _i(x, z)
	return zem(x, z) + (_str[i] * 0.05 if i >= 0 else 1.8)
func hladina(x: float, z: float) -> float:
	for j: Dictionary in hl.get("jezera", []): if Vector2(x - KDE.x - float(j.x), z - KDE.z - float(j.z)).length() < float(j.r): return float(j.y) + KDE.y
	return -1e9
func hloubka(x: float, z: float) -> float: return maxf(hladina(x, z) - zem(x, z), 0.0)
## Metry chůze k východu
func k_vychodu(p: Vector3) -> float:
	var i := _i(p.x, p.z)
	if i < 0: return 0.0
	var d := _dl.decode_u16(i * 2)
	return d * _K if d < 65535 else 0.0

## Kudy k východu
func smer_ven(p: Vector3) -> Vector3:
	var i := int(roundf((p.x - _lo.x) / _K))
	var k := int(roundf((p.z - _lo.z) / _K))
	var best := Vector3.ZERO
	var bd := 1 << 20
	for z in range(-6, 7, 2): for x in range(-6, 7, 2):
		if i + x < 0 or k + z < 0 or i + x >= _nx or k + z >= _nz: continue
		var d := _dl.decode_u16(((k + z) * _nx + i + x) * 2)
		if d < bd:
			bd = d
			best = Vector3(x, 0, z)
	return best if best != Vector3.ZERO else KDE - p

func posun(a: Vector2, b: Vector2, telo: float) -> Vector2:
	for n in 5:
		var d := volno(b.x, b.y)
		if d >= telo: return b
		var e := 0.2
		var g := Vector2(volno(b.x + e, b.y) - volno(b.x - e, b.y), volno(b.x, b.y + e) - volno(b.x, b.y - e))
		if g.length() < 0.001: return a
		b += g.normalized() * (telo - d + 0.005)
	return b if volno(b.x, b.y) >= telo * 0.6 else a

func videt(a: Vector2, b: Vector2, telo := 0.25) -> bool:
	var n := int(a.distance_to(b) / 0.4) + 1
	for i in n:
		var q := a.lerp(b, (i + 1.0) / n)
		if volno(q.x, q.y) < telo: return false
	return true

## Pole vzdáleností k hráči po 0,5 m, počítá se po kouskách
func _krok_cest() -> void:
	if _fi >= _fr.size():
		if not _fr.is_empty():
			var z := _nav
			_nav = _nav2
			_nav2 = z
		_nav2.resize(_mx * _mz)
		_nav2.fill(1 << 20)
		var i := clampi(int(roundf((c.p.x - _lo.x) / _K)) / 2, 0, _mx - 1)
		var k := clampi(int(roundf((c.p.z - _lo.z) / _K)) / 2, 0, _mz - 1)
		_fr = PackedInt32Array([k * _mx + i])
		_nav2[k * _mx + i] = 0
		_fi = 0
	var n := 0
	while _fi < _fr.size() and n < 450:
		var o := _fr[_fi]
		_fi += 1
		n += 1
		var x := o % _mx
		var z := o / _mx
		if x < 1 or z < 1 or x >= _mx - 1 or z >= _mz - 1: continue
		var d := _nav2[o] + 1
		for q: int in [o - 1, o + 1, o - _mx, o + _mx]:
			if _nav2[q] <= d or _vol[(q / _mx) * 2 * _nx + (q % _mx) * 2] < 14: continue
			if not bloky.is_empty() and volno(_lo.x + (q % _mx) * 0.5, _lo.z + (q / _mx) * 0.5) < 0.2: continue
			_nav2[q] = d
			_fr.append(q)

func cesta(p: Vector3) -> float:
	var i := int(roundf((p.x - _lo.x) / _K)) / 2
	var k := int(roundf((p.z - _lo.z) / _K)) / 2
	if i < 0 or k < 0 or i >= _mx or k >= _mz: return 1e6
	return _nav[k * _mx + i] * 0.5

## Směr od místa p k hráči po volné cestě
func smer(p: Vector3) -> Vector2:
	var a := Vector2(p.x, p.z)
	var h := Vector2(c.p.x, c.p.z)
	if a.distance_to(h) < 9.0 and videt(a, h): return (h - a).normalized()
	var i := clampi(int(roundf((p.x - _lo.x) / _K)) / 2, 2, _mx - 3)
	var k := clampi(int(roundf((p.z - _lo.z) / _K)) / 2, 2, _mz - 3)
	var best := Vector2.ZERO
	var bd := 1 << 20
	for z in range(-2, 3): for x in range(-2, 3):
		var d := _nav[(k + z) * _mx + i + x]
		if d < bd:
			bd = d
			best = Vector2(x, z)
	return best.normalized() if best != Vector2.ZERO else (h - a).normalized()

# ---------- povrch: vchody ----------
func krok_venku(dt: float) -> void:
	_hledej -= dt
	if _hledej > 0.0: return
	_hledej = 0.7
	blizko = {}
	blizko_m = 1e9
	for j: Dictionary in mista(w.region.id).jeskyne:
		var d := Vector2(float(j.x) - c.p.x, float(j.z) - c.p.z).length()
		if d < blizko_m:
			blizko_m = d
			blizko = j
	if blizko_m < 320.0 and _venek_id != blizko.id: _postav_vchod(blizko)
	elif blizko_m > 420.0 and _venek: _zrus_vchod()

func _zrus_vchod() -> void:
	if _venek: _venek.queue_free()
	_venek = null
	_venek_id = ""
	vchod_zdi = {}
	r.tabor._prekazky()

func _postav_vchod(j: Dictionary) -> void:
	if _venek: _venek.queue_free()
	_venek_id = j.id
	var y := c.teren(float(j.x), float(j.z))
	_venek = Node3D.new()
	add_child(_venek)
	if mat: _tvar_vchodu(_venek, str(j.druh))
	_venek.global_transform = Transform3D(Basis(Vector3.UP, -float(j.kam)), Vector3(float(j.x), y, float(j.z)))
	if mat:
		w.vchod(Vector2(float(j.x), float(j.z)))
		_ostroh(_venek, str(j.id).hash())
	vchod_zdi = {at = Vector2(float(j.x), float(j.z)), cs = Vector2(cos(-float(j.kam)), sin(-float(j.kam))), y = y, zdi = [[-2.7, -2.4, -1.25, 0.35], [1.25, -2.4, 2.7, 0.35], [-1.3, -2.4, 1.3, -0.75]], zem = [], rad = 3.4}
	r.tabor._prekazky()

## Velké balvany zapuštěné do svahu kolem ústí, aby vchod vyrůstal ze skály
func _ostroh(n: Node3D, sem: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = sem
	for q: Vector3 in [Vector3(-4.6, -1.8, 4.2), Vector3(4.7, -1.6, 4.4), Vector3(-3.4, -3.9, 4.8), Vector3(3.3, -4.1, 4.6), Vector3(0.2, -4.4, 5.6), Vector3(-6.9, -2.6, 3.4), Vector3(7.0, -3.0, 3.6), Vector3(-1.8, -6.6, 4.6), Vector3(2.4, -6.9, 4.2), Vector3(-5.6, 0.7, 1.7), Vector3(5.9, 0.4, 1.9), Vector3(-7.6, 0.2, 1.2), Vector3(-5.2, -5.6, 3.8), Vector3(5.4, -5.8, 3.9)]:
		var p := n.to_global(Vector3(q.x + g.randf_range(-0.5, 0.5), 0, q.y + g.randf_range(-0.4, 0.4)))
		p.y = c.teren(p.x, p.z) # počátek balvanu je na spodní straně: zapustit podle nejnižšího místa pod ním, ať nevisí nad svahem
		for u in 6: p.y = minf(p.y, c.teren(p.x + cos(u * 1.05) * q.z * 0.42, p.z + sin(u * 1.05) * q.z * 0.42) + q.z * 0.10)
		p.y -= q.z * g.randf_range(0.10, 0.18)
		var b := Stavby.balvan(w, "balvan_a" if g.randf() < 0.5 else "balvan_b", q.z)
		var v := b.scale.x
		n.add_child(b)
		b.global_transform = Transform3D(Basis(Vector3.UP, g.randf() * TAU) * Basis(Vector3.RIGHT, g.randf_range(-0.22, 0.22)).scaled(Vector3(v, v * g.randf_range(1.0, 1.35), v)), p)

func _tvar_vchodu(n: Node3D, druh: String) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.7, 2.7)
	qm.center_offset = Vector3(0, 1.32, 0)
	q.mesh = qm
	var m := _vchod_m.duplicate() as ShaderMaterial
	m.set_shader_parameter("druh", ["krapnik", "stola", "led"].find(druh))
	w.register(m)
	q.material_override = m
	q.position = Vector3(0, -0.05, -0.12)
	n.add_child(q)
	var g := RandomNumberGenerator.new()
	g.seed = druh.hash()
	# balvany kolem ústí: po stranách ve dvou patrech, nahoře překlad
	var L := []
	for s: float in [-1.0, 1.0]:
		L += [[Vector3(1.95 * s, 0.25, 0.0), 1.25], [Vector3(1.80 * s, 1.35, -0.45), 1.05], [Vector3(1.95 * s, 0.35, -1.5), 1.6], [Vector3(3.0 * s, 0.15, -0.6), 1.0], [Vector3(1.55 * s, 2.25, -0.75), 0.95], [Vector3(2.7 * s, 1.5, -1.6), 1.3], [Vector3(2.6 * s, 0.0, 1.1), 0.45], [Vector3(3.5 * s, 0.0, 0.5), 0.35]]
	L += [[Vector3(-0.55, 2.95, -0.62), 0.95], [Vector3(0.60, 3.05, -0.70), 1.0], [Vector3(0.05, 3.5, -1.5), 1.5], [Vector3(-1.7, 3.0, -1.7), 1.3], [Vector3(1.8, 3.1, -1.8), 1.3], [Vector3(0.0, 1.5, -2.3), 1.6]]
	for x: Array in L:
		var b := Stavby.balvan(w, "balvan_a" if g.randf() < 0.5 else "balvan_b", 2.0 * float(x[1]))
		var v := b.scale.x
		b.transform = Transform3D(Basis(Vector3.UP, g.randf() * TAU) * Basis(Vector3.RIGHT, g.randf_range(-0.5, 0.5)).scaled(Vector3(v, v * g.randf_range(0.8, 1.05), v)), x[0])
		n.add_child(b)
	if druh == "stola":
		var k := Stavby.Sit.new()
		var e := Stavby.Sit.new()
		var p := Stavby.Sit.new()
		for z: float in [0.12, -0.35]:
			for s: float in [-1.0, 1.0]: Stavby.kl(k, e, Vector3(1.06 * s, -0.3, z), Vector3(0.98 * s, 2.12, z), 0.115, 0.105, 10, s + z * 9.0)
			Stavby.kl(k, e, Vector3(-1.32, 2.20, z), Vector3(1.32, 2.23, z), 0.125, 0.115, 10, z * 7.0)
		Stavby.kv(p, Vector3(0.0, 2.50, 0.18), Vector3(0.62, 0.13, 0.02), Basis(Vector3.BACK, 0.05), 0.4)
		n.add_child(Stavby._uzel(w, {kura = k, rez = e, prkna = p}))

# ---------- vstup a východ ----------
func vstup(j: Dictionary) -> void:
	if nac or uvnitr: return
	nac = true
	r._prechod = 1.0
	r.hud.tma(true)
	Sfx.play("krok_kameni", -4.0, 0.8)
	_odkud = c.p
	_odkud_kam = r.yaw
	var o := {}
	var kr := mat != null
	var id := WorkerThreadPool.add_task(func() -> void: o.merge(_nacti(str(j.druh), int(j.n), kr)))
	await get_tree().create_timer(0.45, false).timeout
	while not WorkerThreadPool.is_task_completed(id): await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	if not is_inside_tree() or r.stav != "breh":
		nac = false
		return
	tady = j
	_pouzij(o)
	uvnitr = true
	c.jesk = self
	r.zver.konec()
	r.trava.zapni(false)
	r.tabor.do_jeskyne(true)
	r.taj.skryj(true)
	w.podzemi(true)
	_zarid(o.site)
	c.postav(KDE + Vector3(0, 0, 0.4), PI)
	r.yaw = PI
	r.sklon = -0.02
	for i in 20: _krok_cest()
	_obyvatele()
	var s := stav()
	var poprve: bool = not s.get("byl", false)
	s.byl = true
	r._prechod = 0.0
	r.hud.tma(false)
	nac = false
	if poprve: Pobyt.objev("jeskyne", str(j.id))
	r.hud.jen(str(j.jm), Style.INK, 4.0)
	if not (r.tabor.ruka in ["pochoden", "lucerna"]): r.hud.zprava("Pochodeň nebo lucerna dá víc světla než čelovka", Style.INK, 5.0)
	Game.store()

func ven(hned := false) -> void:
	if not uvnitr or nac: return
	nac = true
	r._prechod = 1.0
	r.hud.tma(true)
	if not hned: await get_tree().create_timer(0.45, false).timeout
	_uklid()
	c.postav(_odkud, _odkud_kam + PI)
	r.yaw = c.yaw
	if is_inside_tree() and r.stav == "breh":
		r.tabor.do_jeskyne(false)
		r.trava.zapni(true)
		r.trava.krok(c.p, true)
		r.taj.skryj(false)
		await get_tree().create_timer(0.25, false).timeout
		r._prechod = 0.0
		r.hud.tma(false)
		Game.store()
	nac = false

func _uklid() -> void:
	uvnitr = false
	c.jesk = null
	r.zver.konec()
	w.podzemi(false)
	if _vnitrek: _vnitrek.queue_free()
	_vnitrek = null
	_artefakt = null
	_svetla.clear()
	veci.clear()
	zily.clear()
	pasti.clear()
	bloky.clear()
	_nety = {}
	truhla = {}
	Sfx.jeskyne(0.0)

## Při návratu do letadla nebo konci letu
func konec() -> void:
	if uvnitr: _uklid()

# ---------- zařízení ----------
func _p(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2]) + KDE

func _zarid(site: Array) -> void:
	_vnitrek = Node3D.new()
	add_child(_vnitrek)
	_vnitrek.global_position = KDE
	var s := stav()
	var g := RandomNumberGenerator.new()
	g.seed = str(tady.id).hash()
	var druh := str(tady.druh)
	if mat:
		mat.set_shader_parameter("druh", ["krapnik", "stola", "led"].find(druh))
		mat.set_shader_parameter("prusvit", 0.75 if druh == "led" else 0.0)
		var den := Vector3(0.75, 0.86, 1.0) * (0.10 if w.moon else 1.0) / maxf(w.env.tonemap_exposure, 0.05)
		mat.set_shader_parameter("denni", den * 0.42)
		mat.set_shader_parameter("led_svit", 1.0 / maxf(w.base_exposure, 0.3))
		for m: Mesh in site:
			var n := MeshInstance3D.new()
			n.mesh = m
			n.material_override = mat
			n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			_vnitrek.add_child(n)
		# světlo dne v ústí
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(6, 6)
		q.mesh = qm
		var um := StandardMaterial3D.new()
		um.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		um.cull_mode = BaseMaterial3D.CULL_DISABLED
		um.albedo_color = Color(den.x, den.y, den.z) * 1.5
		q.material_override = um
		q.position = Vector3(0, 1.5, -4.05)
		_vnitrek.add_child(q)
		for j: Dictionary in hl.jezera:
			var v := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2.ONE * float(j.r) * 2.0
			v.mesh = pm
			v.material_override = _hlad
			v.position = Vector3(j.x, j.y, j.z)
			_vnitrek.add_child(v)
		if druh == "stola": _dulni()
		if druh != "led": _pavuciny(g)
	# mříž na zámek a zazděná chodba
	if not s.get("mriz", false): _blok("mriz", hl.mriz)
	if not s.get("zatka", false): _blok("zatka", hl.zatka)
	# truhla s pokladem
	var tp := _p(hl.body.truhla)
	truhla = {p = tp, otevrena = s.get("truhla", false), t = 1.0 if s.get("truhla", false) else 0.0, n = null}
	if mat:
		var t := Node3D.new()
		_vnitrek.add_child(t)
		var k := tp - KDE
		t.position = k
		var sm := Vector2(hl.body.sef[0] - k.x, hl.body.sef[2] - k.z)
		t.rotation.y = atan2(sm.x, sm.y)
		t.add_child(Stavby.model(w, "truhla"))
		var v := Stavby.model(w, "truhla_viko")
		v.name = "Viko"
		var osa := Node3D.new()
		osa.name = "Osa"
		osa.position = Vector3(0, 0.42, -0.257)
		v.position = -osa.position
		osa.add_child(v)
		t.add_child(osa)
		truhla.n = t
		var la := Stavby.model(w, "a_lampa")
		la.position = k + Vector3(0.9, 0.18, 0.2)
		_vnitrek.add_child(la)
		_svetlo(k + Vector3(0.9, 0.45, 0.2), Color(1.0, 0.62, 0.28), 5.0, 0.55)
	_zily_(g, druh)
	_veci_(g, druh)
	# klíč
	if not s.get("klic", false) and not s.get("mriz", false): _vec("klic_j", _p(hl.body.klic), "")
	for q: Array in hl.kameny: if g.randf() < 0.8: pasti.append({p = _p(q), st = 0, t = 0.0, n = null})
	if mat and not hl.netopyri.is_empty(): _netopyri(_p(hl.netopyri[g.randi() % hl.netopyri.size()]))

func _svetlo(p: Vector3, b: Color, dosah: float, e: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = b
	l.omni_range = dosah
	l.omni_attenuation = 1.3
	l.light_energy = e / maxf(w.base_exposure, 0.3)
	l.set_meta("e", l.light_energy)
	l.position = p
	_vnitrek.add_child(l)
	_svetla.append(l)

## Dřevěná výztuž, koleje a lucerny ve štole
func _dulni() -> void:
	var k := Stavby.Sit.new()
	var e := Stavby.Sit.new()
	var p := Stavby.Sit.new()
	var ko := Stavby.Sit.new()
	var i := 0
	for q: Array in hl.ramy:
		var o := Vector3(q[0], q[1], q[2])
		var b := Basis(Vector3.UP, float(q[3]))
		var x0 := maxf(float(q[4]), -1.5) + 0.12
		var x1 := minf(float(q[5]), 1.5) - 0.12
		# kladné x v osách chodby je vpravo od směru dovnitř zrcadlově
		var y := clampf(float(q[6]) - 0.12, 1.85, 2.35)
		for x: float in [x0, x1]: Stavby.kl(k, e, o + b * Vector3(x, -0.25, 0), o + b * Vector3(x * 0.93, y, 0), 0.095, 0.085, 9, i + x)
		Stavby.kl(k, e, o + b * Vector3(x0 - 0.12, y + 0.06, 0), o + b * Vector3(x1 + 0.12, y + 0.06, 0), 0.10, 0.092, 9, i * 1.7)
		for j in 3: Stavby.kv(p, o + b * Vector3(lerpf(x0, x1, (j + 0.5) / 3.0), y + 0.18, 0.0), Vector3((x1 - x0) / 6.5, 0.015, 0.55), b, i + j * 0.3)
		if i % 5 == 1 and _svetla.size() < 3:
			var la := Stavby.model(w, "lucerna")
			la.position = o + b * Vector3(x1 * 0.93 - 0.16, y - 0.42, 0.0)
			_vnitrek.add_child(la)
			_svetlo(la.position + Vector3(0, 0.14, 0), Color(1.0, 0.66, 0.32), 6.0, 0.45)
		i += 1
	for l: Array in hl.koleje:
		var pr := Vector3.INF
		var ujeto := 0.0
		for j in l.size() - 1:
			var a := Vector3(l[j][0], l[j][1], l[j][2])
			var b := Vector3(l[j + 1][0], l[j + 1][1], l[j + 1][2])
			if a.distance_to(b) < 0.05: continue
			var bs := Basis.looking_at((b - a).normalized())
			for s: float in [-1.0, 1.0]: Stavby.kv(ko, (a + b) * 0.5 + bs * Vector3(0.27 * s, 0.085, 0), Vector3(0.02, 0.028, a.distance_to(b) * 0.5 + 0.03), bs)
			ujeto += a.distance_to(b)
			if not pr.is_finite() or a.distance_to(pr) > 0.55:
				Stavby.kv(p, a + Vector3(0, 0.025, 0), Vector3(0.42, 0.035, 0.075), bs, j * 0.37)
				pr = a
	_vnitrek.add_child(Stavby._uzel(w, {vydreva = k, vydreva_c = e, vydreva_p = p, zelezo = ko}))

func _pavuciny(g: RandomNumberGenerator) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pavucina.gdshader")
	w.register(m)
	var hn: Array = hl.saly.filter(func(s: Dictionary) -> bool: return s.typ in ["hnizdo", "klic", "rozcesti", "predsin"])
	for s: Dictionary in hn:
		for i in (7 if s.typ == "hnizdo" else 2):
			var u := g.randf() * TAU
			var d := 0.8
			while d < 14.0 and volno(KDE.x + float(s.x) + cos(u) * d, KDE.z + float(s.z) + sin(u) * d) > 0.12: d += 0.2
			var n := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE * g.randf_range(0.9, 1.9)
			n.mesh = q
			n.material_override = m
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.position = Vector3(float(s.x) + cos(u) * (d - 0.1), float(s.y) + g.randf_range(0.6, 2.0), float(s.z) + sin(u) * (d - 0.1))
			n.rotation = Vector3(g.randf_range(-0.4, 0.4), -u + PI * 0.5 + g.randf_range(-0.7, 0.7), g.randf() * TAU)
			_vnitrek.add_child(n)

func _blok(t: String, q: Array) -> void:
	var o := Vector3(q[0], q[1], q[2])
	var b := Basis(Vector3.UP, float(q[3]))
	var a := o + b * Vector3(float(q[4]) - 0.4, 0, 0) + KDE
	var e := o + b * Vector3(float(q[5]) + 0.4, 0, 0) + KDE
	var z := {t = t, a = Vector2(a.x, a.z), b = Vector2(e.x, e.z), r = 0.12 if t == "mriz" else 0.45, p = o + KDE, hp = 5, n = null, ot = 0.0}
	bloky.append(z)
	if not mat: return
	var n := Node3D.new()
	_vnitrek.add_child(n)
	z.n = n
	if t == "mriz":
		var s := Stavby.Sit.new()
		var v := float(q[6])
		var x0 := float(q[4]) - 0.15
		var x1 := float(q[5]) + 0.15
		var k := int((x1 - x0) / 0.135)
		for i in k + 1:
			var x := lerpf(x0, x1, float(i) / k)
			Stavby.kl(s, s, Vector3(x, -0.2, 0), Vector3(x, v + 0.25, 0), 0.0135, -1.0, 6, 0.0)
		for y: float in [0.25, 1.05, 1.95]: Stavby.kv(s, Vector3((x0 + x1) * 0.5, y, 0), Vector3((x1 - x0) * 0.5, 0.028, 0.008))
		Stavby.kv(s, Vector3(0.0, 1.05, 0.03), Vector3(0.075, 0.095, 0.035))
		n.add_child(Stavby._uzel(w, {zelezo = s}))
		n.transform = Transform3D(b, o)
	else:
		var g := RandomNumberGenerator.new()
		g.seed = 5
		var x0 := float(q[4])
		var x1 := float(q[5])
		for i in 9:
			var m := Stavby.model(w, "balvan_a" if i % 2 == 0 else "balvan_b")
			var bb: AABB = m.mesh.get_aabb()
			var ve := (1.5 if i < 5 else 1.1) / maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
			m.material_override = mat_kamen()
			m.transform = Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3.ONE * ve), o + b * Vector3(lerpf(x0, x1, g.randf()), [0.0, 0.7, 1.4, 2.0, 0.3][i % 5] - 0.2, g.randf_range(-0.2, 0.2)))
			n.add_child(m)

func mat_kamen() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/nalez.gdshader")
	m.set_shader_parameter("barva", {krapnik = Vector3(0.30, 0.25, 0.18), stola = Vector3(0.15, 0.14, 0.13), led = Vector3(0.35, 0.50, 0.58)}[tady.druh] if not tady.is_empty() else Vector3(0.2, 0.2, 0.2))
	w.register(m)
	return m

func _zily_(g: RandomNumberGenerator, druh: String) -> void:
	var s := stav()
	var i := 0
	for q: Array in hl.zily:
		var L: Array = ZILY[druh] if q[6] != "tajna" else ["zlato", "krystal", "zlato"]
		var id: String = L[i % L.size()]
		if q[6] == "doupe" and i % 3 == 0: id = "zlato"
		var z := {i = i, id = id, p = Vector3(q[0], q[1], q[2]) + KDE, hp = 4, n = null}
		i += 1
		if float(s.get("zily", {}).get(str(z.i), 0.0)) > float(Pobyt.st().cas): continue
		zily.append(z)
		if not mat: continue
		var nn := Vector3(q[3], q[4], q[5]).normalized()
		var b := Basis(Quaternion(Vector3.UP, nn)) * Basis(Vector3.UP, g.randf() * TAU)
		var n := ruda(w, id, druh)
		n.transform = Transform3D(b.scaled(Vector3.ONE * g.randf_range(0.9, 1.35)), Vector3(q[0], q[1], q[2]) + nn * 0.02)
		_vnitrek.add_child(n)
		z.n = n

static var _krystaly := {}
## Kus žíly: lůžko v kameni a kusy rudy, nebo trs krystalů
static func ruda(wo: World, id: String, druh := "") -> Node3D:
	var n := Node3D.new()
	var lb: Vector3 = {krapnik = Vector3(1.7, 1.4, 1.0), led = Vector3(1.6, 2.6, 3.2)}.get(druh, Vector3(1.0, 1.0, 1.0))
	n.add_child(Stavby.nalez(wo, "ruda_lozisko", {barva = lb}))
	if id == "krystal":
		var m := MeshInstance3D.new()
		if _krystaly.is_empty(): _krystaly.m = _trs()
		m.mesh = _krystaly.m
		var b := Vector3(0.45, 0.80, 0.95) if druh == "led" else Vector3(0.62, 0.40, 0.95)
		m.material_override = Stavby.nalez_mat(wo, "krystal" + druh, {barva = b, drsnost = 0.35, zar = b * b * 0.16 / maxf(wo.base_exposure, 0.3)})
		n.add_child(m)
	else:
		var q: Dictionary = RUDY[id]
		n.add_child(Stavby.nalez(wo, "ruda_kusy", {barva = q.b, kov = q.k, drsnost = q.d * 1.2}))
	return n

static func _trs() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	s.set_color(Color(0.8, 0.85, 1.0, 0.3))
	var g := RandomNumberGenerator.new()
	g.seed = 12
	for i in 11:
		var u := g.randf() * TAU
		var d := sqrt(g.randf()) * 0.17
		var b := Basis(Vector3(sin(u), 0, -cos(u)).normalized(), -(d * 3.4 + g.randf_range(-0.1, 0.2)))
		var o := Vector3(cos(u) * d, -0.02, sin(u) * d)
		var v := g.randf_range(0.16, 0.42) * (1.2 - d * 2.5)
		var q := v * g.randf_range(0.11, 0.17)
		var P: Array[Vector3] = []
		for y: Array in [[0.0, 1.0], [0.78, 0.9]]: for k in 6: P.append(o + b * Vector3(cos(TAU * k / 6.0) * q * y[1], v * y[0], sin(TAU * k / 6.0) * q * y[1]))
		var h := o + b * Vector3(q * 0.2, v, 0)
		for k in 6:
			var l := (k + 1) % 6
			for t: Vector3 in [P[k], P[k + 6], P[l], P[l], P[k + 6], P[l + 6], P[k + 6], h, P[l + 6]]: s.add_vertex(t)
	s.generate_normals()
	return s.commit()

func _veci_(g: RandomNumberGenerator, druh: String) -> void:
	var i := 0
	for q: Array in hl.veci:
		var L: Array = VECI[druh]
		var id: String = L[g.randi() % L.size()]
		if q[3] == "hnizdo": id = "pavucina" if druh != "led" else "kost"
		var kl := "%s:%d" % [tady.id, i]
		i += 1
		if Pobyt.sebrano(kl): continue
		_vec(id, _p(q), kl, g.randf() * TAU)

func _vec(id: String, p: Vector3, kl: String, uh := 0.0) -> void:
	var x := {id = id, p = p, kl = kl, n = null}
	veci.append(x)
	if not mat: return
	var n := Stavby.vec(w, id)
	n.position = p - KDE
	n.rotation.y = uh
	_vnitrek.add_child(n)
	x.n = n
	if id == "klic_j": _svetlo(p - KDE + Vector3(0, 0.5, 0), Color(1.0, 0.75, 0.4), 3.0, 0.25)

# ---------- obyvatelé ----------
func _obyvatele() -> void:
	var s := stav()
	var cas := float(Pobyt.st().cas)
	var i := 0
	for q: Array in hl.nepratele:
		var k := "n%d" % i
		i += 1
		if float(s.get("mrtvi", {}).get(k, 0.0)) > cas: continue
		var z := r.zver.pridej(HLIDA[tady.druh], Vector2(q[0] + KDE.x, q[2] + KDE.z), "ceka")
		z.klic = k
	if float(s.get("mrtvi", {}).get("sef", 0.0)) > cas: return
	var q: Array = hl.body.sef
	var z := r.zver.pridej(SEF[tady.druh], Vector2(q[0] + KDE.x, q[2] + KDE.z), "ceka")
	z.klic = "sef"
	if tady.druh == "led": for u: float in [0.0, 2.1]:
		var b := Vector2(q[0] + KDE.x + cos(u) * 3.0, q[2] + KDE.z + sin(u) * 3.0)
		if volno(b.x, b.y) > 0.5: r.zver.pridej("vlk_b", b, "ceka")

func zabit(z: Dictionary) -> void:
	if not z.has("klic"): return
	var s := stav()
	if not s.has("mrtvi"): s.mrtvi = {}
	s.mrtvi[z.klic] = float(Pobyt.st().cas) + OBNOVA
	if z.klic == "sef": r.hud.zprava("Doupě je prázdné. Cesta k pokladnici je volná.", Style.GRN, 5.0)

# ---------- netopýři ----------
func _netopyri(p: Vector3) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Stavby.nalez(w, "netopyr", {}).mesh
	mm.instance_count = 16
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Stavby.nalez_mat(w, "netopyr_leti", {mavani = 1.0})
	n.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 40, 200))
	_vnitrek.add_child(n)
	var L := []
	for i in 16:
		var o := p + Vector3(_rng.randf_range(-1.6, 1.6), 0, _rng.randf_range(-1.6, 1.6))
		o.y = minf(strop(o.x, o.z), p.y + 1.5) - 0.10
		L.append({p = o, v = Vector3.ZERO, f = _rng.randf()})
		mm.set_instance_custom_data(i, Color(L[i].f, 0, 0))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(0.35, 1, 1)), o - KDE))
	_nety = {p = p, L = L, mm = mm, st = 0, t = 0.0}

func _krok_netopyru(dt: float) -> void:
	if _nety.is_empty(): return
	if _nety.st == 0:
		if Vector2(_nety.p.x - c.p.x, _nety.p.z - c.p.z).length() < 7.0:
			_nety.st = 1
			Sfx.play3d("netopyri", _nety.p, 0.0)
		return
	if _nety.st == 2: return
	_nety.t += dt
	var i := 0
	for b: Dictionary in _nety.L:
		var u: float = _t * (2.0 + b.f) + b.f * 40.0
		var cil := c.p + Vector3(cos(u) * 2.6, 2.0 + 0.6 * sin(u * 1.7), sin(u) * 2.6)
		if _nety.t > 5.0: cil = c.p + Vector3(cos(b.f * TAU) * 40.0, 6.0, sin(b.f * TAU) * 40.0)
		b.v = (b.v as Vector3).lerp((cil - b.p).normalized() * 6.5, 1.0 - exp(-dt * 3.0))
		b.p += b.v * dt
		b.p.y = clampf(b.p.y, zem(b.p.x, b.p.z) + 1.2, maxf(strop(b.p.x, b.p.z) - 0.3, zem(b.p.x, b.p.z) + 1.4))
		(_nety.mm as MultiMesh).set_instance_transform(i, Transform3D(Basis.looking_at((b.v as Vector3).normalized() + Vector3(0.001, 0, 0)), (b.p as Vector3) - KDE))
		i += 1
	if _nety.t > 9.0:
		_nety.st = 2
		(_nety.mm as MultiMesh).visible_instance_count = 0

# ---------- co je na dosah ----------
func cil(o: Vector2, f: Vector2) -> Dictionary:
	if not uvnitr:
		if _venek == null: return {}
		var d := Vector2(float(blizko.get("x", 1e9)), float(blizko.get("z", 0.0))) - o
		if blizko.get("id", "") == _venek_id and d.length() < 2.6 and (d.length() < 0.8 or absf(f.angle_to(d)) < 1.0): return {t = "jesk", akce = "vstup", text = "Vstoupit: %s" % str(blizko.jm), p = Vector3(d.x + o.x, c.p.y, d.y + o.y)}
		return {}
	var N := {s = 1e9, q = {}} # lambda si čísla kopíruje, výsledek proto drží slovník
	var zkus := func(p: Vector3, dos: float, q: Dictionary) -> void:
		var d := Vector2(p.x, p.z) - o
		var u := absf(f.angle_to(d)) if d.length() > 0.45 else 0.0
		if d.length() > dos or u > 0.95: return
		var s := d.length() + u * 1.5
		if s < N.s:
			N.s = s
			N.q = q
			q.t = "jesk"
			q.p = p
	for x in veci: zkus.call(x.p, 2.3, {akce = "vec", x = x, text = "Otevřít bednu" if x.id == "bedna" else "Sebrat: %s" % Pobyt.nazev(x.id)})
	for z in zily:
		var kr := Pobyt.nastroj("krumpac")
		zkus.call(z.p, 2.5, {akce = "" if r.tabor.ruka == "krumpac" or not kr else "krumpac", ok = kr, z = z, text = "%s: k těžbě je potřeba krumpáč" % Pobyt.nazev(z.id) if not kr else ("%s: rozbít krumpáčem" % Pobyt.nazev(z.id) if r.tabor.ruka == "krumpac" else "%s: vzít krumpáč" % Pobyt.nazev(z.id))})
	for q in bloky:
		if q.t == "mriz":
			var ma: bool = stav().get("klic", false)
			zkus.call(q.p, 2.4, {akce = "odemkni" if ma else "", ok = ma, q = q, text = "Odemknout mříž" if ma else "Zamčená mříž, klíč je někde v jeskyni"})
		else:
			var kr := Pobyt.nastroj("krumpac")
			zkus.call(q.p, 2.4, {akce = "krumpac" if kr and r.tabor.ruka != "krumpac" else "", ok = kr, q = q, text = "Stěna zní dutě" + ("" if kr else ", bez krumpáče drží")})
	if not truhla.is_empty() and not truhla.otevrena: zkus.call(truhla.p, 2.2, {akce = "truhla", text = "Otevřít truhlu"})
	var best: Dictionary = N.q
	if best.is_empty() and c.p.z - KDE.z < 2.0 and absf(c.p.x - KDE.x) < 3.0 and f.y < -0.3: return {t = "jesk", akce = "ven", text = "Ven z jeskyně", p = KDE}
	return best

func akce(q: Dictionary) -> void:
	var s := stav() if uvnitr else {}
	match str(q.akce):
		"vstup": vstup(blizko)
		"ven": ven()
		"krumpac": r.tabor._vyber("krumpac")
		"odemkni":
			s.mriz = true
			bloky.erase(q.q)
			if q.q.n: create_tween().tween_property(q.q.n, "position:y", (q.q.n as Node3D).position.y + 2.6, 1.6).set_trans(Tween.TRANS_SINE)
			Sfx.play("mriz")
			r.hud.zprava("Mříž je odemčená", Style.GRN, 3.0)
			Game.store()
		"vec": _seber(q.x)
		"truhla": _otevri()

func _seber(x: Dictionary) -> void:
	if x.id == "klic_j":
		stav().klic = true
		Sfx.play("sber_kamen", 0.0, 1.8)
		r.hud.zprava("Klíč od mříže", Style.GRN, 3.0)
	elif x.id == "bedna":
		Sfx.play("stavba", -4.0, 1.3)
		r.hud.zprava("Bedna: " + Pobyt.nadel(Pobyt.BEDNA), Style.GRN, 4.0)
	else:
		var n := 2 if x.id in ["uhli", "pavucina", "jil", "houba"] else 1
		var k := Pobyt.pridej(x.id, n)
		if k == 0:
			r.hud.zprava("%s: batoh je plný" % Pobyt.nazev(x.id), Style.INK, 2.0)
			Sfx.play("ui_error")
			return
		r.hud.zprava("%s  +%d   ·   %d" % [Pobyt.nazev(x.id), k, Pobyt.mam(x.id)], Style.INK, 1.8)
		Sfx.play("sber_list" if x.id in ["pavucina", "houba", "jil"] else "sber_kamen", -4.0)
	if x.kl != "": Pobyt.seber(x.kl, OBNOVA)
	if x.n: x.n.queue_free()
	veci.erase(x)

func _otevri() -> void:
	truhla.otevrena = true
	stav().truhla = true
	Sfx.play("truhla")
	var a := Pobyt.novy_artefakt(str(tady.id))
	var t := Pobyt.nadel(Pobyt.TRUHLA)
	var pl := Pobyt.novy_plan()
	r.hud.jen("Truhla: " + t, Style.GRN, 6.0)
	if pl != "": r.hud.zprava("Nalezen postup: %s" % Pobyt.nazev(pl), Style.ACC, 6.0)
	if a != "":
		r.hud.zprava("Starožitnost: %s" % Pobyt.ARTEFAKTY[a].n, Style.ACC, 7.0)
		if mat:
			_artefakt = Node3D.new()
			var m := Stavby.model(w, a)
			var v := m.mesh.get_aabb().size
			m.scale = Vector3.ONE * minf(0.42 / maxf(v.x, maxf(v.y, v.z)), 1.6)
			_artefakt.add_child(m)
			_artefakt.position = (truhla.p as Vector3) - KDE + Vector3(0, 0.4, 0)
			_vnitrek.add_child(_artefakt)
			_artefakt_t = 0.0
	if Pobyt.objev("poklad_j", str(tady.id)): Sfx.play("unlock")
	Game.store()

## Úder krumpáčem před sebe; true = něco zasáhl
func kopni(o: Vector2, f: Vector2, sila: int) -> bool:
	var best := {}
	var bs := 2.7
	for z: Dictionary in zily + bloky:
		if z.get("t", "") == "mriz": continue
		var d := Vector2(z.p.x, z.p.z) - o
		if d.length() < bs and (d.length() < 0.7 or absf(f.angle_to(d)) < 0.75):
			bs = d.length()
			best = z
	if best.is_empty(): return false
	best.hp -= sila
	Sfx.play("krumpac", 0.0, _rng.randf_range(0.9, 1.1))
	r.klepnuti = 0.8
	var kde: Vector3 = best.p + Vector3(0, 1.0 if best.has("a") else 0.0, 0)
	if DisplayServer.get_name() != "headless":
		var q := r.sim.fx.puffs(r.sim.fx.m_dark, 7, 0.6, 0.02, 0.09, 1.8, {spread = 60.0, grav = Vector3(0, -8.0, 0), alpha = 0.8, box = 3.0})
		q.global_position = kde
		q.emitting = true
	if best.hp > 0: return true
	if best.has("a"):
		stav().zatka = true
		bloky.erase(best)
		if best.n: best.n.queue_free()
		Sfx.play("zaval")
		r.klepnuti = 2.0
		r.hud.zprava("Za stěnou je skrytá komora", Style.GRN, 4.0)
		Pobyt.objev("komora", str(tady.id))
	else:
		var s := stav()
		if not s.has("zily"): s.zily = {}
		s.zily[str(best.i)] = float(Pobyt.st().cas) + OBNOVA
		var k := Pobyt.pridej(best.id, _rng.randi_range(2, 3) + (1 if sila > 1 else 0))
		if best.id != "krystal": Pobyt.pridej("kamen", 1)
		r.hud.zprava("%s  +%d%s" % [Pobyt.nazev(best.id), k, "" if k > 0 else ", batoh je plný"], Style.GRN, 2.5)
		zily.erase(best)
		if best.n: best.n.queue_free()
	Game.store()
	return true

# ---------- krok ----------
func krok(dt: float) -> void:
	_t += dt
	if not uvnitr:
		krok_venku(dt)
		return
	_krok_cest()
	_krok_netopyru(dt)
	Sfx.jeskyne(1.0)
	_kapka -= dt
	if _kapka <= 0.0 and tady.druh != "stola" or _kapka < -6.0:
		_kapka = _rng.randf_range(1.2, 5.5)
		Sfx.play3d("kapka", c.p + Vector3(_rng.randf_range(-9, 9), 0.3, _rng.randf_range(-9, 9)), _rng.randf_range(-10.0, -2.0))
	if not truhla.is_empty() and truhla.otevrena and truhla.t < 1.0: truhla.t = minf(truhla.t + dt / 1.4, 1.0)
	if truhla.get("n"): (truhla.n.get_node("Osa") as Node3D).rotation.x = -1.75 * smoothstep(0.0, 1.0, truhla.t)
	if _artefakt:
		_artefakt_t += dt
		_artefakt.position.y += dt * 0.55 * maxf(1.0 - _artefakt_t / 1.6, 0.0)
		_artefakt.rotation.y += dt * 1.1
		if _artefakt_t > 7.0:
			_artefakt.queue_free()
			_artefakt = null
	for q in pasti:
		match int(q.st):
			0:
				if Vector2(q.p.x - c.p.x, q.p.z - c.p.z).length() < 2.4:
					q.st = 1
					Sfx.play3d("zaval", q.p + Vector3(0, 2, 0), -6.0)
					r.klepnuti = 0.7
					if mat:
						var pr := r.sim.fx.puffs(r.sim.fx.m_dark, 14, 1.4, 0.03, 0.20, 0.6, {spread = 25.0, dir = Vector3.DOWN, grav = Vector3(0, -5.0, 0), alpha = 0.5, box = 5.0})
						pr.global_position = Vector3(q.p.x, minf(strop(q.p.x, q.p.z), q.p.y + 4.0) - 0.3, q.p.z)
						pr.emitting = true
			1:
				q.t += dt
				if q.t > 0.95:
					q.st = 2
					q.t = 0.0
					q.h = minf(strop(q.p.x, q.p.z) - q.p.y, 6.0)
					q.v = 0.0
					if mat:
						q.n = Stavby.model(w, "balvan_b")
						var bb: AABB = q.n.mesh.get_aabb()
						q.n.material_override = mat_kamen()
						q.n.scale = Vector3.ONE * 0.85 / maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
						_vnitrek.add_child(q.n)
			2:
				q.v += 9.8 * dt
				q.h = maxf(q.h - q.v * dt, 0.15)
				if q.n:
					q.n.position = (q.p as Vector3) - KDE + Vector3(0, q.h, 0)
					q.n.rotation = Vector3(q.h * 0.9, 0.6, q.h * 0.5)
				if q.h <= 0.15:
					q.st = 3
					Sfx.play3d("zaval", q.p, 2.0)
					r.klepnuti = 1.6
					if Vector2(q.p.x - c.p.x, q.p.z - c.p.z).length() < 0.95:
						r.zver.zran_hrace(26.0)
						r.hud.zprava("Zásah padajícím kamenem", Style.ACC, 3.0)

func obraz() -> void:
	if not uvnitr: return
	var t := fmod(w.wtime, 3600.0)
	_hlad.set_shader_parameter("wtime", t)
	if not _nety.is_empty(): Stavby.nalez_mat(w, "netopyr_leti", {}).set_shader_parameter("wtime", t)
	for i in _svetla.size(): _svetla[i].light_energy = _svetla[i].get_meta("e", _svetla[i].light_energy) * (0.92 + 0.08 * sin(t * 9.0 + i * 2.0) * sin(t * 13.7 + i))

# ---------- předehřátí ----------
var _w: Array[Node3D] = []
func warm(at: Vector3) -> void:
	if mat == null: return
	tady = {id = "", druh = "krapnik"}
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	n.mesh = b
	n.material_override = mat
	var h := MeshInstance3D.new()
	h.mesh = PlaneMesh.new()
	h.material_override = _hlad
	var v := Node3D.new()
	_tvar_vchodu(v, "stola")
	var p := MeshInstance3D.new()
	p.mesh = QuadMesh.new()
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/pavucina.gdshader")
	w.register(pm)
	p.material_override = pm
	_w = [n, h, v, p, ruda(w, "krystal"), ruda(w, "zlato"), Stavby.model(w, "truhla"), Stavby.model(w, "truhla_viko"), Stavby.vec(w, "klic_j"), Stavby.vec(w, "bedna"), Stavby.vec(w, "pavucina")]
	for x in _w:
		add_child(x)
		x.global_position = at
	tady = {}

func ready_() -> void:
	for x in _w: x.queue_free()
	_w.clear()
