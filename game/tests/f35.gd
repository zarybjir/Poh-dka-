extends Node3D
## F-35B: rychlost, obratnost, vis, svislý start a přistání, pohyb částí. --headless měří a kontroluje, jinak pořídí snímky.
## --shots="zezadu;doprava;brzda;visi;turbo;kabina;start" --out=dir --live=soubor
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
	var cfg: Dictionary = {region = a.get("region", "hallstatt"), weather = a.get("weather", "polojasno"), sun_elev = float(a.get("sun", "38")), sun_az = 215.0, start = [0, 0, 1500, 20], plane = "p8",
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
func _half(id: String, v: float) -> float:
	var p := s.player
	var st := p.stats
	p.stats = Planes.stats(id, {})
	var x := p.sto
	if id != "p8": p.sto = null
	fly(Vector3(0, _hi(), 0), Vector3.RIGHT, v)
	p.global_transform.basis = p.global_transform.basis * Basis(Vector3.FORWARD, PI / 2.0)
	var t := 0.0
	while t < 20.0:
		_in(1.0)
		t += H
		if p.vel.x < 0.0 and absf(p.vel.z) < absf(p.vel.x) * 0.3: break
	p.stats = st
	p.sto = x
	return t

func _hi() -> float: return s.world.region.h_min + s.world.region.h_rng + 900.0

func _measure() -> void:
	var p := s.player
	p.assist = 1
	var g := p.gear
	var hi := _hi()
	fly(Vector3(-11000, hi, 0), Vector3.RIGHT, 220.0)
	var top := 0.0
	for i in 60 * 30:
		_in()
		top = maxf(top, p.speed)
	ok(p.sto.open < 0.01, "kryty při rychlém letu zavřené")
	fly(Vector3(-11000, hi, 0), Vector3.RIGHT, 300.0)
	var top2 := 0.0
	for i in 60 * 10:
		_in(0, 0, 0, 1, false, true)
		top2 = maxf(top2, p.speed)
	ok(top * 3.6 > 1050.0 and top2 > top * 1.1, "rychlost %d km/h, s posílením %d km/h" % [int(top * 3.6), int(top2 * 3.6)])
	var t8 := _half("p8", 160.0)
	var t5 := _half("p5", 160.0)
	var t7 := _half("p7", 160.0)
	ok(t8 < t5 and t8 > t7, "obrat o 180° z 576 km/h: Poštolka %.1f s, Blesk %.1f s, Vážka %.1f s" % [t8, t5, t7])
	# z plné rychlosti do visu
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 250.0)
	var t := 0.0
	var y0 := p.global_position.y
	while not p.vis and t < 25.0:
		_in(0, 0, 0, 0, true)
		t += H
	ok(p.vis and t < 16.0, "z 900 km/h do visu za %.1f s, ztráta výšky %.0f m" % [t, y0 - p.global_position.y])
	for i in 180: _in(0, 0, 0, 0)
	var at := p.global_position
	for i in 300: _in(0, 0, 0, 0)
	ok(p.vis and p.global_position.distance_to(at) < 6.0, "vis 5 s bez řízení: posun %.1f m" % p.global_position.distance_to(at))
	var noz := p.model.find_child("Noz3", true, false) as Node3D
	var d := p.global_transform.basis.inverse() * noz.global_transform.basis.z.normalized()
	ok(d.y < -0.9, "tryska míří dolů (%.2f)" % d.y)
	var lid := p.model.find_child("FanDoor", true, false) as Node3D
	ok((p.global_transform.basis.inverse() * -lid.global_transform.basis.z).y > 0.7, "kryt ventilátoru otevřený")
	at = p.global_position
	for i in 180: _in(1, 0, 0, 0)
	var up := p.global_position.y - at.y
	at = p.global_position
	for i in 180: _in(0, 1, 0, 0)
	var rt := (p.global_position - at).dot(p.global_transform.basis.x)
	var f0 := p.fwd()
	t = 0.0
	while p.fwd().dot(f0) > -0.95 and t < 9.0:
		_in(0, 0, 1, 0)
		t += H
	ok(up > 18.0 and rt > 20.0 and t < 4.5, "ve visu za 3 s nahoru %.0f m, doprava %.0f m, otočka %.1f s" % [up, rt, t])
	at = p.global_position
	for i in 240: _in(0, 0, 0, 0.3)
	ok(p.vis and p.speed > 7.0 and p.speed < 16.0, "pomalý let vpřed při třetinovém tahu: %.0f km/h" % (p.speed * 3.6))
	at = p.global_position
	var low := 0.0
	t = 0.0
	while (p.speed < 90.0 or p.sto.open > 0.0) and t < 20.0:
		_in(0, 0, 0, 1)
		low = minf(low, p.global_position.y - at.y)
		t += H
	ok(not p.vis and t < 9.0 and low > -25.0 and not p.stalled, "přechod do letu na 324 km/h za %.1f s, propad %.0f m" % [t, -low])
	fly(p.global_position, Vector3.RIGHT, 3.0)
	p.sto.open = 1.0
	at = p.global_position
	low = 0.0
	for i in 240:
		_in(0, 0, 0, 1, false, true)
		low = minf(low, p.global_position.y - at.y)
	ok(low > -30.0 and p.speed > 100.0, "odlet z místa s posílením: %d km/h za 4 s, propad %.0f m" % [int(p.speed * 3.6), -low])
	# pomalý let bez brzdy: ventilátor zabrání pádu
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 100.0)
	at = p.global_position
	low = 0.0
	for i in 60 * 40:
		_in(clampf(-p.vel.y * 0.06, -0.3, 0.6), 0, 0, 0.0) # drží výšku
		low = minf(low, p.global_position.y - at.y)
	ok(not p.stalled and p.sto.open > 0.95, "ubraný tah: %d km/h, propad %.0f m, bez pádu" % [int(p.speed * 3.6), -low])
	# nad terénem mimo dráhu zůstane kousek nad zemí
	var q := Vector2(2400, 5200)
	fly(Vector3(q.x, s.world.region.obstacle(q.x, q.y) + 60.0, q.y), Vector3.RIGHT, 1.0)
	p.sto.open = 1.0
	p.vis = true
	var hp := p.hp
	for i in 60 * 14: _step(-1)
	var agl := p.global_position.y - s.world.region.obstacle(p.global_position.x, p.global_position.z)
	ok(not p.dead and p.hp >= hp and agl > 3.0 and agl < 12.0, "klesání nad terénem se zastaví %.1f m nad zemí" % agl)
	# svislé přistání a svislý start
	var f: Field = s.world.fields[0]
	var top_ := f.pos + Vector3(0, 60, 0)
	fly(top_, f.dir, 2.0)
	g.reset()
	g.ext = 0.0
	g.want = false
	g._air = 10.0
	p.sto.open = 1.0
	p.vis = true
	t = 0.0
	while g.field == null and t < 40.0 and not p.dead:
		_step(-1.0 if t > 2.0 else 0.0)
		t += H
	ok(g.field != null and not p.dead and not p.vis, "svislé přistání za %.0f s, dosednutí %.1f m/s, hodnocení %s" % [t, float(g.last.get("sink", -1)), g.last.get("grade", "")])
	for i in 60 * 3: _step(0)
	ok(p.speed < 0.5 and p.hp >= hp, "po dosednutí stojí")
	for i in 60 * 2: _step(0, true)
	ok(p.sto.open > 0.95 and g.field != null, "brzda na zemi otevře kryty")
	t = 0.0
	while p.global_position.y < f.pos.y + 50.0 and t < 20.0:
		_step(1, t < 1.0)
		t += H
	ok(t < 10.0 and not p.dead and p.vis, "svislý start do 50 m za %.1f s" % t)
	for i in 240: _in(0.1, 0, 0, 1)
	ok(p.speed > 60.0 and g.ext < 0.01, "po startu %d km/h, podvozek zasunutý" % int(p.speed * 3.6))
	# běžný start z dráhy
	g.place(f)
	p.spawn(p.global_position, p.fwd(), 0.0)
	g.place(f)
	t = 0.0
	while g.field and t < 40.0:
		_step(0.6 if p.speed > 56.0 else 0.0, false, 1.0)
		t += H
	ok(t < 20.0 and not p.dead, "vzlet z dráhy za %.1f s při %d km/h" % [t, int(p.speed * 3.6)])
	# loď
	# záznam letu si vis pamatuje
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	fly(Vector3(0, hi, 0), Vector3.RIGHT, 200.0)
	var gm := 0.0
	var wild := true
	for i in 60 * 60:
		if i % 25 == 0: _c = [rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf(), rng.randf() < 0.45, rng.randf() < 0.2]
		_in(_c[0], _c[1], _c[2], _c[3], _c[4], _c[5])
		p.global_position.y = maxf(p.global_position.y, hi)
		gm = maxf(gm, absf(p.g_load))
		wild = wild and p.global_position.is_finite() and p.speed < 560.0 and p.global_transform.basis.is_finite()
	ok(wild and gm < 24.0, "minuta divokého řízení, nejvyšší násobek %.0f g" % gm)
	print("VÝSLEDEK ", "v pořádku" if bad == 0 else "chyb: %d" % bad)

## Krok i s podvozkem a nárazy do země
func _step(pi: float, br := false, th := 0.0) -> void:
	var p0 := s.player.global_position
	_in(pi, 0, 0, th, br)
	s.seats[0].tick(H, p0)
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
		fly(at, d, {"visi": 3.0, "start": 1.0, "brzda": 85.0, "turbo": 330.0}.get(n, 190.0))
		s.player.sto.open = 1.0 if n in ["visi", "start"] else 0.0
		if n == "start": s.player.gear.place(s.world.fields[0])
		st.cam_mode = 1 if n == "kabina" else 0
		var m := int(a.get("k", "26"))
		for i in m:
			RenderingServer.render_loop_enabled = i > m - 7
			var c: Array = {"doprava": [0.6, 0.35, 0.2, 0.8, false, false], "brzda": [0.1, 0, 0, 0, true, false], "visi": [0, 0, 0, 0, true, false], "start": [0, 0, 0, 0, true, false], "turbo": [0, 0, 0, 1, false, true]}.get(n, [0, 0, 0, 0.7, false, false])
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
