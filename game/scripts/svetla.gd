class_name Svetla
extends Node3D
## Noční světla lodí a letadla: svítící body, reflektory s paprskem ve vzduchu a jejich odrazy na vodě.
## Odrazy počítá shader vody (lampy.gdshaderinc) z nejbližších zdrojů. Ve dne nic z toho neběží.

const NEJVIC := 12
const REFLEKTORU := 3 # tolik nejbližších lodí má skutečné světlo na hladině, paprsek mají všechny blízké
const RUDA := Color(1.0, 0.05, 0.03)
const ZELENA := Color(0.05, 1.0, 0.30)
const BILA := Color(1.0, 0.86, 0.66)

var w: World
var lode: Array[Dictionary] = [] # n uzel, body [místo, barva, svítivost], reflektor místo nebo INF, vpred osa přídě
var _spot: Array[SpotLight3D] = []
var _kuzel: ArrayMesh
var _t := 0.0
var _letadla: Array = []
var _vlhko := 1.0

static func patri(world: World) -> bool: return world.moon or world.sun_dir.y < 0.02

func setup(world: World) -> void:
	w = world
	# ve vlhkém vzduchu, dešti a oparu je paprsek vidět víc
	_vlhko = clampf(0.75 + 1.3 * float(w.weather.rain) + 9000.0 * float((w.weather.fog as Vector3).x) * 0.5, 0.75, 2.2)
	for i in REFLEKTORU:
		var l := SpotLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.62)
		l.spot_range = 160.0
		l.spot_angle = 13.0
		l.spot_attenuation = 1.0
		l.spot_angle_attenuation = 0.7
		l.light_specular = 1.0
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_spot.append(l)

## Loď: rozměry z modelu, příď míří podél osy vpred (jednotkový vektor v jejích souřadnicích)
func lod(n: Node3D, box: AABB, vpred: Vector3, reflektor := true) -> void:
	var bok := vpred.cross(Vector3.UP) # pravý bok
	var c := box.get_center()
	var L := absf(box.size.dot(vpred.abs()))
	var S := absf(box.size.dot(bok.abs()))
	var y := box.position.y + box.size.y * 0.55 if box.size.y < 20.0 else box.position.y + 14.0
	var k := clampf(L / 24.0, 0.5, 3.0)
	var pr := Vector3(c.x, 0, c.z) + vpred * L * 0.22
	var body := [[pr - bok * S * 0.46 + Vector3(0, y, 0), RUDA, 70.0 * k], [pr + bok * S * 0.46 + Vector3(0, y, 0), ZELENA, 70.0 * k],
		[Vector3(c.x, y * 0.8, c.z) - vpred * L * 0.47, BILA, 60.0 * k], [Vector3(c.x, box.end.y * 0.92, c.z), BILA, 90.0 * k]]
	# prosvětlená okna trajektů a větších lodí
	if not w.region.city:
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for s in mi.get_surface_override_material_count():
				var mm := mi.get_surface_override_material(s) as ShaderMaterial
				if mm: mm.set_shader_parameter("okna", -0.75 * 2.4 / maxf(w.base_exposure, 0.3))
	var d := {n = n, body = body, vpred = vpred, refl = Vector3.INF, L = L}
	n.add_child(_plosky(body, 0.10 + 0.05 * k))
	if reflektor:
		d.refl = Vector3(c.x, y + box.size.y * 0.12, c.z) + vpred * L * 0.30
		d.k = _paprsek(n, d.refl, vpred + Vector3(0, -0.055, 0), clampf(L * 2.2, 55.0, 130.0))
	lode.append(d)

static func box(n: Node3D) -> AABB:
	var o := AABB()
	var inv := n.global_transform.affine_inverse()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := (inv * m.global_transform) * m.get_aabb()
		o = b if o.size == Vector3.ZERO else o.merge(b)
	return o

func letadlo(a: Aircraft) -> void:
	var s := float(a.stats.get("span", 10.0)) * 0.5
	var l := float(a.stats.get("length", 9.0)) * 0.5
	var d := {a = a, body = [[Vector3(-s, 0, 0), RUDA, 60.0], [Vector3(s, 0, 0), ZELENA, 60.0], [Vector3(0, 0, l), BILA, 45.0]], l = l}
	d.k = _paprsek(a, Vector3(0, -0.4, -l * 0.8), Vector3(0, -0.12, -1), 110.0)
	var s2 := SpotLight3D.new()
	s2.light_color = Color(1.0, 0.95, 0.84)
	s2.spot_range = 320.0
	s2.spot_angle = 17.0
	s2.spot_attenuation = 0.9
	s2.spot_angle_attenuation = 0.6
	s2.shadow_enabled = false
	a.add_child(s2)
	s2.transform = Transform3D(Basis.looking_at(Vector3(0, -0.13, -1).normalized(), Vector3.UP), Vector3(0, -0.4, -l * 0.8))
	d.spot = s2
	_letadla.append(d)

func _plosky(body: Array, vel: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in body:
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(e[1])
			st.set_uv(c)
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(e[0])
	var q := MeshInstance3D.new()
	q.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pozicni.gdshader")
	m.set_shader_parameter("size", vel)
	m.set_shader_parameter("jas", 3.0)
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.extra_cull_margin = 40.0
	return q

func _paprsek(kam: Node3D, p: Vector3, smer: Vector3, delka: float) -> MeshInstance3D:
	if _kuzel == null: _kuzel = _udelej_kuzel()
	var q := MeshInstance3D.new()
	q.mesh = _kuzel
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/reflektor.gdshader")
	m.set_shader_parameter("delka", delka)
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kam.add_child(q)
	q.transform = Transform3D(Basis.looking_at(smer.normalized(), Vector3.UP).scaled_local(Vector3(delka * 0.17, delka * 0.17, delka)), p)
	return q

## Jednotkový kužel podél -Z, poloměr na konci 1
static func _udelej_kuzel() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 28
	var M := 8
	for j in M:
		for i in N:
			var q: Array[Vector2] = [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			for v in q:
				var a := TAU * v.x / N
				var t := v.y / M
				var r := lerpf(0.012, 1.0, t)
				st.set_normal(Vector3(cos(a), sin(a), 0.17).normalized())
				st.set_uv(Vector2(v.x / N, t))
				st.add_vertex(Vector3(cos(a) * r, sin(a) * r, -t))
	return st.commit()

func step(dt: float, cam: Vector3) -> void:
	_t = fmod(_t + dt, 3600.0)
	zisk = 2.4 / maxf(w.base_exposure, 0.3)
	var bl: Array = []
	for d in lode:
		var v := (d.n as Node3D).global_position.distance_to(cam)
		if d.has("k"):
			var k: MeshInstance3D = d.k
			k.visible = v < 2600.0
			if k.visible: _nastav(k, 0.040 * (1.0 - smoothstep(1500.0, 2600.0, v)))
		if v < 2200.0: bl.append([v - float(d.L), d])
	bl.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var L: Array[Vector4] = []
	var B: Array[Vector4] = []
	for d: Dictionary in _letadla:
		var a: Aircraft = d.a
		var ok := is_instance_valid(a) and not a.dead and a.visible
		if not ok:
			if is_instance_valid(a): (d.spot as SpotLight3D).visible = false
			continue
		var agl := a.global_position.y - w.region.surface(a.global_position.x, a.global_position.z)
		# přistávací světlo svítí nízko nad zemí
		var sv := 1.0 - smoothstep(140.0, 260.0, agl)
		(d.k as MeshInstance3D).visible = sv > 0.01
		if sv > 0.01: _nastav(d.k, 0.10 * sv)
		var sp := d.spot as SpotLight3D
		sp.visible = sv > 0.01
		sp.light_energy = 220.0 * sv / maxf(w.base_exposure, 0.3)
		if agl > 420.0: continue
		for e: Array in d.body: _pridej(L, B, a.global_transform * (e[0] as Vector3), e[1], float(e[2]), 600.0)
		if a.boosting: _pridej(L, B, a.global_transform * Vector3(0, 0, float(d.l) + 1.5), Color(1.0, 0.42, 0.14), 260.0, 700.0)
	for x: Array in bl:
		var d: Dictionary = x[1]
		var n: Node3D = d.n
		for e: Array in d.body: _pridej(L, B, n.global_transform * (e[0] as Vector3), e[1], float(e[2]), 900.0)
	for i in REFLEKTORU:
		var s := _spot[i]
		var d: Dictionary = bl[i][1] if i < bl.size() else {}
		s.visible = not d.is_empty() and (d.refl as Vector3).is_finite() and float(bl[i][0]) < 900.0
		if not s.visible: continue
		var n: Node3D = d.n
		s.global_transform = Transform3D(Basis.looking_at(n.global_basis * ((d.vpred as Vector3) + Vector3(0, -0.09, 0)), Vector3.UP), n.global_transform * (d.refl as Vector3))
		s.light_energy = 26.0 / maxf(w.base_exposure, 0.3)
	var m := w.terrain.mat as ShaderMaterial
	m.set_shader_parameter("lamp_n", L.size())
	if L.is_empty(): return
	while L.size() < NEJVIC:
		L.append(Vector4.ZERO)
		B.append(Vector4.ZERO)
	m.set_shader_parameter("lampy", L)
	m.set_shader_parameter("lampy_b", B)

func _nastav(k: MeshInstance3D, s: float) -> void:
	var m := k.material_override as ShaderMaterial
	m.set_shader_parameter("sila", s * _vlhko / maxf(w.base_exposure, 0.3) * 2.4)
	m.set_shader_parameter("cas", _t)

static var zisk := 1.0 # delší expozice potřebuje slabší světla
static func _pridej(L: Array[Vector4], B: Array[Vector4], p: Vector3, c: Color, i: float, dosah: float) -> void:
	if L.size() >= NEJVIC: return
	L.append(Vector4(p.x, p.y, p.z, i * zisk))
	B.append(Vector4(c.r, c.g, c.b, dosah))
