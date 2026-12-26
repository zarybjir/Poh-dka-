extends Node3D
## Poškození letadel bez krajiny: --m=aircraft/mb5,enemies/e1 --out=soubor.png
func _ready() -> void:
	var a: Dictionary = Game.args
	var s := Sim.new()
	s.world = World.new()
	s.world.region = Region.new()
	s.world.common = {t_noise = World.noise_tex(), cloud_a = Vector4(0, 0, 0, 0), sun_dir = Vector3(0.5, 0.74, 0.43)}
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.42, 0.52, 0.66)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.7, 0.8, 1.0)
	e.environment.ambient_light_energy = 0.7
	e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 130, 0)
	sun.light_energy = 3.0
	add_child(sun)
	var list := String(a.get("m", "aircraft/mb5,aircraft/trojan,enemies/e1,enemies/e2")).split(",")
	seed(int(a.get("seed", "3")))
	for i in list.size():
		var h := Node3D.new()
		add_child(h)
		var g: Node3D = (load("res://models/%s.glb" % list[i]) as PackedScene).instantiate()
		h.add_child(g)
		h.position = Vector3(20000 + (i % 2) * 14.5 - 7.25, 1640 - (i / 2) * 9.0, 0)
		h.rotation = Vector3(0.45, 2.5 if i % 2 else -0.6, 0.25 if i % 2 else -0.25)
		Mats.convert(g, s.world, {})
		var k := Skody.new()
		k.setup(s, h, g, list[i])
		print(list[i], " bodů ", k._pt[0].size() if not k._pt.is_empty() else -1)
		for j in 10: k.hit(4.0 + randf() * 6.0, h.global_position + Vector3(randf_range(-4, 4), 2, randf_range(-3, 3)), null, 1.0)
		k.hit(24.0, h.global_position + Vector3(1.5, 2, 2), null, 1.0)
		if i % 4 != 2: k.lose(["R", "L", "F", "F"][i % 4], false)
		if i % 4 == 3: k.lose("R", false)
		for m in k.mats: m.set_shader_parameter("soot", 0.35)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(20000, 1636, float(a.get("d", "26")))
	cam.fov = 42.0
	cam.make_current()
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.out)
	get_tree().quit()
