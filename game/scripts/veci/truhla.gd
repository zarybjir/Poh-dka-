class_name Truhla
extends Vec
## obsah: "kapky", "pismeno", "klic". Obsah z truhly vždycky viditelně vyletí. Komu chybí srdíčko, dostane ho k tomu.
var v := false
func setup() -> void: m = model("truhla"); solid(Vector3(1.0, .7, .7), Vector3(0, .35, 0)); reach = .4
func can_use(_q: Hrac) -> bool: return not v and on()
func use(h: Hrac) -> void:
	v = true; Zvuk.play("truhla"); var k := part("viko"); if k: create_tween().tween_property(k, "rotation:x", -1.9, .6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	L.burst(global_position + Vector3.UP * .7, Color(1, .9, .4), 20); flag(); await get_tree().create_timer(.35, false).timeout
	match p.get("obsah", "kapky"):
		"pismeno": await _zvedni(Zlata.model(p.get("k", L.id), p.get("cislo", 0)), 1.25); L.got_letter(p.get("cislo", 0), global_position + Vector3.UP * 1.9, p.get("k", ""))
		"klic": await _zvedni("klic", 1.3); pl().keys += 1; Zvuk.play("klic"); L.fly_to_hud(global_position + Vector3.UP * 1.9, "klic"); L.hud.refresh()
		_: for i in 10: _let("kapka", h, i, func(): L.got_drops(1, h.global_position + Vector3.UP * .8))
	if h.hearts < h.max_hearts: _let("srdicko", h, 11, func(): if h.heal(): Zvuk.play("srdicko"); L.burst(h.global_position + Vector3.UP, Color(1, .4, .5), 12))
## Velký předmět vystoupá z truhly, otočí se a chvíli visí ve vzduchu.
func _zvedni(co: String, mer: float) -> void:
	var q := Mats.model(co, true); add_child(q); q.position.y = .4; q.scale = Vector3.ONE * .2; Mats.glow(q, .3); var w := q.create_tween().set_parallel(); w.tween_property(q, "position:y", 1.6, L.dl(.55)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); w.tween_property(q, "scale", Vector3.ONE * mer, L.dl(.45)); w.tween_property(q, "rotation:y", TAU - .785 - rotation.y, L.dl(.8)).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(L.dl(1.15), false).timeout; q.queue_free()
## Malá věc vyskočí obloukem kolem truhly a doletí k dítěti.
func _let(co: String, h: Hrac, i: int, pak: Callable) -> void:
	if L.rychle(): pak.call(); return
	var q := Mats.model(co, true); L.add_child(q); var a := global_position + Vector3.UP * .6; var u := TAU * i / 10.0 + .3; var b := a + Vector3(cos(u) * 1.1, .9 + .25 * (i % 3), sin(u) * 1.1); q.global_position = a; q.scale = Vector3.ONE * 1.2; if co == "kapka": Mats.tint(q, Color.from_hsv(i / 10.0, .6, 1.0))
	var w := q.create_tween(); w.tween_method(func(k: float): q.global_position = a.lerp(b, k) + Vector3.UP * sin(k * PI) * .7, 0.0, 1.0, .5); w.tween_interval(.15 + i * .07)
	w.tween_method(func(k: float): q.global_position = b.lerp(h.global_position + Vector3.UP * .8 if is_instance_valid(h) else b, k * k), 0.0, 1.0, .28); w.tween_callback(func(): q.queue_free(); if is_instance_valid(h): pak.call())
