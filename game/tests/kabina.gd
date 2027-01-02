extends Node
## Snímky letadla z kabiny a zvenku, čas mezi nimi stojí: --plane=p8 --region=hallstatt --weather=jasno [--noc] [--nad=30 --smer=20] [--u_lodi=0,60,12,60] --pohledy=1,0 --out= --tag=
func _ready() -> void:
	var a := Game.args
	Game.save.plane = a.get("plane", "p8")
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	Game.args.mission = "" # bez čekání na obrazovce před letem a s krátkým úvodem
	app.start(Missions.free_flight(a.get("region", "hallstatt"), a.get("weather", "jasno"), 30.0, float(a.get("az", "160")), 0, a.has("noc")))
	while app.sim == null or app.loading != null: await get_tree().process_frame
	var s: Sim = app.sim
	s.set_process(false)
	for i in 3000: # krok hry i s kamerou
		if s.state != "intro": break
		s._process(1.0 / 60.0)
		await get_tree().process_frame # úvod letu ukončuje app
	print("načteno ", Time.get_ticks_msec())
	if a.has("nad"): # nízko nad vodou: --nad=výška
		var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://rybareni/dno/vody.json"))[a.get("region", "hallstatt")][0]
		var o := Vector3(v.spot[0], 0, v.spot[1])
		o.y = s.world.region.water_level(o.x, o.z) + float(a.nad)
		s.player.spawn(o, World.sun_from(0.0, float(a.get("smer", "20"))), float(s.player.stats.vmax) * 0.45)
		s.seats[0]._cam_rot = s.player.global_transform.basis.get_rotation_quaternion()
	for m: String in String(a.get("pohledy", "1,0")).split(","):
		s.cam_mode = int(m)
		for i in 40: s._process(1.0 / 60.0)
		if a.has("u_lodi"): # --u_lodi=pořadí,odstup,výška,otočení: kamera stojí u lodi, kvůli tříšti a brázdě
			var q := String(a.u_lodi).split_floats(",")
			var wo := s.world
			var bs: Array = wo.props.boats if not wo.region.city else wo.city.things.boats
			bs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.look) > float(y.look))
			var n: Node3D = bs[int(q[0])].n
			RenderingServer.render_loop_enabled = true
			for i in 14:
				var ya := n.global_rotation.y + deg_to_rad(q[3])
				s.cam.global_position = n.global_position + Vector3(sin(ya) * q[1], q[2], cos(ya) * q[1])
				s.cam.look_at(n.global_position + Vector3(0, 4, 0))
				wo.update(s.cam.global_position, 0.2)
				s.fx.step(0.2)
				await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = true
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s%s_%s.png" % [a.get("out", "/tmp"), a.get("tag", ""), a.get("plane", "p8"), m])
		RenderingServer.render_loop_enabled = false
		print("letoun celý ", not s.player.dead, ", kamera ", snappedf(s.cam.global_position.distance_to(s.player.global_position), 0.1), " m od něj")
		print("snímek ", m, " ", Time.get_ticks_msec())
	get_tree().quit()
