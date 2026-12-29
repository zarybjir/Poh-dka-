class_name Zver
extends Node3D
## Zvěř na břehu: jeleni a laně se pasou, slyší, vidí a cítí po větru; vlci krouží ve smečce a bojí se ohně; medvěd nejdřív varuje.
## Krok nohou je počítaný (inverzní kinematika), takže tlapa drží na zemi i ve svahu. Modely dělá tools/models/zver.py.

const DIR := "res://models/zver/"
## hp, rychlosti chůze / klus / běh, délka trupu, výška hřbetu, poloměr trupu, hlava [vpřed, nahoru], kořist
const DB := {
	jelen = {n = "Jelen", hp = 100.0, v = [1.1, 3.8, 13.0], l = 1.15, h = 1.02, r = 0.30, hl = [1.15, 1.72], maso = 8, kuze = 2, zdvih = 0.16},
	lan = {n = "Laň", hp = 80.0, v = [1.1, 3.8, 13.0], l = 0.98, h = 0.87, r = 0.26, hl = [0.98, 1.47], maso = 6, kuze = 2, zdvih = 0.14},
	vlk = {n = "Vlk", hp = 62.0, v = [1.4, 4.0, 11.0], l = 0.72, h = 0.62, r = 0.20, hl = [0.72, 0.72], maso = 2, kuze = 1, zdvih = 0.10},
	medved = {n = "Medvěd", hp = 260.0, v = [1.1, 3.0, 9.5], l = 1.10, h = 0.78, r = 0.40, hl = [1.10, 0.84], maso = 12, kuze = 3, zdvih = 0.12},
	jelen_b = {n = "Bílý jelen", hp = 130.0, v = [1.1, 3.8, 14.0], l = 1.21, h = 1.07, r = 0.31, hl = [1.21, 1.80], maso = 8, kuze = 3, zdvih = 0.16, m = "jelen", s = 1.05, plast = Vector4(0.80, 0.78, 0.73, 0.88)},
	# obyvatelé jeskyní: vid = z kolika metrů cesty hráče zpozorují, rana = síla útoku, dos = dosah
	pavouk = {n = "Jeskynní pavouk", hp = 38.0, v = [0.8, 2.4, 4.4], l = 0.44, h = 0.30, r = 0.26, hl = [0.22, 0.30], maso = 0, kuze = 0, zdvih = 0.1, m = "pavouk", s = 1.0, vid = 9.0, rana = 9.0, dos = 1.35},
	kralovna = {n = "Pavoučí královna", hp = 430.0, v = [0.9, 3.0, 4.6], l = 1.0, h = 0.66, r = 0.55, hl = [0.5, 0.66], maso = 0, kuze = 0, zdvih = 0.1, m = "pavouk", s = 2.2, vid = 11.0, rana = 20.0, dos = 2.2, sef = true},
	vlk_b = {n = "Ledový vlk", hp = 70.0, v = [1.3, 3.6, 7.4], l = 0.74, h = 0.64, r = 0.21, hl = [0.74, 0.74], maso = 2, kuze = 1, zdvih = 0.10, m = "vlk", s = 1.03, vid = 13.0, rana = 12.0, dos = 1.7, plast = Vector4(0.74, 0.78, 0.82, 0.85)},
	vlk_a = {n = "Vůdce ledové smečky", hp = 380.0, v = [1.4, 4.0, 7.6], l = 1.02, h = 0.88, r = 0.32, hl = [1.02, 1.0], maso = 4, kuze = 3, zdvih = 0.13, m = "vlk", s = 1.42, vid = 14.0, rana = 22.0, dos = 2.1, plast = Vector4(0.86, 0.89, 0.92, 0.94), sef = true},
	medved_j = {n = "Jeskynní medvěd", hp = 560.0, v = [1.1, 3.0, 6.4], l = 1.45, h = 1.05, r = 0.56, hl = [1.45, 1.12], maso = 14, kuze = 5, zdvih = 0.15, m = "medved", s = 1.34, vid = 11.0, rana = 30.0, dos = 2.6, plast = Vector4(0.20, 0.155, 0.12, 0.55), sef = true},
}
## Co kromě masa a kůže zůstane z úlovku
const KORIST := {jelen = {paroh = 1, kost = 2}, lan = {kost = 2}, vlk = {drap = 2, kost = 1}, medved = {drap = 4, kost = 3}, jelen_b = {paroh = 3, kost = 2}, pavouk = {pavucina = 2}, kralovna = {pavucina = 9, drap = 4}, vlk_b = {drap = 2, kost = 1}, vlk_a = {drap = 6, kost = 3}, medved_j = {drap = 8, kost = 6}}
## Kdo kde žije; města zvěř nemají
const KRAJE := {zion = ["jelen", "medved"], yosemite = ["jelen", "medved"], fitzroy = ["jelen"], newyork = [], dubaj = []}
const VSE := ["jelen", "vlk", "medved"]
const DALKA := 230.0
var r: Rybar
var w: World
var c: Chodec
var L: Array[Dictionary] = []
var zije: Array = VSE
var cas := {jelen = 6.0, vlk = 260.0, medved = 420.0}
var vyti := false
var utok_t := 0.0        # do dalšího útoku smečky
var smecka := 0.0        # jak dlouho smečka krouží
var _t := 0.0
var _vz := {}            # druh -> {pr, telo, vrstvy = [blízko, dál], kosti}
var _rng := RandomNumberGenerator.new()
var _w: Array[Node3D] = []
var _mat := {}           # zbarvení srsti podle druhu

func setup(x: Rybar) -> void:
	r = x
	w = x.w
	c = x.chodec
	zije = KRAJE.get(w.region.id, VSE)
	_rng.randomize()
	var jk := {krapnik = "pavouk", stola = "medved", led = "vlk"}
	var L_: Array = zije.duplicate()
	for j: Dictionary in Jeskyne.mista(w.region.id).jeskyne: if not jk[j.druh] in L_: L_.append(jk[j.druh])
	if DisplayServer.get_name() == "headless" or L_.is_empty(): return
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/srst.gdshader")
	w.register(m)
	for d: String in DB:
		var q: Dictionary = DB[d]
		if q.has("plast"):
			_mat[d] = m.duplicate()
			_mat[d].set_shader_parameter("plast", q.plast)
			w.register(_mat[d])
		if q.has("m") or (d != "lan" and not d in L_) or (d == "lan" and not "jelen" in zije): continue
		_vz[d] = _model(d, m)
	if "pavouk" in L_: _vz.pavouk = {}

# ---------- modely ----------
func _model(d: String, m: ShaderMaterial) -> Dictionary:
	var pr := (load(DIR + d + ".glb") as PackedScene).instantiate()
	var mi := pr.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var sk := pr.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var a := mi.mesh.surface_get_arrays(0)
	var v := {sk = sk, skin = mi.skin, telo = _vrstvy(a, [0.0], m)}
	var bl := []
	for i in 15: bl.append((i + 1) / 15.0)
	v.blizko = _vrstvy(a, bl, m)
	v.dal = _vrstvy(a, [0.18, 0.36, 0.56, 0.78], m)
	v.kosti = _kosti(sk)
	sk.owner = null
	for q in sk.get_children(): q.free()
	sk.get_parent().remove_child(sk)
	pr.free()
	return v

func _exit_tree() -> void: for d: String in _vz: if _vz[d].has("sk") and is_instance_valid(_vz[d].sk): (_vz[d].sk as Node).free()

func _vrstvy(a: Array, L_: Array, m: Material) -> ArrayMesh:
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var C_: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var n := P.size()
	var t := PackedFloat32Array()
	t.resize(n * 4)
	for i in n: # česání: od hlavy k ocasu a po nohách dolů
		var s := Vector3(0, -0.45 if P[i].y > 0.5 else -1.0, -1.0 if P[i].y > 0.45 else -0.15)
		var q := (s - N[i] * s.dot(N[i])).normalized()
		t[i * 4] = q.x
		t[i * 4 + 1] = q.y
		t[i * 4 + 2] = q.z
		t[i * 4 + 3] = 1.0
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	var vp := PackedVector3Array()
	var vn := PackedVector3Array()
	var vt := PackedFloat32Array()
	var vc := PackedColorArray()
	var vb := PackedInt32Array()
	var vw := PackedFloat32Array()
	var vk := PackedFloat32Array()
	var vi := PackedInt32Array()
	var k := PackedFloat32Array()
	k.resize(n * 4)
	for l: float in L_:
		var z := vp.size()
		vp.append_array(P)
		vn.append_array(N)
		vt.append_array(t)
		vc.append_array(C_)
		vb.append_array(B)
		vw.append_array(W)
		for i in n:
			k[i * 4] = P[i].x
			k[i * 4 + 1] = P[i].y
			k[i * 4 + 2] = P[i].z
			k[i * 4 + 3] = l
		vk.append_array(k)
		for j in range(0, I.size(), 3):
			# holé části (oko, čenich, paroh, dráp) vyšší vrstvy nemají
			if l > 0.0 and C_[I[j]].a < 0.012 and C_[I[j + 1]].a < 0.012 and C_[I[j + 2]].a < 0.012: continue
			vi.append(I[j] + z)
			vi.append(I[j + 1] + z)
			vi.append(I[j + 2] + z)
	o[Mesh.ARRAY_VERTEX] = vp
	o[Mesh.ARRAY_NORMAL] = vn
	o[Mesh.ARRAY_TANGENT] = vt
	o[Mesh.ARRAY_COLOR] = vc
	o[Mesh.ARRAY_BONES] = vb
	o[Mesh.ARRAY_WEIGHTS] = vw
	o[Mesh.ARRAY_CUSTOM0] = vk
	o[Mesh.ARRAY_INDEX] = vi
	var h := ArrayMesh.new()
	h.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	h.surface_set_material(0, m)
	return h

## Rozměry kostry v rovině nohy: x = výška, y = dopředu
func _kosti(sk: Skeleton3D) -> Dictionary:
	var k := {i = {}, g = {}, rest = {}, nohy = {}}
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		k.i[n] = b
		k.g[n] = sk.get_bone_global_rest(b).basis.orthonormalized()
		k.rest[n] = sk.get_bone_rest(b).basis.get_rotation_quaternion()
	var bod := func(n: String) -> Vector2:
		var o := sk.get_bone_global_rest(k.i[n]).origin
		return Vector2(o.y, o.z)
	for s: String in ["L", "P"]:
		for q: String in ["Pr", "Za"]:
			var A: Vector2 = bod.call(q + "1" + s)
			var B: Vector2 = bod.call(q + "2" + s)
			var C: Vector2 = bod.call(q + "3" + s)
			var D: Vector2 = bod.call(q + "4" + s)
			k.nohy[q + s] = {A = A, l1 = (B - A).length(), l2 = (C - B).length(), t1 = (B - A).angle(), t2 = (C - B).angle(), CD = D - C, D = D,
				s = signf(wrapf((B - A).angle() - (C - A).angle(), -PI, PI)), x = sk.get_bone_global_rest(k.i[q + "4" + s]).origin.x}
	return k

func _uzel(d: String) -> Node3D:
	var vz: String = DB[d].get("m", d)
	if vz == "pavouk": return Pavouk.uzel(w, d == "kralovna")
	var n := Node3D.new()
	var q: Dictionary = _vz[vz]
	var sk := (q.sk as Skeleton3D).duplicate() as Skeleton3D
	sk.name = "Sk"
	n.add_child(sk)
	for k: String in ["telo", "blizko", "dal"]:
		var m := MeshInstance3D.new()
		m.name = k
		m.mesh = q[k]
		m.skin = q.skin
		m.skeleton = NodePath("..")
		m.extra_cull_margin = 1.0
		if _mat.has(d): m.material_override = _mat[d]
		if k != "telo": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sk.add_child(m)
	return n

func warm(at: Vector3) -> void:
	visible = true
	for d: String in _vz:
		var n := _uzel(d)
		add_child(n)
		n.global_position = at
		_w.append(n)

func ready_() -> void:
	for n in _w: n.queue_free()
	_w.clear()

# ---------- kdo kde je ----------
func konec() -> void:
	for z in L: if z.n: z.n.queue_free()
	L.clear()
	cas = {jelen = 6.0, vlk = 260.0, medved = 420.0}
	vyti = false

func pridej(d: String, at: Vector2, stav := "pase") -> Dictionary:
	var q: Dictionary = DB[d]
	var z := {d = d, q = q, p = Vector3(at.x, c.teren(at.x, at.y), at.y), yaw = _rng.randf() * TAU, v = 0.0, chci = Vector2.ZERO, vc = 0.0, stav = stav, t = _rng.randf_range(1.0, 5.0), hp = q.hp, pozor = 0.0,
		faze = _rng.randf(), rozt = _rng.randf_range(0.0, 0.12), smer = Vector2.ZERO, krk = 0.0, oto = 0.0, vzpor = 0.0, pad = 0.0, sipy = 0, utok = 0.0, strana = 1.0 if _rng.randf() > 0.5 else -1.0, sk = Vector2.ZERO, n = null, off = {}, rychle = 0.0, dy = {}, kles = 0.0, varoval = 0, d0 = 0.0, videl = false, s = _rng.randf_range(0.93, 1.05)}
	z.sk = at
	z.domov = at
	z.s *= float(q.get("s", 1.0))
	z.m = q.get("m", d)
	if _vz.has(z.m):
		z.n = _uzel(d)
		add_child(z.n)
	L.append(z)
	return z

func zivi(d: String) -> Array: return L.filter(func(z: Dictionary) -> bool: return z.d == d and z.stav != "mrtvy")

## Volné místo ve vzdálenosti a až b, pokud možno mimo pohled hráče
func _misto(a: float, b: float) -> Vector2:
	var f := Vector2(sin(r.yaw), -cos(r.yaw))
	for i in 24:
		var u := Vector2.from_angle(_rng.randf() * TAU)
		var q := Vector2(c.p.x, c.p.z) + u * _rng.randf_range(a, b)
		if u.dot(f) > 0.45 and i < 16 and q.distance_to(Vector2(c.p.x, c.p.z)) < 110.0: continue
		if _volno(q, q, 1.0) and absf(c.teren(q.x, q.y) - c.p.y) < 60.0: return q
	return Vector2.INF

func _volno(a: Vector2, b: Vector2, rr: float) -> bool:
	if c.jesk: return c.jesk.volno(b.x, b.y) >= rr and c.jesk.hloubka(b.x, b.y) < 0.5
	if w.region.is_water(b.x, b.y) or w.region.is_water(b.x + 1.5, b.y) or w.region.is_water(b.x - 1.5, b.y): return false
	var h := c.teren(b.x, b.y)
	if a == b:
		if absf(c.teren(b.x + 2.0, b.y) - h) > 1.3 or absf(c.teren(b.x, b.y + 2.0) - h) > 1.3: return false
	elif absf(h - c.teren(a.x, a.y)) > a.distance_to(b) * 1.05: return false
	if not c.kmen(b.x, b.y, rr).is_empty() or c.ve_zdi(b.x, b.y): return false
	for s: Dictionary in r.tabor.ohne():
		if float(s.d.hori) > 0.0 and b.distance_to(Vector2(s.d.x, s.d.z)) < 7.0 and b.distance_to(Vector2(s.d.x, s.d.z)) < a.distance_to(Vector2(s.d.x, s.d.z)) + 0.01: return false
	return true

func _prichod(dt: float) -> void:
	var na_brehu := r.stav == "breh"
	if not na_brehu or c.jesk: return
	if "jelen" in zije and zivi("jelen").size() + zivi("lan").size() == 0:
		cas.jelen -= dt
		if cas.jelen <= 0.0:
			cas.jelen = 20.0
			var q := _misto(70.0, 135.0)
			if q.is_finite():
				cas.jelen = _rng.randf_range(70.0, 150.0)
				pridej("jelen", q)
				for i in _rng.randi_range(1, 3):
					var u := q + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(4.0, 10.0)
					if _volno(u, u, 0.8): pridej("lan", u)
	if "vlk" in zije and zivi("vlk").is_empty():
		var tempo := 1.6 if w.moon else 1.0
		for z in L: if z.stav == "mrtvy" and z.d != "vlk" and z.t > 40.0: tempo *= 1.8
		if r.tabor.kryt < 1.0: cas.vlk -= dt * tempo
		if cas.vlk < 45.0 and not vyti:
			vyti = true
			var a := _rng.randf() * TAU
			Sfx.play3d("vlk_vyti", c.p + Vector3(cos(a), 0.1, sin(a)) * 160.0, 2.0)
			r.hud.zprava("V dálce vyjí vlci. Oheň nebo pochodeň je udrží dál.", Style.ACC, 5.0)
		if cas.vlk <= 0.0:
			cas.vlk = 20.0
			var q := _misto(75.0, 110.0)
			if q.is_finite():
				cas.vlk = _rng.randf_range(420.0, 720.0)
				vyti = false
				smecka = 0.0
				utok_t = _rng.randf_range(9.0, 16.0)
				for i in 3:
					var u := q + Vector2.from_angle(TAU * i / 3.0) * 3.5
					if _volno(u, u, 0.5): pridej("vlk", u, "krouzi")
	if "medved" in zije and zivi("medved").is_empty():
		cas.medved -= dt
		if cas.medved <= 0.0:
			cas.medved = 30.0
			var q := _misto(75.0, 120.0)
			if q.is_finite():
				cas.medved = _rng.randf_range(480.0, 900.0)
				pridej("medved", q)

# ---------- smysly ----------
## Vítr: kam fouká
func vitr() -> Vector2:
	var v := Vector2(w.wind.x, w.wind.z)
	return v.normalized() if v.length() > 0.1 else Vector2.RIGHT

func hluk() -> float:
	if r.stav != "breh": return 0.25
	var v := c.vel.length()
	var k := 0.0
	if v > 0.3: k = 1.0 if c.bezi else (0.12 if c.drep else 0.40)
	if r.tabor._mach > 0.0 and r.tabor.ruka == "sekera": k = maxf(k, 1.0)
	if Pobyt.nastroj("boty"): k *= 0.5
	return k * (1.25 if c.povrch in ["kameni", "les"] else 1.0)

## Jak rychle zvíře zpozorní, za sekundu
func _smysly(z: Dictionary) -> float:
	var d := Vector2(c.p.x - z.p.x, c.p.z - z.p.z)
	var l := d.length()
	if l > 90.0: return 0.0
	if l < 3.0: return 4.0
	var u := d / l
	var s := 0.0
	var sl := 46.0 * hluk()
	if l < sl: s += (1.0 - l / sl) * 1.6 + 0.15
	var vid := 58.0 * (0.42 if c.drep else 1.0) * (0.55 if w.region.mask(c.p.x, c.p.z).r > 0.45 else 1.0) * (0.55 if w.moon else 1.0) * (0.6 if z.krk > 0.6 else 1.0)
	if r.tabor.ruka == "pochoden" and w.moon: vid = 70.0
	if l < vid and Vector2(sin(z.yaw), cos(z.yaw)).dot(u) > -0.35: s += (1.0 - l / vid) * (0.9 if c.vel.length() > 0.3 else 0.35)
	var po := vitr().dot(-u) # pach jde po větru od hráče ke zvířeti
	if po > 0.6 and l < 62.0: s += (po - 0.6) * 1.5 * (1.0 - l / 62.0)
	return s

# ---------- krok ----------
func krok(dt: float) -> void:
	_t += dt
	_prichod(dt)
	var h := Vector2(c.p.x, c.p.z)
	for i in range(L.size() - 1, -1, -1):
		var z := L[i]
		var l := h.distance_to(Vector2(z.p.x, z.p.z))
		if l > DALKA or (z.stav == "pryc" and l > 120.0) or (z.stav == "mrtvy" and z.t > 900.0):
			if z.n: z.n.queue_free()
			L.remove_at(i)
			continue
		z.t = z.t + dt if z.stav == "mrtvy" else z.t - dt
		if z.stav == "mrtvy":
			z.pad = minf(z.pad + dt / 0.75, 1.0)
			z.v = move_toward(z.v, 0.0, dt * 12.0)
			if z.v > 0.1: _posun(z, dt)
			continue
		if float(z.get("hori", 0.0)) > 0.0: # ohnivý šíp
			z.hori -= dt
			z.hp -= 9.0 * dt
			if z.hp <= 0.0:
				_smrt(z)
				continue
		if z.q.has("vid"): _obyvatel(z, l, dt)
		elif z.m in ["jelen", "lan"]: _jelen(z, l, dt)
		elif z.d == "vlk": _vlk(z, l, dt)
		else: _medved(z, l, dt)
		if z.has("dobeh"): # zásah do plic: ještě kus doběhne
			z.dobeh -= dt
			if z.dobeh <= 0.0:
				_smrt(z)
				continue
		_jdi(z, dt)
	if zivi("vlk").size() > 0:
		smecka += dt
		utok_t -= dt

func _smer_k(z: Dictionary, q: Vector2) -> Vector2: return (q - Vector2(z.p.x, z.p.z)).normalized()
func _hrac() -> Vector2: return Vector2(c.p.x, c.p.z)

func _toul(z: Dictionary, dosah: float) -> void:
	z.sk = Vector2(z.p.x, z.p.z) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(dosah * 0.3, dosah)

## Obyvatel jeskyně: čeká v síni, po zpozorování jde po cestě k hráči. Šéf se před výpadem prozradí a po něm si vydechne.
func _obyvatel(z: Dictionary, l: float, dt: float) -> void:
	var j := c.jesk
	if j == null: return
	z.utok = maxf(z.utok - dt, 0.0)
	z.vyp = float(z.get("vyp", 3.0)) - (dt if z.stav in ["utok", "ustup"] else 0.0)
	var pav: bool = z.m == "pavouk"
	var sef: bool = z.q.get("sef", false)
	var ce := j.cesta(z.p)
	var k := _smer_k(z, _hrac())
	z.vzpor = move_toward(z.vzpor, 1.0 if z.stav == "chysta" and z.m == "medved" and z.t > 0.25 else 0.0, dt / 0.45)
	if pav: z.vypad = move_toward(float(z.get("vypad", 0.0)), 1.0 if z.stav == "chysta" else 0.0, dt * 4.0)
	z.krk = lerpf(z.krk, {ceka = 0.8, chysta = 0.4}.get(z.stav, 0.12), 1.0 - exp(-dt * 4.0))
	match str(z.stav):
		"ceka":
			z.vc = 0.0
			if ce < float(z.q.vid) * (0.55 if c.drep else 1.0) or (ce < 26.0 * hluk()) or z.hp < z.q.hp:
				z.stav = "utok"
				z.t = 3.5
				_ozvi(z)
				if sef: r.hud.jen(z.q.n, Style.ACC, 4.0)
				for q in L: if q.stav == "ceka" and not q.q.get("sef", false) and q.p.distance_to(z.p) < 9.0: q.stav = "utok"
		"utok":
			z.chci = j.smer(z.p)
			z.vc = z.q.v[2] * (0.75 if l < 4.0 else 1.0) * (0.75 if r.tabor.ruka == "pochoden" and not sef else 1.0)
			if ce > 40.0 and ce < 1e5: z.stav = "navrat"
			elif l < float(z.q.dos) and not (sef and z.vyp <= 0.0 and l > 1.0):
				z.vc = 0.0
				if z.utok <= 0.0:
					z.utok = 1.5 if not sef else 1.8
					kousnuti(float(z.q.rana), z)
					z.stav = "ustup"
					z.t = _rng.randf_range(0.7, 1.5) * (2.0 if r.tabor.ruka == "pochoden" and not sef else 1.0)
			elif sef and z.vyp <= 0.0 and l < 9.0 and j.videt(Vector2(z.p.x, z.p.z), _hrac(), 0.4):
				z.stav = "chysta"
				z.vyp = _rng.randf_range(4.0, 7.0)
				z.t = 1.05
				z.vc = 0.0
				_ozvi(z)
		"chysta": # stojí, hrozí a pak vyrazí rovně
			z.vc = 0.0
			z.chci = k
			if z.t <= 0.0:
				z.stav = "vypad"
				z.t = 1.25
				z.rovne = k
				z.zas = false
		"vypad":
			z.chci = z.rovne
			z.vc = z.q.v[2] * 1.75
			z.v = maxf(z.v, z.vc * 0.7)
			if l < float(z.q.dos) and not z.zas:
				z.zas = true
				kousnuti(float(z.q.rana) * 1.35, z)
			if z.t <= 0.0 or not _volno(_hrac(), Vector2(z.p.x, z.p.z) + (z.rovne as Vector2) * 1.0, 0.3):
				z.stav = "oddech"
				z.t = 1.9 if not z.zas else 0.9
		"oddech":
			z.vc = 0.0
			z.krk = lerpf(z.krk, 0.9, 1.0 - exp(-dt * 6.0))
			if z.t <= 0.0:
				z.stav = "utok"
				z.t = _rng.randf_range(3.0, 6.0)
		"ustup":
			z.chci = (-k + k.orthogonal() * z.strana * 0.8).normalized()
			z.vc = z.q.v[1]
			if z.t <= 0.0 or l > 7.0:
				z.stav = "utok"
				z.t = _rng.randf_range(2.0, 4.5)
		"navrat":
			z.chci = _smer_k(z, z.domov)
			z.vc = z.q.v[1]
			if ce < float(z.q.vid): z.stav = "utok"
			elif Vector2(z.p.x, z.p.z).distance_to(z.domov) < 1.5 or z.t < -20.0:
				z.stav = "ceka"
				z.hp = z.q.hp
	if z.d == "kralovna": # po ztrátě třetiny sil přivolá mladé
		var faze := int(3.0 - ceilf(z.hp / z.q.hp * 3.0))
		if faze > int(z.get("mladi", 0)):
			z.mladi = faze
			for i in 2:
				for t in 12:
					var u := Vector2(z.p.x, z.p.z) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.5, 4.0)
					if j.volno(u.x, u.y) > 0.35:
						pridej("pavouk", u, "utok")
						break
			r.hud.zprava("Královna volá mladé", Style.ACC, 3.0)
			_ozvi(z)
	# smečka se nemačká na jednom místě
	if z.stav in ["utok", "ustup"]:
		for q in L:
			if is_same(q, z) or q.stav == "mrtvy": continue
			var o := Vector2(z.p.x - q.p.x, z.p.z - q.p.z)
			var m: float = float(z.q.r) + float(q.q.r) + 0.5
			if o.length() < m and o.length() > 0.01: z.chci = ((z.chci as Vector2) + o.normalized() * (1.0 - o.length() / m) * 1.5).normalized()

func _ozvi(z: Dictionary) -> void:
	match str(z.m):
		"pavouk": Sfx.play3d("pavouk", z.p, 3.0 if z.d == "kralovna" else -3.0)
		"vlk": Sfx.play3d("vlk_vrceni" if z.stav != "chysta" else "vlk_utok", z.p, 1.0)
		_: Sfx.play3d("medved_rev" if z.stav == "chysta" else "medved_vrceni", z.p, 2.0)

## Šéf, se kterým hráč právě bojuje
func sef() -> Dictionary:
	for z in L: if z.q.get("sef", false) and not z.stav in ["ceka", "navrat", "mrtvy"]: return z
	return {}

func _jelen(z: Dictionary, l: float, dt: float) -> void:
	z.pozor = clampf(z.pozor + (_smysly(z) - 0.10) * dt, 0.0, 1.3)
	if z.stav != "utek" and z.pozor >= 1.0: poplach(z)
	match str(z.stav):
		"pase":
			z.vc = 0.0
			z.krk = lerpf(z.krk, 0.0 if z.pozor > 0.35 else 1.0, 1.0 - exp(-dt * 2.2))
			if z.pozor > 0.35:
				z.stav = "hlida"
				z.t = 3.0
			elif z.t <= 0.0:
				z.stav = "jde"
				z.t = _rng.randf_range(3.0, 7.0)
				_toul(z, 14.0)
				if z.d == "jelen" and _rng.randf() < 0.18: Sfx.play3d("jelen_troubeni", z.p, -4.0)
		"jde":
			z.krk = lerpf(z.krk, 0.25, 1.0 - exp(-dt * 2.0))
			z.vc = z.q.v[0]
			z.chci = _smer_k(z, z.sk)
			if z.t <= 0.0 or Vector2(z.p.x, z.p.z).distance_to(z.sk) < 1.5:
				z.stav = "pase"
				z.t = _rng.randf_range(5.0, 14.0)
			if z.pozor > 0.35: z.stav = "hlida"
		"hlida": # stojí, hlava vzhůru, dívá se
			z.krk = lerpf(z.krk, -0.12, 1.0 - exp(-dt * 6.0))
			z.vc = 0.0
			if z.pozor < 0.12:
				z.stav = "pase"
				z.t = _rng.randf_range(3.0, 8.0)
		"utek":
			z.krk = lerpf(z.krk, 0.12, 1.0 - exp(-dt * 4.0))
			z.vc = z.q.v[2] * (0.62 if z.hp < z.q.hp * 0.6 else 1.0)
			z.chci = (-_smer_k(z, _hrac()) + Vector2.from_angle(z.faze * 0.3 + z.strana) * 0.35).normalized()
			if z.t <= 0.0:
				if l > 95.0:
					z.stav = "jde"
					z.t = 6.0
					z.pozor = 0.2
					_toul(z, 20.0)
				else: z.t = 2.0

## Jedno zvíře spustí útěk celého stáda
func poplach(z: Dictionary) -> void:
	Sfx.play3d("jelen_varovani", z.p, -2.0)
	for q in L:
		if q.m in ["jelen", "lan"] and q.stav != "mrtvy" and q.stav != "utek" and q.p.distance_to(z.p) < 45.0:
			q.stav = "utek"
			q.pozor = 1.0
			q.t = _rng.randf_range(7.0, 11.0)

func _chranen() -> bool: return r.stav != "breh" or r.tabor.kryt >= 1.0
func _boji_se() -> bool: return r.tabor.u_ohne > 0.12 or r.tabor.ruka == "pochoden" or r.tabor.u_lampy

func _vlk(z: Dictionary, l: float, dt: float) -> void:
	z.utok = maxf(z.utok - dt, 0.0)
	var ja := Vector2(z.p.x, z.p.z)
	var k := _smer_k(z, _hrac())
	z.krk = lerpf(z.krk, 0.55 if z.stav in ["krouzi", "ustup"] else 0.1, 1.0 - exp(-dt * 3.0))
	match str(z.stav):
		"krouzi":
			var bez := 14.0 if not _boji_se() else 19.0
			if l > bez + 14.0:
				z.chci = k
				z.vc = z.q.v[1]
			else:
				z.chci = (k.orthogonal() * z.strana + k * clampf((l - bez) * 0.25, -1.2, 1.2)).normalized()
				z.vc = z.q.v[0] if absf(l - bez) < 4.0 else z.q.v[1]
			if l < 26.0 and z.t <= 0.0:
				z.t = _rng.randf_range(3.5, 8.0)
				Sfx.play3d("vlk_vrceni", z.p, -3.0)
				if _rng.randf() < 0.3: z.strana = -z.strana
			if smecka > (55.0 if _boji_se() or _chranen() else 150.0): _smecka_pryc()
			elif utok_t <= 0.0 and l < 24.0 and not _boji_se() and not _chranen():
				utok_t = _rng.randf_range(4.0, 8.0)
				z.stav = "utok"
				z.t = 6.0
				Sfx.play3d("vlk_utok", z.p)
		"utok":
			z.chci = k
			z.vc = z.q.v[2] * (0.72 if l > 4.0 else 0.62)
			if _chranen() or (_boji_se() and l > 2.5): z.stav = "ustup"
			elif l < 1.75:
				if z.utok <= 0.0:
					z.utok = 1.4
					kousnuti(13.0, z)
				z.stav = "ustup"
				z.t = _rng.randf_range(2.0, 3.5)
			elif z.t <= 0.0: z.stav = "ustup"
		"ustup":
			z.chci = (-k + k.orthogonal() * z.strana * 0.6).normalized()
			z.vc = z.q.v[1] * 1.4
			if l > 12.0 or z.t < -3.0:
				z.stav = "krouzi"
				z.t = 2.0
		"pryc":
			z.chci = -k
			z.vc = z.q.v[2] * 0.8
	if z.stav in ["krouzi", "ustup"]: # smečka se nemačká
		for q in L:
			if is_same(q, z) or q.d != "vlk" or q.stav == "mrtvy": continue
			var o := ja - Vector2(q.p.x, q.p.z)
			if o.length() < 6.0 and o.length() > 0.01: z.chci = (z.chci + o.normalized() * (1.0 - o.length() / 6.0) * 1.2).normalized()

func _smecka_pryc() -> void: for q in L: if q.d == "vlk" and q.stav != "mrtvy": q.stav = "pryc"

func _medved(z: Dictionary, l: float, dt: float) -> void:
	z.utok = maxf(z.utok - dt, 0.0)
	z.pozor = clampf(z.pozor + (_smysly(z) * 0.8 - 0.08) * dt, 0.0, 1.3)
	var k := _smer_k(z, _hrac())
	z.vzpor = move_toward(z.vzpor, 1.0 if z.stav == "varuje" and z.t < 2.9 else 0.0, dt / 0.7)
	match str(z.stav):
		"pase", "jde":
			z.krk = lerpf(z.krk, 0.9 if z.stav == "pase" else 0.3, 1.0 - exp(-dt * 2.0))
			z.vc = 0.0 if z.stav == "pase" else z.q.v[0]
			if z.stav == "jde": z.chci = _smer_k(z, z.sk)
			if z.t <= 0.0:
				z.stav = "jde" if z.stav == "pase" else "pase"
				z.t = _rng.randf_range(4.0, 11.0)
				if z.stav == "jde": _toul(z, 22.0)
			if _chranen(): return
			if l < 19.0 and z.pozor > 0.3: _varuj(z, l)
			elif z.pozor >= 1.0:
				if _rng.randf() < 0.75: # medvěd se člověku většinou vyhne
					z.stav = "odchod"
					z.t = 14.0
				else: z.pozor = 0.4
		"varuje":
			z.vc = 0.0
			z.krk = lerpf(z.krk, 0.0, 1.0 - exp(-dt * 5.0))
			z.oto = 1.0
			if _chranen(): z.stav = "odchod"
			elif c.bezi and l < 24.0 and z.t < 2.4: _na_nej(z)
			elif z.t <= 0.0:
				if l > z.d0 + 2.5 or l > 22.0 or _boji_se():
					z.stav = "odchod"
					z.t = 12.0
				elif z.varoval < 2 and l > 9.0: _varuj(z, l)
				else: _na_nej(z)
		"utok":
			z.krk = lerpf(z.krk, 0.35, 1.0 - exp(-dt * 4.0))
			z.chci = k
			z.vc = z.q.v[2] * (0.85 if l > 5.0 else 0.72)
			if _chranen() or l > 48.0 or c.voda > 0.75 or z.t <= 0.0:
				z.stav = "odchod"
				z.t = 14.0
			elif l < 2.2:
				z.vc = 0.0
				if z.utok <= 0.0:
					z.utok = 1.7
					z.d0 += 1.0
					kousnuti(30.0, z)
					if z.d0 >= 3.0: z.stav = "odchod"
		"odchod":
			z.krk = lerpf(z.krk, 0.2, 1.0 - exp(-dt * 3.0))
			z.chci = -k
			z.vc = z.q.v[1] if l < 60.0 else z.q.v[0]
			if z.t <= 0.0 and l > 45.0:
				z.stav = "pase"
				z.pozor = 0.0
				z.varoval = 0
				z.t = 8.0

func _varuj(z: Dictionary, l: float) -> void:
	z.stav = "varuje"
	z.t = 3.6
	z.d0 = l
	z.varoval += 1
	Sfx.play3d("medved_vrceni", z.p)
	r.hud.zprava("Medvěd varuje. Pomalu ustoupit, neutíkat.", Style.ACC, 3.5)

func _na_nej(z: Dictionary) -> void:
	z.stav = "utok"
	z.t = 16.0
	z.d0 = 0.0
	z.pozor = 1.0
	Sfx.play3d("medved_rev", z.p, 2.0)

func kousnuti(k: float, z: Dictionary) -> void:
	zran_hrace(k)
	Sfx.play3d({medved = "medved_rev", pavouk = "pavouk"}.get(z.m, "vlk_utok"), z.p)
	var o := _hrac() - Vector2(z.p.x, z.p.z)
	c.vel += Vector3(o.x, 0, o.y).normalized() * (3.6 if z.m == "medved" else (2.6 if z.q.get("sef", false) else 1.2))

func zran_hrace(k: float) -> void:
	k *= [1.0, 0.75, 0.5][mini(Pobyt.stupen("odev"), 2)]
	Pobyt.st().zdravi = maxf(float(Pobyt.st().zdravi) - k, 0.0)
	r.klepnuti = 1.0
	r.hud.rana = 1.0
	Sfx.play("zasah_zver", 0.0, 0.8)

# ---------- pohyb ----------
func _jdi(z: Dictionary, dt: float) -> void:
	z.rozt -= dt
	if z.vc > 0.05 and z.rozt <= 0.0:
		z.rozt = 0.10
		var a := Vector2(z.p.x, z.p.z)
		var d: float = 1.3 + z.v * 0.32
		z.smer = Vector2.ZERO
		for u: float in [0.0, 0.35, -0.35, 0.75, -0.75, 1.25, -1.25, 1.9, -1.9, 2.7]:
			var s: Vector2 = (z.chci as Vector2).rotated(u * z.strana)
			if _volno(a, a + s * (d if c.jesk == null else minf(d, 0.9)), 0.35 if c.jesk == null else minf(float(z.q.r), 0.5) * 0.9):
				z.smer = s
				break
	var chce: float = z.vc if z.smer != Vector2.ZERO else 0.0
	z.v = move_toward(z.v, chce, dt * (9.0 if chce > z.v and z.vc > 6.0 else 5.0))
	var kam: Vector2 = z.smer
	if z.vc < 0.05 and z.stav in ["hlida", "varuje", "chysta", "oddech"] or (z.stav == "utok" and z.vc < 0.05 and z.q.has("vid")): kam = _smer_k(z, _hrac())
	if kam != Vector2.ZERO and (z.vc > 0.05 or z.stav in ["varuje", "chysta", "utok"]):
		var cy := atan2(kam.x, kam.y)
		z.yaw = rotate_toward(z.yaw, cy, dt * lerpf(2.4, 5.0, clampf(z.v / 8.0, 0.0, 1.0)))
	# zvednutá hlava se otáčí za hráčem
	var ho := 0.0
	if z.stav in ["hlida", "varuje", "krouzi", "utok", "chysta"]:
		var s := _smer_k(z, _hrac())
		ho = clampf(wrapf(atan2(s.x, s.y) - z.yaw, -PI, PI), -1.35, 1.35)
	z.oto = lerpf(z.oto, ho, 1.0 - exp(-dt * 5.0))
	if z.v > 0.02: _posun(z, dt)

func _posun(z: Dictionary, dt: float) -> void:
	var a := Vector2(z.p.x, z.p.z)
	var b: Vector2 = a + Vector2(sin(z.yaw), cos(z.yaw)) * float(z.v) * dt
	if c.jesk:
		b = c.jesk.posun(a, b, minf(float(z.q.r), 0.5) * 0.85)
		z.p = Vector3(b.x, c.zem(b.x, b.y), b.y)
		return
	if w.region.is_water(b.x, b.y) and not w.region.is_water(a.x, a.y): return
	var k := c.kmen(b.x, b.y, 0.22)
	if not k.is_empty():
		var o := b - Vector2(k[0].x, k[0].z)
		b = Vector2(k[0].x, k[0].z) + o.normalized() * (float(k[1]) + 0.23)
	if c.ve_zdi(b.x, b.y): return
	z.p = Vector3(b.x, c.teren(b.x, b.y), b.y)

# ---------- zásahy ----------
func _osa(z: Dictionary) -> Array:
	var f := Vector3(sin(z.yaw), 0, cos(z.yaw))
	var q: Dictionary = z.q
	var hh: float = lerpf(q.hl[1], 0.35, clampf(z.krk, 0.0, 1.0))
	return [z.p + f * q.l * 0.42 + Vector3(0, q.h, 0), z.p - f * q.l * 0.42 + Vector3(0, q.h, 0), z.p + f * q.hl[0] + Vector3(0, hh, 0)]

## Šíp na úsečce a–b: vrátí místo zásahu, nebo nekonečno
func sip(a: Vector3, b: Vector3, v: Vector3, mun := "sip") -> Vector3:
	for z in L:
		if z.stav == "mrtvy" or z.p.distance_to(a) > a.distance_to(b) + 5.0: continue
		var o := _osa(z)
		var p := Geometry3D.get_closest_points_between_segments(a, b, o[0], o[1])
		var hl := Geometry3D.get_closest_point_to_segment(o[2], a, b)
		var k := clampf(v.length() / 50.0, 0.3, 1.35) * float(Pobyt.VECI[mun].get("munice", 1.0))
		if hl.distance_to(o[2]) < 0.17:
			_trefa(z, mun)
			zran(z, 95.0 * k, hl)
			return hl
		if p[0].distance_to(p[1]) < float(z.q.r) + 0.04:
			_trefa(z, mun)
			# přední třetina trupu = plíce a srdce
			var kde: float = p[1].distance_to(o[0]) / maxf(o[0].distance_to(o[1]), 0.1)
			zran(z, (105.0 if kde < 0.38 else 46.0) * k, p[0])
			return p[0]
	return Vector3.INF

## Rána sekerou nebo nožem do metru a půl před hráčem
func sek(sila: float, dosah := 1.9, siroko := 0.7) -> bool:
	var f := Vector2(sin(r.yaw), -cos(r.yaw))
	for z in L:
		if z.stav == "mrtvy": continue
		var o := _osa(z)
		var h := c.p + Vector3(0, 1.1, 0)
		var q := Geometry3D.get_closest_point_to_segment(h, o[0], o[2])
		var d := Vector2(q.x - h.x, q.z - h.z)
		if d.length() < dosah + float(z.q.r) and (d.length() < 0.5 or absf(f.angle_to(d)) < siroko):
			zran(z, sila, q)
			return true
	return false

func _trefa(z: Dictionary, mun: String) -> void:
	if not z.has("v_tele"): z.v_tele = {}
	if mun == "sip_o":
		z.hori = 4.0
		Sfx.play3d("zapaleni", z.p, -4.0)
	else: z.v_tele[mun] = int(z.v_tele.get(mun, 0)) + 1

func zran(z: Dictionary, k: float, at: Vector3) -> void:
	if z.has("dobeh"): return
	z.hp -= k
	z.pozor = 1.2
	Sfx.play3d("zasah_zver", at, 2.0)
	if DisplayServer.get_name() != "headless":
		var q := r.sim.fx.puffs(r.sim.fx.m_dark, 4, 0.45, 0.02, 0.10, 0.9, {spread = 60.0, grav = Vector3(0, -6.0, 0), alpha = 0.6, box = 3.0})
		q.global_position = at
		q.emitting = true
	if z.hp <= 0.0:
		var bez: bool = k >= z.q.hp * 0.9 and z.m in ["jelen", "lan"] and z.v < 3.0
		if z.m in ["jelen", "lan"]: poplach(z)
		if bez or z.d == "vlk" or z.q.has("vid"): _smrt(z)
		else: z.dobeh = _rng.randf_range(1.2, 3.0)
		if z.d == "medved" and z.stav != "utok": _na_nej(z)
		return
	if z.q.has("vid"):
		if z.stav in ["ceka", "navrat"]: z.stav = "utok"
		return
	match str(z.m):
		"jelen", "lan": poplach(z)
		"vlk":
			z.stav = "ustup"
			z.t = 2.0
			if z.hp < z.q.hp * 0.5 or float(z.get("hori", 0.0)) > 0.0: z.stav = "pryc"
		"medved":
			if z.hp < z.q.hp * 0.35:
				z.stav = "odchod"
				z.t = 30.0
			elif z.stav != "utok": _na_nej(z)

func _smrt(z: Dictionary) -> void:
	z.erase("dobeh")
	z.stav = "mrtvy"
	z.t = 0.0
	z.vzpor = 0.0
	z.strana = -z.strana
	if z.m == "pavouk": Sfx.play3d("pavouk_smrt", z.p, 3.0 if z.d == "kralovna" else 0.0)
	Sfx.play3d("pad_tela", z.p, -8.0 if z.d == "pavouk" else 0.0)
	if c.jesk: c.jesk.zabit(z)
	var u: Dictionary = Pobyt.st().ulovky
	u[z.d] = int(u.get(z.d, 0)) + 1
	if z.d == "vlk" and _rng.randf() < 0.65: _smecka_pryc()

## Nejbližší ulovené zvíře na dosah
func ulovek() -> Dictionary:
	for z in L: if z.stav == "mrtvy" and z.pad >= 1.0 and Vector2(z.p.x - c.p.x, z.p.z - c.p.z).length() < 2.4: return z
	return {}

## Naporcuje úlovek a vrátí text pro hráče
func porcuj(z: Dictionary) -> String:
	var m := Pobyt.pridej("maso", int(z.q.maso) + (2 if Pobyt.stupen("nuz") > 1 and int(z.q.maso) > 0 else 0))
	var k := Pobyt.pridej("kuze", int(z.q.kuze))
	var t := PackedStringArray()
	if m > 0: t.append("maso +%d" % m)
	if k > 0: t.append("kůže +%d" % k)
	var ko: Dictionary = (KORIST.get(z.d, {}) as Dictionary).duplicate()
	ko.merge(z.get("v_tele", {}))
	for id: String in ko:
		var n := Pobyt.pridej(id, int(ko[id]))
		if n > 0: t.append("%s +%d" % [Pobyt.nazev(id).to_lower(), n])
	if z.n: z.n.queue_free()
	L.erase(z)
	var x := "   ·   ".join(t)
	if m < int(z.q.maso): x += "   ·   batoh je plný"
	return "Úlovek:   " + x

## Pozornost nejbližší klidné zvěře pro ukazatel, -1 = nikdo poblíž
func pozornost() -> float:
	var b := -1.0
	for z in L: if z.m in ["jelen", "lan", "medved"] and z.stav in ["pase", "jde", "hlida"] and z.p.distance_to(c.p) < 80.0: b = maxf(b, clampf(z.pozor, 0.0, 1.0))
	return b

# ---------- obraz ----------
func obraz(dt: float) -> void:
	var cam := r.seat.cam.global_position
	for z in L:
		if z.n == null: continue
		var l := cam.distance_to(z.p)
		if z.m == "pavouk":
			Pavouk.poza(z, c, dt, _t)
			continue
		var sk := (z.n as Node3D).get_node("Sk") as Skeleton3D
		(sk.get_node("blizko") as Node3D).visible = l < 13.0
		(sk.get_node("dal") as Node3D).visible = l >= 13.0 and l < 48.0
		_poza(z, sk, l, dt)

static func _uh(v: Vector2) -> float: return v.angle()

func _poza(z: Dictionary, sk: Skeleton3D, l: float, dt: float) -> void:
	var k: Dictionary = _vz[z.m].kosti
	var q: Dictionary = z.q
	var v: float = z.v
	var no: float = k.nohy.ZaL.A.x # délka zadní nohy
	# délka kroku roste s rychlostí, takže tlapa po zemi neklouže
	var krok_ := no * (1.05 + 0.27 * minf(v, 4.0) + (0.17 * (v - 4.0) if v > 4.0 else 0.0))
	z.faze = fposmod(z.faze + v / (krok_ * float(z.s)) * dt, 1000.0)
	var kl := smoothstep(1.8, 3.0, v)            # klus
	var tr := smoothstep(5.2, 7.5, v)            # trysk
	var du := lerpf(lerpf(0.64, 0.46, kl), 0.30, tr)
	var jde := smoothstep(0.02, 0.35, v)
	var f := Vector3(sin(z.yaw), 0, cos(z.yaw))
	var pr := Vector3(f.z, 0, -f.x)
	# sklon těla podle svahu, nohy dorovnají zbytek
	var e: float = q.l * 0.5
	var hp := c.teren(z.p.x + f.x * e, z.p.z + f.z * e)
	var hz := c.teren(z.p.x - f.x * e, z.p.z - f.z * e)
	z.kles = lerpf(z.kles, clampf(atan2(hp - hz, 2.0 * e), -0.7, 0.7), 1.0 - exp(-dt * 6.0))
	var y0 := (hp + hz) * 0.5
	var pit: float = -z.kles * 0.8 + tr * 0.07 * sin(TAU * z.faze + 0.6)
	if z.m in ["jelen", "lan"]: pit += 0.15 * clampf(z.krk, 0.0, 1.0) # při pastvě se skloní i trup
	var bob := (0.018 * (1.0 - tr) * sin(2.0 * TAU * z.faze) + 0.055 * tr * sin(TAU * z.faze + 2.2)) * jde * no - 0.02 * no - 0.03 * no * kl
	var B := Basis(Vector3.UP, z.yaw)
	var vz: float = smoothstep(0.0, 1.0, z.vzpor)
	var T := Transform3D(B * Basis(Vector3.RIGHT, pit), Vector3(z.p.x, y0 + bob, z.p.z))
	if vz > 0.0: # medvěd se vztyčí: trup se otočí kolem kyčlí
		var ky := Vector3(0, k.nohy.ZaL.A.x, k.nohy.ZaL.A.y)
		T = T * Transform3D(Basis(), ky + Vector3(0, 0.05, 0.10) * vz) * Transform3D(Basis(Vector3.RIGHT, -1.12 * vz), Vector3.ZERO) * Transform3D(Basis(), -ky)
	if z.pad > 0.0:
		var u: float = z.pad * z.pad * (3.0 - 2.0 * z.pad)
		T = Transform3D(B * Basis(Vector3.RIGHT, -z.kles * 0.8), Vector3(z.p.x, y0, z.p.z)) * Transform3D(Basis(Vector3.BACK, 1.5 * u * z.strana), Vector3(0, float(q.r) * 0.82 * u, 0))
	T.basis = T.basis.scaled_local(Vector3.ONE * float(z.s))
	(z.n as Node3D).global_transform = T
	if l > 140.0: return
	var R := {}
	# páteř
	var oh := tr * 0.13 * sin(TAU * z.faze + 1.2)
	R.Bedra = oh
	R.Hrud = -oh * 0.4
	# nohy
	var Ti := T.affine_inverse()
	var off := {ZaL = 0.0, PrL = lerpf(lerpf(0.25, 0.5, kl), 0.55, tr), ZaP = lerpf(0.5, 0.12, tr), PrP = lerpf(lerpf(0.75, 1.0, kl), 0.70, tr)}
	for n: String in k.nohy:
		var g: Dictionary = k.nohy[n]
		var zad := n.begins_with("Za")
		var u := fposmod(z.faze + off[n], 1.0)
		var ex: float = minf(krok_ * du, no * 1.15) * jde
		var D: Vector2 = g.D
		var m3 := 0.0
		var ch := 0.0
		if u < du:
			var s := u / du
			D.y += ex * (0.5 - s)
			ch = 0.35 * smoothstep(0.75, 1.0, s) * jde
		else:
			var s := (u - du) / (1.0 - du)
			D.y += ex * (s * s * (3.0 - 2.0 * s) - 0.5)
			var zv := sin(PI * s) * jde
			D.x += float(q.zdvih) * zv * (1.0 + 0.8 * kl)
			m3 = zv * (0.55 if zad else 1.05) * (0.7 + 0.5 * kl)
			ch = zv * 0.7
		m3 += -atan2(D.y - g.D.y, no) * (0.55 if zad else 0.85)
		if l < 45.0 and z.pad <= 0.0 and (zad or vz <= 0.0): # výška země pod tlapou
			var sv := T * Vector3(g.x, g.D.x, D.y)
			var ze := (Ti * Vector3(sv.x, c.teren(sv.x, sv.z), sv.z)).y if vz <= 0.0 else 0.0
			z.dy[n] = lerpf(float(z.dy.get(n, 0.0)), clampf(ze, -0.30, 0.30), 1.0 - exp(-dt * 16.0))
			D.x += z.dy[n]
		if vz > 0.0:
			if zad: # zadní tlapy zůstanou na místě, i když se trup otáčí
				var sv: Vector3 = Ti * (Transform3D(B, Vector3(z.p.x, y0, z.p.z)) * Vector3(g.x, g.D.x, g.D.y))
				D = D.lerp(Vector2(sv.y, sv.z), vz)
				m3 = lerpf(m3, 1.12, vz)
				ch = 0.0
			else:
				D += Vector2(0.24, 0.16) * vz
				m3 += 0.5 * vz
		if z.pad > 0.0:
			D = (g.D as Vector2) + Vector2(0.10 * no, (-0.10 if zad else 0.14) * no) * z.pad
			m3 = 0.35 * z.pad
			ch = 0.4 * z.pad
		var A: Vector2 = g.A
		var C: Vector2 = D - (g.CD as Vector2).rotated(m3)
		var d := C - A
		var dl := clampf(d.length(), absf(g.l1 - g.l2) + 0.01, (g.l1 + g.l2) * 0.998)
		d = d.normalized() * dl
		var al := acos(clampf((g.l1 * g.l1 + dl * dl - g.l2 * g.l2) / (2.0 * g.l1 * dl), -1.0, 1.0))
		var t1 := _uh(d) + float(g.s) * al
		var t2 := _uh(d - Vector2.from_angle(t1) * g.l1)
		var r1 := wrapf(t1 - g.t1, -PI, PI)
		var r2 := wrapf(t2 - g.t2, -PI, PI)
		var ro := 0.0 if zad else float(R.Bedra) + float(R.Hrud)
		var p2 := n.substr(0, 2)
		var s2 := n.substr(2)
		R[p2 + "1" + s2] = r1 - ro
		R[p2 + "2" + s2] = r2 - r1
		R[p2 + "3" + s2] = m3 - r2
		R[p2 + "4" + s2] = ch - m3 + (z.kles * -0.2 if z.pad <= 0.0 else 0.0)
	# krk a hlava: 1 = u země, 0 = klid, záporné = vztyčená
	var kr: float = z.krk
	if z.pad > 0.0: kr = lerpf(kr, 0.35, z.pad)
	var roz: Array = {jelen = [1.42, 0.95, -0.35], lan = [1.42, 0.95, -0.35], vlk = [0.50, 0.40, 0.15], medved = [0.32, 0.28, 0.20]}[z.m]
	var ky := 0.03 * sin(2.0 * TAU * z.faze) * jde
	var zv := 0.0
	if z.krk > 0.7 and z.v < 0.2: zv = 0.05 * sin(_t * 5.0 + z.faze) # škubání trávy
	var ot: float = z.oto * (1.0 - z.pad)
	_kost(sk, k, "Krk1", kr * roz[0] + ky + zv * 0.4, ot * 0.30)
	_kost(sk, k, "Krk2", kr * roz[1] - ky + 0.35 * vz, ot * 0.32)
	_kost(sk, k, "Hlava", kr * roz[2] + zv + 0.55 * vz + (0.12 * sin(_t * 9.0) if z.stav == "utok" and l < 6.0 else 0.0), ot * 0.38)
	var us := 0.10 * sin(_t * 1.7 + z.faze * 3.0) + (0.25 if fposmod(_t * 0.23 + z.s * 9.0, 1.0) > 0.94 else 0.0)
	_kost(sk, k, "UchoL", -0.5 if z.stav in ["utok", "chysta", "vypad"] else 0.0, us)
	_kost(sk, k, "UchoP", -0.5 if z.stav == "utok" else 0.0, -us * 0.7)
	var oc := 0.12 * sin(_t * 2.1 + z.s * 20.0)
	if z.m in ["jelen", "lan"]: _kost(sk, k, "Ocas1", 1.6 if z.stav == "utek" else 0.0, oc * 2.0)
	elif z.m == "vlk":
		var zd: float = clampf(v / 9.0, 0.0, 1.0) * 0.75 + (0.25 if z.stav == "utok" else 0.0)
		_kost(sk, k, "Ocas1", zd, oc)
		_kost(sk, k, "Ocas2", zd * 0.3, oc)
		_kost(sk, k, "Ocas3", 0.0, oc * 1.5)
	for n: String in R: _kost(sk, k, n, R[n], 0.0)

## Otočení kosti o úhel kolem příčné osy (a) a svislé osy (b) zvířete
func _kost(sk: Skeleton3D, k: Dictionary, n: String, a: float, b: float) -> void:
	if not k.i.has(n): return
	var G: Basis = k.g[n]
	var o := Basis(Vector3.RIGHT, a)
	if b != 0.0: o = Basis(Vector3.UP, b) * o
	sk.set_bone_pose_rotation(k.i[n], (k.rest[n] as Quaternion) * (G.transposed() * o * G).get_rotation_quaternion())
