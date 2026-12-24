class_name Louze
extends Vec
## Inkoustová louže w×d, štětec ji smyje.
func setup() -> void:
	var w: float = p.get("w", 1.4); m = MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(w, w) * 1.25; (m as MeshInstance3D).mesh = q; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/kaluz.gdshader"); m.material_override = s; m.position.y = .03; add_child(m); reach = w * .4
func paintable() -> bool: return enabled
func painted(_q: Hrac) -> void: enabled = false; Zvuk.play("vymyti"); L.burst(global_position + Vector3.UP * .2, Color(.35, .28, .55), 12); var tw := create_tween(); tw.tween_property(m, "scale", Vector3.ONE * .01, .3); tw.tween_callback(func(): visible = false)
func tick(_dt: float) -> void: if enabled and near(p.get("w", 1.4) * .42, .3) and pl().is_on_floor(): pl().hurt(global_position - pl().dir * .1 + (pl().dir * 1.0))
