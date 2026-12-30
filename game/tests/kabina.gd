extends Node
## Snímky letadla z kabiny a zvenku, čas mezi nimi stojí: --plane=p8 --region=hallstatt --weather=jasno [--noc] --pohledy=1,0 --out= --tag=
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
	for m: String in String(a.get("pohledy", "1,0")).split(","):
		s.cam_mode = int(m)
		for i in 40: s._process(1.0 / 60.0)
		RenderingServer.render_loop_enabled = true
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s%s_%s.png" % [a.get("out", "/tmp"), a.get("tag", ""), a.get("plane", "p8"), m])
		RenderingServer.render_loop_enabled = false
		print("letoun celý ", not s.player.dead, ", kamera ", snappedf(s.cam.global_position.distance_to(s.player.global_position), 0.1), " m od něj")
		print("snímek ", m, " ", Time.get_ticks_msec())
	get_tree().quit()
