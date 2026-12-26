class_name Rings
extends Node3D
## Trať z kruhů položená nad skutečný terén.

signal passed(i: int, gold: bool)
signal missed(i: int)
signal finished()

var sim: Sim
var nodes: Array[Node3D] = []
var data: Array[Dictionary] = [] # pos, dir, r, gold, state
var next := 0
var n_pass := 0
var n_miss := 0
var active := false
var curve: Curve3D
var laps_n := 1
func track() -> float: return curve.get_baked_length() * laps_n # celková délka
var closed := false
var lights: Array[ShaderMaterial] = []
const R := 20.0

## body: [x, z, výška nad terénem] ; spacing rozestup v metrech
static func make_curve(reg: Region, pts: Array, closed := false) -> Curve3D:
	var v: Array[Vector3] = []
	for p: Array in pts: v.append(Vector3(p[0], p[2] if p.size() > 3 else reg.obstacle(p[0], p[1]) + p[2], p[1]))
	# body s absolutní výškou už mají odstup od domů spočítaný předem
	if not pts.is_empty() and pts[0].size() > 3: pts = pts.map(func(p: Array) -> Array: return [p[0], p[1], 14.0])
	# hustší body, výška sleduje terén s vyhlazením
	var c := Curve3D.new()
	var n := v.size()
	var dense: Array[Vector3] = []
	var agls: Array[float] = []
	var segs := n if closed else n - 1
	for i in segs:
		var p0 := v[posmod(i - 1, n)] if closed or i > 0 else v[i] * 2.0 - v[i + 1]
		var p1 := v[i]
		var p2 := v[(i + 1) % n]
		var p3 := v[(i + 2) % n] if closed or i + 2 < n else p2 * 2.0 - p1
		var st := maxi(2, int(p1.distance_to(p2) / 90.0))
		for k in st:
			var f := float(k) / st
			dense.append(p1.cubic_interpolate(p2, p0, p3, f))
			agls.append(lerpf(pts[i][2], pts[(i + 1) % n][2], f))
	if not closed:
		dense.append(v[-1])
		agls.append(pts[-1][2])
	var m := dense.size()
	var ys := PackedFloat32Array()
	for i in m: ys.append(maxf(dense[i].y, reg.obstacle(dense[i].x, dense[i].z) + agls[i] * 0.75))
	for pass_ in 14:
		var y2 := ys.duplicate()
		for i in m:
			var a := ys[posmod(i - 1, m)] if closed or i > 0 else ys[i]
			var b := ys[(i + 1) % m] if closed or i < m - 1 else ys[i]
			y2[i] = (a + b + ys[i] * 2.0) * 0.25
			# omezení strmosti
			y2[i] = maxf(y2[i], maxf(a, b) - 90.0 * 0.42)
			y2[i] = maxf(y2[i], reg.obstacle(dense[i].x, dense[i].z) + minf(agls[i] * 0.7, 60.0))
		ys = y2
	for i in m: dense[i].y = ys[i]
	for i in m:
		var a := dense[posmod(i - 1, m)] if closed or i > 0 else dense[i]
		var b := dense[(i + 1) % m] if closed or i < m - 1 else dense[i]
		var t := (b - a) / 6.0
		c.add_point(dense[i], -t, t)
	if closed: c.add_point(dense[0], -(dense[1] - dense[-1]) / 6.0, (dense[1] - dense[-1]) / 6.0)
	c.bake_interval = 20.0
	return c

func setup(s: Sim, pts: Array, count: int, opts := {}) -> void:
	sim = s
	closed = opts.get("closed", false)
	if opts.get("rev", false):
		pts = pts.duplicate()
		pts.reverse()
	curve = make_curve(s.world.region, pts, closed)
	var L := curve.get_baked_length()
	var start: float = opts.get("start", 600.0)
	var laps: int = opts.get("laps", 1)
	laps_n = laps
	var per := count
	for lap in laps:
		for i in per:
			var o: float = (start + (L - start) * float(i) / per) if opts.get("closed", false) else start + (L - start - 100.0) * float(i) / maxf(per - 1, 1)
			var so := o + L * lap
			o = fposmod(o, L)
			var p := curve.sample_baked(o, true)
			var q := curve.sample_baked(minf(o + 30.0, L), true)
			var q0 := curve.sample_baked(maxf(o - 30.0, 0.0), true)
			if opts.has("weave"):
				# slalom: kruhy střídavě u jedné a druhé stěny, pokud je tam volno
				var sd := (q - q0).cross(Vector3.UP).normalized() * float(opts.weave) * (1.0 if i % 2 else -1.0)
				for f: float in [1.0, 0.7, 0.45, 0.2]:
					if s.world.region.obstacle(p.x + sd.x * f * 1.25, p.z + sd.z * f * 1.25) < p.y - 22.0:
						p += sd * f
						break
			var gold := (i % int(opts.get("gold_every", 5))) == 3
			data.append({pos = p, dir = (q - q0).normalized(), r = R * (0.72 if gold else 1.0) * float(opts.get("scale", 1.0)), gold = gold, state = 0, node = i, s = so})
	if opts.has("weave"):
		# natočení kruhů do směru skutečné dráhy
		for i in data.size():
			var a: Vector3 = data[maxi(i - 1, 0)].pos
			var b: Vector3 = data[mini(i + 1, data.size() - 1)].pos
			data[i].dir = (b - a).normalized()
	_clear_lines(per)
	for i in per: _spawn(data[i])
	_mark()

## Přímá spojnice sousedních kruhů nesmí vést svahem; menší přesahy se řeší zvýšením kruhů.
func _clear_lines(per: int) -> void:
	var reg := sim.world.region
	var up := PackedFloat32Array()
	up.resize(per)
	for it in 10:
		var any := false
		for i in (per if closed else per - 1):
			var a: Vector3 = data[i].pos
			var b: Vector3 = data[(i + 1) % per].pos
			var n := maxi(4, int(a.distance_to(b) / 50.0))
			var ra := 0.0
			var rb := 0.0
			for k in range(1, n):
				var f := float(k) / n
				var q := a.lerp(b, f)
				var need := reg.obstacle(q.x, q.z) + 26.0 - q.y
				if need > 0.0:
					ra = maxf(ra, need * (1.0 - f) * 1.5)
					rb = maxf(rb, need * f * 1.5)
			if ra + rb < 0.5: continue
			any = true
			for c: Array in [[i, ra], [(i + 1) % per, rb]]:
				var add := minf(c[1], 150.0 - up[c[0]])
				up[c[0]] += add
				data[c[0]].pos.y += add
		if not any: break
	for i in data.size():
		if i >= per: data[i].pos.y = data[i % per].pos.y
	for i in data.size():
		if closed or (i > 0 and i < data.size() - 1):
			var a: Vector3 = data[posmod(i - 1, data.size())].pos
			var b: Vector3 = data[(i + 1) % data.size()].pos
			var h := Vector2(data[i].dir.x, data[i].dir.z).length()
			var sl := (b.y - a.y) / maxf(Vector2(b.x - a.x, b.z - a.z).length(), 1.0)
			if up[i % per] > 1.0: data[i].dir = Vector3(data[i].dir.x, h * sl, data[i].dir.z).normalized()

## Bod trati ve vzdálenosti s od začátku, zvednutý nad terén
func path_at(s: float) -> Vector3:
	var L := curve.get_baked_length()
	return curve.sample_baked(fposmod(s, L) if closed else clampf(s, 0.0, L), true)

static var _scene: PackedScene
func _spawn(d: Dictionary) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = d.pos
	n.look_at(d.pos + d.dir, Vector3.UP if absf(d.dir.y) < 0.98 else Vector3.RIGHT)
	var k: float = d.r / R
	n.scale = Vector3(k, k, k)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ring_light.gdshader")
	var path := "res://models/env/ring_gate.glb"
	if ResourceLoader.exists(path):
		if _scene == null: _scene = load(path)
		var g := _scene.instantiate()
		n.add_child(g)
		for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var sm := mi.mesh.surface_get_material(s)
				if sm and sm.resource_name.to_lower().contains("ring_light"): mi.set_surface_override_material(s, m)
		Mats.convert(g, sim.world)
	else:
		var mi := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = R
		t.outer_radius = R + 1.4
		mi.mesh = t
		mi.rotation_degrees.x = 90
		mi.material_override = m
		n.add_child(mi)
	# jemná záře v ploše kruhu
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(R * 2.6, R * 2.6)
	q.mesh = qm
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/ring_glow.gdshader")
	q.material_override = gm
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(q)
	nodes.append(n)
	n.set_meta("m", m)
	n.set_meta("g", gm)

func _mark() -> void:
	for i in nodes.size():
		var st := 3 # vzdálený
		for j in range(next, mini(next + 3, data.size())):
			if data[j].node == i:
				st = 0 if j == next else 1
				break
		if st == 3:
			# poslední stav
			for j in range(next - 1, maxi(-1, next - 3), -1):
				if data[j].node == i:
					st = 2 if data[j].state == 1 else 4
					break
		var gold: bool = data[i].gold
		var c: Color = [Color(1.0, 0.75, 0.1) if gold else Color(1.0, 0.36, 0.05), Color(1.0, 0.75, 0.1) if gold else Color(0.9, 0.9, 1.0), Color(0.15, 1.0, 0.35), Color(0.55, 0.6, 0.7), Color(1.0, 0.08, 0.05)][st]
		var e: float = [14.0, 3.0, 9.0, 1.2, 3.0][st]
		(nodes[i].get_meta("m") as ShaderMaterial).set_shader_parameter("c", Vector3(c.srgb_to_linear().r, c.srgb_to_linear().g, c.srgb_to_linear().b) * e)
		var g: ShaderMaterial = nodes[i].get_meta("g")
		g.set_shader_parameter("c", Vector3(c.srgb_to_linear().r, c.srgb_to_linear().g, c.srgb_to_linear().b))
		g.set_shader_parameter("amt", [1.0, 0.25, 0.5, 0.0, 0.0][st])

func current() -> Dictionary:
	return data[next] if next < data.size() else {}

func step(p0: Vector3, p1: Vector3) -> void:
	if not active or next >= data.size(): return
	var d: Dictionary = data[next]
	var a: float = (p0 - d.pos).dot(d.dir)
	var b: float = (p1 - d.pos).dot(d.dir)
	if a < 0.0 and b >= 0.0:
		var q := p0.lerp(p1, a / (a - b))
		var off := q.distance_to(d.pos)
		if off < d.r * 1.02:
			d.state = 1
			n_pass += 1
			next += 1
			passed.emit(next - 1, d.gold)
			_mark()
		elif off < 700.0: _miss()
	elif b > 0.0 and b < 900.0 and p1.distance_to(d.pos) > 220.0: _miss()
	elif next + 1 < data.size():
		# hráč kruh vynechal a prolétl dalším
		var e: Dictionary = data[next + 1]
		var a2: float = (p0 - e.pos).dot(e.dir)
		var b2: float = (p1 - e.pos).dot(e.dir)
		if a2 < 0.0 and b2 >= 0.0 and p1.distance_to(e.pos) < e.r:
			_miss()
			e.state = 1
			n_pass += 1
			next += 1
			passed.emit(next - 1, e.gold)
			_mark()
	if next >= data.size() and active:
		active = false
		finished.emit()

func _miss() -> void:
	data[next].state = 2
	n_miss += 1
	next += 1
	missed.emit(next - 1)
	_mark()

## Uražená vzdálenost podél trati (pro pořadí v závodě)
func progress(p: Vector3) -> float:
	if next >= data.size(): return data[-1].s + 1.0
	return data[next].s - p.distance_to(data[next].pos)
