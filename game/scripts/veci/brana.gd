class_name Brana
extends Vec
## Překážka přes chodbu. kdyz = podmínka otevření, klic = true, barva = "r"... druh: mriz, velka, led, trny, barva, zamek
var open := false
var _b: AnimatableBody3D
var _tw: Tween
var _lock: Node3D
var _byla := false
func setup() -> void:
	var d: String = p.get("druh", "barva" if p.has("barva") else "mriz"); var w: float = p.get("sirka", 5.0 if d == "velka" else 3.0)
	m = model({"mriz": "brana", "velka": "brana_velka", "led": "stena_led", "trny": "stena_trny", "barva": "dvere_barevne"}.get(d, "brana")); if p.get("osa", "x") == "x": m.rotation.y = PI / 2
	_b = solid(Vector3(.5, 3.4, w) if p.get("osa", "x") == "x" else Vector3(w, 3.4, .5), Vector3(0, 1.7, 0)); reach = w * .35
	if p.has("vys"): m.scale.y = p.vys
	if p.has("barva"): Mats.tint(part("barva") if part("barva") else m, Hra.c(p.barva).lerp(Color.WHITE, .15)); var ik := L.icon(self, p.barva, 1.9); ik.position += Vector3(-.75, 0, 0) if p.get("osa", "x") == "x" else Vector3(0, 0, .75); L.recept(ik, p.barva)      # před dveřmi, ne v nich
	if p.get("klic", false): _lock = model("zamek"); _lock.position = Vector3(-.35, 1.0, 0) if p.get("osa", "x") == "x" else Vector3(0, 1.0, .35); _lock.rotation.y = -PI / 2 if p.get("osa", "x") == "x" else 0.0
func paintable() -> bool: return p.has("barva") and not open
func painted(q: Hrac) -> void:
	if q.color == p.barva: q.utrat(q.color); Zvuk.play("spravne"); set_open(true)
	else: nope(); L.hint_color(p.barva)
func tick(_dt: float) -> void:
	if p.get("klic", false):
		if not open and near(1.9 + reach * .3) and pl().keys > 0: pl().keys -= 1; L.hud.refresh(); Zvuk.play("odemknuti"); if _lock: _lock.queue_free(); set_open(true)
	elif p.get("druh", "") == "led" and not open and L.things.any(func(q): return q is Bedna and q.bar == "o" and q.global_position.distance_to(global_position) < 1.7 + reach * .6): set_open(true)
	elif p.has("kdyz"):
		var o = on() or (open and p.get("natrvalo", true))
		if o != open and (o or not near(1.3, 2.5)): set_open(o)
## Brána sebou cukne, ale neotevře se: něco lehkého skáče po desce.
func cukni() -> void:
	if open or _tw and _tw.is_running(): return
	var kl := part("kridlo_l"); var kp := part("kridlo_p"); var q := part("mriz"); if q == null: q = m
	var w := create_tween().set_parallel(); _tw = w
	if kl and kp: w.tween_property(kl, "rotation:y", -.28, .1); w.tween_property(kp, "rotation:y", .28, .1); w.tween_property(kl, "rotation:y", 0.0, .3).set_delay(.1).set_trans(Tween.TRANS_BACK); w.tween_property(kp, "rotation:y", 0.0, .3).set_delay(.1).set_trans(Tween.TRANS_BACK)
	else: w.tween_property(q, "position:y", .32, .1); w.tween_property(q, "position:y", 0.0, .22).set_delay(.1).set_trans(Tween.TRANS_BOUNCE)
func set_open(o: bool) -> void:
	open = o; flag(o); for q in get_children(): if q is Ikona: q.visible = not o
	if _tw: _tw.kill()
	_tw = create_tween().set_parallel(); var d: String = p.get("druh", "mriz"); var far := o and not near(9.0, 9.0)
	if o and L.time > 1.0 and not _byla: _byla = true; L.solved(self, p.get("malba", 16.0), far)
	Zvuk.play("led_taje" if d == "led" else "brana", 1.0, 0.0)
	var kl := part("kridlo_l"); var kp := part("kridlo_p"); var delay := .5 if far else .05
	if d == "led" or d == "trny": _tw.tween_property(m, "scale", Vector3(1.1, .02, 1.1) if o else Vector3.ONE, 1.1).set_delay(delay)
	elif kl and kp: _tw.tween_property(kl, "rotation:y", -1.75 if o else 0.0, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay); _tw.tween_property(kp, "rotation:y", 1.75 if o else 0.0, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	else:
		var q := part("mriz"); if q == null: q = part("barva")
		if q == null: q = m
		_tw.tween_property(q, "position:y", -2.9 if o else 0.0, .9).set_trans(Tween.TRANS_BOUNCE if not o else Tween.TRANS_QUAD).set_delay(delay)
	if o:
		_tw.tween_callback(func():
			_b.collision_layer = 0
			if d in ["led", "trny"]: m.visible = false).set_delay(delay + .55)
	else: _b.collision_layer = 8; m.visible = true
