class_name Fx
## Efekty: kapky barvy, prach, svítící materiály, vodní sloupec, vítr.
static var _g := {}
## Neprůhledná plocha s vlastní barvou, na kterou nepůsobí světlo ani stín. Svítí přes EMISSION: neprůhledný materiál s režimem UNSHADED byl na Legion Go S černý a blikal.
static func plna(c: Color, e := 1.0) -> StandardMaterial3D:
	var s := StandardMaterial3D.new(); s.albedo_color = Color.BLACK; s.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; s.emission_enabled = true; s.emission = Color(c.r, c.g, c.b); s.emission_energy_multiplier = e; return s
static func glow_mat(c: Color, e := 1.5, add := true) -> StandardMaterial3D:
	var k := str(c, e, add)
	if not _g.has(k):
		if not add: _g[k] = plna(c); return _g[k]
		var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(c.r, c.g, c.b, .85); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; _g[k] = s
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
## Vodotrysk: proud, nahoře koruna přepadávající vody, u země pěna a kolem odletující kapky. Výšku mění set_column.
static func column(r: float, h: float) -> Node3D:
	var n := Node3D.new(); var a := MeshInstance3D.new(); a.name = "sloup"; var c := CylinderMesh.new(); c.top_radius = .62; c.bottom_radius = .50; c.height = 1.0; c.radial_segments = 20; c.rings = 6; c.cap_top = false; c.cap_bottom = false; a.mesh = c; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/sloupec.gdshader"); a.material_override = s; n.add_child(a)
	var b := MeshInstance3D.new(); b.name = "koruna"; b.mesh = _koruna(); var sk := ShaderMaterial.new(); sk.shader = preload("res://shaders/koruna.gdshader"); b.material_override = sk; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(b)
	var ko := SphereMesh.new(); ko.radius = 1.0; ko.height = 2.0; ko.radial_segments = 10; ko.rings = 5
	for i in 16: var k := MeshInstance3D.new(); k.name = ("pena_%d" if i < 9 else "kapka_%d") % (i if i < 9 else i - 9); k.mesh = ko; k.material_override = Mats.get_mat("hladka", true); k.set_instance_shader_parameter("odstin", Color(.95, .99, 1) if i < 9 else Color(.45, .80, .97)); k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(k)
	n.set_meta("t0", randf() * 9.0); set_column(n, r, h); return n
static var _kor: ArrayMesh
## Koruna: voda se nahoře rozlije do osmi praménků a přepadá dolů.
static func _koruna() -> ArrayMesh:
	if _kor: return _kor
	var P := [Vector2(0, .20), Vector2(.30, .22), Vector2(.55, .18), Vector2(.76, .06), Vector2(.92, -.14), Vector2(1.03, -.40), Vector2(1.09, -.72)]; var N := 48; var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in P.size():
		for i in N + 1:
			var u := float(i) / N; var v := float(j) / (P.size() - 1); var l := .5 + .5 * cos(u * TAU * 8.0); var q: Vector2 = P[j]; var ra := q.x * (1.0 - .16 * v * (1.0 - l)); var y := lerpf(q.y, .10, v * .75 * (1.0 - l)); t.set_uv(Vector2(u, v)); t.add_vertex(Vector3(cos(u * TAU) * ra, y, sin(u * TAU) * ra))
	for j in P.size() - 1:
		for i in N: var k := j * (N + 1) + i; for o in [k, k + N + 1, k + 1, k + 1, k + N + 1, k + N + 2]: t.add_index(o)
	t.generate_normals(); _kor = t.commit(); return _kor
static func set_column(n: Node3D, r: float, h: float) -> void:
	h = maxf(h, .05); var t: float = Time.get_ticks_msec() * .001 + float(n.get_meta("t0", 0.0)); var pl := smoothstep(.05, .9, h); var a: Node3D = n.get_node("sloup"); a.scale = Vector3(r, h, r); a.position.y = h * .5
	var b: Node3D = n.get_node("koruna"); var w := 1.0 + .05 * sin(t * 9.0); b.scale = Vector3(r * w * lerpf(.55, 1.15, pl), r * lerpf(.25, 1.05, pl) * (1.0 + .08 * sin(t * 7.0)), r * w * lerpf(.55, 1.15, pl)); b.position.y = h - .16 * r * pl; b.rotation.y = t * .25
	for i in 9: var k: Node3D = n.get_node("pena_%d" % i); var u := i * TAU / 9 + sin(i * 2.4) * .2; var m := .5 + .5 * sin(t * (4.0 + i % 3) + i * 1.9); var e := (.10 + .07 * m) * (1.0 + .4 * (i % 2)); k.position = Vector3(cos(u), 0, sin(u)) * r * (.62 + .22 * m) + Vector3.UP * (.03 + .05 * m); k.scale = Vector3(e, e * .7, e) * r
	for i in 7: var k: Node3D = n.get_node("kapka_%d" % i); var c := fposmod(t * (.75 + .06 * i) + i * .37, 1.0); var u := i * TAU / 7 + floorf(t * (.75 + .06 * i) + i * .37) * 1.7; k.position = Vector3(cos(u), 0, sin(u)) * r * (.35 + 1.15 * c) + Vector3.UP * maxf(.02, h + (1.5 * c - 2.6 * c * c) * (.35 + .65 * pl)); k.scale = Vector3.ONE * .075 * (1.0 - .5 * c) * (.4 + .6 * pl)
static func wind(size: Vector3, f: Vector3) -> GPUParticles3D:
	var q := GPUParticles3D.new(); q.amount = int(clampf(size.x * size.z * .9, 8, 60)); q.lifetime = 1.2; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = size * .5; pm.direction = f.normalized(); pm.spread = 3; pm.initial_velocity_min = f.length() * 1.6; pm.initial_velocity_max = f.length() * 2.4; pm.gravity = Vector3.ZERO; pm.particle_flag_align_y = true; q.process_material = pm
	var m := QuadMesh.new(); m.size = Vector2(.05, 1.1); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(1, 1, 1, .55); s.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; s.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material = s; q.draw_pass_1 = m; q.position.y = 1.0; q.visibility_aabb = AABB(-size, size * 2.0); return q
