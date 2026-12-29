class_name Skryta
extends Vec
## Plošina, kterou dokreslí jen světlo lucerny nebo žlutá barva na štětci. Bez světla po ní nejde přejít.
var _b: AnimatableBody3D
var k := 0.0
func setup() -> void: m = model(p.get("model", "plosina_kamen")); _b = solid(Vector3(2, .4, 2), Vector3(0, -.2, 0), 1); _b.collision_layer = 0
var _g: Array = []
func _ob() -> void:
	m.visible = k > .02; if _g.is_empty(): _g = m.find_children("*", "GeometryInstance3D", true, false)
	for q in _g: q.set_instance_shader_parameter("vznik", k)
func tick(dt: float) -> void:
	var l := false
	for q in L.lamps: if is_instance_valid(q) and q.global_position.distance_to(global_position) < 5.0: l = true
	if not l and L.u(global_position, 4.0): l = L.hraci.any(func(h): return h.color == "y" and h.global_position.distance_to(global_position) < 4.0)
	k = move_toward(k, 1.0 if l else 0.0, dt * 3.0); _ob();  _b.collision_layer = 1 if k > .5 else 0
