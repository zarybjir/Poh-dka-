class_name DestZab
extends Node3D
## Déšť žab nad tůní. Spadlé žáby nikam nemizí: sedí na břehu nebo plavou ve vodě, poskakují a před dětmi uskočí. Otevírají pusu, ale jsou němé.
## Po scéně déšť řídne a skončí, až je žab dost nebo děti přejdou dál (x > DAL).
const DOST := 20
const DAL := 23.0
var L: Level
var z := []               # {r, g: kde sedí, voda, c: za jak dlouho poskočí, hop}
var _n := 0               # kolik jich má ještě rychle napadat
var _c := 0.0
var bezi := false
func prs(n: int) -> void: bezi = true; _n = n; _c = 0.0; Zvuk.play("promena")
func _misto() -> Vector3:
	var s := -1.0 if randf() < .5 else 1.0
	if z.size() % 3 == 0: return Vector3(randf_range(3.4, 7.0), 0, s * randf_range(1.5, 2.7)) if z.size() % 2 else Vector3(randf_range(22.6, 24.4), 0, s * randf_range(1.6, 2.6))
	return Vector3(randf_range(8.8, 21.0), 0, s * randf_range(1.7, 3.0))
func _process(dt: float) -> void:
	var p := L.player.global_position
	if bezi:
		_c -= dt
		if z.size() >= DOST or p.x > DAL: bezi = false
		elif _c <= 0.0: _n -= 1; _c = (randf_range(.16, .34) if _n > 0 else randf_range(1.6, 3.0)); _padni(_misto())
	for e in z:
		var r: Rig = e.r; r.visible = L.vidi(e.g, 20.0); if e.hop or not r.visible: continue
		e.c -= dt; if e.voda: r.position.y = e.g.y + sin(L.time * 1.7 + e.f) * .05
		for h in L.hraci: if not h.dead and Vector2(h.global_position.x - e.g.x, h.global_position.z - e.g.z).length() < 1.25: _uhni(e, h.global_position); break
		if e.c <= 0.0 and not e.hop: _skoc(e, e.g, .45)
func _padni(g: Vector3) -> void:
	for i in 6:
		if not z.any(func(e): return e.g.distance_to(g) < .9) and not L.things.any(func(t): return is_instance_valid(t) and not t is Napoveda and Vector2(t.global_position.x - g.x, t.global_position.z - g.z).length() < 1.15): break
		g = _misto()
	var voda := not L.is_floor(g.x, g.z); g.y = -.82 if voda else L.floor_at(g.x, g.z)
	var r := Rig.new("zaba"); add_child(r); r.scale = Vector3.ONE * randf_range(.7, 1.0); r.pose = "pad"; r.position = g + Vector3.UP * 12.0; r.rotation.y = randf() * TAU
	var e := {"r": r, "g": g, "voda": voda, "c": randf_range(1.5, 4.0), "hop": true, "f": randf() * TAU}; z.append(e)
	var t := r.create_tween(); t.tween_property(r, "position:y", g.y, .02 if L.rychle() else .65).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); t.tween_callback(func(): _dopad(e, true))
func _dopad(e: Dictionary, prvni := false) -> void:
	var r: Rig = e.r; r.pose = "stoj"; r.squash(-.4); e.hop = false; r.talk = .45      # otevře pusu, ale nic se neozve
	if e.voda: L.burst(Vector3(e.g.x, -.5, e.g.z), Color(.6, .9, 1), 14 if prvni else 6); Zvuk.play("namoceni", randf_range(1.0, 1.3), -9 if prvni else -16, r.global_position)
	elif prvni: Zvuk.play("dopad", randf_range(1.3, 1.7), -9, r.global_position)
func _skoc(e: Dictionary, g: Vector3, v: float) -> void:
	var r: Rig = e.r; var a := r.position; e.hop = true; e.c = randf_range(2.5, 6.0); e.g = g; r.pose = "skok"; r.rotation.y = atan2(g.x - a.x, g.z - a.z) if g.distance_to(a) > .3 else r.rotation.y + randf_range(-.8, .8)
	var t := r.create_tween(); t.tween_method(func(k: float): r.position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * v, 0.0, 1.0, .38); t.tween_callback(func(): _dopad(e))
## Před dítětem uskočí kousek stranou, na stejný povrch. Když není kam, jen poskočí.
func _uhni(e: Dictionary, p: Vector3) -> void:
	var d: Vector3 = e.g - p; d.y = 0; d = d.normalized() if d.length() > .1 else Vector3(0, 0, 1)
	for u in [0.0, .8, -.8, 1.6, -1.6]:
		var g: Vector3 = e.g + d.rotated(Vector3.UP, u) * 1.1; if g.x < 2.5 or g.x > 25.5 or absf(g.z) > 3.3 or L.is_floor(g.x, g.z) == e.voda: continue
		if not e.voda and absf(L.floor_at(g.x, g.z) - e.g.y) > .2: continue
		_skoc(e, g, .6); return
	_skoc(e, e.g, .5)
