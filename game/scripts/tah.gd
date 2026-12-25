class_name Tah
extends MeshInstance3D
## Barevný oblouk po mávnutí štětcem.
var _t := 0.0
func go(h: Hrac, c: Color) -> void:
	var im := SurfaceTool.new(); im.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n := 18
	for i in n + 1: var a := lerpf(-1.35, 1.35, float(i) / n); for r in [.62, 1.42]: im.set_uv(Vector2(float(i) / n, 0 if r < 1 else 1)); im.set_normal(Vector3.UP); im.add_vertex(Vector3(sin(a) * r, .55 + (.16 if r > 1 else 0.0) - a * .16, cos(a) * r))
	mesh = im.commit(); var s := ShaderMaterial.new(); s.shader = preload("res://shaders/tah.gdshader"); s.set_shader_parameter("barva", c); s.set_shader_parameter("duha", 1.0 if Game.bonus("duha") else 0.0); material_override = s; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; global_position = h.global_position; rotation.y = atan2(h.dir.x, h.dir.z)
func _process(dt: float) -> void: _t += dt / .42; (material_override as ShaderMaterial).set_shader_parameter("k", _t); if _t >= 1.0: queue_free()
