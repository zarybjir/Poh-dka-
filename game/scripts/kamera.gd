class_name Kamera
extends Camera3D
const DIR := Vector3(-.707, 0, .707)
var target := Vector3.ZERO
var dist := 24.5             # běžný odstup, při souboji s bossem se oddálí
var odst := 24.5
var pitch := 38.0
var look := Vector2.ZERO
var shake := 0.0
var focus: Variant = null     # dočasný cíl (ukázka brány)
var _p := Vector3.ZERO
var _t := 0.0
func _init() -> void:
	fov = 20; near = 4.0; far = 140.0; cull_mask = 0xFFFFF & ~Odraz.VRSTVA; top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2.ONE; q.mesh = m; q.extra_cull_margin = 16000; q.position.z = -10; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := ShaderMaterial.new(); s.shader = preload("res://shaders/tus.gdshader"); s.render_priority = -100; q.material_override = s; q.layers = Odraz.BEZ; add_child(q)
func jump_to(p: Vector3) -> void: target = p; _p = p; _place()
func _process(dt: float) -> void:
	_t += dt; dist = lerpf(dist, odst, 1.0 - exp(-dt * 1.5)); var g: Vector3 = focus if focus != null else target + right() * look.x * 4.0 + up_dir() * look.y * 4.0
	_p = _p.lerp(g, 1.0 - exp(-dt * (2.6 if focus != null else 5.0))); shake = maxf(0, shake - dt * 1.6); _place()
func _place() -> void:
	var a := deg_to_rad(pitch); var o := DIR * cos(a) + Vector3.UP * sin(a); var sh := shake * shake * .5
	global_position = _p + Vector3(0, .8, 0) + o * dist + Vector3(sin(_t * 41.0), sin(_t * 53.0), 0) * sh; look_at(global_position - o)
static func right() -> Vector3: return Vector3(.707, 0, .707)
static func up_dir() -> Vector3: return Vector3(.707, 0, -.707)
