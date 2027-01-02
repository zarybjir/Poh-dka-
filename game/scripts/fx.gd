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
var _pieces: Array[Dictionary] = [] # padající odtržené části
var _wrecks: Array[Node3D] = []
var _marks: Array[Decal] = []
var _plate_mesh: Mesh
static var _burn: ImageTexture

func setup(s: Sim) -> void:
	sim = s
	w = s.world
	quad = QuadMesh.new()
	quad.size = Vector2(1, 1)
	m_smoke = _puff("smoke_atlas", Vector3(0.9, 0.9, 0.92), 0.0)
	m_dark = _puff("smoke_atlas", Vector3(0.10, 0.09, 0.085), 0.0)
	m_water = _puff("smoke_atlas", Vector3(1.0, 1.0, 1.0), 0.0)
	m_snow = _puff("smoke_atlas", Vector3(1.75, 1.78, 1.85) if w.winter > 0.5 else Vector3(0.45, 0.40, 0.33), 0.0)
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
	_tempo(p)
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

## Odtržená část letadla: stejná síť, ze které shader nechá jen utržený kus
func piece(body: MeshInstance3D, mats: Array[ShaderMaterial], kus: int, cut: Vector4, v: Vector3) -> void:
	if _pieces.size() > 10: return
	var n := Node3D.new()
	add_child(n)
	var ab := body.get_aabb()
	var c := Vector3(-lerpf(cut.x, ab.size.x * 0.5, 0.5) if kus == 1 else (lerpf(cut.y, ab.size.x * 0.5, 0.5) if kus == 2 else 0.0), lerpf(cut.z, ab.end.y, 0.5) if kus == 3 else 0.0, lerpf(cut.w, ab.end.z, 0.6) if kus == 3 else 0.0)
	n.global_transform = body.global_transform * Transform3D(Basis.IDENTITY, c)
	var mi := MeshInstance3D.new()
	mi.mesh = body.mesh
	mi.position = -c
	n.add_child(mi)
	for i in mats.size():
		var m: ShaderMaterial = mats[i].duplicate()
		m.shader = load("res://shaders/lit_skoda.gdshader")
		m.set_shader_parameter("kus", kus)
		m.set_shader_parameter("rez", cut)
		w.register(m)
		mi.set_surface_override_material(i, m)
	var t := Trail.new()
	add_child(t)
	t.setup(w, Color(0.16, 0.15, 0.14, 0.5), 0.25, 2.2, 2.4)
	_pieces.append({n = n, v = v, w = Vector3(randf_range(-7, 7), randf_range(-3, 3), randf_range(-9, 9)), t = 0.0, trail = t})

## Drobné kusy plechu
func plates(at: Vector3, v: Vector3, n: int) -> void:
	if _far(at): return
	if _plate_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Vector3 in [Vector3(-0.22, 0, -0.14), Vector3(0.18, 0.05, -0.18), Vector3(0.05, -0.05, 0.2), Vector3(0.18, 0.05, -0.18), Vector3(0.26, -0.02, 0.12), Vector3(0.05, -0.05, 0.2)]: st.add_vertex(q)
		st.generate_normals()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.36, 0.36, 0.35)
		m.metallic = 0.7
		m.roughness = 0.45
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		st.set_material(m)
		_plate_mesh = st.commit()
	var p := GPUParticles3D.new()
	_tempo(p)
	p.amount = n
	p.lifetime = 3.0
	p.one_shot = true
	p.explosiveness = 1.0
	p.fixed_fps = 0
	p.visibility_aabb = AABB(Vector3.ONE * -300.0, Vector3.ONE * 600.0)
	var pm := ParticleProcessMaterial.new()
	pm.direction = v.normalized() if v.length() > 1.0 else Vector3.UP
	pm.spread = 16.0
	pm.initial_velocity_min = v.length() * 0.75
	pm.initial_velocity_max = v.length() * 1.02 + 6.0
	pm.gravity = Vector3(0, -9.8, 0)
	pm.damping_min = 6.0
	pm.damping_max = 22.0
	pm.particle_flag_rotate_y = true
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -900.0
	pm.angular_velocity_max = 900.0
	pm.scale_min = 0.5
	pm.scale_max = 1.8
	_plech = pm
	p.process_material = pm
	p.draw_pass_1 = _plate_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.finished.connect(p.queue_free)
	p.global_position = at
	p.emitting = true

## Pohyb trosek; volá se jen za letu, takže v pauze stojí
func step(dt: float) -> void:
	if w.brazdy and w.eyes[0].pos.is_finite(): w.brazdy.trist(self, dt, w.eyes[0].pos)
	for i in range(_pieces.size() - 1, -1, -1):
		var e := _pieces[i]
		var n: Node3D = e.n
		e.t += dt
		e.v += (Vector3(0, -9.81, 0) - (e.v as Vector3) * 0.32) * dt
		var b := n.global_transform.basis * Basis.from_euler((e.w as Vector3) * dt)
		n.global_transform = Transform3D(b.orthonormalized(), n.global_position + (e.v as Vector3) * dt)
		(e.trail as Trail).feed(n.global_position, e.t < 5.0, dt)
		var gy := w.region.surface(n.global_position.x, n.global_position.z)
		if n.global_position.y < gy + 0.3 or e.t > 25.0:
			if e.t <= 25.0: ground_hit(n.global_position, w.region.is_water(n.global_position.x, n.global_position.z))
			(e.trail as Trail).finish()
			n.queue_free()
			_pieces.remove_at(i)

static func _burn_tex() -> ImageTexture:
	if _burn == null:
		var ns := FastNoiseLite.new()
		ns.frequency = 0.035
		ns.fractal_octaves = 4
		var N := 192
		var im := Image.create(N, N, true, Image.FORMAT_RGBA8)
		for y in N:
			for x in N:
				var p := Vector2(x + 0.5, y + 0.5) / N * 2.0 - Vector2.ONE
				var r := p.length()
				var a := p.angle()
				# paprsky vyvrženého materiálu
				var ray := ns.get_noise_2d(cos(a) * 90.0, sin(a) * 90.0) * 0.5
				var k := r + ns.get_noise_2d(x, y) * 0.35 - ray * 0.45 * r
				var al := smoothstep(0.88, 0.22, k) * smoothstep(1.0, 0.86, r)
				var c := lerpf(0.10, 0.028, smoothstep(0.75, 0.25, k)) + ns.get_noise_2d(x * 3.0, y * 3.0) * 0.03
				im.set_pixel(x, y, Color(c * 1.12, c, c * 0.88, clampf(al, 0.0, 0.94)))
		im.generate_mipmaps()
		_burn = ImageTexture.create_from_image(im)
	return _burn

## Kráter po výbuchu na zemi. r = poloměr v metrech, k = podíl hloubky (0 jen spálená zem).
## V horách se změní terén, stromy i sníh, ve městech a na letišti zůstane skvrna.
func rana(at: Vector3, r: float, k := 1.0) -> void:
	var g := w.region
	if g.is_water(at.x, at.z): return
	if g.city or _draha(at, r * 2.0) or maxf(absf(at.x), absf(at.z)) > 11400.0:
		_skvrna(at, r * 2.2)
		return
	# na srázu kráter nevznikne, jen odprýskne povrch; u vody by se dno propadlo pod hladinu
	k *= smoothstep(0.52, 0.82, g.normal(at.x, at.z).y)
	for i in 6:
		var d := Vector2.from_angle(i * TAU / 6.0) * r * 1.3
		if g.is_water(at.x + d.x, at.z + d.y): k = 0.0
	var m := g.mask(at.x, at.z)
	var les := m.r > 0.35 and g.normal(at.x, at.z).y > 0.7
	g.rany.add(at.x, at.z, r, k, randf() * TAU, sim.rec.clock if sim.rec else 0.0)
	if les and r > 3.0: _ohen(at, r)

func _draha(at: Vector3, kraj: float) -> bool:
	if not w.region.meta.has("airfield"): return false
	var a: Dictionary = w.region.meta.airfield
	var h := deg_to_rad(float(a.heading))
	var d := Vector2(at.x - float(a.x), at.z - float(a.z))
	var f := Vector2(sin(h), -cos(h))
	return absf(d.dot(f)) < float(a.length) * 0.5 + kraj and absf(d.dot(f.orthogonal())) < float(a.width) * 0.5 + kraj

## Les po výbuchu chvíli hoří. Dým je na kreslení drahý, proto nejvýš čtyři ohniska.
var _ohne: Array[Node3D] = []
func _ohen(at: Vector3, r: float) -> void:
	if DisplayServer.get_name() == "headless" or w.weather.rain > 0.5 or _far(at): return
	for o in _ohne: if is_instance_valid(o) and o.global_position.distance_to(at) < 60.0: return
	var n := Node3D.new()
	add_child(n)
	var d := Vector2.from_angle(randf() * TAU) * r * 1.4
	n.global_position = Vector3(at.x + d.x, w.region.ground(at.x + d.x, at.z + d.y) + 0.5, at.z + d.y)
	var ps := burner(n, Vector3.ZERO, clampf(r * 0.22, 1.2, 2.4))
	_ohne.append(n)
	var tw := n.create_tween()
	tw.tween_interval(22.0)
	tw.tween_callback(func() -> void: ps[1].emitting = false)
	tw.tween_interval(12.0)
	tw.tween_callback(func() -> void: ps[0].emitting = false)
	tw.tween_interval(5.0)
	tw.tween_callback(func() -> void:
		_ohne.erase(n)
		n.queue_free())
	if _ohne.size() > 4:
		var o: Node3D = _ohne.pop_front()
		if is_instance_valid(o): o.queue_free()

## Spálená zem po dopadu; size je poloměr zasažené plochy
func scorch(at: Vector3, size: float) -> void: rana(at, size * 0.42, 0.8)

func _skvrna(at: Vector3, size: float) -> void:
	if DisplayServer.get_name() == "headless" or w.region.is_water(at.x, at.z): return
	var d := Decal.new()
	d.texture_albedo = _burn_tex()
	d.size = Vector3(size * 2.0, size * 1.6, size * 2.0)
	d.upper_fade = 0.6
	d.lower_fade = 0.6
	d.distance_fade_enabled = true
	d.distance_fade_begin = 3500.0
	d.distance_fade_length = 1500.0
	add_child(d)
	var n := w.region.normal(at.x, at.z)
	var x := n.cross(Vector3.FORWARD).normalized()
	d.global_transform = Transform3D(Basis(x, n, x.cross(n)) * Basis(Vector3.UP, randf() * TAU), Vector3(at.x, w.region.surface(at.x, at.z), at.z))
	_marks.append(d)
	if sim.rec: sim.rec.ev("show", [d])
	if _marks.size() > 24: (_marks.pop_front() as Decal).queue_free()

## Vrak na místě dopadu: ohořelý trup bez křídel, hoří a kouří
func wreck(a: Aircraft) -> void:
	var at := a.global_position
	if DisplayServer.get_name() == "headless" or _far(at) or w.region.is_water(at.x, at.z) or a.skody.body == null: return
	scorch(at, clampf(a.radius * 2.0, 9.0, 24.0))
	var n := Node3D.new()
	add_child(n)
	var up := w.region.normal(at.x, at.z)
	var f := a.fwd().slide(up)
	f = (f if f.length() > 0.1 else Vector3.FORWARD.slide(up)).normalized()
	n.global_position = Vector3(at.x, w.region.surface(at.x, at.z) + 0.25, at.z)
	n.look_at(n.global_position + f, up)
	n.global_transform.basis *= Basis.from_euler(Vector3(randf_range(-0.28, -0.12), 0.0, randf_range(-0.5, 0.5)))
	var body := a.skody.body
	var mi := MeshInstance3D.new()
	mi.mesh = body.mesh
	n.add_child(mi)
	var h := body.get_aabb().size.x * 0.5
	var cut := Vector4(h * randf_range(0.25, 0.8), h * randf_range(0.25, 0.8), 1e6, 0.0)
	for i in a.skody.mats.size():
		var m: ShaderMaterial = a.skody.mats[i].duplicate()
		m.shader = load("res://shaders/lit_skoda.gdshader")
		m.set_shader_parameter("rez", cut)
		m.set_shader_parameter("soot", 0.92)
		w.register(m)
		mi.set_surface_override_material(i, m)
	var ps := burner(n, Vector3(0, 0.6, -0.5), 1.5)
	var tw := create_tween()
	tw.tween_interval(28.0)
	tw.tween_callback(func() -> void:
		if is_instance_valid(ps[1]): ps[1].emitting = false)
	tw.tween_interval(40.0)
	tw.tween_callback(func() -> void:
		if is_instance_valid(ps[0]): ps[0].emitting = false)
	_wrecks.append(n)
	if sim.rec: sim.rec.ev("show", [n])
	if _wrecks.size() > 5: (_wrecks.pop_front() as Node3D).queue_free()

## Trosky a spáleniště vykreslené předem za načítací obrazovkou; uklízí se spolu s ostatními zkušebními uzly
func warm_wreck(a: Aircraft, at: Vector3) -> Array[Node]:
	var out: Array[Node] = []
	if a.skody.body == null: return out
	plates(at, Vector3(0, 0, -1), 2)
	var mi := MeshInstance3D.new()
	mi.mesh = a.skody.body.mesh
	for i in a.skody.mats.size(): mi.set_surface_override_material(i, a.skody.mats[i])
	add_child(mi)
	mi.global_position = at
	out.append(mi)
	var d := Decal.new()
	d.texture_albedo = _burn_tex()
	d.size = Vector3(400, 4000, 400)
	add_child(d)
	d.global_position = at
	out.append(d)
	return out

func _far(at: Vector3) -> bool:
	return sim.near_cam(at) > 9000.0

func explosion(at: Vector3, s: float, ground: bool) -> void:
	if sim.rec: sim.rec.ev("boom", [at, s, ground])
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
	sim.shake_at(at, 1.1 * s, 260.0 * s)

func ground_burst(at: Vector3, s: float) -> void:
	var wa := w.region.is_water(at.x, at.z) if absf(at.x) < 12000 and absf(at.z) < 12000 else false
	var d := puffs(m_water if wa else m_snow, 16, 3.0, 3.0 * s, 13.0 * s, 26.0 * s, {dir = Vector3.UP, spread = 38.0, grav = Vector3(0, -9, 0), damp = 5.0, alpha = 0.75})
	d.global_position = at
	d.emitting = true

## Rychlost všech částic: zpomalený záznam zpomalí i oheň, kouř a jiskry
var rate := 1.0
func set_rate(k: float) -> void:
	if is_equal_approx(k, rate): return
	rate = k
	for p: GPUParticles3D in get_tree().get_nodes_in_group("castice"): p.speed_scale = k
	for t in _flashes: if t.is_valid(): t.set_speed_scale(k)

## Skok v čase: zmizí kouř, stopy i odletující kusy z jiné chvíle
func wipe() -> void:
	for e in _pieces:
		if is_instance_valid(e.n): (e.n as Node3D).queue_free()
		if is_instance_valid(e.trail): (e.trail as Trail).finish()
	_pieces.clear()
	for p: GPUParticles3D in get_tree().get_nodes_in_group("castice"):
		if p.one_shot:
			p.visible = false
			p.queue_free()
		else:
			var em := p.emitting
			p.restart()
			p.emitting = em
	for r: Trail in get_tree().get_nodes_in_group("stopy"): r.wipe()
	for t in _flashes: t.kill()
	_flashes.clear()
	for l in lights: l.visible = false

func _tempo(p: GPUParticles3D) -> void:
	p.speed_scale = rate
	p.add_to_group("castice")

var _flashes: Array[Tween] = []
func flash(at: Vector3, e: float) -> void:
	var l := lights[_li]
	_li = (_li + 1) % lights.size()
	l.global_position = at
	l.visible = true
	l.light_energy = e * minf(1.0, 0.45 / w.base_exposure) # za tmy je expozice delší
	var t := create_tween()
	t.set_speed_scale(rate)
	_flashes = _flashes.filter(func(x: Tween) -> bool: return x.is_valid())
	_flashes.append(t)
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
	_tempo(p)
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
	if sim.rec: sim.rec.ev("spark", [at])
	if _far(at): return
	sparks(at, 7, 22.0)
	Sfx.play3d("bullet_hit_metal", at)

## Zásah laserem: záblesk, žhavé kapky a pára nebo prach
func laser_hit(at: Vector3, water: bool, v: Vector3) -> void:
	if sim.near_cam(at) > 4000.0: return
	var g := _glow(Color(7, 17, 20), 5.0, Vector3.ZERO)
	add_child(g)
	g.global_position = at
	var tw := create_tween()
	tw.set_speed_scale(rate)
	tw.tween_property(g, "scale", Vector3.ONE * 0.12, 0.16)
	tw.parallel().tween_property(g, "global_position", at + v * 0.16, 0.16)
	tw.tween_callback(g.queue_free)
	if sim.near_cam(at) > 2200.0: return
	if not water: sparks(at, 7, 26.0)
	if v == Vector3.ZERO:
		var p := puffs(m_water if water else m_snow, 5, 1.5, 0.9, 6.0, 12.0, {dir = Vector3.UP, spread = 24.0, grav = Vector3(0, -6, 0), alpha = 0.6, box = 24.0})
		p.global_position = at
		p.emitting = true
	else: Sfx.play3d("bullet_hit_metal", at)

func ground_hit(at: Vector3, water: bool) -> void:
	if sim.near_cam(at) > 1600.0: return
	if randf() > 0.6: return
	var p := puffs(m_water if water else m_snow, 4, 1.3, 0.8, 5.0 if water else 4.0, 12.0, {dir = Vector3.UP, spread = 18.0, grav = Vector3(0, -8, 0), alpha = 0.6, box = 20.0})
	p.global_position = at
	p.emitting = true

## Co zvíří velmi nízký let: tříšť z hladiny, prach nebo sníh ze země, listí a sníh z korun stromů
var _wash: Array[GPUParticles3D] = []
var _track := [Vector4.ZERO, Vector4.ZERO]
var _track_k := Vector2.ZERO
func wash(a: Aircraft, agl: float, water: bool, on: bool, seat := 0) -> void:
	if DisplayServer.get_name() == "headless": return
	var winter := w.winter > 0.5
	while _wash.size() < seat * 3 + 3:
		for m: ShaderMaterial in [m_water, m_snow]:
			var p := puffs(m, 420, 1.05, 0.35, 4.2, 12.0, {one = false, expl = 0.0, dir = Vector3.UP, spread = 64.0, grav = Vector3(0, -8.0, 0), alpha = 0.24, er = 6.0, inh = 0.58, damp = 1.2, fin = 0.12, box = 260.0})
			p.emitting = false
			_wash.append(p)
		_wash.append(puffs(m_snow, 260, 2.2, 0.5, 5.0, 7.0, {one = false, expl = 0.0, dir = Vector3.UP, spread = 80.0, grav = Vector3(0, -3.0, 0), alpha = 0.26, er = 8.0, inh = 0.35, damp = 1.6, fin = 0.12, box = 260.0}) if winter else _leaves())
		_wash[-1].emitting = false
	var dolu := a.sto != null and a.sto.open > 0.5 # proud ventilátoru míří pod letoun
	var at := a.global_position + a.fwd() * (1.0 if dolu else 5.0)
	var inside := maxf(absf(at.x), absf(at.z)) < 12000.0
	var wood := 0.0 if water or not inside else w.region.mask(at.x, at.z).r
	var fast := on and (a.speed > 30.0 or dolu)
	var near := 1.0 - smoothstep(7.0, 26.0, agl)
	var tops := (1.0 - smoothstep(24.0, 46.0, agl)) * smoothstep(0.15, 0.5, wood)
	var k := [near if water else 0.0, near * (1.0 - tops) if not water else 0.0, tops]
	for i in 3:
		var p := _wash[seat * 3 + i]
		p.emitting = fast and k[i] > 0.05
		if not p.emitting: continue
		p.amount_ratio = k[i]
		p.global_position = Vector3(at.x, w.region.obstacle(at.x, at.z) + (0.4 if i < 2 else 13.0), at.z)
	# brázda na hladině se dopočítá přímo ve vzhledu vody
	var f := Vector2(a.vel.x, a.vel.z).normalized()
	_track[seat] = Vector4(at.x, at.z, f.x, f.y)
	_track_k[seat] = move_toward(_track_k[seat], near if water and fast else 0.0, 0.05)
	w.terrain.mat.set_shader_parameter("stopa_a" if seat == 0 else "stopa_b", _track[seat])
	w.terrain.mat.set_shader_parameter("stopa_k", _track_k)

## Listí a jehličí zvednuté z korun: drobné otáčející se lístky
func _leaves() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	_tempo(p)
	p.amount = 520
	p.lifetime = 3.4
	p.fixed_fps = 0
	p.interpolate = false
	p.randomness = 0.5
	p.visibility_aabb = AABB(Vector3.ONE * -260.0, Vector3.ONE * 520.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 75.0
	m.initial_velocity_min = 4.0
	m.initial_velocity_max = 15.0
	m.inherit_velocity_ratio = 0.42
	m.gravity = Vector3(w.wind.x * 0.4, -2.4, w.wind.z * 0.4)
	m.damping_min = 2.0
	m.damping_max = 5.0
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -420.0
	m.angular_velocity_max = 420.0
	m.particle_flag_rotate_y = true
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 3.0
	m.turbulence_noise_scale = 6.0
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 8.0
	m.scale_min = 0.5
	m.scale_max = 1.3
	var g := Gradient.new()
	if w.autumn > 0.5:
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(0.62, 0.34, 0.03), Color(0.55, 0.20, 0.03), Color(0.68, 0.46, 0.05), Color(0.36, 0.13, 0.03)])
	else:
		g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
		g.colors = PackedColorArray([Color(0.10, 0.15, 0.03), Color(0.16, 0.20, 0.05), Color(0.24, 0.18, 0.08)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_initial_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.26, 0.16) if w.autumn > 0.5 else Vector2(0.18, 0.08)
	var s := StandardMaterial3D.new()
	s.vertex_color_use_as_albedo = true
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.roughness = 0.8
	s.backlight_enabled = true
	s.backlight = Color(0.5, 0.4, 0.2)
	s.albedo_texture = _leaf_tex()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	q.material = s
	p.draw_pass_1 = q
	add_child(p)
	return p

static var _leaf: ImageTexture
static func _leaf_tex() -> ImageTexture:
	if _leaf: return _leaf
	var im := Image.create(32, 20, false, Image.FORMAT_RGBA8)
	for y in 20:
		for x in 32:
			var u := (x + 0.5) / 32.0
			var v := absf((y + 0.5) / 10.0 - 1.0)
			var h := 0.95 * pow(sin(PI * pow(u, 0.75)), 0.8)
			im.set_pixel(x, y, Color(1, 1, 1, 1.0 if v < h else 0.0) * Color(1, 1, 1) if v > 0.12 else Color(0.72, 0.72, 0.72, 1.0 if v < h else 0.0))
	im.generate_mipmaps()
	_leaf = ImageTexture.create_from_image(im)
	return _leaf

## Obláček z pneumatik při dosednutí
func tyre(at: Vector3, v: Vector3) -> void:
	if sim.rec: sim.rec.ev("tyre", [at, v])
	if _far(at): return
	var k := puffs(m_smoke, 12, 1.1, 0.4, 2.6, 3.0, {damp = 3.0, alpha = 0.5, fin = 0.05, grav = Vector3(w.wind.x * 0.1, 0.8, w.wind.z * 0.1)})
	k.global_position = at + v * 0.02
	k.emitting = true

func flak(at: Vector3) -> void:
	if sim.rec: sim.rec.ev("flak", [at])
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

# Materiály se drží po celý let. Godot shader zahodí s posledním materiálem, který ho používá, a pro další raketu by ho překládal
# znovu, což je zásek i přes sto milisekund.
var _raketa: StandardMaterial3D
var _puma: StandardMaterial3D
var _puma_mesh: Mesh
var _plech: ParticleProcessMaterial
var _zare := {} # barva -> materiál záře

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
	if _raketa == null:
		_raketa = StandardMaterial3D.new()
		_raketa.albedo_color = Color(0.82, 0.83, 0.85)
		_raketa.roughness = 0.4
	b.material_override = _raketa
	n.add_child(b)
	n.add_child(_glow(Color(12, 7, 3), 1.6, Vector3(0, 0, 1.4)))
	return n

## Puma s vejčitou špicí a čtyřmi stabilizátory, 2,2 m
func bomb_node() -> Node3D:
	var n := Node3D.new()
	if _puma == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pr := [Vector2(-1.1, 0.0), Vector2(-1.02, 0.07), Vector2(-0.86, 0.125), Vector2(-0.6, 0.17), Vector2(-0.3, 0.185), Vector2(0.2, 0.18), Vector2(0.55, 0.14), Vector2(0.9, 0.08), Vector2(1.05, 0.06)]
		for i in pr.size() - 1:
			for k in 14:
				var u0 := Vector2.from_angle(k * TAU / 14.0)
				var u1 := Vector2.from_angle((k + 1) * TAU / 14.0)
				var a: Vector2 = pr[i]
				var b: Vector2 = pr[i + 1]
				var q := [Vector3(u0.x * a.y, u0.y * a.y, a.x), Vector3(u1.x * a.y, u1.y * a.y, a.x), Vector3(u1.x * b.y, u1.y * b.y, b.x), Vector3(u0.x * b.y, u0.y * b.y, b.x)]
				for j: int in [0, 1, 2, 0, 2, 3]: st.add_vertex(q[j])
		st.generate_normals()
		_puma_mesh = st.commit()
		_puma = StandardMaterial3D.new()
		_puma.albedo_color = Color(0.105, 0.115, 0.075)
		_puma.roughness = 0.55
		_puma.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m := _puma
	var b := MeshInstance3D.new()
	b.mesh = _puma_mesh
	b.material_override = m
	n.add_child(b)
	for k in 2:
		var f := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.52, 0.015, 0.42)
		f.mesh = bm
		f.material_override = m
		f.position.z = 0.88
		f.rotation.z = PI * (0.25 + 0.5 * k)
		n.add_child(f)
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
	if not _zare.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = _glow_tex
		m.albedo_color = c
		_zare[c] = m
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(s, s)
	mi.mesh = q
	mi.material_override = _zare[c]
	mi.position = off
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Záblesk u hlavně; uzel si drží volající
func muzzle_node(laser := false) -> MeshInstance3D:
	var g := _glow(Color(4, 15, 18) if laser else Color(16, 10, 4), 2.6 if laser else 1.5, Vector3.ZERO)
	g.visible = false
	return g
