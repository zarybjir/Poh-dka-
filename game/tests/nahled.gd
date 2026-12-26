extends Node3D
## Náhled modelů skutečným stínováním hry. MODELY="a,b,c" STYL=les ROZESTUP=2 UHEL=38 OTOC=0 OUT=x.png [ANIM=chuze T=0.3]
func ev(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) else d
func _ready() -> void:
	Mats.svet = ev("STYL", "les"); var st: Dictionary = Styly.S[ev("STYL", "les")].duplicate(); st.mlha_y = -50.0
	var we := WorldEnvironment.new(); we.environment = Styly.environment(st); add_child(we); add_child(Styly.sun(st))
	var L := ev("MODELY", "").split(","); var g := float(ev("ROZESTUP", "2")); var cols := int(ev("SLOUPCU", str(ceili(sqrt(L.size() * 1.6))))); var rows := ceili(float(L.size()) / cols)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); fl.mesh = pm
	var tm := Mats.get_mat({"les": "trava", "mlyn": "trava", "jeskyne": "skala", "led": "snih", "zamek": "kamen"}[ev("STYL", "les")]); fl.material_override = tm; fl.set_instance_shader_parameter("odstin", Color(.62, .66, .5) if ev("STYL", "les") in ["les", "mlyn"] else Color.WHITE); add_child(fl)
	var R := Kamera.right(); var U := -Kamera.up_dir()
	for i in L.size():
		var m := Mats.model(L[i], ev("POSTAVA", "0") == "1"); m.position = R * ((i % cols) - (cols - 1) * .5) * g + U * ((i / cols) - (rows - 1) * .5) * g * 1.5; m.rotation.y = deg_to_rad(-45.0 + float(ev("OTOC", "0"))); add_child(m)
		if ev("ODSTIN", "") != "": Mats.tint(m, Color(ev("ODSTIN", "")))
		var aabb := AABB(); var tri := [0]; _stat(m, tri); print(L[i], " trojuhelniku ", tri[0], " vyska ", snappedf(tri[1] if tri.size() > 1 else 0.0, .01))
		var lb := Label3D.new(); lb.text = L[i]; lb.font_size = 40; lb.pixel_size = .004 * g * .5; lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lb.no_depth_test = true; lb.position = m.position + U * g * .45 + Vector3.UP * .05; add_child(lb)
	var k := Kamera.new(); k.pitch = float(ev("UHEL", "38")); k.dist = maxf(cols * g * 1.9, rows * g * 3.4); k.dist = float(ev("DIST", str(k.dist))); k.odst = k.dist; add_child(k); k.near = 1.0; k.jump_to(Vector3(0, float(ev("VYSKA", "0")), 0)); k.current = true
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
func _stat(n: Node, t: Array) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count(): t[0] += n.mesh.surface_get_array_index_len(i) / 3 if n.mesh.surface_get_array_index_len(i) > 0 else n.mesh.surface_get_array_len(i) / 3
		var a: AABB = n.global_transform * n.mesh.get_aabb()
		if t.size() < 2: t.append(0.0)
		t[1] = maxf(t[1], a.end.y)
	for c in n.get_children(): _stat(c, t)
