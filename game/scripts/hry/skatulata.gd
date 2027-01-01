class_name Skatulata
extends Hricka
## „Škatulata, hejbejte se!“ Dokud hraje hudba, kola na podlaze krouží a všichni běhají. Když ztichne, kolo má mít každý, a vždycky jedno chybí.
## Vypadne-li myška, jedno kolo se odebere a hraje se dál. Vypadnou-li děti, všechny myšky se vrátí a hraje se od začátku. r = poloměr kroužení, mysi = kolik jich hraje.
const PISEN := [0, 2, 4, 2, 0, 2, 4, 4, 3, 3, 1, 1, 0, 2, 4, 5]
const BARVY := ["ff6f61", "ffc83d", "5fc28a", "4f9be8", "b277dd", "ff9d4a"]
var ds := []               # {n: kolo, kdo: Object, u: úhel}
var mysi := []             # {r: Rig, q: Vector3, cil: int, ma: bool, ven: bool, ceka: float}
var _st := "nic"
var _t := 0.0
var _u := 0.0
var _nt := 0.0
var _ni := 0
var _kolo := 0
var _ucast := []           # kdo hraje tohle kolo: kdo přijde později, kolo nekazí
var _bez_hudby := false
func setup() -> void:
	enabled = false
	for i in int(p.get("mysi", 3)): var r := Rig.new("mysak"); add_child(r); Mats.pruhledna(r); r.scale = Vector3.ONE * 1.25; mysi.append({"r": r, "q": Vector3.ZERO, "ma": false, "ven": false, "ceka": 0.0, "i": i}); r.position = Vector3(cos(i * 2.1) * 2.2, 0, sin(i * 2.1) * 2.2); mysi[i].q = r.position
func _kol() -> int: return mini(mysi.size(), Hra.diff(2, 3, 3))
func _disk(i: int, n: int) -> void:
	var q := Node3D.new(); add_child(q); var c := CylinderMesh.new(); c.top_radius = .74; c.bottom_radius = .80; c.height = .12; c.radial_segments = 28; var o := MeshInstance3D.new(); o.mesh = c; o.material_override = Mats.get_mat("latka", true); Mats.tint(o, Color(BARVY[i % 6])); o.position.y = .06; q.add_child(o)
	c = CylinderMesh.new(); c.top_radius = .48; c.bottom_radius = .48; c.height = .13; c.radial_segments = 24; o = MeshInstance3D.new(); o.mesh = c; o.material_override = Mats.get_mat("latka", true); Mats.tint(o, Color("fff3da")); o.position.y = .065; q.add_child(o); ds.append({"n": q, "kdo": null, "u": i * TAU / n})
func _zacni() -> void:
	for d in ds: d.n.queue_free()
	ds.clear(); _ucast = hraji(); var n := _ucast.size() + mysi.filter(func(e): return not e.ven).size() - 1
	for i in n: _disk(i, n)
	for e in mysi: e.ma = false
	_st = "hraje"; _t = randf_range(3.2, 5.5) + (.8 if _kolo == 0 else 0.0); _nt = 0.0; Zvuk.music("ticho"); _bez_hudby = true
func _mist(d: Dictionary) -> Vector3: return Vector3(cos(d.u + _u), 0, sin(d.u + _u)) * float(p.r)
func tick(dt: float) -> void:
	for e in mysi: var r: Rig = e.r; r.position = e.q
	if hotovo: return
	var hr := hraji()
	if hr.is_empty() or L.talking or not on():
		if _st != "konec": _st = "nic"
		if _bez_hudby: _bez_hudby = false; Zvuk.music(Game.WORLDS[L.world])
		return
	if not _rek: _rek = true; L.herci["mysak"] = mysi[0].r; L.talk(["skat_1", "skat_0"], mysi[0].r); rec = "skat_0"; L.rada("skat_0", id); return
	match _st:
		"nic": _zacni()
		"hraje":
			_t -= dt; _u += dt * float(Hra.diff(.8, 1.1, 1.5)); _nt -= dt
			if _nt <= 0.0: _nt = .24; Zvuk.play("zvonek_%d" % (PISEN[_ni % 16] + 1), 1.0, -5); _ni += 1; for d in ds: d.n.scale = Vector3(1.08, 1.3, 1.08)
			for d in ds: d.n.position = _mist(d); d.n.scale = d.n.scale.lerp(Vector3.ONE, .15)
			for e in mysi: if not e.ven: var a: float = e.i * 2.1 - _u * .9; _bez(e, Vector3(cos(a), 0, sin(a)) * (float(p.r) + .75), 3.2, dt)
			if _t <= 0.0:
				_st = "stop"; _t = 0.0; Zvuk.play("hop_dvere", 1.2); Zvuk.play("zvonek_6", .7); L.cam.shake = .15; zvolej("skat_ted")
				for d in ds: d.kdo = null
				for e in mysi: e.ceka = float(Hra.diff(1.1, .6, .3)) + e.i * .15
		"stop":
			_t += dt
			for h in hr.filter(func(q): return q in _ucast): if not ds.any(func(d): return d.kdo == h): for d in ds: if d.kdo == null and _u_d(h.global_position - global_position, d) < .85 and h.is_on_floor(): _obsad(d, h); h.rig.squash(.3); break
			for e in mysi:
				if e.ven or e.ma: continue
				e.ceka -= dt; if e.ceka > 0.0: continue
				var v := ds.filter(func(d): return d.kdo == null); if v.is_empty(): e.r.speed = 0.0; continue
				v.sort_custom(func(a, b): return _u_d(e.q, a) < _u_d(e.q, b)); _bez(e, _mist(v[0]), float(Hra.diff(2.2, 3.0, 3.7)), dt); if _u_d(e.q, v[0]) < .2: _obsad(v[0], e.r); e.ma = true; e.r.speed = 0.0; e.r.squash(.3)
			if ds.all(func(d): return d.kdo != null) or _t > 7.0: _st = "konec"; _konec_kola(hr)
func _u_d(q: Vector3, d: Dictionary) -> float: var m_ := _mist(d); return Vector2(q.x - m_.x, q.z - m_.z).length()
func _obsad(d: Dictionary, k: Object) -> void: d.kdo = k; Zvuk.play("spravne", 1.3, -4); L.burst(d.n.global_position + Vector3.UP * .4, Color(1, .9, .5), 10, "hvezda"); var w := create_tween(); w.tween_property(d.n, "scale", Vector3(1.2, .7, 1.2), .08); w.tween_property(d.n, "scale", Vector3.ONE, .2)
func _bez(e: Dictionary, g: Vector3, v: float, dt: float) -> void: var d: Vector3 = g - e.q; d.y = 0; e.r.speed = clampf(d.length() * 3.0, 0.0, 1.0); if d.length() > .05: e.q += d.normalized() * minf(d.length(), v * dt); e.r.rotation.y = lerp_angle(e.r.rotation.y, atan2(d.x, d.z), .2)
func _konec_kola(hr: Array) -> void:
	var bez := hr.filter(func(h): return h in _ucast and not ds.any(func(d): return d.kdo == h) and h.um >= 0)
	if bez.is_empty():
		var v := mysi.filter(func(e): return not e.ven and not e.ma)
		if not v.is_empty(): var e: Dictionary = v[0]; e.ven = true; e.r.play("au", .4); e.r.speed = 0.0; var kam := Vector3(-1.4 + e.i * 1.4, 0, -float(p.r) - 1.0); var a: Vector3 = e.q; create_tween().tween_method(func(k: float): e.q = a.lerp(kam, k) + Vector3.UP * sin(k * PI) * 1.2, 0.0, 1.0, .7); e.r.pose = "jasa"; e.r.rotation.y = -.785
		_kolo += 1; Zvuk.play("vyreseno", 1.0 + .08 * _kolo)
		if _kolo >= _kol(): Zvuk.music(Game.WORLDS[L.world]); vyhra(global_position); await get_tree().create_timer(.5, false).timeout; await L.talk(["skat_2"], mysi[0].r); return
		zvolej("skat_ano")
	else:
		Zvuk.play("spatna_barva"); zvolej("skat_ne"); _kolo = 0; for h in bez: h.rig.play("au", .4); h.ztrata(2)
		for e in mysi: if e.ven: _vrat(e)      # prohra začíná znovu, se všemi myškami
	await get_tree().create_timer(.3 if Game.test else 1.8, false).timeout; _st = "nic"
func _vrat(e: Dictionary) -> void:
	e.ven = false; e.r.pose = "stoj"; var a: Vector3 = e.q; var g := Vector3(cos(e.i * 2.1), 0, sin(e.i * 2.1)) * 2.2; create_tween().tween_method(func(k: float): e.q = a.lerp(g, k) + Vector3.UP * sin(k * PI) * 1.2, 0.0, 1.0, .7)
func vodit() -> Dictionary:
	if _st == "stop": for d in ds: if d.kdo == null: return {"v": self, "o": _mist(d), "tx": "stoupnout si"}
	return {"v": self, "tx": "běhat, dokud hraje hudba"}
func resit(b: Bot) -> void:
	await b.until(func(): return _rek and not L.talking, 20.0, "škatulata"); var od := t; var g := global_position
	while not hotovo and b.fail == "" and t - od < 90.0:
		var cil := Vector3(g.x, 0, g.z)
		if _st == "stop":
			var v := ds.filter(func(d): return d.kdo == null); var moje := ds.filter(func(d): return d.kdo == b.p()); var j := b.pos() - g
			if not moje.is_empty(): b.stop(); await b.tick(); continue
			if not v.is_empty(): v.sort_custom(func(a, c): return _u_d(j, a) < _u_d(j, c)); cil = g + _mist(v[0]); for i in range(1, mini(L.hraci.size(), v.size())): var w: Vector3 = g + _mist(v[i]); b.stin().posli(L.hraci[i], w.x, w.z)
		else: for i in range(1, L.hraci.size()): b.stin().volno(L.hraci[i])
		var d := cil - b.pos(); d.y = 0; if d.length() > .25: b._move((d * 2.0).limit_length(1.0))
		else: b.stop()
		await b.tick()
	b.stop(); for i in range(1, L.hraci.size()): b.stin().volno(L.hraci[i])
	await b.flag(id)
