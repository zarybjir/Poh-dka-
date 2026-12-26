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
## Poražený drak se jen bojí. Štětec mu srazí první písmeno ze jména.
func outro() -> void:
	rig.pose = "smutny"; L.scena(global_position + Vector3.UP); L.zoom = 25.0; L.herci["drak"] = rig; await L.rekni("skvarek_1"); await L.rekni("skvarek_2"); L.konec_sceny(); _chran(99.0)
	var s: Slovo = L.pridej(Slovo, global_position.x, global_position.z, {"slovo": "DRAK", "cil": "RAK", "srazit": true, "dosah": 2.4, "vec": [0, 0, 0], "pis": [0, 3.9, 0], "zmizi": true, "id": "rak", "po": _rak}); L.set_meta("slovo_rak", s)
	while not L.get_flag("rak") or L.talking: await get_tree().physics_frame
func _rak() -> void:
	L.herci.erase("drak"); var o := global_position; L.burst(o + Vector3.UP, Color("d8433c"), 30, "hvezda"); rig.visible = false; var r := L.objev("rak", o.x, o.z, Level.VOID, "rak"); r.pose = "jasa"; await L.cekej(.7); r.pose = "stoj"; for i in [3, 4, 5, 6]:
		await L.rekni("skvarek_%d" % i)
		if i == 3: await L.stripek("u33")
