class_name Trail
extends MeshInstance3D
## Stužková stopa (kondenzace, raketa, dým).

var pts: Array[Vector3] = []
var ages: PackedFloat32Array = []
var alph: PackedFloat32Array = []
var w0 := 0.1
var w1 := 1.0
var life := 2.0
var ended := false
var run := 0.0
var am := ArrayMesh.new()
var mat: ShaderMaterial
static var _sh: Shader

func setup(w: World, c: Color, width0: float, width1: float, life_: float, glow := 0.0) -> void:
	if _sh == null: _sh = load("res://shaders/ribbon.gdshader")
	w0 = width0
	w1 = width1
	life = life_
	mat = ShaderMaterial.new()
	mat.shader = _sh
	for k in ["t_noise", "t_shadow", "t_far_shadow", "sun_dir"]: mat.set_shader_parameter(k, w.common[k])
	mat.set_shader_parameter("col", c)
	mat.set_shader_parameter("sun_col", w.sun_col)
	mat.set_shader_parameter("sky_amb", w.amb)
	mat.set_shader_parameter("glow", glow)
	mesh = am
	material_override = mat
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -30000, Vector3.ONE * 60000)
	top_level = true
	add_to_group("stopy")
	global_transform = Transform3D.IDENTITY

func feed(p: Vector3, on: bool, dt: float) -> void:
	for i in ages.size(): ages[i] += dt
	while ages.size() > 0 and ages[0] > life:
		ages.remove_at(0)
		alph.remove_at(0)
		pts.pop_front()
	var a := 1.0 if on else 0.0
	if pts.is_empty():
		if on: _add(p, 0.0)
	elif pts[-1].distance_to(p) > maxf(w1 * 1.4, 3.5) and (on or alph[-1] > 0.0):
		_add(p, a)
	_build(p, a)

func _add(p: Vector3, a: float) -> void:
	pts.append(p)
	ages.append(0.0)
	alph.append(a)

func _build(head: Vector3, ha: float) -> void:
	am.clear_surfaces()
	var n := pts.size()
	if n < 2: return
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var dist := 0.0
	var tot := n + (0 if ended else 1)
	for i in tot:
		var p := pts[i] if i < n else head
		var q := pts[i + 1] if i + 1 < n else (head if i < n and not ended else p)
		var pr := pts[i - 1] if i > 0 else p
		var tg := (q - pr).normalized()
		if i > 0: dist += pr.distance_to(p)
		var f := (ages[i] / life) if i < n else 0.0
		var w := lerpf(w0, w1, sqrt(f))
		var a := (alph[i] if i < n else ha) * (1.0 - f) * (1.0 - f)
		for s in 2:
			v.append(p)
			nn.append(tg)
			uv.append(Vector2(s, (dist + run) / maxf(w1, 0.5)))
			uv2.append(Vector2(w, a))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arr)

func wipe() -> void:
	pts.clear()
	ages.clear()
	alph.clear()
	am.clear_surfaces()

func finish() -> void:
	ended = true
	set_process(true)

func _process(dt: float) -> void:
	if not ended: return
	if pts.is_empty():
		queue_free()
		return
	feed(pts[-1], false, dt)
