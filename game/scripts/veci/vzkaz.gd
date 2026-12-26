class_name Vzkaz
extends Vec
## Vzkaz od Kaňkala: zmuchlaný papírek s kresbou. Kdo k němu přijde, přečte si střípek příběhu. svetlo = kresba na skále, je vidět jen u lucerny.
var _z := false
func setup() -> void:
	enabled = false; m = Node3D.new(); add_child(m); var q := MeshInstance3D.new(); var b := PlaneMesh.new(); b.size = Vector2(3.4, 2.55) if p.get("svetlo", false) else Vector2(1.0, .75); b.orientation = PlaneMesh.FACE_Z; q.mesh = b
	var s := StandardMaterial3D.new(); s.albedo_texture = load("res://ui/stripky/%s.png" % (p.stripek + ("_skala" if p.get("svetlo", false) else ""))); s.cull_mode = BaseMaterial3D.CULL_DISABLED; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if not p.get("svetlo", false) else BaseMaterial3D.TRANSPARENCY_ALPHA; q.material_override = s; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(q); m.position.y = p.get("vys", 1.0); m.rotation.y = deg_to_rad(p.get("rot", -45.0)); _s = s
	if p.get("svetlo", false): s.albedo_color.a = 0.0
var _s: StandardMaterial3D
func _sviti() -> bool: return not p.get("svetlo", false) or L.lamps.any(func(l): return is_instance_valid(l) and l.global_position.distance_to(global_position) < 4.6)
func tick(dt: float) -> void:
	if p.get("svetlo", false): _s.albedo_color.a = move_toward(_s.albedo_color.a, .95 if _sviti() else 0.0, dt * 1.4)
	else: m.position.y = 1.0 + sin(t * 1.8) * .07; m.rotation.z = sin(t * 1.3) * .08
	if not _z and near(p.get("r", 1.9), 2.0) and _sviti() and pl().is_on_floor() and not L.talking: _z = true; L.stripek(p.stripek, self); flag()
