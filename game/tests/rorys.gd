extends Node3D
## Rorýs: rychlost, lasery, robot. --headless měří a kontroluje, jinak pořídí snímky.
## --shots="zezadu;laser;robot;kabina;nizko;zvuk" --out=dir --region=eiger
var s: Sim
var bad := 0

func ok(c: bool, t: String) -> void:
	print("  " if c else "CHYBA ", t)
	if not c: bad += 1

func adv(sec: float) -> void: for i in int(sec * 60.0): s.advance(1.0 / 60.0)

func fly(at: Vector3, d: Vector3, v: float) -> void:
	s.player.spawn(at, d, v)
	s.seats[0].snap_cam()
	s.seats[0]._v0 = v

func _ready() -> void:
	var a: Dictionary = Game.args
	Game.args.erase("bot")
	var w := World.new()
	add_child(w)
	var cfg: Dictionary = {region = a.get("region", "eiger"), weather = a.get("weather", "polojasno"), sun_elev = float(a.get("sun", "38")), sun_az = 215.0, start = [0, 0, 1500, 20], plane = a.get("plane", "p6"),
		phases = [{t = "kill", text = "Boj", waves = [[{type = "scout", n = 1}]]}]}
	if DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = false # načítání se nekreslí
	await w.build(cfg)
	s = Sim.new()
	add_child(s)
	s.setup(w, cfg)
	s.set_process(false)
	s.mission.begin()
	while s.state != "play": s.advance(1.0 / 60.0)
	if DisplayServer.get_name() == "headless": _measure()
	elif a.has("live"):
		# --live=soubor: čeká na další řádky se záběry (jméno místo[ parametr=hodnota]), "konec" ukončí
		var done := 0
		while true:
			await get_tree().create_timer(0.2).timeout
			var l := FileAccess.get_file_as_string(a.live).split("\n", false) if FileAccess.file_exists(a.live) else PackedStringArray()
			if l.size() <= done: continue
			var c := l[done].split(" ", false)
			done += 1
			if c[0] == "konec": break
			if c[0] == "shader":
				(load("res://shaders/%s.gdshader" % c[1]) as Shader).code = FileAccess.get_file_as_string("res://shaders/%s.gdshader" % c[1])
				continue
			Game.args.shots = c[0]
			for i in range(1, c.size()): Game.args[c[i].get_slice("=", 0)] = c[i].get_slice("=", 1)
			await _shots(Game.args)
			print("hotovo ", done)
	else: await _shots(a)
	get_tree().quit(1 if bad > 0 else 0)

func _measure() -> void:
	var p := s.player
	var st := s.seats[0]
	st.dev = -9 # bez ovladače
	var hi := s.world.region.h_min + s.world.region.h_rng + 700.0
	# nejvyšší rychlost bez posílení a s ním
	fly(Vector3(-11000, hi, 0), Vector3.RIGHT, 300.0)
	p.assist = 1
	var top := 0.0
	for i in 60 * 22:
		p.throttle = 1.0
		p.in_boost = false
		p.step(1.0 / 60.0)
		top = maxf(top, p.speed)
	var top2 := 0.0
	var boom := false
	fly(Vector3(-11000, hi, 0), Vector3.RIGHT, 300.0)
	for i in 60 * 11:
		p.throttle = 1.0
		p.in_boost = true
		p.step(1.0 / 60.0)
		p.visual(1.0 / 60.0)
		boom = boom or p.extra._super
		top2 = maxf(top2, p.speed)
	ok(top * 3.6 > 1800.0, "rychlost %d km/h" % int(top * 3.6))
	ok(top2 * 3.6 > 2400.0, "s posílením %d km/h" % int(top2 * 3.6))
	ok(boom and p.extra.sweep > 0.98, "překročení rychlosti zvuku, složení křídel %.2f" % p.extra.sweep)
	p.in_boost = false
	# tlačítko držené i po vyčerpání: posílení se nesmí přepínat a kamera cukat
	fly(Vector3(-11000, hi, 0), Vector3.RIGHT, 300.0)
	p.boost = 0.03
	var sw := 0
	var was := true
	var cuk := 0.0
	var fo := [st.cam.fov, st.cam.fov]
	for i in 60 * 3:
		p.throttle = 1.0
		p.in_boost = true
		p.step(1.0 / 60.0)
		st.render(1.0 / 60.0)
		if i > 90: cuk = maxf(cuk, absf(st.cam.fov - 2.0 * fo[1] + fo[0]))
		fo = [fo[1], st.cam.fov]
		if p.boosting != was: sw += 1
		was = p.boosting
	ok(sw == 1 and cuk < 0.05, "vyčerpané posílení: přepnutí %d, cukání záběru %.3f°" % [sw, cuk])
	p.in_boost = false
	p.step(1.0 / 60.0)
	# zatáčka
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 400.0)
	p.throttle = 0.6
	p.in_pitch = 1.0
	var gm := 0.0
	for i in 90:
		p.step(1.0 / 60.0)
		gm = maxf(gm, p.g_load)
	p.in_pitch = 0.0
	ok(gm > 12.0, "násobek v zatáčce %.1f g" % gm)
	# laser: cíl přímo před letounem
	var e := s.enemies[0] as Aircraft if not s.enemies.is_empty() else null
	ok(e != null, "protivník ve vzduchu")
	if e:
		fly(Vector3(0, hi, 0), Vector3.RIGHT, 300.0)
		e.spawn(p.global_position + Vector3(900, 0, 0), Vector3.RIGHT, 120.0)
		var hp := e.hp
		for i in 40:
			st.fire_guns(true, 1.0 / 60.0)
			s.combat.step(1.0 / 60.0)
		ok(e.hp < hp or e.dead, "laser na 900 m: stav cíle %.0f z %.0f, zásahů %d z %d" % [e.hp, hp, s.combat.hits, s.combat.shots])
		st.fire_guns(false, 0.1)
		s.combat.clear()
	# laser proti zemi neproletí terénem
	var q := Vector3(2000, s.world.region.surface(2000, 2000) + 600.0, 2000)
	fly(q, Vector3(0.3, -1, 0.2).normalized(), 300.0)
	st.fire_guns(true, 0.2)
	var low := 1e9
	for i in 70:
		s.combat._bullets(1.0 / 60.0)
		for b in s.combat.bp: low = minf(low, b.y - s.world.region.ground(b.x, b.z))
	ok(low > -3.0 and s.combat.bp.is_empty(), "paprsek končí na zemi (nejníž %.1f m)" % low)
	# robot
	fly(Vector3(-11000, hi, 0), Vector3.RIGHT, 300.0)
	st.heat = 0.0
	for h in [Vector3(0.9, 0.3, 1.6), Vector3(-1.2, 0.1, 0.8), Vector3(0.8, 0.2, -2.2)]: p.skody._hole(h, 0.25)
	p.hp = p.max_hp * 0.35
	p.on_fire = true
	var t := 0.0
	var seen := {}
	while t < 70.0 and (p.skody.holes.size() > 0 or p.hp < p.max_hp * 0.98 or p.extra.robot.st != "doupe"):
		t += 1.0 / 60.0
		s.time += 1.0 / 60.0
		p.extra.robot.step(1.0 / 60.0)
		seen[p.extra.robot.st] = true
		var r := p.extra.robot
		if not is_finite(r.pos.x + r.pos.y + r.pos.z): ok(false, "poloha robota")
	ok(p.skody.holes.is_empty(), "průstřely zavařeny za %.0f s" % t)
	ok(p.hp > p.max_hp * 0.97 and not p.on_fire, "stav %.0f %%, oheň %s" % [p.hp / p.max_hp * 100.0, p.on_fire])
	ok(seen.size() == 6, "stavy robota %s" % str(seen.keys()))
	print("VÝSLEDEK ", "v pořádku" if bad == 0 else "chyb: %d" % bad)

func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/r_%s%s.png" % [Game.args.get("out", "/tmp"), n, Game.args.get("tag", "")])
	print("snímek ", n)

func _shots(a: Dictionary) -> void:
	var p := s.player
	var st := s.seats[0]
	st.dev = -9
	var reg := s.world.region
	var x0: Array = Array(String(a.get("at", "-3000,3000,90")).split_floats(","))
	for n: String in String(a.get("shots", "zezadu")).split(";"):
		var at := Vector3(x0[0], 0, x0[1])
		var hd := deg_to_rad(float(x0[2]))
		var d := Vector3(sin(hd), 0, -cos(hd))
		at.y = reg.obstacle(at.x, at.z) + float(a.get("agl", "70" if n == "nizko" else "700"))
		var v: float = {"zvuk": 336.0, "robot": 260.0, "nizko": 620.0, "zezadu": 300.0, "kabina": 420.0, "bok": 640.0, "sbok": 300.0}.get(n, 420.0)
		fly(at, d, v)
		p.extra._super = v > 338.0
		p.throttle = 0.7
		st.cam_mode = 1 if n == "kabina" else 0
		p.in_boost = n in ["nizko", "bok", "zvuk"]
		p.boost = 1.0
		p.extra.sweep = 1.0 if n in ["nizko", "bok"] else 0.0
		if n == "robot":
			p.skody.reset()
			for h in [Vector3(1.0, 0.3, 1.5), Vector3(-1.2, 0.1, 0.8)]: p.skody._hole(h, 0.25)
			p.hp = p.max_hp * 0.6
			for i in int(60.0 * float(a.get("rt", "5"))): p.extra.robot.step(1.0 / 60.0)
		for i in 16:
			RenderingServer.render_loop_enabled = i > 11
			if n == "laser": st.fire_guns(true, 1.0 / 60.0)
			s.advance(1.0 / 60.0)
			if n == "robot":
				p.global_position = at
				p.vel = d * v
			s.render(1.0 / 60.0)
			if n in ["robot", "bok", "sbok"]:
				var b := p.global_transform.basis
				var o: Vector3 = {"robot": Vector3(3.4, 2.6, 4.6), "bok": Vector3(13, 4.5, -9), "sbok": Vector3(-12, 5, -10)}[n]
				var c: Vector3 = p.global_position + b * (p.extra.robot.pos if n == "robot" else Vector3(0, 0, 0.5))
				st.cam.global_transform = Transform3D(Basis.looking_at(c - (p.global_position + b * o), b.y), p.global_position + b * o)
				st.cam.fov = 40.0 if n == "robot" else 52.0
			await get_tree().process_frame
		await _snap(n)
