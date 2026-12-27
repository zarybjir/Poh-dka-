extends Node3D
## Vážka: obratnost, zastavení ve vzduchu, pohyb částí. --headless měří a kontroluje, jinak pořídí snímky.
## --shots="zezadu;nahoru;doprava;klopeni;brzda;visi;turbo;kabina" --out=dir --live=soubor
var s: Sim
var bad := 0
const H := 1.0 / 60.0

func ok(c: bool, t: String) -> void:
	print("  " if c else "CHYBA ", t)
	if not c: bad += 1

func fly(at: Vector3, d: Vector3, v: float) -> void:
	s.player.spawn(at, d, v)
	s.player.boost = 1.0
	s.seats[0].snap_cam()
	s.seats[0]._v0 = v

func _ready() -> void:
	var a: Dictionary = Game.args
	Game.args.erase("bot")
	var w := World.new()
	add_child(w)
	var cfg: Dictionary = {region = a.get("region", "eiger"), weather = a.get("weather", "polojasno"), sun_elev = float(a.get("sun", "38")), sun_az = 215.0, start = [0, 0, 1500, 20], plane = "p7",
		phases = [{t = "kill", text = "Boj", waves = [[{type = "scout", n = 1}]]}]}
	if DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = false
	await w.build(cfg)
	s = Sim.new()
	add_child(s)
	s.setup(w, cfg)
	s.set_process(false)
	s.mission.begin()
	while s.state != "play": s.advance(H)
	s.seats[0].dev = -9
	if DisplayServer.get_name() == "headless": _measure()
	elif a.has("live"):
		var done := 0
		while true:
			await get_tree().create_timer(0.2).timeout
			var l := FileAccess.get_file_as_string(a.live).split("\n", false) if FileAccess.file_exists(a.live) else PackedStringArray()
			if l.size() <= done: continue
			done += 1
			if l[done - 1] == "konec": break
			var b := a.duplicate()
			for r in l[done - 1].split(" ", false): b[r.get_slice("=", 0)] = r.get_slice("=", 1)
			await _shots(b)
			print("hotovo ", done)
	else: await _shots(a)
	get_tree().quit(1 if bad > 0 else 0)

func _in(pi := 0.0, ro := 0.0, ya := 0.0, th := 1.0, br := false, bo := false) -> void:
	var p := s.player
	p.in_pitch = pi
	p.in_roll = ro
	p.in_yaw = ya
	p.throttle = th
	p.in_brake = br
	p.in_boost = bo
	p.step(H)
	p.visual(H)

## Čas, za který se dráha letu otočí o 180°
func _half(id: String, v: float, brake := false) -> float:
	var p := s.player
	var st := p.stats
	p.stats = Planes.stats(id, {})
	var hi := s.world.region.h_min + s.world.region.h_rng + 900.0
	fly(Vector3(0, hi, 0), Vector3.RIGHT, v)
	p.global_transform.basis = p.global_transform.basis * Basis(Vector3.FORWARD, PI / 2.0) # zatáčka na křídle
	var t := 0.0
	while t < 20.0:
		_in(1.0, 0.0, 0.0, 0.0 if brake and t < 0.9 else 1.0, brake and t < 0.9)
		t += H
		if p.vel.x < 0.0 and absf(p.vel.z) < absf(p.vel.x) * 0.3 and (not brake or p.fwd().x < -0.9): break
	p.stats = st
	return t

func _measure() -> void:
	var p := s.player
	p.assist = 1
	var hi := s.world.region.h_min + s.world.region.h_rng + 900.0
	fly(Vector3(-11000, hi, 0), Vector3.RIGHT, 200.0)
	var top := 0.0
	for i in 60 * 20:
		_in()
		top = maxf(top, p.speed)
	fly(Vector3(-11000, hi, 0), Vector3.RIGHT, 260.0)
	var top2 := 0.0
	for i in 60 * 8:
		_in(0, 0, 0, 1, false, true)
		top2 = maxf(top2, p.speed)
	ok(top * 3.6 > 950.0 and top2 > top * 1.1, "rychlost %d km/h, s posílením %d km/h" % [int(top * 3.6), int(top2 * 3.6)])
	ok(p.vaz.fold > 0.95, "křídla složená při posílení %.2f" % p.vaz.fold)
	for v: float in [100.0, 200.0]:
		var t7 := _half("p7", v)
		var t1 := _half("p1", 100.0)
		ok(t7 < t1 * 0.75, "obrat o 180° z %d km/h za %.1f s (Kamzík z 360 km/h %.1f s, Rorýs %.1f s)" % [int(v * 3.6), t7, t1, _half("p6", maxf(v, 150.0))])
	ok(_half("p7", 200.0, true) < 3.0, "obrat s brzděním z 720 km/h za %.1f s" % _half("p7", 200.0, true))
	# celý výkrut
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 180.0)
	var ro := 0.0
	var t := 0.0
	while ro < TAU and t < 5.0:
		_in(0, 1, 0)
		ro += absf(p.omega.z) * H
		t += H
	ok(t < 1.6, "výkrut za %.2f s" % t)
	# zastavení a visení na místě
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 250.0)
	t = 0.0
	while p.speed > 4.0 and t < 15.0:
		_in(0, 0, 0, 0, true)
		t += H
	ok(t < 8.0, "zastavení z 900 km/h za %.1f s" % t)
	ok(p.vaz.brk > 0.9 and (p.vaz.tilt[0] > 1.2), "motory při brzdění natočené %.0f°" % rad_to_deg(p.vaz.tilt[0]))
	var y0 := p.global_position
	for i in 300: _in(0, 0, 0, 0, true)
	ok(p.global_position.distance_to(y0) < 14.0 and not p.stalled, "visení 5 s: posun %.1f m, rychlost %.1f m/s" % [p.global_position.distance_to(y0), p.speed])
	var f0 := p.fwd()
	t = 0.0
	while p.fwd().dot(f0) > -0.95 and t < 6.0:
		_in(0, 0, 1, 0, true)
		t += H
	ok(t < 3.0, "otočka na místě o 180° za %.1f s" % t)
	for i in 90: _in(0, 0, 0, 1, false, true)
	ok(p.speed > 60.0 and p.vel.normalized().dot(p.fwd()) > 0.95, "rozlet po otočce: %d km/h za 1,5 s" % int(p.speed * 3.6))
	# části reagují na směr
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 180.0)
	for i in 30: _in(1, 0, 0)
	var tip := p.model.find_child("Tail5", true, false) as Node3D
	var up := (p.global_transform.affine_inverse() * tip.global_position).y
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 180.0)
	for i in 30: _in(0, 0, 1)
	var rt := (p.global_transform.affine_inverse() * tip.global_position).x
	ok(up > 0.4 and rt > 0.3, "ocas: při přitažení nahoru %.2f m, při bočení doprava stranou %.2f m" % [up, rt])
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 180.0)
	for i in 20: _in(0, 1, 0)
	var l := (p.vaz._wing[0].transform.basis * Vector3.FORWARD).y
	var r := (p.vaz._wing[1].transform.basis * Vector3.FORWARD).y
	ok(l > 0.2 and r < -0.2, "klonění doprava: levé křídlo %.2f, pravé %.2f" % [l, r])
	# hlaveň míří na cíl mimo osu
	var e := s.enemies[0] as Aircraft
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 200.0)
	e.spawn(p.global_position + Vector3(700, 0, 70), Vector3.RIGHT, 110.0)
	var hp := e.hp
	for i in 50:
		s.seats[0].fire_guns(true, H)
		p.visual(H)
		p.global_position += p.vel * H
		e.global_position += e.vel * H
		s.combat.step(H)
	ok(e.hp < hp or e.dead, "laser na cíl %.0f° mimo osu: stav %.0f z %.0f, natočení hlavně %.1f°" % [rad_to_deg(atan(0.1)), e.hp, hp, rad_to_deg(p.vaz._aim.x)])
	s.combat.clear()
	# divoké řízení: nic se nerozletí
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 200.0)
	var gm := 0.0
	var wild := true
	for i in 60 * 60:
		if i % 25 == 0: _c = [rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf(), rng.randf() < 0.25, rng.randf() < 0.3]
		_in(_c[0], _c[1], _c[2], _c[3], _c[4], _c[5])
		p.global_position.y = maxf(p.global_position.y, hi)
		gm = maxf(gm, absf(p.g_load))
		wild = wild and p.global_position.is_finite() and p.vaz.s.length() < 3.5 and p.speed < 520.0
	ok(wild and gm < 45.0, "minuta divokého řízení, nejvyšší násobek %.0f g" % gm)
	print("VÝSLEDEK ", "v pořádku" if bad == 0 else "chyb: %d" % bad)
var _c := []

func _shots(a: Dictionary) -> void:
	var p := s.player
	var st := s.seats[0]
	var x0 := String(a.get("at", "-3000,3000,90")).split_floats(",")
	st.hud.visible = a.has("hud")
	for n: String in String(a.get("shots", "zezadu")).split(";"):
		var at := Vector3(x0[0], 0, x0[1])
		var hd := deg_to_rad(x0[2])
		var d := Vector3(sin(hd), 0, -cos(hd))
		at.y = s.world.region.obstacle(at.x, at.z) + float(a.get("agl", "700"))
		fly(at, d, {"visi": 3.0, "brzda": 190.0, "turbo": 330.0}.get(n, 190.0))
		st.cam_mode = 1 if n == "kabina" else 0
		var m := int(a.get("k", "26"))
		for i in m:
			RenderingServer.render_loop_enabled = i > m - 7
			var c: Array = {"nahoru": [1, 0, 0, 1, false, false], "doprava": [0.75, 0.25, 1, 0.8, false, false], "klopeni": [0.1, 1, 0, 0.8, false, false], "brzda": [0.35, 0, 0, 0, true, false],
				"visi": [0, 0, 0.8, 0.2, true, false], "turbo": [0, 0, 0, 1, false, true]}.get(n, [0, 0, 0, 0.7, false, false])
			_in(c[0], c[1], c[2], c[3], c[4], c[5])
			s.time += H
			s.render(H)
			if a.has("cam"):
				# --cam=x,y,z pohled z místa vůči letounu, svislice podle světa
				var o := String(a.cam).split_floats(",")
				var b := p.global_transform.basis
				var from := p.global_position + b * Vector3(o[0], o[1], o[2])
				st.cam.global_transform = Transform3D(Basis.looking_at(p.global_position + b * Vector3(0, 0, 0.6) - from, b.y), from)
				st.cam.fov = float(a.get("fov", "46"))
			if RenderingServer.render_loop_enabled: await RenderingServer.frame_post_draw
			else: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/v_%s%s.png" % [a.get("out", "/tmp"), n, a.get("tag", "")])
		print("snímek ", n)
