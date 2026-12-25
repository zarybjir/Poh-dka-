extends Node3D
## Ukázka pohybu postav: uloží snímky do OUT (složka). POSTAVY=a,b,c
func _ready() -> void:
	var st: Dictionary = Styly.S.les.duplicate(); st.mlha_y = -50.0; var we := WorldEnvironment.new(); we.environment = Styly.environment(st); add_child(we); add_child(Styly.sun(st))
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm; fl.material_override = Mats.get_mat("trava"); fl.set_instance_shader_parameter("odstin", Color(.62, .66, .5)); add_child(fl)
	var L := OS.get_environment("POSTAVY").split(","); var R := []; var k := Kamera.new(); k.pitch = 20; k.dist = float(OS.get_environment("DIST") if OS.has_environment("DIST") else "6.2"); k.odst = k.dist; add_child(k); k.near = 1.0; k.jump_to(Vector3(0, float(OS.get_environment("VYS") if OS.has_environment("VYS") else ".1"), 0)); k.current = true
	for i in L.size(): var g := Rig.new(L[i]); add_child(g); R.append(g); g.position = Kamera.right() * (i - (L.size() - 1) * .5) * float(OS.get_environment("ROZ") if OS.has_environment("ROZ") else "1.05"); g.rotation.y = -.55
	var n := int(OS.get_environment("SNIMKU")); var od := int(OS.get_environment("OD")); await get_tree().process_frame
	var FR := Array(OS.get_environment("FR").split(",")).map(func(q): return int(q)); RenderingServer.render_loop_enabled = false
	for f in n:
		var t := f / 24.0; var i := 0
		for g in R:
			var u: float = t - i * .12; var y := 0.0; g.speed = 0.0; g.pose = "stoj"; g.rotation.y = -.55
			if u > 1.2 and u < 3.2: g.speed = clampf((u - 1.2) * 4.0, 0, 1); g.pose = "beh"; g.rotation.y = -.55 + sin((u - 1.2) * PI) * .5
			elif u >= 3.4 and u < 4.15: var q: float = (u - 3.4) / .75; y = sin(q * PI) * .75; g.pose = "skok" if q < .5 else "pad"
			elif u >= 5.0 and u < 5.4 and g.act == "": g.play("mavnuti", .45)
			elif u >= 5.9 and u < 7.4: g.pose = "jasa"
			elif u >= 8.2 and u < 9.7: g.pose = "smutny"
			elif u >= 9.7 and u < 11.2: g.pose = "sedi"
			elif u >= 11.2: g.talk = 1.0; g.rotation.y = 2.4
			if g.get_meta("y", 0.0) > 0.0 and y == 0.0: g.squash(-.22)
			if y > 0.0 and g.get_meta("y", 0.0) == 0.0: g.squash(.2)
			g.set_meta("y", y); g.position.y = y; i += 1
		if f in FR: RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT") + "/%04d.jpg" % f, .93); RenderingServer.render_loop_enabled = false
		await get_tree().process_frame
	get_tree().quit()
