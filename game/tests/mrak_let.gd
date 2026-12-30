extends Node
## Klid letadla v obraze při letu mrakem a mimo něj, bez grafiky: --plane=p8 --region=hallstatt --weather=kupy
## --snimky=N uloží N po sobě jdoucích snímků v mraku. --out= --tag=
## Vypíše, o kolik bodů (obraz 1920 × 1200) se letadlo mezi snímky zachvěje proti plynulému pohybu.
func _ready() -> void:
	var a := Game.args
	Game.save.plane = a.get("plane", "p8")
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	Game.args.mission = ""
	if a.has("snimky"): RenderingServer.render_loop_enabled = false
	app.start(Missions.free_flight(a.get("region", "hallstatt"), a.get("weather", "kupy"), 30.0, 160.0, 0))
	while app.sim == null or app.loading != null: await get_tree().process_frame
	var s: Sim = app.sim
	s.set_process(false)
	if a.has("snimky"): RenderingServer.render_loop_enabled = false
	while s.state == "intro":
		s._process(1.0 / 60.0)
		await get_tree().process_frame
	s.cam_mode = int(a.get("pohled", "0"))
	var p := s.player
	var m := s.world.mrak
	var nej := 0.0
	for misto: String in (["mimo", "mrak"] if not a.has("snimky") else ["mrak"]):
		var at := Vector3(0, m.base + m.thick * float(a.get("vyska", "0.35")) if misto == "mrak" else m.base + m.thick + 600.0, 0)
		var smer := Vector3(1, 0, 0)
		if misto == "mrak":
			# nejhustší přímka: mraky mívají do kilometru
			var best := -1.0
			for i in 3000:
				var q := Vector3(randf_range(-9000, 9000), at.y, randf_range(-9000, 9000))
				var d := 0.0
				for j in 6: d += m.density(q + Vector3(j * 200.0, 0, 0))
				if d > best and s.world.region.obstacle(q.x + 600.0, q.z) < q.y - 300.0:
					best = d
					at = q
		p.spawn(at, smer, float(p.stats.vmax) * float(a.get("v", "0.8")))
		s.seats[0]._cam_rot = p.global_transform.basis.get_rotation_quaternion()
		var body: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
		var hust := 0.0
		var W := float(p.stats.get("span", 10.0)) * 0.5
		var n := int(a.get("n", "240"))
		for i in n + 60:
			s._process(1.0 / 60.0)
			if i < 60: continue
			hust += p.mist
			var k := 0
			for o: Vector3 in [Vector3.ZERO, Vector3(-W, 0, 0), Vector3(W, 0, 0)]:
				var l := s.cam.global_transform.affine_inverse() * (p.global_transform * o)
				body[k].append(Vector2(l.x, -l.y) / -l.z * 600.0 / tan(deg_to_rad(s.cam.fov) * 0.5))
				k += 1
		# odchylka od klouzavého průměru sedmi snímků: co je rychlejší, vypadá jako poskakování
		var r := []
		var pomalu := []
		for b in body:
			var e := 0.0
			var mx := 0.0
			for i in range(3, b.size() - 3):
				var c := Vector2.ZERO
				for j in range(-3, 4): c += b[i + j]
				var d := (b[i] - c / 7.0).length()
				e += d * d
				mx = maxf(mx, d)
			# pomalejší houpání: odchylka od průměru jedné sekundy
			var e2 := 0.0
			for i in range(30, b.size() - 30):
				var c := Vector2.ZERO
				for j in range(-30, 31): c += b[i + j]
				e2 += (b[i] - c / 61.0).length_squared()
			pomalu.append("%.1f" % sqrt(e2 / (b.size() - 60)))
			r.append("%.2f/%.2f" % [sqrt(e / (b.size() - 6)), mx])
			if misto == "mrak": nej = maxf(nej, sqrt(e / (b.size() - 6)))
		if a.has("snimky") and misto == "mrak":
			for i in int(a.snimky) + 8:
				RenderingServer.render_loop_enabled = true
				s._process(1.0 / 60.0)
				await RenderingServer.frame_post_draw
				if i >= 8: get_viewport().get_texture().get_image().save_png("%s/%s%02d.png" % [a.get("out", "/tmp"), a.get("tag", "ml"), i - 8])
		if p.dead: print("CHYBA letadlo narazilo")
		print("%s %s: hustota %.2f, rychlost %.0f km/h, chvění trup, levé, pravé křídlo (střední/největší v bodech) %s, houpání %s" % [a.get("plane", "p8"), misto, hust / n, p.speed * 3.6, r, pomalu])
	print("MRAK_LET chyb ", 1 if nej > 0.6 else 0)
	get_tree().quit(1 if nej > 0.6 else 0)
