class_name Koule
extends Vec
## Valící se překážka po trase tam a zpět, nebo dokola. model, trasa [[x,z],...], rychlost.
var _i := 0
var _o := Vector3.ZERO
func setup() -> void:
	m = Node3D.new(); add_child(m); var q := model(p.get("model", "klubko"), true, m); q.position.y = -.6; m.position.y = .6; _o = global_position
	if p.get("model", "") == "sud": q.scale = Vector3.ONE * 1.25; q.rotation.z = PI / 2; q.position = Vector3(.6, 0, 0); m.position.y = .5
func tick(dt: float) -> void:
	var tr: Array = p.trasa; var g := Vector3(tr[_i][0], global_position.y, tr[_i][1]); var sp: float = p.get("rychlost", 3.0) * Hra.diff(.7, 1.0, 1.3); var d := g - global_position; global_position = global_position.move_toward(g, sp * dt)
	if d.length() > .01: m.global_rotate(Vector3.UP.cross(d.normalized()), sp * dt / .6)
	var f := L.floor_at(global_position.x, global_position.z); if f > Level.VOID: global_position.y = lerpf(global_position.y, f, .2)
	if d.length() < .05: _i = (_i + 1) % tr.size()
	if near(.85, 1.0): pl().hurt(global_position)
