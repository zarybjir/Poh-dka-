class_name Dym
extends Node3D
## Obláčky stoupající z komína nebo z hubičky konvice. sila 0 až 1 = jak moc se kouří.
var sila := 1.0
var vel := .34
var vys := 2.6
var _o: Array[MeshInstance3D] = []
var _t := randf() * 3.0
static var _me: SphereMesh
static func na(kam: Node3D, kde: Vector3, velikost := .34, vyska := 2.6, c := Color(1, .98, .96)) -> Dym:
	var d := Dym.new(); d.vel = velikost; d.vys = vyska; if _me == null: _me = SphereMesh.new(); _me.radius = 1.0; _me.height = 2.0; _me.radial_segments = 12; _me.rings = 6
	for i in 5: var q := MeshInstance3D.new(); q.mesh = _me; q.material_override = Mats.get_mat("hladka", true); q.set_instance_shader_parameter("odstin", c); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ; d.add_child(q); d._o.append(q)
	kam.add_child(d); d.position = kde; return d
func _process(dt: float) -> void:
	_t += dt; visible = sila > .02
	if not visible: return
	for i in 5:
		var k := fposmod(_t * .24 + i * .2, 1.0); var s := vel * (.25 + .95 * k) * sin(minf(1.0, (1.0 - k) * 2.6) * PI * .5) * sila; _o[i].position = Vector3(sin(_t * .7 + i * 2.1) * .3 * k + k * k * .5, k * vys, cos(_t * .6 + i) * .2 * k); _o[i].scale = Vector3.ONE * maxf(.001, s)
