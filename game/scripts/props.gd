class_name Props
extends Node3D
## Letiště, lodě, lanovka, ovce a vodopády podle údajů oblasti.

const D := "res://models/env/"
var w: World
var reg: Region
var boats: Array[Dictionary] = []
var cabins: Array[Dictionary] = []
var falls: Array[ShaderMaterial] = []
var _mist: ShaderMaterial
var sock: Node3D
var radars: Array[Node] = []
var cable: Array[Vector3] = []
var t := 0.0
var _rng := RandomNumberGenerator.new()

func setup(world: World) -> void:
	w = world
	reg = w.region
	if DisplayServer.get_name() == "headless": return
	_rng.seed = 7
	for f in w.fields:
		if f.deck: _ship(f)
		_papi(f)
	if reg.city: return # město má vlastní vybavení
	if reg.meta.has("airfield"): _airfield(reg.meta.airfield)
	_boats()
	if reg.id == "hallstatt": _cable(Vector2(5600, -920), Vector2(4830, 700), 5)
	if w.winter < 0.5: _sheep()
	_falls()

func _glb(n: String) -> Node3D:
	if not ResourceLoader.exists(D + n + ".glb"): return null
	var r := (load(D + n + ".glb") as PackedScene).instantiate() as Node3D
	Mats.convert(r, w, {snowy = 1.0 if w.winter > 0.5 and not n.begins_with("boat") else 0.0})
	return r

func _put(n: String, p: Vector3, yaw: float, vis := 3000.0) -> Node3D:
	var r := _glb(n)
	if r == null: return null
	add_child(r)
	r.position = p
	r.rotation.y = yaw
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = vis
	return r

func _mesh(n: String) -> Array:
	var r := _glb(n)
	if r == null: return []
	var m := r.find_children("*", "MeshInstance3D", true, false)
	var o := [m[0].mesh, m[0].get_surface_override_material(0)] if m.size() > 0 else []
	r.free()
	return o

func _airfield(a: Dictionary) -> void:
	var h := deg_to_rad(float(a.heading))
	var f := Vector3(sin(h), 0, -cos(h))
	var r := Vector3(cos(h), 0, sin(h))
	var c := Vector3(a.x, 0, a.z)
	var L := float(a.length)
	var W := 24.0
	# dráha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(L / 10.0)
	for i in n + 1:
		for j in 3:
			var p := c + f * (float(i) / n - 0.5) * L + r * (j - 1) * W * 0.5
			st.set_uv(Vector2(float(i) / n, j * 0.5))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, reg.ground(p.x, p.z) + 0.18, p.z))
	for i in n:
		for j in 2:
			var k := i * 3 + j
			for q: int in [k, k + 3, k + 1, k + 1, k + 3, k + 4]: st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/runway.gdshader")
	w.register(m)
	m.set_shader_parameter("t_a", load("res://textures/asphalt_ah.webp"))
	m.set_shader_parameter("dim", Vector2(L, W))
	m.set_shader_parameter("snowy", 1.0 if w.winter > 0.5 else 0.0)
	m.set_shader_parameter("edge_light", 1.0 if w.moon else 1.0 - smoothstep(0.04, 0.22, w.sun_dir.y))
	m.set_shader_parameter("wetness", w.weather.rain * (1.0 - w.winter))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# strana s volnějším a rovnějším terénem
	var sd := 1.0
	var e := [0.0, 0.0]
	for s in 2:
		for k in 9:
			var p := c + f * (k - 4) * 40.0 + r * (75.0 if s == 0 else -75.0)
			e[s] += absf(reg.ground(p.x, p.z) - reg.ground(c.x, c.z)) + (40.0 if reg.is_water(p.x, p.z) else 0.0)
	if e[1] < e[0]: sd = -1.0
	var at := func(along: float, side: float) -> Vector3:
		var p := c + f * along + r * side * sd
		return Vector3(p.x, reg.ground(p.x, p.z), p.z)
	var yaw_r := atan2(-(-r * sd).z, (-r * sd).x) # +X směrem k dráze
	for k in 3: _put("hangar_small", at.call(-60.0 - k * 34.0, 62.0), yaw_r, 4000.0)
	_put("control_tower", at.call(20.0, 58.0), yaw_r, 5000.0)
	_put("fuel_tank", at.call(60.0, 56.0), yaw_r + PI * 0.5, 2000.0)
	var ws := _put("windsock", at.call(-15.0, 34.0), 0.0, 2000.0)
	if ws: sock = ws.find_child("windsock_sleeve*", true, false) as Node3D
	var lm := _mesh("runway_light")
	if lm.size() > 0:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = lm[0]
		var cnt := int(L / 50.0) + 1
		mm.instance_count = cnt * 2
		for i in cnt:
			for s in 2:
				var p := c + f * (float(i) / (cnt - 1) - 0.5) * L + r * (W * 0.5 + 1.5) * (1 if s else -1)
				mm.set_instance_transform(i * 2 + s, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.5), Vector3(p.x, reg.ground(p.x, p.z), p.z)))
		var x := MultiMeshInstance3D.new()
		x.multimesh = mm
		x.material_override = lm[1]
		x.visibility_range_end = 2500.0
		add_child(x)

## Letadlová loď
func _ship(f: Field) -> void:
	var n := _glb("carrier")
	if n == null: return
	add_child(n)
	n.global_transform = f.ship
	var tm := w.terrain.mat as ShaderMaterial
	tm.set_shader_parameter("lod_a", Vector4(f.ship.origin.x, f.ship.origin.z, f.ship.basis.x.x, f.ship.basis.x.z))
	tm.set_shader_parameter("lod_on", 1.0)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): m.extra_cull_margin = 20.0
	if w.night > 0.4:
		# palubní reflektory z nástavby: přistávací pruh, příď a samotná věž
		for q: Array in [[Vector3(18, 34, 6), Vector3(-10, 17, 62), 55.0, 1.0], [Vector3(18, 34, -16), Vector3(-14, 17, -48), 55.0, 1.0], [Vector3(18, 36, -4), Vector3(-14, 17, 4), 58.0, 0.55], [Vector3(-2, 19, 4), Vector3(24, 32, -4), 40.0, 0.35]]:
			var l := SpotLight3D.new()
			n.add_child(l)
			l.position = q[0]
			l.basis = Basis.looking_at(q[1] - q[0], Vector3.UP)
			l.spot_angle = q[2]
			l.spot_range = 150.0
			l.spot_attenuation = 0.8
			l.spot_angle_attenuation = 0.7
			l.light_color = Color(1.0, 0.82, 0.58)
			l.light_energy = 32.0 * float(q[3]) * w.night
			l.light_specular = 0.4
			l.shadow_enabled = false
	for i in 3: radars.append(n.find_child("Radar_%d" % (i + 1), true, false))

## Sestupová světla vedle bodu dotyku; na lodi optický systém s pohyblivou koulí
func _papi(f: Field) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(p: Vector3, a: float, k: float, c := Color.WHITE) -> void:
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(c)
			st.set_uv(q)
			st.set_uv2(Vector2(a, k))
			st.add_vertex(p)
	if f.deck:
		if f.lens == Vector3.INF: return
		for i in 5:
			for s: float in [-1.0, 1.0]: add.call(f.lens + f.right * s * (1.6 + i * 0.7), 0.0, 1.0, Color(0.05, 1.0, 0.25))
		add.call(f.lens, 0.0, 2.0)
		for i in 18:
			# osa a okraje přistávacího pruhu
			for s: float in [-1.0, 0.0, 1.0]: add.call(f.pos + f.dir * f.length * (i / 17.0 - 0.5) + f.right * f.width * 0.5 * s + Vector3(0, 0.15, 0), 0.0, 3.0, Color(0.35, 0.34, 0.3) if s != 0.0 else Color(0.25, 0.4, 0.9))
	else:
		for s: float in [-1.0, 1.0]:
			for i in 4:
				var p := f.pos + f.dir * (f.aim() - f.length * 0.5) + f.right * s * (f.width * 0.5 + 8.0 + i * 5.0)
				p.y = reg.ground(p.x, p.z) + 0.7
				add.call(p, f.slope + [-0.9, -0.35, 0.35, 0.9][3 - i], 0.0)
		for i in 11:
			# práh zelený, konec červený
			var x := f.right * (i / 10.0 - 0.5) * f.width
			for e: float in [-1.0, 1.0]:
				var p := f.pos + f.dir * e * f.length * 0.5 + x
				p.y = reg.ground(p.x, p.z) + 0.45
				add.call(p, 0.0, 3.0, Color(0.05, 0.9, 0.2) if e < 0.0 else Color(0.9, 0.04, 0.02))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/papi.gdshader")
	m.set_shader_parameter("smer", f.dir)
	m.set_shader_parameter("jas", 0.5 if w.moon else 1.6)
	m.set_shader_parameter("dal", 0.55 * smoothstep(0.3, 1.0, w.night))
	n.material_override = w.register(m)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 30.0
	add_child(n)

func _boats() -> void:
	var ws: Array = reg.meta.get("water", [])
	var spots: Array[Array] = []
	for d: Dictionary in ws:
		if float(d.get("area", 0)) < 350000.0 or w.winter > 0.5: continue
		var b: Array = d.bbox
		var n := clampi(int(sqrt(float(d.area)) / 240.0), 2, 14)
		var fer := 1 if float(d.area) > 4e6 else 0
		if reg.id == "geiranger" and float(d.area) > 1e7: fer = 3
		for i in n + fer:
			for tr in 80:
				var p := Vector2(_rng.randf_range(b[0], b[2]), _rng.randf_range(b[1], b[3]))
				if maxf(absf(p.x), absf(p.y)) > 11300.0: continue
				if _open(p, 170.0 if i < fer else 60.0):
					spots.append([p, float(d.level), i < fer, _rng.randf()])
					break
	for s in spots:
		var kind: String = "boat_ferry" if s[2] else ("boat_sail" if s[3] < 0.55 and w.weather.wind < 9.0 else "boat_small")
		var n := _put(kind, Vector3(s[0].x, s[1], s[0].y), 0.0, 9000.0 if s[2] else 3500.0)
		if n == null: continue
		boats.append({n = n, p = s[0], a = _rng.randf() * TAU, y = float(s[1]), v = 6.0 if s[2] else (2.5 if kind == "boat_sail" else 4.0), tn = 0.0, look = 260.0 if s[2] else 90.0, ph = _rng.randf() * 9.0, sail = kind == "boat_sail"})

func _open(p: Vector2, r: float) -> bool:
	if not w.sail(p.x, p.y, 60.0): return false
	for k in 8:
		var q := p + Vector2.from_angle(k * TAU / 8.0) * r
		if not reg.is_water(q.x, q.y): return false
	return true

func _cable(a: Vector2, b: Vector2, n: int) -> void:
	var pts: Array[Vector3] = []
	var yaw := atan2(-(b - a).y, (b - a).x)
	for i in n:
		var p := a.lerp(b, float(i) / (n - 1))
		var y := reg.ground(p.x, p.y)
		_put("cable_pylon", Vector3(p.x, y, p.y), yaw, 6000.0)
		pts.append(Vector3(p.x, y + 33.66, p.y))
	var side := Vector3(sin(yaw), 0, cos(yaw)) * 5.3
	var im := ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.05, 0.055)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, m)
	for s: float in [-1.0, 1.0]:
		for i in n - 1:
			for k in 12:
				var p := _sag(pts, i + k / 12.0) + side * s
				var q := _sag(pts, i + (k + 1) / 12.0) + side * s
				for o: Vector3 in [Vector3(0, 0.1, 0), side.normalized() * 0.1]:
					for v: Vector3 in [p - o, p + o, q + o, p - o, q + o, q - o, p - o, q + o, p + o, p - o, q - o, q + o]: im.surface_add_vertex(v)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.visibility_range_end = 2500.0
	add_child(mi)
	cable = pts
	for s: float in [-1.0, 1.0]:
		var c := _put("cable_car", pts[0], yaw, 4000.0)
		if c: cabins.append({n = c, s = s, side = side * s})

func _sag(pts: Array[Vector3], u: float) -> Vector3:
	var i := clampi(int(u), 0, pts.size() - 2)
	var f := u - i
	var p := pts[i].lerp(pts[i + 1], f)
	p.y -= pts[i].distance_to(pts[i + 1]) * 0.035 * 4.0 * f * (1.0 - f)
	return p

func _sheep() -> void:
	var r := _glb("sheep_flock")
	if r == null: return
	var sm := r.find_child("sheep_flock*", true, false) as MeshInstance3D
	if sm == null: sm = r.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh := sm.mesh
	var mat := sm.get_surface_override_material(0)
	r.free()
	var made := 0
	for tr in 4000:
		if made >= 60: break
		var x := _rng.randf_range(-11000, 11000)
		var z := _rng.randf_range(-11000, 11000)
		var k := reg.mask(x, z)
		if k.r > 0.05 or k.g > 0.05 or k.b > 0.1 or k.a > 0.1: continue
		var n := reg.normal(x, z)
		var y := reg.ground(x, z)
		if n.y < 0.95 or y > 2000.0: continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.set_surface_override_material(0, mat)
		var yaw := _rng.randf() * TAU
		var bx := Vector3(cos(yaw), 0, sin(yaw))
		bx = (bx - n * bx.dot(n)).normalized()
		mi.transform = Transform3D(Basis(bx, n, bx.cross(n)), Vector3(x, y, z))
		mi.visibility_range_end = 900.0
		add_child(mi)
		made += 1

## Vodopády: pás vody vedený po spádnici strmým úsekem
func _falls() -> void:
	var foam := w._load_tex("foam")
	var l: Array = reg.meta.get("waterfalls", [])
	for d: Dictionary in l:
		var many := str(d.get("name", "")).to_lower().contains("sju") or str(d.get("name", "")).to_lower().contains("sedm") or str(d.get("name", "")).to_lower().contains("syv")
		if d.has("line"):
			# tok je zmapovaný, pás vody vede přesně po něm
			_water(_along(d.line), foam, clampf(float(d.drop) * 0.05, 9.0, 24.0) * _rng.randf_range(0.8, 1.2))
			continue
		var rep := 6 if many else 1
		for k in rep:
			var off := (k - rep * 0.5 + _rng.randf_range(-0.25, 0.25)) * 55.0
			_fall(Vector2(d.x, d.z), off, foam, (13.0 if many else 19.0) * _rng.randf_range(0.6, 1.25))

func _fall(c: Vector2, off: float, foam: Texture2D, wid: float) -> void:
	# nejstrmější místo v okolí
	var best := c
	var bs := 0.0
	for j in range(-6, 7):
		for i in range(-6, 7):
			var q := c + Vector2(i, j) * 30.0
			var s := 1.0 - reg.normal(q.x, q.y).y
			if s > bs:
				bs = s
				best = q
	if bs < 0.22: return
	var n0 := reg.normal(best.x, best.y)
	best += Vector2(-n0.z, n0.x).normalized() * off
	# nahoru po spádnici k hraně, potom dolů
	var p := best
	for i in 40:
		var n := reg.normal(p.x, p.y)
		if n.y > 0.80: break
		p -= Vector2(n.x, n.z).normalized() * 6.0
	var pts: Array[Vector3] = []
	var dirv := Vector2.ZERO
	for i in 130:
		var n := reg.normal(p.x, p.y)
		pts.append(Vector3(p.x, reg.surface(p.x, p.y), p.y) + n * 1.6)
		var g := Vector2(n.x, n.z)
		if (n.y > 0.90 and i > 8) or reg.is_water(p.x, p.y): break
		dirv = (dirv * 0.6 + g.normalized() * 0.4).normalized()
		p += dirv * 5.0
	if pts.size() < 8 or pts[0].y - pts[-1].y < 45.0: return
	_water(pts, foam, wid)

## Body po pěti metrech podél lomené čáry [[x, z], …], kousek před povrchem skály
func _along(l: Array) -> Array[Vector3]:
	var o: Array[Vector3] = []
	var hi := INF
	for i in l.size() - 1:
		var a := Vector2(l[i][0], l[i][1])
		var b := Vector2(l[i + 1][0], l[i + 1][1])
		var n := maxi(int(a.distance_to(b) / 5.0), 1)
		for k in n + (1 if i == l.size() - 2 else 0):
			var p := a.lerp(b, float(k) / n)
			var g := Vector3(p.x, minf(reg.surface(p.x, p.y), hi), p.y)
			hi = g.y
			g += reg.normal(p.x, p.y) * 1.6
			# svislý pád se rozdělí, aby se pás na hraně nelámal
			if not o.is_empty():
				var c := int(o[-1].distance_to(g) / 9.0)
				var f := o[-1]
				for j in range(1, c): o.append(f.lerp(g, float(j) / c))
			o.append(g)
	return o

func _water(pts: Array[Vector3], foam: Texture2D, wid: float) -> void:
	if pts.size() < 4: return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := 0.0
	for i in range(1, pts.size()): L += pts[i].distance_to(pts[i - 1])
	wid *= clampf(L / 190.0, 0.8, 1.7)
	var acc := 0.0
	for i in pts.size():
		if i > 0: acc += pts[i].distance_to(pts[i - 1])
		var tn := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var nn := reg.normal(pts[i].x, pts[i].z)
		var sd := tn.cross(nn).normalized()
		var ww := wid * (0.45 + 0.75 * acc / L)
		for s in 2:
			st.set_uv(Vector2(s, acc / L))
			st.set_color(Color(smoothstep(0.86, 0.62, nn.y), 0, 0))
			st.set_normal(nn)
			st.add_vertex(pts[i] + sd * ww * (s - 0.5) * 2.0)
	for i in pts.size() - 1:
		var k := i * 2
		for q: int in [k, k + 1, k + 2, k + 1, k + 3, k + 2]: st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/waterfall.gdshader")
	w.register(m)
	m.set_shader_parameter("t_f", foam)
	m.set_shader_parameter("len", L)
	m.set_shader_parameter("ice", 1.0 if w.winter > 0.5 else 0.0)
	falls.append(m)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 12000.0
	add_child(mi)
	# tříšť tam, kde končí svislý pád
	var foot := pts.size() - 1
	for i in range(mini(8, pts.size() - 1), pts.size()):
		if reg.normal(pts[i].x, pts[i].z).y > 0.80 and pts[0].y - pts[i].y > 40.0:
			foot = i
			break
	if _mist == null:
		_mist = ShaderMaterial.new()
		_mist.shader = load("res://shaders/mist.gdshader")
		w.register(_mist)
		_mist.set_shader_parameter("t_f", foam)
		_mist.set_shader_parameter("sky_amb", w.amb)
		_mist.set_shader_parameter("sun_col", w.sun_col)
		falls.append(_mist)
	if w.winter < 0.5:
		for i in 4:
			var q := MeshInstance3D.new()
			q.mesh = QuadMesh.new()
			q.material_override = _mist
			var sz := clampf(L * 0.20, 26.0, 75.0) * (1.0 - 0.13 * i)
			q.scale = Vector3(sz * 1.5, sz, 1.0)
			var pp := pts[maxi(foot - i * 3, 0)]
			q.position = pp + Vector3(_rng.randf_range(-10, 10), sz * 0.22, _rng.randf_range(-10, 10)) + reg.normal(pp.x, pp.z) * 9.0
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.visibility_range_end = 6000.0
			add_child(q)

func step(dt: float) -> void:
	t += dt
	for m in falls: m.set_shader_parameter("wtime", fmod(w.wtime, 3600.0))
	for i in radars.size(): if radars[i]: (radars[i] as Node3D).rotation.y = -t * [0.6, 0.95, 1.7][i]
	if sock: sock.global_rotation.y = atan2(-w.wind.z, w.wind.x) + sin(t * 1.3) * 0.12 + sin(t * 3.1) * 0.05
	for b in boats:
		b.tn -= dt
		if b.tn < 0.0:
			b.tn = 0.4
			var f := Vector2.from_angle(b.a) * float(b.look)
			b.turn = 0.0
			if not w.sail(b.p.x + f.x, b.p.y + f.y) or maxf(absf(b.p.x + f.x), absf(b.p.y + f.y)) > 11500.0:
				var l := Vector2.from_angle(b.a - 0.9) * float(b.look)
				b.turn = -0.12 if w.sail(b.p.x + l.x, b.p.y + l.y) else 0.12
		b.a += float(b.get("turn", 0.0)) * dt
		b.p += Vector2.from_angle(b.a) * float(b.v) * dt
		var n: Node3D = b.n
		var vl := reg.vlny.lod(Vector3(b.p.x, b.y, b.p.y), Vector2.from_angle(b.a), 40.0 if b.look > 200.0 else 8.0)
		n.position = Vector3(b.p.x, b.y + vl.x + sin(t * 0.8 + b.ph) * 0.05, b.p.y)
		n.rotation = Vector3(vl.z + sin(t * 0.9 + b.ph) * (0.09 if b.sail else 0.012), -b.a, vl.y + sin(t * 0.7 + b.ph) * 0.012)
	for c in cabins:
		var T := 420.0
		var u := absf(fmod(t / T + (0.0 if c.s > 0 else 1.0), 2.0) - 1.0)
		(c.n as Node3D).position = _sag(cable, smoothstep(0.0, 1.0, u) * 0.5 * (cable.size() - 1.001) + u * 0.5 * (cable.size() - 1.001)) + c.side
