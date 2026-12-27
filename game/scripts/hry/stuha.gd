class_name Stuha
extends MeshInstance3D
## Rovná čára na zemi: nitka, rýha od brusle, nakreslený obrys. body jsou ve světových souřadnicích.
var _im := ImmediateMesh.new()
static var _m: StandardMaterial3D
static func nova(par: Node) -> Stuha:
	if _m == null: _m = StandardMaterial3D.new(); _m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _m.vertex_color_use_as_albedo = true; _m.vertex_color_is_srgb = true; _m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := Stuha.new(); q.mesh = q._im; q.top_level = true; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.material_override = _m; par.add_child(q); q.global_transform = Transform3D.IDENTITY; return q
## b2 = druhá barva pro střídání (kroucená příze); zuz = ke konci se zužuje.
func kresli(b: Array, sir: float, c: Color, dy := .0, b2 := Color(0, 0, 0, 0), zuz := false) -> void:
	_im.clear_surfaces(); if b.size() < 2: return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in b.size():
		var d: Vector3 = b[mini(i + 1, b.size() - 1)] - b[maxi(i - 1, 0)]; var s := Vector3(-d.z, 0, d.x).normalized() * sir * .5 * (float(i) / b.size() if zuz else 1.0); var q: Vector3 = b[i] + Vector3.UP * dy
		_im.surface_set_color(b2 if b2.a > 0.0 and i % 4 < 2 else c); _im.surface_add_vertex(q - s); _im.surface_set_color(b2 if b2.a > 0.0 and i % 4 > 1 else c); _im.surface_add_vertex(q + s)
	_im.surface_end()
## Hladká křivka danými body [x,z], vzorkovaná po kroku k.
static func krivka(b: Array, y: float, k := .16, ostre := false) -> Array:
	var c := Curve3D.new(); c.bake_interval = .05
	for i in b.size():
		var a: Array = b[maxi(i - 1, 0)]; var e: Array = b[mini(i + 1, b.size() - 1)]; var t := Vector3(e[0] - a[0], 0, e[1] - a[1]) * (0.0 if ostre else .19); c.add_point(Vector3(b[i][0], y, b[i][1]), -t, t)
	var r := []; var l := c.get_baked_length(); var n := maxi(2, roundi(l / k))
	for i in n + 1: r.append(c.sample_baked(l * i / n))
	return r
