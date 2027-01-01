class_name Brusle
extends Hricka
## Kreslení bruslemi: na ledě zbyly jen tečky obrázku. Kdo je projede, vyryje mezi nimi čáru, a hotový obrázek ožije.
## Čára se kreslí z obou konců zároveň, takže ve dvou může každý jet naproti. r = velikost obrázku. kam = [x,z], kam ryba skočí.
const TVARY := {
	"ryba": [[-.98, .62], [-.42, .06], [.22, -.52], [.72, -.40], [1.0, 0], [.72, .40], [.22, .52], [-.42, -.06], [-.98, -.62], [-.80, 0], [-.98, .62]],
	"hvezda": [[-.95, -.31], [.95, -.31], [-.59, .81], [0, -1.0], [.59, .81], [-.95, -.31]]}
var _kolo := 0
var _b := []           # body čáry
var _te := []          # [uzel, index bodu]
var _a := 0
var _z := 0
var _c1: Stuha
var _c2: Stuha
var _st := {}          # hráč -> [Stuha, body]
var _klid := 0.0
var _pauza := false
var _obr := []            # podle obtížnosti na začátku stránky, změna v přestávce hru nerozbije
func _obrazky() -> Array:
	if _obr.is_empty(): _obr = ["ryba"] if Game.diff == 0 else ["hvezda", "ryba"]
	return _obr
func setup() -> void: enabled = false; _c1 = Stuha.nova(self); _c2 = Stuha.nova(self); _novy()
func _novy() -> void:
	var k: String = _obrazky()[_kolo]; var s := []; for q in TVARY[k]: var w := (Kamera.right() * float(q[0]) - Kamera.up_dir() * float(q[1]) * 1.25) * float(p.r); s.append([global_position.x + w.x, global_position.z + w.z])
	_b = Stuha.krivka(s, global_position.y, .2, k == "hvezda"); _a = 0; _z = _b.size() - 1; _c1.kresli([], 0, Color.WHITE); _c2.kresli([], 0, Color.WHITE)
	for i in range(0, _b.size(), 4):
		var q := MeshInstance3D.new(); var c := SphereMesh.new(); c.radius = .13; c.height = .12; c.radial_segments = 12; c.rings = 6; q.mesh = c; q.material_override = Fx.glow_mat(Color(1, .95, .75), 1.0, false); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q); q.global_position = _b[i] + Vector3.UP * .06; _te.append([q, i])
func _r(h: Hrac) -> float: return 1.25 if h.um < 0 else float(Hra.diff(1.05, .9, .78))
func _u(h: Hrac, i: int) -> bool: return Vector2(h.global_position.x - _b[i].x, h.global_position.z - _b[i].z).length() < _r(h)
func tick(dt: float) -> void:
	for h in L.pesi():      # každý za sebou nechává rýhu od bruslí
		if not _st.has(h): _st[h] = [Stuha.nova(self), []]
		var s: Array = _st[h][1]; var g := Vector3(h.global_position.x, global_position.y, h.global_position.z)
		if v_zone(h) and h.is_on_floor():
			if s.is_empty() or s[-1].distance_to(g) > .18: s.append(g)
		elif not s.is_empty(): s.pop_front()
		if s.size() > 46: s.pop_front()
		_st[h][0].kresli(s, .10, Color(.80, .97, 1.0), .018, Color(0, 0, 0, 0), true)
	if hotovo or _pauza or hraji().is_empty() or L.talking: return
	uvod("brus_0"); var a := _a; var z := _z
	for h in hraji():
		for i in 6:
			if _a < _z and _u(h, _a + 1): _a += 1
			elif _a > 0 and L.hraci.size() > 1 and _z > _a and _u(h, _z - 1): _z -= 1
	if a == _a and z == _z:
		_klid += dt
		if Game.diff == 2 and _klid > 5.0 and _a > 0: _klid = 4.2; _a = maxi(0, _a - 3); _prekresli()      # nedokreslená čára zamrzá
	else:
		_klid = 0.0; _prekresli(); if _a / 4 != a / 4 or _z / 4 != z / 4: Zvuk.play("zvonek_%d" % (1 + mini(5, (_a + _b.size() - 1 - _z) * 6 / _b.size())), 1.1, -6); L.burst(_b[_a if a != _a else _z] + Vector3.UP * .2, Color(.8, .97, 1), 5, "hvezda")
	for e in _te: var dal: bool = e[1] > _a and e[1] <= _a + 8; e[0].visible = e[1] > _a and e[1] < _z or e[1] == 0 and _a == 0; e[0].scale = Vector3.ONE * ((1.7 + .5 * sin(t * 6.0 - e[1] * .4)) if dal else 1.0)
	if _a >= _z: _hotovy()
func _prekresli() -> void: _c1.kresli(_b.slice(0, _a + 1), .30, Color(.98, 1, 1), .03, Color(.62, .93, 1.0)); _c2.kresli(_b.slice(_z), .30, Color(.98, 1, 1), .03, Color(.62, .93, 1.0))
func _hotovy() -> void:
	_pauza = true; var k: String = _obrazky()[_kolo]; _kolo += 1; for e in _te: e[0].queue_free()
	_te.clear(); Zvuk.play("vyreseno"); L.fountain(global_position + Vector3.UP); var q := model("rybicka" if k == "ryba" else "tvar_hvezda", true); q.position = Vector3.ZERO; q.scale = Vector3.ONE * .1; if k == "hvezda": Mats.tint(q, Color(1, .84, .35)); Mats.glow(q, .5)
	var w := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); w.tween_property(q, "scale", Vector3.ONE * float(p.get("mer_" + k, 2.4)), .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); w.parallel().tween_property(q, "position:y", 1.6, .5); w.parallel().tween_property(q, "rotation:y", TAU, .8)
	await get_tree().create_timer(.2 if Game.test else 1.2, false).timeout; _c1.kresli([], 0, Color.WHITE); _c2.kresli([], 0, Color.WHITE)
	var o := q.position
	if k == "hvezda":      # hvězda vyletí na oblohu a na ledě se objeví další obrázek
		w = create_tween(); w.tween_property(q, "position", o + Vector3(-5, 16, -5), 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); w.tween_callback(q.queue_free); Zvuk.play("pist", 1.3, -8)
	else:
		var g := Vector3(p.kam[0] - global_position.x, .4, p.kam[1] - global_position.z); q.rotation.y = -PI / 2; w = create_tween(); w.tween_method(func(f: float): q.position = o.lerp(g, f) + Vector3.UP * sin(f * PI) * 2.4; q.rotation.z = (.5 - f) * 2.2, 0.0, 1.0, .9); w.tween_callback(func(): Zvuk.play("kapka", .7); L.burst(q.global_position, Color(.6, .9, 1), 18); q.queue_free())
	if _kolo < _obrazky().size(): _novy(); _pauza = false; return
	vyhra(global_position); zvolej("brus_ano")
func vodit() -> Dictionary: return {"v": self, "o": _b[mini(_a + 4, _z)] - global_position, "tx": "jet po tečkách"}
func resit(b: Bot) -> void:
	await b.until(func(): return _rek, 20.0, "brusle"); var od := t
	while not hotovo and b.fail == "" and t - od < 120.0:
		if _pauza or b.p().dead: await b.tick(); continue
		var c: Vector3 = _b[mini(_a + 3, _z)]; var d := c - b.pos(); d.y = 0; b._move(((d * 2.2).limit_length(2.6) - b.p().velocity * Vector3(1, 0, 1)).limit_length(1.0)); await b.tick()
	b.stop(); await b.flag(id)
