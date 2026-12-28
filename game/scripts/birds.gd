class_name Birds
extends Node3D
## Občasná hejna ptáků před letadlem, kroužící dravci a padákové kluzáky u svahů. Jen pro oko, bez kolizí.

# rozpětí je mírně zvětšené, aby byli ptáci z letadla vidět
const KINDS := {
	"kavce": {span = 1.9, n = [28, 56], hz = 3.4, flap = 0.75, v = 13.0, r = 26.0, agl = [45.0, 130.0], top = Vector3(0.016, 0.016, 0.019), low = Vector3(0.022, 0.021, 0.022), tip = Vector3(0.008, 0.008, 0.01), form = "roj"},
	"racci": {span = 2.4, n = [20, 42], hz = 2.3, flap = 0.7, v = 12.0, r = 26.0, agl = [14.0, 60.0], top = Vector3(0.42, 0.45, 0.49), low = Vector3(0.78, 0.78, 0.77), tip = Vector3(0.03, 0.03, 0.03), form = "roj"},
	"husy": {span = 2.7, n = [11, 23], hz = 2.7, flap = 0.6, v = 19.0, r = 5.0, agl = [120.0, 260.0], top = Vector3(0.12, 0.10, 0.08), low = Vector3(0.30, 0.28, 0.25), tip = Vector3(0.03, 0.03, 0.03), form = "klin"},
	"orel": {span = 3.8, n = [1, 3], hz = 1.5, flap = 0.10, v = 15.0, r = 62.0, agl = [90.0, 220.0], top = Vector3(0.075, 0.042, 0.022), low = Vector3(0.055, 0.035, 0.022), tip = Vector3(0.018, 0.014, 0.012), form = "krouzi"},
	"kondor": {span = 4.6, n = [2, 5], hz = 1.0, flap = 0.06, v = 15.0, r = 75.0, agl = [90.0, 240.0], top = Vector3(0.012, 0.011, 0.011), low = Vector3(0.02, 0.018, 0.018), tip = Vector3(0.008, 0.008, 0.008), form = "krouzi"},
}
const HOME := {"newyork": ["racci"], "dubaj": ["racci"], "hallstatt": ["kavce", "kavce", "orel", "husy"], "glockner": ["kavce", "orel"], "geiranger": ["racci", "racci", "racci", "orel", "husy"], "eiger": ["kavce", "kavce", "orel"], "zion": ["kondor", "kondor", "kavce"], "yosemite": ["orel", "kavce", "kavce"], "fitzroy": ["kondor", "kondor", "husy"]}

var w: World
var flocks: Array[Dictionary] = []
var gliders: Array[Dictionary] = []
var t := 0.0
var _mats := {}
var _next := 9.0
var _last := Vector3.INF
var _vel := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
static var _mesh: ArrayMesh

func setup(world: World, start: Array) -> void:
	w = world
	_rng.randomize()
	if w.weather.rain < 0.5 and w.weather.over < 0.5: _gliders(start)

## Síť, shader i první hejno se připraví za načítací obrazovkou
func warm(at: Vector3) -> void:
	for k: String in HOME.get(w.region.id, ["kavce"]):
		if not _mats.has(k): spawn(at, Vector3.ZERO, k)

func clear() -> void:
	for f in flocks: f.node.queue_free()
	flocks.clear()

func step(cam: Vector3, dt: float) -> void:
	if dt <= 0.0: return
	t += dt
	if _last.is_finite() and _last.distance_to(cam) < 60.0: _vel = _vel.lerp((cam - _last) / dt, minf(dt * 3.0, 1.0))
	_last = cam
	for i in range(flocks.size() - 1, -1, -1):
		var f := flocks[i]
		_flock(f, cam, dt)
		if (f.c as Vector3).distance_to(cam) > 1700.0:
			f.node.queue_free()
			flocks.remove_at(i)
	_next -= dt
	if _next < 0.0:
		_next = _rng.randf_range(28.0, 75.0)
		if w.weather.rain < 0.5 and flocks.size() < 3: spawn(cam, _vel)
	for g in gliders: _glide(g)

## Hejno se objeví daleko vpředu poblíž dráhy letu, takže není vidět, jak vzniklo
func spawn(cam: Vector3, vel: Vector3, kind := "") -> void:
	var k: String = kind if kind != "" else HOME.get(w.region.id, ["kavce"]).pick_random()
	var d: Dictionary = KINDS[k]
	var fw := Vector3(vel.x, 0, vel.z)
	fw = fw.normalized() if fw.length() > 8.0 else Vector3.FORWARD
	var side := fw.cross(Vector3.UP) * _rng.randf_range(30.0, 95.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
	var c := cam + fw * _rng.randf_range(620.0, 860.0) + side
	var g := w.region.obstacle(c.x, c.z)
	c.y = clampf(cam.y + _rng.randf_range(-35.0, 25.0), g + d.agl[0], maxf(g + d.agl[1], cam.y - 120.0))
	var n := _rng.randi_range(d.n[0], d.n[1])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _bird()
	mm.instance_count = n
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/bird.gdshader")
		w.register(m)
		for q: Array in [["col_top", d.top], ["col_low", d.low], ["col_tip", d.tip]]: m.set_shader_parameter(q[0], q[1])
		_mats[k] = m
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _mats[k]
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var b: Array[Dictionary] = []
	for i in n:
		var glide: bool = _rng.randf() < 0.25 and d.form == "roj"
		mm.set_instance_custom_data(i, Color(_rng.randf(), d.hz * _rng.randf_range(0.88, 1.12), d.flap * (0.25 if glide else _rng.randf_range(0.8, 1.1)), _rng.randf_range(0.8, 1.2)))
		b.append({p = Vector3.INF, v = Vector3.ZERO, push = Vector3.ZERO, s = d.span * _rng.randf_range(0.88, 1.1), a = _rng.randf() * TAU, k = Vector3(_rng.randf_range(0.5, 1.1), _rng.randf_range(0.35, 0.9), _rng.randf_range(0.5, 1.1)), r = sqrt(_rng.randf())})
	var dir := (fw.rotated(Vector3.UP, _rng.randf_range(-2.4, 2.4)) * float(d.v)) if d.form != "krouzi" else Vector3.ZERO
	flocks.append({c = c, dir = dir, d = d, node = node, birds = b, t = _rng.randf() * 50.0, sgn = 1.0 if _rng.randf() < 0.5 else -1.0, scare = 0.0})

func _flock(f: Dictionary, cam: Vector3, dt: float) -> void:
	f.t += dt
	var d: Dictionary = f.d
	var mm: MultiMesh = (f.node as MultiMeshInstance3D).multimesh
	f.dir = (f.dir as Vector3).rotated(Vector3.UP, sin(f.t * 0.21) * 0.12 * dt)
	var c: Vector3 = f.c + f.dir * dt
	var ah := c + (f.dir as Vector3) * 4.0
	c.y = lerpf(c.y, maxf(c.y, maxf(w.region.obstacle(c.x, c.z), w.region.obstacle(ah.x, ah.z)) + d.agl[0]), minf(dt * 0.8, 1.0))
	f.c = c
	var fw: Vector3 = (f.dir as Vector3).normalized()
	var rt := fw.cross(Vector3.UP)
	var near := cam.distance_to(c) < 260.0
	var br: Array = f.birds
	for i in br.size():
		var b: Dictionary = br[i]
		var o: Vector3
		match d.form:
			"klin": # klín s mírným pohupováním
				var s := 1.0 if i % 2 else -1.0
				var row := ceilf(i * 0.5)
				o = rt * s * row * 2.7 - fw * row * 2.5 + Vector3.UP * sin(f.t * 0.7 + i * 0.9) * 0.5
			"krouzi": # stoupavý proud: kruhy v různých výškách
				var a: float = f.sgn * f.t * d.v / d.r + b.a
				o = Vector3(cos(a), 0, sin(a)) * d.r * (0.75 + 0.35 * b.r) + Vector3.UP * (b.a * 7.0 - 20.0 + sin(f.t * 0.13 + b.a) * 10.0)
			_: # roj: každý pták má vlastní dráhu, celek se rozpíná a stahuje
				var q: float = f.t * 0.55
				var k: Vector3 = b.k
				var br_: float = d.r * (0.75 + 0.25 * sin(f.t * 0.31)) * (0.35 + 0.65 * b.r)
				o = Vector3(sin(q * k.x + b.a), 0.45 * sin(q * k.y * 1.3 + b.a * 2.0), cos(q * k.z + b.a * 1.3)) * br_
		# rozprchnutí před letadlem
		var p: Vector3 = c + o + b.push
		if near:
			var away := p - (cam + _vel * 0.35)
			var l := away.length()
			if l < 75.0: b.push += (away / maxf(l, 1.0) + Vector3(0, 0.25, 0)) * (75.0 - l) * 0.75 * dt
		b.push = (b.push as Vector3) * (1.0 - 0.22 * dt)
		var v: Vector3 = (p - b.p) / dt if (b.p as Vector3).is_finite() else (fw * d.v if fw != Vector3.ZERO else Vector3.FORWARD)
		var pv: Vector3 = b.v if b.v != Vector3.ZERO else v
		v = pv.lerp(v, minf(dt * 5.0, 1.0))
		var ac := (v - pv) / dt
		b.p = p
		b.v = v
		var z := -v.normalized() if v.length() > 0.5 else Vector3.BACK
		var up := (Vector3.UP + ac.limit_length(14.0) * 0.07).normalized()
		if absf(up.dot(z)) > 0.96: up = Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT
		var x := up.cross(z).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(x, z.cross(x), z) * float(b.s), p))

## Síť ptáka s rozpětím 1 (letí směrem -Z)
static func _bird() -> ArrayMesh:
	if _mesh: return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# tělo: z, poloměr, výška
	var pr := [[-0.255, 0.0, 0.004], [-0.225, 0.008, 0.005], [-0.20, 0.022, 0.010], [-0.165, 0.024, 0.010], [-0.13, 0.026, 0.004], [-0.05, 0.043, 0.0], [0.05, 0.040, 0.0], [0.13, 0.022, 0.004], [0.18, 0.012, 0.006]]
	for i in pr.size() - 1:
		for j in 7:
			var q: Array[Vector3] = []
			var nn: Array[Vector3] = []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = e[1] / 7.0 * TAU
				var r: Array = pr[e[0]]
				q.append(Vector3(cos(a) * r[1], sin(a) * r[1] * 0.9 + r[2], r[0]))
				nn.append(Vector3(cos(a), sin(a), 0.0))
			for k: int in [0, 2, 1, 0, 3, 2]:
				st.set_uv(Vector2.ZERO)
				st.set_normal(nn[k])
				st.add_vertex(q[k])
	var tri := func(v: Array, wing: float) -> void:
		for p: Vector3 in v:
			st.set_uv(Vector2(p.x * 2.0, wing))
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	# ocas
	tri.call([Vector3(-0.010, 0.006, 0.12), Vector3(0.010, 0.006, 0.12), Vector3(0.045, 0.006, 0.27)], 0.0)
	tri.call([Vector3(-0.010, 0.006, 0.12), Vector3(0.045, 0.006, 0.27), Vector3(-0.045, 0.006, 0.27)], 0.0)
	# křídla: x, náběžná hrana, odtoková hrana
	var wp := [[0.02, -0.085, 0.085], [0.12, -0.115, 0.075], [0.22, -0.125, 0.055], [0.33, -0.085, 0.060], [0.42, -0.030, 0.075], [0.50, 0.050, 0.085]]
	for s: float in [-1.0, 1.0]:
		for i in wp.size() - 1:
			var a: Array = wp[i]
			var b: Array = wp[i + 1]
			var q := [Vector3(s * a[0], 0.012, a[1]), Vector3(s * b[0], 0.012, b[1]), Vector3(s * b[0], 0.006, b[2]), Vector3(s * a[0], 0.006, a[2])]
			if s < 0.0: q = [q[1], q[0], q[3], q[2]]
			tri.call([q[0], q[1], q[2]], 1.0)
			tri.call([q[0], q[2], q[3]], 1.0)
	_mesh = st.commit()
	return _mesh

# --- padákové kluzáky ---
const CLOTH := [[Color(0.80, 0.10, 0.05), Color(0.95, 0.92, 0.88)], [Color(0.95, 0.55, 0.03), Color(0.10, 0.10, 0.12)], [Color(0.05, 0.28, 0.65), Color(0.95, 0.85, 0.10)], [Color(0.10, 0.50, 0.25), Color(0.95, 0.95, 0.92)], [Color(0.55, 0.08, 0.45), Color(0.98, 0.60, 0.15)]]

func _gliders(start: Array) -> void:
	var tries := 0
	while gliders.size() < 7 and tries < 400:
		tries += 1
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(900.0, 7000.0)
		var x: float = start[0] + cos(a) * r
		var z: float = start[1] + sin(a) * r
		if maxf(absf(x), absf(z)) > 11000.0: continue
		var n := w.region.normal(x, z)
		if n.y > 0.80 or n.y < 0.45 or Vector2(n.x, n.z).normalized().dot(Vector2(w.sun_dir.x, w.sun_dir.z).normalized()) < 0.2: continue
		var node := MeshInstance3D.new()
		node.mesh = _wing(CLOTH[gliders.size() % CLOTH.size()])
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.7
		m.backlight_enabled = true
		m.backlight = Color(0.35, 0.35, 0.35)
		node.material_override = m
		node.visibility_range_end = 5000.0
		add_child(node)
		var o := Vector3(n.x, 0, n.z).normalized()
		var p := Vector3(x, 0, z) + o * 110.0
		p.y = maxf(w.region.obstacle(x, z), w.region.obstacle(p.x, p.z)) + _rng.randf_range(60.0, 150.0)
		gliders.append({node = node, p = p, o = o, a = _rng.randf() * TAU, s = _rng.randf_range(0.045, 0.06)})

func _glide(g: Dictionary) -> void:
	# ležatá osma podél svahu
	var f := func(q: float) -> Vector3:
		var al: Vector3 = (g.o as Vector3).cross(Vector3.UP)
		return g.p + al * sin(q) * 170.0 + (g.o as Vector3) * sin(q * 2.0) * 45.0 + Vector3.UP * sin(q * 0.37) * 25.0
	var q: float = g.a + t * g.s
	var p: Vector3 = f.call(q)
	var v: Vector3 = f.call(q + 0.02) - p
	var v2: Vector3 = f.call(q + 0.06) - f.call(q + 0.04)
	var turn := signf(v.cross(v2).y) * minf(v.normalized().angle_to(v2.normalized()) * 9.0, 0.6)
	(g.node as Node3D).global_transform = Transform3D(Basis.looking_at(v.normalized() if v.length() > 0.001 else Vector3.FORWARD, Vector3.UP).rotated(v.normalized(), -turn), p)

static func _wing(c: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 22
	var prof := [[-0.5, 0.0], [-0.38, 0.09], [-0.15, 0.13], [0.15, 0.08], [0.5, 0.0], [0.15, -0.01], [-0.3, -0.02]]
	var pt := func(i: int, j: int) -> Vector3:
		var s := (i / float(N) * 2.0 - 1.0)
		var a := s * 1.05
		var ch := 2.7 * sqrt(maxf(1.0 - pow(absf(s), 2.6), 0.03))
		var q: Array = prof[j % prof.size()]
		var bulge := 1.0 + 0.10 * (0.0 if i % 2 else 1.0)
		return Vector3(sin(a) * 5.4, 1.6 + cos(a) * 4.8 + q[1] * ch * bulge, q[0] * ch + 0.5 * s * s)
	for i in N:
		var k: Color = c[1] if (i / 2) % 5 == 2 or i < 2 or i >= N - 2 else c[0]
		for j in prof.size():
			for e: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_color(k if j < 4 else k.darkened(0.25))
				st.add_vertex(pt.call(i + e[0], j + e[1]))
	# šňůry a pilot v sedačce
	var bar := func(a: Vector3, b: Vector3, r: float, col: Color) -> void:
		var z := (b - a).normalized()
		var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized() * r
		var y := z.cross(x)
		var q := [x, y, -x, -y]
		for i in 4:
			for v: Vector3 in [a + q[i], b + q[i], b + q[(i + 1) % 4], a + q[i], b + q[(i + 1) % 4], a + q[(i + 1) % 4]]:
				st.set_color(col)
				st.add_vertex(v)
	for i in range(1, N, 3):
		for j in [1, 3]: bar.call(pt.call(i, j), Vector3(0.22 if i > N / 2 else -0.22, -0.1, 0.0), 0.008, Color(0.35, 0.35, 0.35))
	bar.call(Vector3(0, 0.15, 0.12), Vector3(0, -0.55, 0.05), 0.24, Color(0.10, 0.11, 0.14))
	bar.call(Vector3(0, -0.45, 0.1), Vector3(0, -0.35, -0.75), 0.17, Color(0.08, 0.09, 0.12))
	bar.call(Vector3(0, 0.22, 0.05), Vector3(0, 0.48, 0.03), 0.14, c[0])
	st.generate_normals()
	return st.commit()
