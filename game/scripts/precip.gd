class_name Precip
extends Node3D
## Déšť a sníh kolem kamery; dráha kapek odpovídá rychlosti letu.

var world: World
var mat: ShaderMaterial
var _last := Vector3.ZERO
var _off := Vector3.ZERO
var _vel := Vector3.ZERO
var fall := Vector3.ZERO
var flash := 0.0
var _next := 6.0
var _light: OmniLight3D

func setup(w: World) -> void:
	world = w
	var snow := w.winter > 0.5
	fall = Vector3(w.wind.x, -1.6 if snow else -9.0, w.wind.z)
	if DisplayServer.get_name() == "headless": return
	var n: int = [2500, 4000, 6000, 9000][w.quality]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n:
		var p := Vector3(randf(), randf(), randf())
		var k := v.size()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(p)
			uv.append(c)
		idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/precip.gdshader")
	mat.set_shader_parameter("snow", 1.0 if snow else 0.0)
	mat.set_shader_parameter("light", w.amb * (1.1 if snow else 1.3))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1e5, -1e4, -1e5), Vector3(2e5, 3e4, 2e5))
	add_child(mi)

func update_cam(c: Vector3, dt: float) -> void:
	if mat == null: return
	if dt > 0.0:
		var v := (c - _last) / dt
		if v.length() < 500.0: _vel = _vel.lerp(v, 0.5)
	_last = c
	_off += fall * dt
	mat.set_shader_parameter("cam_pos", c)
	mat.set_shader_parameter("fall_off", _off)
	mat.set_shader_parameter("rel", fall - _vel)
	# blesky v bouři
	if world.weather.get("over", 0.0) > 0.8 and world.winter < 0.5 and dt > 0.0:
		_next -= dt
		if _next < 0.0:
			_next = randf_range(5.0, 16.0)
			flash = 1.0
			var d := randf_range(1500.0, 6000.0)
			get_tree().create_timer(d / 340.0).timeout.connect(func() -> void: Sfx.play("thunder", -d / 600.0))
		flash = maxf(flash - dt * (3.5 if randf() > 0.2 else -2.0), 0.0)
		world.env.tonemap_exposure = world.base_exposure * (1.0 + flash * 1.6)
