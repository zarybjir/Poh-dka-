class_name BalonkyLet
extends MultiMeshInstance3D
## Balónky stoupající nad krajinou. pocet roste s tím, kolik svíček už děti našly.
var L: Level
var _o := []
var _r := RandomNumberGenerator.new()
const N := 26
func _init(l: Level, obl: Rect2) -> void:
	L = l; _r.seed = 11; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = Mats.mesh("balonek").duplicate(); var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/balonek.gdshader"); for i in mm.mesh.get_surface_count(): mm.mesh.surface_set_material(i, mt)
	mm.instance_count = N; multimesh = mm; custom_aabb = AABB(Vector3.ONE * -300, Vector3.ONE * 600); cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; layers = Odraz.BEZ
	for i in N: _o.append([_r.randf_range(obl.position.x, obl.end.x), _r.randf_range(obl.position.y, obl.end.y), _r.randf() * 22.0, _r.randf_range(.7, 1.2), _r.randf() * TAU]); mm.set_instance_color(i, Color(Barvicka.BARVY.values()[i % 8]).lightened(.12))
func _process(dt: float) -> void:
	var n := 0 if Barvicka.kolik() == 0 else mini(N, 5 + Barvicka.kolik() * 3); visible = n > 0; multimesh.visible_instance_count = n
	if not visible: return
	for i in n:
		var o: Array = _o[i]; o[2] += dt * o[3] * .9; if o[2] > 20.0: o[2] = -3.0
		var y: float = o[2]; var w: float = L.time * .6 + o[4]; multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.FORWARD, sin(w) * .12).scaled(Vector3.ONE * o[3]), Vector3(o[0] + sin(w * .7) * 1.4 + y * .25, y, o[1] + cos(w * .6) * 1.1)))
