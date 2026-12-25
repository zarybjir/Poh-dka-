class_name Svetla
## Kulisy ze světla: šachta s prachem, lávopád, proud lávy.
## Kužel světla shora: p = pata, h = výška, r0 nahoře, r1 dole, naklon ve stupních doprava.
static func sachta(l: Level, p: Vector3, h: float, r0: float, r1: float, naklon := 0.0, c := Color(1, .95, .8), sila := .5) -> MeshInstance3D:
	var q := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r0; cm.bottom_radius = r1; cm.height = h; cm.radial_segments = 32; cm.rings = 6; cm.cap_top = false; cm.cap_bottom = false; q.mesh = cm; var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/sachta.gdshader"); mt.set_shader_parameter("barva", c); mt.set_shader_parameter("sila", sila); q.material_override = mt
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ; l.ter.add_child(q); q.basis = Basis(Vector3(.707, 0, -.707), deg_to_rad(naklon)); q.position = p + q.basis.y * h * .5; return q
## Svislý lávopád čelem ke kameře, p = střed horní hrany.
static func lavopad(l: Level, p: Vector3, sirka: float, vyska: float, dal := 0.0, mlhy := Color(.5, .2, .4)) -> MeshInstance3D:
	var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(sirka, vyska); q.mesh = m; var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/lavopad.gdshader"); mt.set_shader_parameter("sirka", sirka); mt.set_shader_parameter("vyska", vyska); mt.set_shader_parameter("dal", dal); mt.set_shader_parameter("mlhy", mlhy); q.material_override = mt
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; l.ter.add_child(q); q.rotation.y = -PI / 4; q.position = p - Vector3.UP * vyska * .5; return q
## Proud lávy na zemi: pás od a k b.
static func proud(l: Level, a: Vector3, b: Vector3, sirka: float) -> MeshInstance3D:
	var q := MeshInstance3D.new(); var m := PlaneMesh.new(); m.size = Vector2(sirka, a.distance_to(b)); q.mesh = m; var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/voda.gdshader"); mt.set_shader_parameter("zhne", 1.0); mt.set_shader_parameter("pena", Color(1, .9, .4)); q.material_override = mt
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ; l.ter.add_child(q); q.position = (a + b) * .5; q.rotation.y = atan2(b.x - a.x, b.z - a.z); return q
## Záře za siluetou, p = střed, r = poloměr.
static func zare(l: Level, p: Vector3, r: float, c: Color, sila := .5, paprsky := .4) -> MeshInstance3D:
	var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2.ONE * 2.0; q.mesh = m; var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/zare.gdshader"); mt.set_shader_parameter("barva", c); mt.set_shader_parameter("sila", sila); mt.set_shader_parameter("paprsky", paprsky); q.material_override = mt
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ; q.scale = Vector3(r, r, 1); q.position = p; l.ter.add_child(q); l.obri.append(q); return q
## Třpyt: hvězdičky, které na ploše problikávají.
static func trpyt(l: Level, p: Vector3, pul: Vector3, c: Color, n := 24, vel := .5) -> CPUParticles3D:
	var q := CPUParticles3D.new(); var m := QuadMesh.new(); m.size = Vector2.ONE * vel; m.material = Fx.pmat("hvezda"); q.mesh = m; q.amount = n; q.lifetime = 1.5; q.preprocess = 1.5; q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; q.emission_box_extents = pul; q.gravity = Vector3.ZERO; q.initial_velocity_max = .1; q.angle_max = 90; q.color = c; q.scale_amount_min = .4
	var cu := Curve.new(); cu.add_point(Vector2(0, 0)); cu.add_point(Vector2(.5, 1)); cu.add_point(Vector2(1, 0)); q.scale_amount_curve = cu; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.position = p; q.rotation.y = -PI / 4; l.ter.add_child(q); l.obri.append(q); return q
## Zesílí odlesky lesklých hmot jedné věci (vlastní kopie materiálu).
static func lesk(n: Node, k: float) -> void:
	if n is MeshInstance3D: for i in n.get_surface_override_material_count(): var m := n.get_surface_override_material(i) as ShaderMaterial; if m and m.shader == preload("res://shaders/lesk.gdshader"): m = m.duplicate(); m.set_shader_parameter("sila", k); n.set_surface_override_material(i, m)
	for c in n.get_children(): lesk(c, k)
## Závěs polární záře na obzoru vyhlídky.
static func polarni(l: Level, p: Vector3, sirka: float, vyska: float, c0 := Color(.10, 1.0, .55), c1 := Color(.62, .25, 1.0), sila := 1.0) -> MeshInstance3D:
	var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(sirka, vyska); q.mesh = m; var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/polarni.gdshader"); mt.set_shader_parameter("c0", c0); mt.set_shader_parameter("c1", c1); mt.set_shader_parameter("sila", sila); q.material_override = mt
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ; q.rotation.y = -PI / 4; q.position = p + Vector3.UP * vyska * .5; l.ter.add_child(q); l.obri.append(q); return q
## Bod vyhlídky: vp metrů vpravo, dal metrů dozadu.
static func bod(x: float, y: float, z: float, vp: float, dal: float) -> Vector3: return Vector3(x, y, z) + Kamera.right() * vp + Kamera.up_dir() * dal
