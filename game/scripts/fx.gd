class_name Fx
## Efekty: kapky barvy, prach, svítící materiály, vodní sloupec, vítr.
static var _g := {}
static func glow_mat(c: Color, e := 1.5, add := true) -> StandardMaterial3D:
	var k := str(c, e, add)
	if not _g.has(k):
		var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(c.r, c.g, c.b, .85 if add else 1.0); s.emission_enabled = true; s.emission = c; s.emission_energy_multiplier = e - .5
		if add: s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_g[k] = s
	return _g[k]
static var _pm := {}
static func pmat(kind: String) -> ShaderMaterial:
	if not _pm.has(kind): var s := ShaderMaterial.new(); s.shader = preload("res://shaders/kapicka.gdshader"); s.set_shader_parameter("druh", {"kapka": 0, "hvezda": 1, "prach": 2, "snih": 3, "list": 4, "para": 5}[kind]); _pm[kind] = s
	return _pm[kind]
static func burst(par: Node, pos: Vector3, c: Color, n := 12, kind := "kapka", v := 4.0, sz := .22) -> void:
	if Game.args.has("bot"): return
	var q := CPUParticles3D.new(); var m := QuadMesh.new(); m.size = Vector2.ONE * sz; m.material = pmat(kind); q.mesh = m; q.amount = n; q.one_shot = true; q.explosiveness = .95; q.lifetime = .8; q.direction = Vector3.UP; q.spread = 70; q.initial_velocity_min = v * .5; q.initial_velocity_max = v; q.gravity = Vector3(0, -9, 0) if kind != "prach" else Vector3(0, .6, 0); q.color = c
	q.damping_min = 1.0 if kind != "prach" else 4.0; q.damping_max = 2.0 if kind != "prach" else 6.0; q.scale_amount_min = .5; q.scale_amount_max = 1.2; var cu := Curve.new(); cu.add_point(Vector2(0, .5)); cu.add_point(Vector2(.2, 1)); cu.add_point(Vector2(1, 0)); q.scale_amount_curve = cu; q.angle_max = 360; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.hue_variation_min = -.04; q.hue_variation_max = .04
	par.add_child(q); q.global_position = pos; q.emitting = true; q.finished.connect(q.queue_free)
static func column(r: float, h: float) -> Node3D:
	var n := Node3D.new(); var a := MeshInstance3D.new(); a.name = "sloup"; var c := CylinderMesh.new(); c.top_radius = 1.0; c.bottom_radius = .75; c.height = 1.0; c.radial_segments = 20; c.rings = 6; a.mesh = c; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/sloupec.gdshader"); a.material_override = s; n.add_child(a)
	var b := MeshInstance3D.new(); b.name = "vrsek"; var t := TorusMesh.new(); t.inner_radius = .45; t.outer_radius = 1.12; t.rings = 20; t.ring_segments = 10; b.mesh = t; b.material_override = Mats.get_mat("snih", true); n.add_child(b); set_column(n, r, h); return n
static func set_column(n: Node3D, r: float, h: float) -> void:
	h = maxf(h, .05); var a: Node3D = n.get_node("sloup"); a.scale = Vector3(r, h, r); a.position.y = h * .5; var b: Node3D = n.get_node("vrsek"); var w := 1.0 + .06 * sin(Time.get_ticks_msec() * .012); b.scale = Vector3(r * w, r * .8, r * w); b.position.y = h - .12
static func wind(size: Vector3, f: Vector3) -> GPUParticles3D:
	var q := GPUParticles3D.new(); q.amount = int(clampf(size.x * size.z * .9, 8, 60)); q.lifetime = 1.2; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = size * .5; pm.direction = f.normalized(); pm.spread = 3; pm.initial_velocity_min = f.length() * 1.6; pm.initial_velocity_max = f.length() * 2.4; pm.gravity = Vector3.ZERO; pm.particle_flag_align_y = true; q.process_material = pm
	var m := QuadMesh.new(); m.size = Vector2(.05, 1.1); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(1, 1, 1, .55); s.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; s.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material = s; q.draw_pass_1 = m; q.position.y = 1.0; q.visibility_aabb = AABB(-size, size * 2.0); return q
