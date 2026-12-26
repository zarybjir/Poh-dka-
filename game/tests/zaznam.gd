extends Node
## Záznam letu bez grafiky (--mission=prvni --bot): přehrání celé stopy, posuny a návrat do stejného stavu
func _ready() -> void:
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	var s: Sim = app.sim
	s.set_process(false)
	var T := float(Game.args.get("cas", "90"))
	for i in int(T * 30.0):
		s.advance(1.0 / 30.0)
		if s.state != "play": break
	print("záznam ", snappedf(s.rec.clock, 0.1), " s, účastníků ", s.rec.actors.size(), ", událostí ", s.rec.events.size(), ", poškození ", s.rec.wounds.size(), ", sestřelů ", s.rec.kills.size(), ", stav ", s.state)
	var before := {}
	for n: Node3D in s.enemies + s.allies + [s.player]: before[n] = [n.global_transform, n.dead, n.get("hp"), n.visible]
	var lost := s.player.skody.lost.duplicate()
	var sh := s.combat.shots
	app.cur.result = {medal = 0, win = true, score = 0, time = 0.0, kills = 0, shots = 0, tricks = 0, credits = 0}
	app.open_replay("result")
	await get_tree().process_frame
	var r: Replay = app.replay
	r.set_process(false)
	var shots := {}
	var worst := 0.0
	var near := 1e9
	var prev := {}
	for pass_ in 2:
		r.seek(r.t0 if pass_ == 0 else maxf(r.t1 - 25.0, r.t0))
		while r.t < r.t1 - 0.05:
			r.advance(1.0 / 30.0)
			var k: String = r._shot.get("kind", "?")
			shots[k] = shots.get(k, 0) + 1
			var ob := s.cam.global_position.y - s.world.region.obstacle(s.cam.global_position.x, s.cam.global_position.z)
			near = minf(near, ob)
			if not s.cam.global_transform.is_finite(): print("CHYBA kamera ", k)
			var p := s.player.global_position
			if prev.has("p") and not s.player.gone: worst = maxf(worst, p.distance_to(prev.p)) if p.distance_to(prev.p) < 60.0 else worst
			prev.p = p
	print("záběry (snímky) ", shots, " největší krok letadla ", snappedf(worst, 0.01), " m, kamera nejníž ", snappedf(near, 0.1), " m nad zemí")
	r.finish()
	var bad := 0
	for n in before:
		if not is_instance_valid(n): bad += 1; print("CHYBA zmizel účastník"); continue
		var b: Array = before[n]
		if (n.global_position as Vector3).distance_to(b[0].origin) > 0.2 or n.dead != b[1] or n.visible != b[3] or absf(float(n.get("hp")) - float(b[2])) > 0.6:
			bad += 1
			print("CHYBA stav ", n.get("label"), " ", n.global_position.distance_to(b[0].origin), " ", n.dead, b[1], " ", n.visible, b[3], " ", n.get("hp"), " ", b[2])
	if lost != s.player.skody.lost or sh != s.combat.shots: bad += 1; print("CHYBA poškození nebo počítadla")
	for i in 60: s.advance(1.0 / 30.0)
	print("zpět ve hře: ", s.state, ", záznam pokračuje ", s.rec.on, ", chyb ", bad)
	get_tree().quit()
