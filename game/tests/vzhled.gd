extends Node3D
func _ready() -> void:
	var st: Dictionary = Styly.S[OS.get_environment("STYL") if OS.has_environment("STYL") else "les"]
	var we := WorldEnvironment.new(); we.environment = Styly.environment(st); add_child(we); add_child(Styly.sun(st))
	var t := Teren.new(); t.styl = st
	var rect := func(x, z, w, d, h, ty := 0):
		for i in w:
			for j in d: t.cells[Vector2i(x + i, z + j)] = [float(h), ty]
	rect.call(-8, -3, 14, 6, 0); rect.call(-8, -1, 14, 2, 0, 1); rect.call(2, -3, 4, 2, 1); rect.call(4, -3, 2, 2, 2); rect.call(9, -3, 8, 6, 1); rect.call(9, 0, 8, 2, 1, 1); rect.call(-3, 1, 2, 2, 0, 2)
	for i in 3:
		for j in 6: t.holes[Vector2i(6 + i, j - 3)] = -1.0
	var t0 := Time.get_ticks_msec(); add_child(t); t.build(); print("terén ms ", Time.get_ticks_msec() - t0)
	var m := Malba.new(); add_child(m); m.setup(Rect2(t.bounds)); m.splash(Vector3(-2, 0, 0), 9.0, 1000.0)
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(3.8, 40); pm.subdivide_depth = 60; pm.subdivide_width = 6; w.mesh = pm; w.position = Vector3(7.5, -.75, 0)
	var wm := ShaderMaterial.new(); wm.shader = preload("res://shaders/voda.gdshader"); w.material_override = wm; add_child(w)
	var k := Kamera.new(); add_child(k); k.jump_to(Vector3(2, 0, 0)); k.current = true
	var cl := CanvasLayer.new(); var cr := ColorRect.new(); cr.set_anchors_preset(Control.PRESET_FULL_RECT); var cm := ShaderMaterial.new(); cm.shader = preload("res://shaders/papir.gdshader"); cm.set_shader_parameter("papir", Mats.tex("papir")); cr.material = cm; cl.add_child(cr); add_child(cl)
	for i in 5: 
		var s := MeshInstance3D.new(); s.mesh = SphereMesh.new() if i % 2 == 0 else BoxMesh.new(); s.position = Vector3(-6 + i * 2.2, .5, -1.8 + i * .4); s.material_override = Mats.get_mat(["listi", "drevo", "latka", "tasky", "srst"][i]); s.set_instance_shader_parameter("odstin", [Color(.5, .8, .3), Color(.9, .6, .35), Color(.9, .25, .25), Color(.9, .45, .3), Color(1, .8, .5)][i]); add_child(s)
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
