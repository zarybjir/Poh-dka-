class_name Zahrati
## Předehřátí úrovně za papírem při načítání: všechno, co se v ní může objevit, se jednou nakreslí v malém před kamerou.
## Grafika si tak připraví shadery předem a obraz se necukne, když dítě věc poprvé uvidí. Měření: --uroven=u12 --preklady=1 [--bez_zahrati].
const SPOLECNE := ["kanka", "letavka", "plivnik", "pichlous", "list_plosina", "jiskra", "kapka", "motyl_barevny", "kvetina"]
static func klic(me: Mesh, i: int, mt: Material, g: GeometryInstance3D) -> String:
	var f: int = me.surface_get_format(i) if me is ArrayMesh else me.get_class().hash()
	return "%d|%d|%d|%d|%s" % [f, (mt.shader.get_rid() if mt is ShaderMaterial and mt.shader else mt.get_rid()).get_id() if mt else 0, g.cast_shadow, int(g.transparency > 0.0), g.get_class()]
static func spust(L: Level) -> void:
	if Game.mobil or DisplayServer.get_name() == "headless" or not is_instance_valid(L) or L.cam == null: return
	var o := Node3D.new(); L.add_child(o); var za := Node3D.new(); za.position = Vector3(0, -500, 0); o.add_child(za)
	for nm: String in SPOLECNE: if Mats.has(nm): za.add_child(Mats.model(nm, true))
	for c: String in Game.zviratka(): if Mats.has(c): za.add_child(Mats.model(c, true))
	var sl := Fx.column(.8, 1.5); za.add_child(sl); za.add_child(Fx.wind(Vector3(2, 1, 2), Vector3(1, 0, 0)))
	for c: String in Game.SHAPE: var q := Nacrt.new(); q.L = L; q.p = {"barva": c, "h": 2.0}; za.add_child(q); q.setup(); q.live(false, c)      # voda, oheň, obláček… z obarvených věcí
	var u := {}; var n := 0; var ka := L.cam.global_transform; var pr := ka.origin - ka.basis.z * minf(12.0, L.cam.global_position.distance_to(L.player.global_position) * .5)
	for g in L.find_children("*", "GeometryInstance3D", true, false):
		if not is_instance_valid(g): continue
		var me: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null
		if me == null: continue
		var novy := false
		for i in me.get_surface_count():
			var mt: Material = g.material_override if g.material_override else g.get_surface_override_material(i) if g is MeshInstance3D and g.get_surface_override_material(i) else me.surface_get_material(i)
			var k := klic(me, i, mt, g); if not u.has(k): u[k] = true; novy = true
		if not novy: continue
		var c: GeometryInstance3D
		if g is MeshInstance3D:
			c = MeshInstance3D.new(); c.mesh = me; for i in me.get_surface_count(): c.set_surface_override_material(i, g.get_surface_override_material(i))
		else:
			var mm := MultiMesh.new(); mm.transform_format = g.multimesh.transform_format; mm.use_colors = g.multimesh.use_colors; mm.use_custom_data = g.multimesh.use_custom_data; mm.mesh = me; mm.instance_count = 2; for i in 2: mm.set_instance_transform(i, Transform3D())
			c = MultiMeshInstance3D.new(); c.multimesh = mm
		c.material_override = g.material_override; c.material_overlay = g.material_overlay; c.cast_shadow = g.cast_shadow; c.transparency = g.transparency; c.layers = 1; c.extra_cull_margin = 4.0; o.add_child(c)
		var ve := maxf(me.get_aabb().size.length(), .01); c.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * .12 / ve), pr + ka.basis.x * (n % 20 - 9.5) * .14 + ka.basis.y * (int(n / 20.0) % 16 - 7.5) * .14); n += 1
		if n % 16 == 0: await L.get_tree().process_frame; if not is_instance_valid(L) or not L.is_inside_tree(): return      # po dávkách, ať animace načítání nestojí
	for d in ["kapka", "hvezda", "prach", "snih", "list", "para"]: Fx.burst(o, pr, Color.WHITE, 3, d, .2, .05)
	var t := Label3D.new(); t.text = "!"; t.font = Hud.font(); t.outline_size = 40; t.pixel_size = .001; t.billboard = BaseMaterial3D.BILLBOARD_ENABLED; o.add_child(t); t.global_position = pr
	for i in 4: await RenderingServer.frame_post_draw
	Game.cas("zahřátí (%d věcí)" % n); if is_instance_valid(o): o.queue_free()
