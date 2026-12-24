class_name BossDrak
extends Boss
## Svět 3: drak dupe, ze stropu padají krystaly. Krystal se zvedne a hodí po drakovi. Mezitím chrlí inkoust v pruzích.
var _n := 0
var _lane := []
var _cr := []
func model() -> String: return "skvarek"
func init() -> void: radius = 1.7; height = 3.0; rig.wings(3, .25)
func act(dt: float) -> void:
	match st:
		"cekej": turn(to_pl(), .04); if t > Hra.diff(1.6, 1.1, .8): go("dupni" if _alive() < 2 and _n % 2 == 0 else "plivej"); _n += 1
		"dupni":
			if t < .7: rig.position.y = sin(t / .7 * PI) * .7
			elif rig.position.y != 0.0:
				rig.position.y = 0.0; L.cam.shake = .9; Zvuk.play("boss_dopad"); Vlna.new().go(L, global_position, Hra.diff(5.0, 8.0, 11.0), Hra.diff(3.4, 4.6, 5.6))
				for i in Hra.diff(3, 2, 2): _drop(_rnd())
			elif t > 2.4: go("cekej")
		"plivej":
			turn(to_pl(), .05); rig.talk = .2
			if fmod(t, Hra.diff(.8, .55, .4)) < dt: shot(pl().global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.2, Hra.diff(1.6, 1.25, 1.0)); Zvuk.play("plivnuti", .6)
			if t > 2.6: go("cekej")
func _alive() -> int: _cr = _cr.filter(func(q): return is_instance_valid(q) and not q.used); return _cr.size()
func _rnd() -> Vector3:
	for i in 20: var a := randf() * TAU; var q := c + Vector3(cos(a), 0, sin(a)) * randf_range(3.2, ar - 1.0); if L.is_floor(q.x, q.z) and absf(L.floor_at(q.x, q.z) - c.y) < .1 and q.distance_to(global_position) > 3.0: return q
	return pl().global_position
func _drop(q: Vector3) -> void:
	var mk := Strela.mark(L, q, .6, Color(.3, .7, 1)); add_child(mk); mk.global_position = q + Vector3.UP * .05; var n := Nosit.new(); n.L = L; n.p = {"model": "krystal_maly", "klic": "krystal"}; L.add_child(n); n.global_position = q; n.setup(); n.enabled = false; n.global_position = q + Vector3.UP * 9; _cr.append(n)
	var tw := n.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_interval(randf_range(.1, .5)); tw.tween_property(n, "global_position", q, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); tw.tween_callback(func(): mk.queue_free(); n.enabled = true; n.home = q; n.light = null; L.things.append(n); Zvuk.play("bedna_dopad", 1.4); if pl().global_position.distance_to(q) < .7: pl().hurt(q))
## Volá hozený krystal.
func crystal(n: Nosit) -> void: n.used = true; n.enabled = false; L.burst(n.global_position, Color(.5, .8, 1), 26); n.queue_free(); hit()
func brushed(h: Hrac) -> void: h.velocity = -h.dir * 4.0
func hurt_react() -> void: rig.play("au", .8); Zvuk.play("drak_rev"); go("cekej"); t = -1.0
func outro() -> void: rig.pose = "smutny"; await get_tree().create_timer(1.2).timeout
