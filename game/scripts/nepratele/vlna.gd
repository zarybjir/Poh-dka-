class_name Vlna
extends Node3D
## Rázová vlna po zemi, přeskočí se.
var L: Level
var r := .5
var maxr := 7.0
var v := 5.0
var _hit := []
var m: MeshInstance3D
func go(lev: Level, p: Vector3, mr: float, sp: float) -> void: L = lev; maxr = mr; v = sp; L.add_child(self); global_position = p + Vector3.UP * .12; m = MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = .86; t.outer_radius = 1.0; t.rings = 40; t.ring_segments = 8; m.mesh = t; m.material_override = Mats.get_mat("hladka", true); m.set_instance_shader_parameter("odstin", Color("4a3b86")); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
func _physics_process(dt: float) -> void:
	r += v * dt; m.scale = Vector3(r, 1.0 + 2.0 * (1.0 - r / maxr), r)
	for h in L.hraci: var q := h.global_position - global_position; if not h in _hit and absf(Vector2(q.x, q.z).length() - r) < .3 and q.y < .22 and q.y > -.6: _hit.append(h); h.hurt(global_position)
	if r > maxr: queue_free()
