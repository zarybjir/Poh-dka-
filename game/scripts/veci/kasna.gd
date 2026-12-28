class_name Kasna
extends Vec
## Kontrolní bod. Rozlije barvu do okolí.
var v := false
func setup() -> void: m = model("kasna"); solid(Vector3(1.3, .7, 1.3), Vector3(0, .35, 0)); reach = .6; Mats.tint(part("barva"), Color(.75, .75, .78))
func tick(_dt: float) -> void:
	if not v: for h in L.hraci: if h.is_on_floor() and not h.dead and (u_mne(h, p.get("dosah", 2.9), 2.0) or _minul(h)): activate(); break
	if v and pl().global_position.distance_to(global_position) < 25: Mats.tint(part("barva"), Color.from_hsv(fmod(t * .12, 1.0), .55, 1.0))
	if v: for h in L.hraci: if h.held is Nosit and h.held.home != L.checkpoint and u_mne(h, 6.0, 2.0) and L.checkpoint.distance_to(global_position) < 3.0: h.held.home = L.checkpoint
	if v and p.get("leci", true) and near(1.7) and pl().hearts < pl().max_hearts and fmod(t, .5) < .02: pl().heal(); Zvuk.play("srdicko")
## Kdo kašnu mine po stejné plošině, ten ji zapne také.
func _minul(h: Hrac) -> bool: var d := h.global_position - global_position; return d.x > 0.0 and d.x < 3.5 and absf(d.z) < 7.0 and absf(d.y) < .6
## Návratové místo vedle kašny, celé na podlaze ve výšce kašny.
func _misto() -> Vector3:
	for s: float in [1.5, 1.2, 1.9]:
		for d: Vector3 in [Vector3(.7, 0, 1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(1, 0, -.6), Vector3(0, 0, -1), Vector3(-1, 0, 0)]:
			var q := global_position + d * s; var ok := true
			for o: Vector2 in [Vector2(.45, 0), Vector2(-.45, 0), Vector2(0, .45), Vector2(0, -.45), Vector2.ZERO]: if not L.is_floor(q.x + o.x, q.z + o.y) or absf(L.floor_at(q.x + o.x, q.z + o.y) - global_position.y) > .3: ok = false
			if ok: return Vector3(q.x, L.floor_at(q.x, q.z), q.z)
	return global_position + Vector3(0, .8, 0)
func activate() -> void:
	v = true; L.checkpoint = _misto()
	# věc, kterou sem někdo donesl, se odteď vrací sem, ne na začátek
	for q in L.things: if q is Nosit and not q.used and (L.hraci.any(func(h): return h.held == q) or q.enabled and q.global_position.distance_to(q.home) > .3 and q.global_position.distance_to(global_position) < 9.0): q.home = L.checkpoint
	L.malba.splash(global_position, p.get("malba", 5.0 if L.otevreny else 18.0)); pop(1.3); Zvuk.play("kontrolni_bod"); Zvuk.play("rozliti"); L.fountain(global_position + Vector3.UP); flag(); for h in L.hraci: h.hearts = h.max_hearts
	L.hud.refresh(); Game.rumble(.3, .3, .3)
