class_name Fx
extends Node3D
## Výbuchy, kouř, jiskry a gejzíry.

var sim: Sim
var w: World
var m_smoke: ShaderMaterial
var m_dark: ShaderMaterial
var m_fire: ShaderMaterial
var m_water: ShaderMaterial
var m_snow: ShaderMaterial
var quad: QuadMesh
var spark_mat: StandardMaterial3D
var spark_mesh: QuadMesh
var lights: Array[OmniLight3D] = []
var _li := 0
var muzzle: Array[MeshInstance3D] = []

func setup(s: Sim) -> void:
	sim = s
	w = s.world
	quad = QuadMesh.new()
	quad.size = Vector2(1, 1)
	m_smoke = _puff("smoke_atlas", Vector3(0.9, 0.9, 0.92), 0.0)
	m_dark = _puff("smoke_atlas", Vector3(0.10, 0.09, 0.085), 0.0)
	m_water = _puff("smoke_atlas", Vector3(1.0, 1.0, 1.0), 0.0)
	m_snow = _puff("smoke_atlas", Vector3(1.0, 1.0, 1.0) if w.winter > 0.5 else Vector3(0.45, 0.40, 0.33), 0.0)
	m_fire = _puff("explosion_atlas", Vector3.ONE, 11.0 * clampf(0.9 / w.base_exposure, 0.4, 1.0))
	spark_mat = StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.albedo_color = Color(9, 5, 1.6)
	spark_mat.vertex_color_use_as_albedo = true
	spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	spark_mesh = QuadMesh.new()
	spark_mesh.size = Vector2(0.09, 1.4)
	spark_mesh.material = spark_mat
	for i in 4:
		var l := OmniLight3D.new()
		l.omni_range = 160.0
		l.light_color = Color(1.0, 0.6, 0.28)
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		lights.append(l)

func _puff(tex: String, tint: Vector3, em: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/puff.gdshader")
	for k in ["t_noise", "t_shadow", "t_far_shadow", "sun_dir"]: m.set_shader_parameter(k, w.common[k])
	m.set_shader_parameter("t_atlas", w._load_tex(tex))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("emissive", em)
	m.set_shader_parameter("sun_col", w.sun_col)
	m.set_shader_parameter("sky_amb", w.amb)
	return m

## Obecný jednorázový nebo trvalý zdroj obláčků
var _pm := {} # sdílené materiály částic
func _puff_mat(s0: float, s1: float, v: float, opts: Dictionary) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.direction = opts.get("dir", Vector3.UP)
	m.spread = opts.get("spread", 180.0)
	m.initial_velocity_min = v * 0.3
	m.initial_velocity_max = v
	m.gravity = opts.get("grav", Vector3(w.wind.x * 0.1, 1.2, w.wind.z * 0.1))
	m.damping_min = opts.get("damp", 2.0)
	m.damping_max = opts.get("damp", 2.0) * 1.5
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -14.0
	m.angular_velocity_max = 14.0
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = opts.get("er", s0 * 0.4)
	m.inherit_velocity_ratio = opts.get("inh", 0.0)
	var c := Curve.new()
	c.add_point(Vector2(0, s0 / s1))
	c.add_point(Vector2(0.25, lerpf(s0 / s1, 1.0, 0.62)))
	c.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_min = s1 * 0.7
	m.scale_max = s1 * 1.15
	m.scale_curve = ct
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, opts.get("fin", 0.04), 0.45, 1.0])
	var a: float = opts.get("alpha", 0.9)
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, a), Color(1, 1, 1, a * 0.6), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	m.anim_speed_min = opts.get("aspeed", 0.9)
	m.anim_speed_max = opts.get("aspeed", 0.9)
	m.anim_offset_min = 0.0
	m.anim_offset_max = opts.get("aoff", 0.1)
	return m

func puffs(mat: ShaderMaterial, n: int, life: float, s0: float, s1: float, v: float, opts := {}) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(1, n)
	p.lifetime = life
	p.one_shot = opts.get("one", true)
	p.explosiveness = opts.get("expl", 0.92)
	p.fixed_fps = 0
	p.interpolate = false
	p.local_coords = false
	p.randomness = 0.3
	p.visibility_aabb = AABB(Vector3.ONE * -opts.get("box", 60.0), Vector3.ONE * 2.0 * opts.get("box", 60.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key := [n > 0, s0, s1, v, opts].hash()
	if not _pm.has(key): _pm[key] = _puff_mat(s0, s1, v, opts)
	p.process_material = _pm[key]
	p.draw_pass_1 = quad
	p.material_override = mat
	add_child(p)
	if p.one_shot: p.finished.connect(p.queue_free)
	return p

func _far(at: Vector3) -> bool:
	return sim.cam and sim.cam.global_position.distance_to(at) > 9000.0

func explosion(at: Vector3, s: float, ground: bool) -> void:
	if _far(at): return
	var f := puffs(m_fire, 16, 1.1 + s * 0.25, 3.4 * s, 10.5 * s, 14.0 * s, {er = 1.9 * s, aspeed = 1.0, damp = 9.0, alpha = 1.0, fin = 0.01})
	f.global_position = at
	f.emitting = true
	var k := puffs(m_dark, 24, 4.0 + s, 3.6 * s, 17.0 * s, 11.0 * s, {er = 2.0 * s, damp = 6.0, alpha = 0.85, fin = 0.16})
	k.global_position = at
	k.emitting = true
	# trosky s krátkou kouřovou stopou
	var tr := puffs(m_dark, 26, 2.2, 0.5 * s, 3.2 * s, 46.0 * sqrt(s), {er = 1.0 * s, damp = 7.0, grav = Vector3(0, -14, 0), alpha = 0.7, fin = 0.04, box = 140.0})
	tr.global_position = at
	tr.emitting = true
	sparks(at, int(22 * minf(s, 2.0)), 45.0 * sqrt(s))
	if ground:
		ground_burst(at, s)
	flash(at, 14.0 * s)
	Sfx.play3d("explosion_huge" if s > 3.5 else ("explosion_ground" if ground else "explosion_air"), at, 0.0 if s < 1.4 else 3.0)
	if sim.cam:
		var dist := sim.cam.global_position.distance_to(at)
		sim.add_shake(clampf(1.1 * s * (1.0 - dist / (260.0 * s)), 0.0, 1.2))

func ground_burst(at: Vector3, s: float) -> void:
	var wa := w.region.is_water(at.x, at.z) if absf(at.x) < 12000 and absf(at.z) < 12000 else false
	var d := puffs(m_water if wa else m_snow, 16, 3.0, 3.0 * s, 13.0 * s, 26.0 * s, {dir = Vector3.UP, spread = 38.0, grav = Vector3(0, -9, 0), damp = 5.0, alpha = 0.75})
	d.global_position = at
	d.emitting = true

func flash(at: Vector3, e: float) -> void:
	var l := lights[_li]
	_li = (_li + 1) % lights.size()
	l.global_position = at
	l.visible = true
	l.light_energy = e * minf(1.0, 0.45 / w.base_exposure) # za tmy je expozice delší
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, 0.45).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: l.visible = false)

func _spark_mat(v: float) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.spread = 180.0
	m.initial_velocity_min = v * 0.3
	m.initial_velocity_max = v
	m.gravity = Vector3(0, -14, 0)
	m.damping_min = 8.0
	m.damping_max = 20.0
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	return m

func sparks(at: Vector3, n: int, v: float) -> void:
	var p := GPUParticles3D.new()
	p.amount = maxi(n, 1)
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 1.0
	p.fixed_fps = 0
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	if not _pm.has(v): _pm[v] = _spark_mat(v)
	p.process_material = _pm[v]
	p.draw_pass_1 = spark_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.finished.connect(p.queue_free)
	p.global_position = at
	p.emitting = true

func spark(at: Vector3) -> void:
	if _far(at): return
	sparks(at, 7, 22.0)
	Sfx.play3d("bullet_hit_metal", at)

func ground_hit(at: Vector3, water: bool) -> void:
	if sim.cam.global_position.distance_to(at) > 1600.0: return
	if randf() > 0.6: return
	var p := puffs(m_water if water else m_snow, 4, 1.3, 0.8, 5.0 if water else 4.0, 12.0, {dir = Vector3.UP, spread = 18.0, grav = Vector3(0, -8, 0), alpha = 0.6, box = 20.0})
	p.global_position = at
	p.emitting = true

## Tříšť z hladiny, prach nebo sníh zvířený velmi nízkým letem
var _wash: Array[GPUParticles3D] = []
func wash(a: Aircraft, agl: float, water: bool, on: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	if _wash.is_empty():
		for m: ShaderMaterial in [m_water, m_snow]:
			var p := puffs(m, 300, 0.85, 0.35, 3.4, 11.0, {one = false, expl = 0.0, dir = Vector3.UP, spread = 62.0, grav = Vector3(0, -9.0, 0), alpha = 0.20, er = 5.5, inh = 0.62, damp = 1.0, fin = 0.12, box = 260.0})
			p.emitting = false
			_wash.append(p)
	var k := 1.0 - smoothstep(7.0, 24.0, agl)
	for i in 2:
		var p := _wash[i]
		p.emitting = on and k > 0.05 and a.speed > 35.0 and (i == 0) == water
		if not p.emitting: continue
		p.amount_ratio = k
		var at := a.global_position + a.fwd() * 5.0
		p.global_position = Vector3(at.x, w.region.obstacle(at.x, at.z) + 0.4, at.z)

func flak(at: Vector3) -> void:
	if _far(at): return
	var f := puffs(m_fire, 3, 0.35, 1.5, 6.0, 3.0, {alpha = 1.0, fin = 0.01, aspeed = 0.6})
	f.global_position = at
	f.emitting = true
	var k := puffs(m_dark, 8, 5.0, 3.0, 11.0, 6.0, {damp = 5.0, alpha = 0.85, fin = 0.02})
	k.global_position = at
	k.emitting = true
	flash(at, 5.0)
	Sfx.play3d("flak_burst", at)

## Krátká stopa pro přípravu za načítací obrazovkou
func warm_trail(at: Vector3) -> Trail:
	var r := Trail.new()
	add_child(r)
	r.setup(w, Color(1, 1, 1, 0.5), 0.5, 1.5, 3.0)
	for i in 4: r.feed(at + Vector3(i * 6.0, 0, 0), true, 0.01)
	return r

## Trvalý dým a oheň za hořícím letadlem
func burner(parent: Node3D, off: Vector3, s: float, fire := true) -> Array[GPUParticles3D]:
	var out: Array[GPUParticles3D] = []
	var k := puffs(m_dark, 150, 3.6, 1.1 * s, 7.5 * s, 2.0, {one = false, expl = 0.0, alpha = 0.55, box = 900.0, fin = 0.05, er = 0.3 * s})
	out.append(k)
	if fire:
		out.append(puffs(m_fire, 46, 0.42, 1.0 * s, 2.6 * s, 2.0, {one = false, expl = 0.0, alpha = 0.95, box = 300.0, fin = 0.05, er = 0.25 * s, aspeed = 0.5}))
	for p in out:
		p.get_parent().remove_child(p)
		parent.add_child(p)
		p.position = off
		p.emitting = true
	return out

func missile_node() -> Node3D:
	var n := Node3D.new()
	var b := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.02
	c.bottom_radius = 0.11
	c.height = 2.4
	c.radial_segments = 10
	b.mesh = c
	b.rotation_degrees = Vector3(-90, 0, 0)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.82, 0.83, 0.85)
	sm.roughness = 0.4
	b.material_override = sm
	n.add_child(b)
	n.add_child(_glow(Color(12, 7, 3), 1.6, Vector3(0, 0, 1.4)))
	return n

func flare_node(p: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	n.add_child(_glow(Color(22, 16, 10), 4.5, Vector3.ZERO))
	var s := puffs(m_smoke, 40, 1.8, 0.6, 4.0, 1.0, {one = false, expl = 0.0, alpha = 0.6, box = 200.0})
	s.get_parent().remove_child(s)
	n.add_child(s)
	s.emitting = true
	return n

static var _glow_tex: GradientTexture2D
func _glow(c: Color, s: float, off: Vector3) -> MeshInstance3D:
	if _glow_tex == null:
		_glow_tex = GradientTexture2D.new()
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0, 0.15, 0.4, 1])
		g.colors = PackedColorArray([Color.WHITE, Color(0.55, 0.55, 0.55), Color(0.1, 0.1, 0.1), Color.BLACK])
		_glow_tex.gradient = g
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = _glow_tex
	m.albedo_color = c
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(s, s)
	mi.mesh = q
	mi.material_override = m
	mi.position = off
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Záblesk u hlavně; uzel si drží volající
func muzzle_node() -> MeshInstance3D:
	var g := _glow(Color(16, 10, 4), 1.5, Vector3.ZERO)
	g.visible = false
	return g
