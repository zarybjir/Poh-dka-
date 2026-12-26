extends Node
## Křídelník bez grafiky (--mission=prvni): odstup ve formaci při obratech velitele, plnění rozkazů a návrat po ztrátě.
func _ready() -> void:
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	var s: Sim = app.sim
	s.set_process(false)
	var q := s.seats[0]
	var w := q.wing
	print("křídelník ", w.a.label, " ", w.a.stats.model, " odstup ", snappedf(w.a.global_position.distance_to(q.player.global_position), 0.1))
	q.bot = null
	Game.args.erase("bot")
	for e in s.enemies: e.gone = true; e.dead = true
	(s.mission as Mission).queue.clear()
	s.mission.phases = [{t = "free", text = ""}]
	s.mission.ph = s.mission.phases[0]
	s.mission.pi = 0
	for o: int in [Wingman.FORM, Wingman.COVER]:
		w.give(o)
		for man: Array in [["přímo", 0.0, 0.0], ["zatáčka", 0.55, 0.3], ["prudká", 1.0, 0.75], ["stoupání", 0.0, 0.25], ["přímo", 0.0, 0.0]]:
			var mx := 0.0
			var sum := 0.0
			var far := 0.0
			var roll := 0.0
			for i in 60 * 14:
				var p := q.player
				p.god = true
				# velitel letí podle zadaného náklonu
				var b := p.global_transform.basis
				var bank := atan2(-b.x.y, b.y.y)
				p.in_roll = clampf((float(man[1]) * 1.2 - bank) * 1.5, -1.0, 1.0)
				p.in_pitch = clampf(float(man[2]) - p.vel.y * 0.01 * float(man[1] != 0.0 or man[2] == 0.0), -1.0, 1.0)
				p.throttle = 0.8
				s._tick(1.0 / 60.0)
				if s.mission.failed != "": break
				var f := p.vel.normalized()
				var off := w._off()
				var gp := p.global_position + f.cross(Vector3.UP).normalized() * off.x + Vector3.UP * off.y - f * off.z
				if i > 360 and w.alive():
					var d := gp.distance_to(w.a.global_position)
					mx = maxf(mx, d)
					sum += d
					far += 1.0
					roll += absf(w.a.omega.z)
			print(["krytí", "", "formace"][o], " ", man[0], ": průměr ", snappedf(sum / maxf(far, 1), 0.1), " m, nejvíc ", snappedf(mx, 0.1), " m, klonění ", snappedf(roll / maxf(far, 1), 0.01), " živý ", w.alive(), " rychlost ", int(q.player.speed), "/", int(w.a.speed) if w.alive() else 0)
	# rozkaz k útoku
	var e := s.spawn_plane("scout", q.player.global_position + q.player.fwd() * 2500.0 + Vector3(0, 200, 0), q.player.fwd(), 1, 0.3, q.player)
	q.lock_target = e
	w.button(true, 0.1); w.button(false, 0.1)
	print("rozkaz: ", w.state_text(), " cíl ", w.target == e)
	var t := 0.0
	while is_instance_valid(e) and not e.dead and t < 180.0:
		q.player.in_roll = 0.1; q.player.in_pitch = 0.08
		s._tick(1.0 / 60.0)
		t += 1.0 / 60.0
		if q.player.global_position.y < s.world.region.obstacle(q.player.global_position.x, q.player.global_position.z) + 300.0: q.player.global_position.y += 5.0
	print("sestřel křídelníka po ", int(t), " s, zásahů celkem ", w.kills, ", skóre ", q.score, ", poté ", w.state_text())
	for i in 60: s._tick(1.0 / 60.0)
	print("po splnění: ", w.state_text())
	w.button(true, 0.1); w.button(true, 0.5); w.button(false, 0.1)
	print("podržení: ", w.state_text())
	w.a.god = false
	if w.alive(): w.a.hit(9999.0, w.a.global_position, null)
	for i in 60: s._tick(1.0 / 60.0)
	print("po ztrátě: ", w.state_text())
	t = 0.0
	while not w.alive() and t < 60.0:
		s._tick(1.0 / 60.0)
		t += 1.0 / 60.0
		q.player.in_roll = 0.0; q.player.in_pitch = 0.0
		if q.player.global_position.y < s.world.region.obstacle(q.player.global_position.x, q.player.global_position.z) + 300.0: q.player.global_position.y += 5.0
	print("návrat po ", int(t), " s, ", w.state_text())
	get_tree().quit()
