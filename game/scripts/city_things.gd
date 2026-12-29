class_name CityThings
extends Node3D
## Význačné stavby, lodě, lampy, semafory, vodojemy a palmy.

const M := "res://models/city/"
var w: World
var city: City
var boxes: Array = []
var boats: Array[Dictionary] = []
var _obj: ShaderMaterial
var _glow: ShaderMaterial
var _sets: Array[Dictionary] = []
var _last := Vector3(1e9, 0, 0)
var _k := 1.0
var _rng := RandomNumberGenerator.new()

# noční nasvícení: barva, síla, výška dosahu světlometů, podíl rozsvícených oken
const FLOOD := {
	empire_state = [Color(1.0, 0.93, 0.82), 0.6, 900.0, 0.45], chrysler = [Color(1.0, 0.92, 0.75), 0.5, 900.0, 0.4], socha_svobody = [Color(0.86, 1.0, 0.92), 2.4, 400.0, 0.3],
	burj_khalifa = [Color(0.85, 0.92, 1.0), 0.35, 2000.0, 0.45], burj_al_arab = [Color(0.45, 0.72, 1.0), 1.5, 500.0, 0.4], atlantis = [Color(1.0, 0.72, 0.5), 1.6, 300.0, 0.5],
	most_brooklyn = [Color(1.0, 0.80, 0.55), 1.0, 300.0, 0.0], most_manhattan = [Color(0.75, 0.85, 1.0), 0.8, 300.0, 0.0], most_williamsburg = [Color(1.0, 0.85, 0.65), 0.6, 300.0, 0.0], most_queensboro = [Color(1.0, 0.82, 0.6), 0.7, 300.0, 0.0], most_george_washington = [Color(0.9, 0.95, 1.0), 0.8, 400.0, 0.0],
	one_vanderbilt = [Color(0.85, 0.93, 1.0), 0.35, 900.0, 0.55], flatiron = [Color(1.0, 0.82, 0.6), 1.2, 200.0, 0.4], msg = [Color(0.6, 0.6, 1.0), 1.0, 100.0, 0.5], vessel = [Color(1.0, 0.75, 0.5), 1.8, 100.0, 0.5], oculus = [Color(0.95, 0.97, 1.0), 2.0, 100.0, 0.5], cayan = [Color(1.0, 0.9, 0.75), 0.25, 600.0, 0.5], jumeirah_beach_hotel = [Color(1.0, 0.85, 0.65), 0.7, 200.0, 0.55], ain_dubai = [Color(0.6, 0.75, 1.0), 1.8, 400.0, 0.5],
	dubai_frame = [Color(1.0, 0.78, 0.40), 1.6, 500.0, 0.3], museum_budoucnosti = [Color(0.95, 0.97, 1.0), 1.1, 300.0, 0.5],
}

func setup(world: World, c: City, dir: String) -> void:
	w = world
	city = c
	_rng.seed = 5
	_obj = city._mat("veci")
	_glow = city._mat("svetlo")
	_landmarks()
	_towers()
	_lamps(dir)
	_palms(dir)
	_boats()

func _palms(dir: String) -> void:
	if not FileAccess.file_exists(dir + "palmy.json"): return
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "palmy.json"))
	var b := Region._zst(dir + "palmy.zst", int(j.pocet) * 8)
	var o := {}
	for c: Array in j.dlazdice:
		var k := int(c[0])
		var ox := (k % 32) * 768.0 - 12288.0 - 384.0
		var oz := (k / 32) * 768.0 - 12288.0 - 384.0
		var l := []
		for i in range(int(c[1]), int(c[1]) + int(c[2])):
			var r := b.decode_u16(i * 8 + 6)
			var s := 0.75 + 0.5 * (r % 101) / 100.0
			l.append(Transform3D(Basis(Vector3.UP, r / 65535.0 * TAU).scaled_local(Vector3(0.9 + 0.1 * s, s, 0.9 + 0.1 * s)), Vector3(b.decode_u16(i * 8) / 65535.0 * 1536.0 + ox, b.decode_u16(i * 8 + 2) / 65.535 - 20.0, b.decode_u16(i * 8 + 4) / 65535.0 * 1536.0 + oz)))
		o[k] = l
	_group("palma", o, 220.0, 1400.0, true)

func _solid(id: String, h: float) -> Array:
	var f: Array = FLOOD.get(id, [Color.WHITE, 0.0, 300.0, 0.45])
	var a := city._mat("stavba")
	var b := city._mat("veci")
	for m: ShaderMaterial in [a, b]:
		m.set_shader_parameter("flood_c", f[0])
		m.set_shader_parameter("flood", f[1])
		m.set_shader_parameter("flood_h", f[2])
	a.set_shader_parameter("vyska", h)
	a.set_shader_parameter("lit", f[3])
	return [a, b]

func _landmarks() -> void:
	var f := M + "stavby.json"
	if not FileAccess.file_exists(f): return
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(f)):
		if s.region != w.region.id: continue
		var y := 0.0 if String(s.id).begins_with("most") else maxf(w.region.ground(s.x, s.z), 0.0)
		if s.has("y"): y = s.y
		var rot := deg_to_rad(float(s.get("rot_y_deg", 0.0)))
		var ms := _solid(s.id, s.height)
		var R := 0.0
		for k in 2:
			var p: String = M + s.id + ("_dal" if k else "") + ".glb"
			if not ResourceLoader.exists(p): continue
			var r := (load(p) as PackedScene).instantiate() as Node3D
			add_child(r)
			r.position = Vector3(s.x, y, s.z)
			r.rotation.y = rot
			for mi: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var n := (mi.mesh.surface_get_material(i).resource_name if mi.mesh.surface_get_material(i) else "").to_lower()
					mi.set_surface_override_material(i, ms[0] if n.begins_with("fasada") else (_glow if n.begins_with("svetlo") else ms[1]))
				var sz := mi.get_aabb().size
				R = maxf(R, sz.length() * 0.5)
				var sw := 1600.0 + R * 2.0
				if k == 0: mi.visibility_range_end = sw
				else: mi.visibility_range_begin = sw
		for b: Dictionary in s.get("collision", []):
			var ct := Vector2(b.x, b.z).rotated(-rot) + Vector2(s.x, s.z)
			var ax := Vector2.from_angle(float(b.rot_rad)).rotated(-rot)
			var hf := Vector2(b.half_len, b.half_wid)
			boxes.append([ct, hf.length_squared(), ax, hf, y + float(b.y0), y + float(b.y1)])

func _mesh(n: String) -> Mesh:
	var p := M + "veci/" + n + ".glb"
	if not ResourceLoader.exists(p): return null
	var r := (load(p) as PackedScene).instantiate()
	var m: Mesh = (r.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	r.free()
	return m

## Skupina stejných věcí. Vzdálené tvary leží v pevných dlaždicích 768 m, blízké se vybírají z okolí kamery;
## hranici mezi nimi hlídá shader podle vzdálenosti, takže se dlaždice za letu nemusí skládat znovu.
func _group(n: String, items: Dictionary, near: float, far: float, leaf := false) -> void:
	var a := _mesh(n)
	var b := _mesh(n + "_dal")
	if a == null or b == null: return
	var ms := []
	for k in 2:
		var m := city._mat("veci")
		m.set_shader_parameter("leaf", 1.0 if leaf else 0.0)
		m.set_shader_parameter("cut", Vector2(near, far) if k else Vector2(-1.0, near))
		ms.append(m)
	var buf := {}
	var tl := []
	for k: int in items:
		var f := PackedFloat32Array()
		f.resize(items[k].size() * 12)
		var o := 0
		for t: Transform3D in items[k]:
			for r in 3:
				f[o] = t.basis.x[r]; f[o + 1] = t.basis.y[r]; f[o + 2] = t.basis.z[r]; f[o + 3] = t.origin[r]
				o += 4
		buf[k] = f
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = b
		mm.instance_count = items[k].size()
		mm.buffer = f
		var x := MultiMeshInstance3D.new()
		x.multimesh = mm
		x.material_override = ms[1]
		x.visible = false
		add_child(x)
		tl.append([x, Vector2((k % 32) * 768.0 - 12288.0 + 384.0, (k / 32) * 768.0 - 12288.0 + 384.0)])
	var nm := MultiMesh.new()
	nm.transform_format = MultiMesh.TRANSFORM_3D
	nm.mesh = a
	var q := MultiMeshInstance3D.new()
	q.multimesh = nm
	q.material_override = ms[0]
	q.custom_aabb = AABB(Vector3(-13000, -50, -13000), Vector3(26000, 700, 26000))
	add_child(q)
	_sets.append({near = near, far = far, mats = ms, buf = buf, tiles = tl, mm = nm, node = q})

static func _tile(x: float, z: float) -> int:
	return clampi(int((z + 12288.0) / 768.0), 0, 31) * 32 + clampi(int((x + 12288.0) / 768.0), 0, 31)

static func _add(o: Dictionary, p: Vector3, yaw: float, s := Vector3.ONE) -> void:
	var k := _tile(p.x, p.z)
	if not o.has(k): o[k] = []
	o[k].append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(s), p))

func _towers() -> void:
	var o := {}
	for t: Array in city.info.towers: _add(o, Vector3(t[0], t[1], t[2]), t[3], Vector3.ONE * _rng.randf_range(0.85, 1.2))
	if not o.is_empty(): _group("vodojem", o, 260.0, 3200.0)

func _lamps(dir: String) -> void:
	var n := int(city.roads.lights)
	var b := Region._zst(dir + "svetla.zst", n * 8)
	var lamp := {}
	var sig := {}
	var ny := w.region.id == "newyork"
	for c: Array in city.roads.light_tiles:
		var k := int(c[0])
		var ox := (k % 32) * 768.0 - 12288.0 - 384.0
		var oz := (k / 32) * 768.0 - 12288.0 - 384.0
		var L := []
		var S := []
		for i in range(int(c[1]), int(c[1]) + int(c[2])):
			var t := b.decode_u16(i * 8 + 6)
			var kd := t & 15
			if kd > 2: continue
			var p := Vector3(b.decode_u16(i * 8) / 65535.0 * 1536.0 + ox, b.decode_u16(i * 8 + 2) / 65.535 - 20.0, b.decode_u16(i * 8 + 4) / 65535.0 * 1536.0 + oz)
			var a := (t & 0xfff0) / 65535.0 * TAU
			# rameno míří nad vozovku
			var bs := Basis(Vector3.UP, atan2(-cos(a), -sin(a)))
			if kd == 2:
				p.y -= 5.4
				S.append(Transform3D(bs, p))
			elif ny:
				var s := 1.0 if kd == 0 else 1.3
				p.y -= 8.6 if kd == 0 else 11.5
				L.append(Transform3D(bs.scaled_local(Vector3.ONE * s), p))
			else:
				p.y -= 8.6 if kd == 0 else 11.5
				L.append(Transform3D(bs.scaled_local(Vector3.ONE * (0.66 if kd == 0 else 0.86)), p))
		if not L.is_empty(): lamp[k] = L
		if not S.is_empty(): sig[k] = S
	_group("lampa" if ny else "lampa_dubaj", lamp, 160.0, 900.0)
	if ny: _group("semafor", sig, 160.0, 700.0)

func _open(p: Vector2, r: float) -> bool:
	if not w.sail(p.x, p.y, 60.0): return false
	for k in 8:
		var q := p + Vector2.from_angle(k * TAU / 8.0) * r
		if maxf(absf(q.x), absf(q.y)) > 11900.0 or not w.region.is_water(q.x, q.y): return false
	return true

func _boats() -> void:
	# druh, počet, volná voda kolem, rychlost, oblasti [x0, z0, x1, z1]
	var plan: Array = [["trajekt", 7, 230.0, 8.0, [-5200, -6000, 2500, 9000]], ["kontejnerova_lod", 3, 420.0, 5.0, [-9000, 3500, -2000, 11500]], ["remorker", 9, 80.0, 5.0, [-9000, -8000, 4500, 11000]], ["clun", 16, 60.0, 11.0, [-6000, -9000, 5500, 9000]], ["plachetnice", 14, 70.0, 3.0, [-6000, -9000, 3500, 9500]], ["jachta", 8, 90.0, 6.0, [-6000, -8000, 4500, 9000]]] if w.region.id == "newyork" else \
		[["abra", 16, 26.0, 3.0, [4500, -11800, 11000, -3500]], ["dhow", 14, 55.0, 3.5, [4000, -12000, 11000, -4000]], ["jachta", 22, 70.0, 6.0, [-12000, -3000, 1500, 11500]], ["clun", 18, 50.0, 11.0, [-12000, -9000, 6000, 11500]], ["dhow", 6, 120.0, 4.0, [-9000, -9000, 2000, 5000]], ["plachetnice", 10, 90.0, 3.0, [-12000, -8000, 1000, 8000]], ["kontejnerova_lod", 2, 700.0, 5.0, [-8000, -11000, 0, -3000]]]
	for q: Array in plan:
		var me := _mesh(q[0])
		if me == null: continue
		var far := _mesh(q[0] + "_dal")
		var L := me.get_aabb().size.z
		for i in int(q[1]):
			for t in 60:
				var p := Vector2(_rng.randf_range(q[4][0], q[4][2]), _rng.randf_range(q[4][1], q[4][3]))
				if not _open(p, q[2]): continue
				var n := Node3D.new()
				add_child(n)
				for k in 2:
					var x := MeshInstance3D.new()
					x.mesh = far if k and far else me
					x.material_override = _obj
					if k: x.visibility_range_begin = 300.0 + L * 6.0
					else: x.visibility_range_end = 300.0 + L * 6.0
					if k: x.visibility_range_end = 2500.0 + L * 60.0
					n.add_child(x)
				boats.append({n = n, p = p, a = _rng.randf() * TAU, v = q[3], look = float(q[2]) + L, tn = 0.0, ph = _rng.randf() * 9.0, y = w.region.water_level(p.x, p.y)})
				break

func step(dt: float) -> void:
	for b in boats:
		b.ph += dt
		var f := Vector2(sin(b.a), -cos(b.a))
		b.tn -= dt
		if b.tn <= 0.0:
			b.tn = 0.8
			b["turn"] = 0.0
			if not w.sail(b.p.x + f.x * b.look, b.p.y + f.y * b.look) or maxf(absf(b.p.x), absf(b.p.y)) > 11700.0:
				var l := Vector2(sin(b.a - 0.8), -cos(b.a - 0.8)) * float(b.look)
				b["turn"] = -1.0 if w.sail(b.p.x + l.x, b.p.y + l.y) else 1.0
		b.a += float(b.get("turn", 0.0)) * dt * minf(4.0 / sqrt(float(b.look)), 0.5)
		b.p += f * float(b.v) * dt
		var n: Node3D = b.n
		var vl := w.region.vlny.lod(Vector3(b.p.x, float(b.y), b.p.y), f, clampf(float(b.look) * 0.4, 8.0, 90.0))
		n.position = Vector3(b.p.x, float(b.y) + vl.x + sin(b.ph * 0.9) * 0.05, b.p.y)
		n.rotation = Vector3(vl.y + sin(b.ph * 0.7) * 0.008, -b.a, -vl.z + sin(b.ph * 0.8) * 0.02)

func set_view(k: float) -> void:
	_k = 0.75 + 0.25 * k
	_last = Vector3(1e9, 0, 0)

var _tm := 0.0
var _c2 := Vector3.INF
func update_cam(c: Vector3, c2 := Vector3.INF) -> void:
	_c2 = c2
	var now := w.wtime
	step(clampf(now - _tm, 0.0, 0.1))
	_tm = now
	if _sets.is_empty(): return
	for g: Dictionary in _sets:
		for m: ShaderMaterial in g.mats:
			m.set_shader_parameter("cam", c)
			m.set_shader_parameter("cam2", c2 if c2.is_finite() else c)
	if c.distance_squared_to(_last) > 90000.0:
		_last = c
		for g: Dictionary in _sets: _near(g, c)
	else:
		# každý snímek jedna skupina
		_last = c
		_turn = (_turn + 1) % (_sets.size() * 4)
		if _turn < _sets.size(): _near(_sets[_turn], c)

var _turn := 0
func _near(g: Dictionary, c: Vector3) -> void:
	var R: float = g.far * _k
	(g.mats[1] as ShaderMaterial).set_shader_parameter("cut", Vector2(g.near, R))
	var p := Vector2(c.x, c.z)
	var two := _c2.is_finite()
	var p2 := Vector2(_c2.x, _c2.z)
	for t: Array in g.tiles: (t[0] as Node3D).visible = p.distance_to(t[1]) < R + 650.0 or two and p2.distance_to(t[1]) < R + 650.0
	var rn: float = g.near + 60.0
	var o := PackedFloat32Array()
	for e in (2 if two else 1):
		var q := c if e == 0 else _c2
		for z in range(int((q.z - rn + 12288.0) / 768.0), int((q.z + rn + 12288.0) / 768.0) + 1):
			for x in range(int((q.x - rn + 12288.0) / 768.0), int((q.x + rn + 12288.0) / 768.0) + 1):
				if x < 0 or z < 0 or x > 31 or z > 31 or not g.buf.has(z * 32 + x): continue
				var f: PackedFloat32Array = g.buf[z * 32 + x]
				for i in range(0, f.size(), 12):
					if absf(f[i + 3] - q.x) >= rn or absf(f[i + 11] - q.z) >= rn: continue
					# okolí obou hráčů se může překrývat, každá věc se kreslí jednou
					if e == 1 and absf(f[i + 3] - c.x) < rn and absf(f[i + 11] - c.z) < rn: continue
					o.append_array(f.slice(i, i + 12))
	var mm: MultiMesh = g.mm
	var n := o.size() / 12
	if n > mm.instance_count: mm.instance_count = n + 64
	mm.visible_instance_count = n
	if n > 0:
		o.resize(mm.instance_count * 12)
		mm.buffer = o
