class_name Stranka
extends Vec
## Vytržená stránka, tajemství úrovně. kdyz = objeví se až po splnění.
var _z := 0.0
func _k() -> String: return p.get("k", L.id)
func setup() -> void:
	m = Node3D.new(); add_child(m)
	var q := MeshInstance3D.new(); var b := PlaneMesh.new(); b.size = Vector2(.62, .84); b.subdivide_width = 6; b.subdivide_depth = 8; b.orientation = PlaneMesh.FACE_Z; q.mesh = b; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/stranka.gdshader"); s.set_shader_parameter("cislo", Game.ORDER.find(_k())); var f := "res://ui/obrazky/%s.jpg" % _k(); if ResourceLoader.exists(f): s.set_shader_parameter("obraz", load(f))
	q.material_override = s; m.add_child(q); m.position.y = .75; enabled = false; if Game.save.stranky.has(_k()): s.set_shader_parameter("mam", 1.0)
func tick(dt: float) -> void:
	visible = not get_meta("vzato", false) and on(); if not visible: return
	m.rotation.y = -.785 + sin(t * 1.1) * .5; m.rotation.z = sin(t * 1.7) * .1; m.position.y = .8 + sin(t * 2.0) * .09; _z -= dt
	if near(3.8 if Game.diff > 0 else 9.0, 4.0) and _z <= 0.0: _z = 2.2; Zvuk.play("kapka", 1.9, -14); L.burst(global_position + Vector3.UP * .8, Color(1, .92, .6), 3, "hvezda")
	if near(1.0, 1.5): set_meta("vzato", true); L.got_page(global_position + Vector3.UP * .8, _k())
