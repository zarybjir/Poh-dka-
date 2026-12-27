extends Node3D
## Klid obrazu při rychlém letu: řada po sobě jdoucích snímků u mraků.
## --zatacka=40 otáčení ve stupních za sekundu
## --speed=700 --n=10 --at=x,z,směr --alt=m --out=dir --tag=   [--bezp] bez vlastních vektorů pohybu mraků
func _ready() -> void:
	var a: Dictionary = Game.args
	Game.args.erase("bot")
	var w := World.new()
	add_child(w)
	var cfg: Dictionary = {region = a.get("region", "eiger"), weather = a.get("weather", "polojasno"), sun_elev = 38.0, sun_az = 215.0, start = [0, 0, 1500, 20], plane = "p6", phases = [{t = "free"}]}
	RenderingServer.render_loop_enabled = false
	await w.build(cfg)
	var s := Sim.new()
	add_child(s)
	s.setup(w, cfg)
	s.set_process(false)
	s.mission.begin()
	while s.state != "play": s.advance(1.0 / 60.0)
	s.seats[0].dev = -9
	s.seats[0].hud.visible = false
	if a.has("live"):
		# --live=soubor: každý řádek jsou parametry dalšího běhu, "konec" ukončí
		var done := 0
		while true:
			await get_tree().create_timer(0.2).timeout
			var l := FileAccess.get_file_as_string(a.live).split("\n", false) if FileAccess.file_exists(a.live) else PackedStringArray()
			if l.size() <= done: continue
			done += 1
			if l[done - 1] == "konec": break
			var b := a.duplicate()
			for r in l[done - 1].split(" ", false): b[r.get_slice("=", 0).trim_prefix("--")] = r.get_slice("=", 1)
			if b.has("shader"): w.clouds.reload_source("res://shaders")
			await _run(w, s, b)
			print("hotovo ", done)
	else: await _run(w, s, a)
	get_tree().quit()

func _run(w: World, s: Sim, a: Dictionary) -> void:
	var vp := get_viewport()
	if a.has("fsr"):
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		vp.scaling_3d_scale = float(a.fsr)
	var q := String(a.get("at", "-9000,3000,90")).split_floats(",")
	var d := Vector3(sin(deg_to_rad(q[2])), float(a.get("climb", "0")), -cos(deg_to_rad(q[2]))).normalized()
	var v := float(a.get("speed", "700"))
	var at := Vector3(q[0], w.weather.base + float(a.get("alt", "-300")), q[1])
	var st := s.seats[0]
	if "vektory" in w.clouds: w.clouds.vektory = 0 if a.has("bezp") else int(a.get("vek", "15"))
	var p := s.player
	p.spawn(at, d, v)
	st.snap_cam()
	st._v0 = v
	print("výška mraků ", w.weather.base, " tloušťka ", w.weather.thick)
	var n := int(a.get("n", "8"))
	var pre := int(a.get("pre", "14"))
	# kamera a záběr se ustálí bez kreslení, každý běh pak začíná stejně
	w.cloud_off = Vector2.ZERO
	w.wtime = 0.0
	st.time = 0.0
	p.in_boost = a.has("turbo")
	p.boost = 1.0
	for i in 150:
		p.spawn(at, d, v)
		s.render(1.0 / 60.0)
	var zat := deg_to_rad(float(a.get("zatacka", "0"))) / 60.0 # otáčení ve stupních za sekundu
	var pos := at
	for i in pre + n:
		RenderingServer.render_loop_enabled = i >= 1
		var dd := d.rotated(Vector3.UP, -zat * i)
		p.spawn(pos, dd, v)
		pos += dd * v / 60.0
		if a.has("turbo"):
			p.in_boost = true
			p.boost = 1.0 if a.turbo == "plné" else (0.0 if i % 2 == 0 else 0.0005)
		s.render(1.0 / 60.0)
		w.update(st.cam.global_position, 1.0 / 60.0)
		if RenderingServer.render_loop_enabled:
			await RenderingServer.frame_post_draw
			if i >= pre: vp.get_texture().get_image().save_png("%s/m%s_%02d.png" % [a.get("out", "/tmp"), a.get("tag", ""), i - pre])
