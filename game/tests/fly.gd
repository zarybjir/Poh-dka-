extends Node3D
## Let s autopilotem. --headless běh zrychleně, jinak snímky.
func _ready() -> void:
	var a: Dictionary = Game.args
	var w := World.new()
	add_child(w)
	var cfg: Dictionary = {region = a.get("region", "hallstatt"), weather = a.get("weather", "polojasno"), sun_elev = 35.0, sun_az = 215.0, bot = true, start = [-3000, 3000, 500, 20], plane = a.get("plane", "p1"),
		phases = [{t = "rings", text = "Trať", count = 10, route = [[-3000, 3000, 200], [0, 0, 150], [2000, -3000, 100], [1500, -6500, 80]]}, {t = "tricks", text = "Akrobacie", need = {loop = 1, roll = 1, immel = 1, inverted = 1, knife = 1, splits = 1, barrel = 1, hammer = 1}}, {t = "kill", text = "Boj", waves = [[{type = "scout", n = 2}], [{type = "fighter", n = 2}, {type = "drone", n = 2}]]}, {t = "boss", who = "airship", route = [[0, 0, 900], [5000, 5000, 900], [-5000, 5000, 900]]}]}
	if a.has("ph"): cfg.phases = cfg.phases.slice(int(a.ph))
	if a.has("ph1"): cfg.phases = cfg.phases.slice(0, int(a.ph1))
	await w.build(cfg)
	var s := Sim.new()
	add_child(s)
	s.setup(w, cfg)
	s.mission.begin()
	s.over.connect(func(r: Dictionary) -> void: print("KONEC ", r))
	s.player.destroyed.connect(func(x: Aircraft) -> void: print("  ZTRÁTA t=%.1f fáze %s hp=%.0f v=%.0f vy=%.0f poslední zásah %s" % [s.time, s.mission.ph.get("t", ""), x.hp, x.speed, x.vel.y, x.last_hit_by]))
	s.tricks.done.connect(func(n: String, p: int, m: int) -> void: print("  trik ", n, " ", p, " x", m))
	if DisplayServer.get_name() == "headless":
		s.set_process(false)
		var last := -1
		var t0 := Time.get_ticks_msec()
		for i in 60 * 900:
			s.advance(1.0 / 60.0)
			if s.mission.pi != last:
				last = s.mission.pi
				print("t=%.1f fáze %d %s" % [s.time, last, s.mission.ph.get("t", "")])
			if i % 1200 == 0: print("t=%.0f v=%.0f agl=%.0f hp=%.0f body=%d ring=%s zbývá=%s g=%.1f" % [s.time, s.player.speed, s.player.global_position.y - w.region.surface(s.player.global_position.x, s.player.global_position.z), s.player.hp, s.score, s.rings.next if s.rings else -1, s.mission.progress.replace("\n", ","), s.player.g_load])
			if s.state == "end": break
			if i % 60 == 0: await get_tree().process_frame
		print("hotovo stav=", s.state, " čas=", s.time, " ms/s hry=", (Time.get_ticks_msec() - t0) / maxf(s.time, 1.0))
	else:
		s.set_process(false)
		var n := 0
		for i in int(a.get("n", "3")):
			for k in int(a.get("skip", "300")): s.advance(1.0 / 60.0)
			for k in 8:
				s.advance(1.0 / 60.0)
				s.render(1.0 / 60.0)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/f%d.png" % [a.get("out", "/tmp"), n])
			n += 1
	get_tree().quit()
