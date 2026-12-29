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
var _bolt: MeshInstance3D
var _bmat: ShaderMaterial
var _top := Vector3.ZERO
var _t := 9.0
var _light: OmniLight3D
var _strokes: Array[float] = []
var _n := 0
var dust := false
var quiet := false # druhý hráč: bouřku řídí první
var rush := 0.0 # nízký rychlý let 0..1, nastavuje kamera
var fast := 0.0 # velmi velká rychlost 0..1: proudnice vzduchu kolem letadla

func setup(w: World) -> void:
	world = w
	var snow := w.winter > 0.5
	dust = w.weather.rain <= 0.0
	fall = Vector3(w.wind.x, (-1.6 if snow else -9.0) if not dust else -0.2, w.wind.z)
	if DisplayServer.get_name() == "headless": return
	var n: int = [2500, 4000, 6000, 9000][w.quality] if not dust else 420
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
	mat.set_shader_parameter("light", w.amb * (2.4 if snow else 1.6) + (w.sun_col * 0.06 if dust else Vector3.ZERO))
	if dust: mat.set_shader_parameter("snow", 0.0)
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
		if v.length() < 1500.0: _vel = _vel.lerp(v, 0.5)
	_last = c
	_off += fall * dt
	if dust:
		visible = rush > 0.03 or fast > 0.02
		mat.set_shader_parameter("k", maxf(rush, fast))
	else:
		# Nad vrcholem mraku už neprší. V bouři je déšť hustší.
		var layer := (c.y - float(world.weather.base)) / maxf(float(world.weather.thick), 1.0)
		mat.set_shader_parameter("k", float(world.weather.rain) * (1.0 - smoothstep(0.12, 0.72, layer)))
	mat.set_shader_parameter("fast", fast)
	mat.set_shader_parameter("cam_pos", c)
	mat.set_shader_parameter("fall_off", _off)
	mat.set_shader_parameter("rel", fall - _vel)
	if world.weather.get("over", 0.0) > 0.8 and world.winter < 0.5 and dt > 0.0 and not quiet: _storm(c, dt)

## Bouřka: každý blesk má kanál od mraku k zemi, rozsvítí mrak kolem sebe a hrom dorazí podle vzdálenosti
func _storm(c: Vector3, dt: float) -> void:
	_next -= dt
	if _next < 0.0:
		_next = randf_range(5.0, 16.0)
		strike(c)
	_t += dt
	flash = 0.0
	for s: float in _strokes:
		if _t >= s: flash = maxf(flash, exp(-(_t - s) * 13.0))
	if flash < 0.01: flash = 0.0
	if _bolt:
		_bolt.visible = flash > 0.0
		_bmat.set_shader_parameter("power", flash)
	# Jeden společný zdroj u kanálu blesku. Směr odlesku určí normála povrchu.
	if _light:
		_light.visible = flash > 0.0
		_light.light_energy = flash * (1.25 if world.moon else 6.0)
	for e in world.eyes:
		e.clouds.flash = flash
		e.clouds.bolt = Vector4(_top.x, _top.y, _top.z, flash)


func warm(at: Vector3) -> void:
	if mat == null or world.weather.get("over", 0.0) <= 0.8 or world.winter >= 0.5: return
	_build(at + Vector3(0, 500, 0), at)
	_bmat.set_shader_parameter("power", 0.01)

func strike(c: Vector3, dist := 0.0) -> void:
	var d := dist if dist > 0.0 else randf_range(1300.0, 5500.0)
	# většinou před letadlem, aby byl blesk vidět
	var h := atan2(_vel.x, _vel.z) if _vel.length() > 5.0 else randf() * TAU
	h += randf_range(-0.55, 0.55) if randf() < 0.7 or dist > 0.0 else randf_range(-PI, PI)
	var g := c + Vector3(sin(h), 0, cos(h)) * d
	g.x = clampf(g.x, -11800.0, 11800.0)
	g.z = clampf(g.z, -11800.0, 11800.0)
	g.y = world.region.surface(g.x, g.z)
	_top = Vector3(g.x + randf_range(-250, 250), maxf(world.weather.base + 220.0, g.y + 500.0), g.z + randf_range(-250, 250))
	_t = 0.0
	if _light == null:
		_light = OmniLight3D.new()
		_light.visible = false
		_light.light_color = Color(0.76, 0.85, 1.0)
		_light.omni_range = 4200.0
		_light.omni_attenuation = 0.0
		_light.shadow_enabled = false
		add_child(_light)
	_light.global_position = g.lerp(_top, 0.42)
	_strokes = [0.0, randf_range(0.07, 0.13)]
	if randf() < 0.6: _strokes.append(randf_range(0.20, 0.34))
	_build(_top, g)
	get_tree().create_timer(d / 340.0).timeout.connect(func() -> void: Sfx.play("thunder", -d / 600.0))

func _build(a: Vector3, b: Vector3) -> void:
	if _bolt == null:
		_bmat = ShaderMaterial.new()
		_bmat.shader = load("res://shaders/bolt.gdshader")
		_bolt = MeshInstance3D.new()
		_bolt.material_override = _bmat
		_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bolt.custom_aabb = AABB(Vector3(-1e5, -1e4, -1e5), Vector3(2e5, 3e4, 2e5))
		add_child(_bolt)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_n = 0
	_channel(st, a, b, 1.0, 1.3, 0)
	_bolt.mesh = st.commit()

func _channel(st: SurfaceTool, a: Vector3, b: Vector3, br: float, wd: float, depth: int) -> void:
	# lomená čára půlením úseků
	var pts: Array[Vector3] = [a, b]
	var amp := a.distance_to(b) * 0.13
	for k in (7 if depth == 0 else 5):
		var q: Array[Vector3] = []
		for i in pts.size() - 1:
			q.append(pts[i])
			q.append((pts[i] + pts[i + 1]) * 0.5 + Vector3(randfn(0, amp), randfn(0, amp * 0.35), randfn(0, amp)))
		q.append(pts[-1])
		pts = q
		amp *= 0.52
	for i in pts.size():
		var tn := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var f := br * (1.0 if depth == 0 else 1.0 - 0.8 * i / float(pts.size()))
		for s in 2:
			st.set_normal(tn)
			st.set_uv(Vector2(s, f))
			st.set_uv2(Vector2(wd, 0))
			st.add_vertex(pts[i])
		if i > 0:
			for o: int in [-2, -1, 0, -1, 1, 0]: st.add_index(_n + i * 2 + o)
	_n += pts.size() * 2
	if depth >= 2: return
	var l := a.distance_to(b)
	for k in (7 if depth == 0 else 2):
		var i := randi_range(int(pts.size() * 0.12), int(pts.size() * 0.8))
		var dir := ((b - a).normalized() + Vector3(randfn(0, 0.75), randf_range(-0.1, 0.35), randfn(0, 0.75))).normalized()
		_channel(st, pts[i], pts[i] + dir * l * randf_range(0.10, 0.32), br * randf_range(0.22, 0.5), wd * 0.5, depth + 1)
