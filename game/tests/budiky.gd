extends Node3D
## Kabiny všech letadel s budíky bez krajiny: --out=soubor.png
func _ready() -> void:
	if Game.args.has("ft"): Game.opt.units = 1
	var cont := GridContainer.new()
	cont.columns = 2
	add_child(cont)
	var n := 0
	for pl: Dictionary in Planes.PLAYER:
		if Game.args.get("id", pl.id) != pl.id: continue
		var c := SubViewportContainer.new()
		var v := SubViewport.new()
		v.size = Vector2i(1920, 1200) if Game.args.has("id") else Vector2i(960, 600)
		v.own_world_3d = true
		v.msaa_3d = Viewport.MSAA_4X
		c.add_child(v)
		cont.add_child(c)
		var e := WorldEnvironment.new()
		e.environment = Environment.new()
		e.environment.background_mode = Environment.BG_COLOR
		e.environment.background_color = Color(0.4, 0.5, 0.6)
		e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.environment.ambient_light_color = Color.WHITE
		e.environment.ambient_light_energy = 1.2
		v.add_child(e)
		var s := Sim.new()
		s.world = World.new()
		s.world.region = Region.new()
		s.time = 754.0
		var q := Seat.new()
		q.sim = s
		s.seats.append(q)
		q.missiles_max = 4
		q.missiles_left = 3
		q.heat = 0.4
		var a := Aircraft.new()
		a.sim = s
		a.stats = Planes.stats(pl.id, {})
		a.speed = a.stats.vmax * 0.85
		a.vel = Vector3(0, 12, 0)
		a.g_load = 3.2
		a.throttle = 0.8
		a.hp = 82.0
		a.boost = 0.65
		a.model = (load(a.stats.model) as PackedScene).instantiate()
		a.add_child(a.model)
		a.rotation = Vector3(0.14, -0.7, -0.35)
		a.position = Vector3(20000, 1640, 0)
		v.add_child(a)
		a.set_process(false)
		a.set_physics_process(false)
		Mats.convert(a.model, null, {})
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-50, 150, 0)
		sun.light_energy = 2.0
		v.add_child(sun)
		var g := Gauges.new()
		a.model.add_child(g)
		g.setup(q, a)
		var cam := Camera3D.new()
		cam.near = 0.06
		cam.fov = 62.0
		a.add_child(cam)
		cam.position = (a.model.find_child("CockpitCam", true, false) as Node3D).position + (a.stats.get("eye", Vector3.ZERO) as Vector3)
		cam.rotation.x = -deg_to_rad(a.stats.tilt)
		if Game.args.has("oko"): # zkouška polohy očí: výška:vzad:sklon
			var ok: PackedStringArray = Game.args.oko.split(":")
			cam.position = (a.model.find_child("CockpitCam", true, false) as Node3D).position + Vector3(0, float(ok[0]), float(ok[1]))
			cam.rotation.x = -deg_to_rad(float(ok[2]))
		# směr letu, tedy místo záměrného kříže
		var b := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.12
		bm.height = 0.24
		b.mesh = bm
		a.add_child(b)
		b.position = cam.position + Vector3(0, 0, -20)
		if Game.args.has("zblizka"): cam.fov = 26.0; cam.rotation.x -= 0.28
		g.update(0.1)
		g.cockpit(true)
		if Game.args.has("vlevo"): cam.rotation.y = 1.5
		for m: MeshInstance3D in a.model.find_children("Prop*", "MeshInstance3D", true, false): m.visible = false
		n += 1
	for i in 8: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Game.args.out)
	print("budíky hotovo ", n)
	get_tree().quit()
