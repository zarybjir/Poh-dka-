class_name Skryta
extends Vec
## Plošina viditelná jen ve světle lucerny. Bez světla po ní nejde přejít.
var _b: AnimatableBody3D
var k := 0.0
func setup() -> void: m = model(p.get("model", "plosina_kamen")); _b = solid(Vector3(2, .4, 2), Vector3(0, -.2, 0), 1); _b.collision_layer = 0
func tick(dt: float) -> void:
	var l := false
	for q in L.lamps: if is_instance_valid(q) and q.global_position.distance_to(global_position) < 5.0: l = true
	k = move_toward(k, 1.0 if l else 0.0, dt * 3.0); m.visible = k > .02; m.scale = Vector3.ONE * (.4 + .6 * k); _b.collision_layer = 1 if k > .5 else 0
