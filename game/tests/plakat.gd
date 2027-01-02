extends Node
## Obrázky pro Steam přímo ze hry: letadlo nad krajinou, kamera volně kolem něj.
## --plane=p3 --region=geiranger --weather=protrhané --zabery="jméno,poměr šířky,poměr výšky,pohled,kurz k pohledu,náklon,sklon,odstup,výška kamery,zorný úhel,posun x,posun y;..." --out=
func _ready() -> void:
	var a := Game.args
	Game.save.plane = a.get("plane", "p3")
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	Game.args.mission = ""
	app.start(Missions.free_flight(a.get("region", "geiranger"), a.get("weather", "protrhané"), float(a.get("slunce", "24")), float(a.get("az", "200")), 0, a.has("noc")))
	while app.sim == null or app.loading != null: await get_tree().process_frame
	var s: Sim = app.sim
	s.set_process(false)
	for i in 3000:
		if s.state != "intro": break
		s._process(1.0 / 60.0)
		await get_tree().process_frame
	var w := s.world
	var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://rybareni/dno/vody.json"))[w.region.id][0]
	var o := Vector3(float(a.get("x", str(v.spot[0]))), 0, float(a.get("z", str(v.spot[1]))))
	o.y = w.region.water_level(o.x, o.z) + float(a.get("agl", "45"))
	for i in 30: s._process(1.0 / 60.0)
	var p := s.player
	var h := s.seats[0].hud
	h.hidden_ = true
	# přisvícení od kamery, jinak je letadlo v protisvětle jen obrys; vrtule stojí, aby byl vidět kužel a listy
	var sv := OmniLight3D.new()
	sv.light_color = Color(1.0, 0.95, 0.88)
	sv.omni_range = 70.0
	sv.omni_attenuation = 0.4
	sv.light_energy = float(a.get("prisvit", "9"))
	sv.light_specular = 0.25
	add_child(sv)
	for z: String in String(a.zabery).split(";"):
		var q := z.split(",")
		var f := func(i: int) -> float: return float(q[i])
		var poh: float = deg_to_rad(f.call(3)) # azimut pohledu kamery
		var dop := Vector3(sin(poh), 0, -cos(poh))
		p.global_transform = Transform3D(Basis(Vector3.UP, -(poh + deg_to_rad(f.call(4)))) * Basis(Vector3.RIGHT, deg_to_rad(f.call(6))) * Basis(Vector3.BACK, deg_to_rad(f.call(5))), o)
		p.throttle = 0.9
		var c := s.cam
		c.fov = f.call(9)
		c.global_position = o - dop * f.call(7) + Vector3(0, f.call(8), 0)
		c.look_at(o)
		sv.global_position = c.global_position + c.global_basis * Vector3(-5.0, 5.0, 0.0)
		# posun letadla v obraze jako podíl výšky okna
		var t: float = 2.0 * tan(deg_to_rad(c.fov) * 0.5) * f.call(7)
		c.global_position += c.global_basis * Vector3(-f.call(10) * t, f.call(11) * t, 0)
		for i in 40: w.update(c.global_position, 0.05)
		s.seats[0]._in_cloud(0.0)
		h.set_process(false)
		h.visible = false
		for n: Node in h.get_children(): if n is CanvasItem: n.visible = false
		for n in p.props: n.visible = true
		for n: MeshInstance3D in p.model.find_children("*", "MeshInstance3D", true, false):
			if n.mesh is QuadMesh and n.material_override is ShaderMaterial and (n.material_override as ShaderMaterial).shader == Aircraft._disc_sh: n.visible = false
		RenderingServer.render_loop_enabled = true
		for i in 5:
			w.update(c.global_position, 0.02)
			await RenderingServer.frame_post_draw
		# výřez uprostřed v požadovaném poměru stran; okno za běhu velikost spolehlivě nemění
		var im := get_viewport().get_texture().get_image()
		var ve := Vector2(im.get_size())
		var vr := Vector2(float(q[1]), float(q[2]))
		vr *= minf(ve.x / vr.x, ve.y / vr.y)
		im.get_region(Rect2i(Vector2i((ve - vr) * 0.5), Vector2i(vr))).save_png("%s/plakat_%s.png" % [a.get("out", "/tmp"), q[0]])
		RenderingServer.render_loop_enabled = false
		print("snímek ", q[0], " ", Time.get_ticks_msec())
	get_tree().quit()
