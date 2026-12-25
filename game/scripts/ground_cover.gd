class_name GroundCover
extends Node3D
## Balvany a keře na zemi kolem letadla. Dávají nízkému letu měřítko a pocit rychlosti.

const TOP := 520.0 # nad touto výškou nad zemí se nic nekreslí
var world: World
var mats: Array[ShaderMaterial] = []

func setup(w: World) -> void:
	world = w
	if DisplayServer.get_name() == "headless": return
	var q := w.quality
	var tm: ShaderMaterial = w.terrain.mat
	for shrub: bool in [false, true]:
		if shrub and w.winter > 0.5: continue
		var cell := 10.5 if shrub else 9.0
		var n: int = [48, 72, 100, 120][q] if shrub else [30, 44, 60, 72][q]
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ground.gdshader")
		w.register(m)
		for k in ["t_albedo", "t_normal", "t_det_a", "det_mean", "snow_line", "vscale", "rock_own", "rock_tint", "winter"]:
			m.set_shader_parameter(k, tm.get_shader_parameter(k))
		m.set_shader_parameter("shrub", shrub)
		m.set_shader_parameter("cell", cell)
		m.set_shader_parameter("range_", cell * n * 0.5)
		if shrub:
			m.set_shader_parameter("t_a", w._load_tex("tree_imp_albedo"))
			m.set_shader_parameter("t_n", w._load_tex("tree_imp_normal"))
			var im: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textures/trees.json")).impostor
			var xy: Array[Vector4] = []
			for v: Dictionary in im.variants:
				if v.name != "beech_a": continue
				for e: Dictionary in v.views: xy.append(Vector4(e.x0 / im.atlas_size[0], e.y0 / im.atlas_size[1], e.cell_w / im.atlas_size[0], e.cell_h / im.atlas_size[1]))
			m.set_shader_parameter("view_xy", xy)
			_add(_grid(n, _quad()), m, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		else:
			_add(_grid(n, _ball(1)), m, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			# stín vrhá zjednodušený tvar
			_add(_grid(n, _ball(0)), m, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		mats.append(m)

func update_cam(c: Vector3) -> void:
	if mats.is_empty(): return
	visible = c.y - world.region.surface(c.x, c.z) < TOP
	if visible: for m in mats: m.set_shader_parameter("cam_pos", c)

func _add(m: ArrayMesh, mat: ShaderMaterial, sh: GeometryInstance3D.ShadowCastingSetting) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = sh
	mi.custom_aabb = AABB(Vector3(-1e5, -1e4, -1e5), Vector3(2e5, 3e4, 2e5))
	add_child(mi)

## Tvar jednoho kusu: směry vrcholů, uv, trojúhelníky
func _quad() -> Array:
	return [PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), PackedInt32Array([0, 1, 2, 0, 2, 3])]

func _ball(div: int) -> Array:
	var g := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = []
	for p: Vector3 in [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]: v.append(p.normalized())
	var t: Array[int] = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	for d in div:
		var mid := {}
		var o: Array[int] = []
		for i in range(0, t.size(), 3):
			var e: Array[int] = []
			for k in 3:
				var a := t[i + k]
				var b := t[i + (k + 1) % 3]
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not mid.has(key):
					mid[key] = v.size()
					v.append((v[a] + v[b]).normalized())
				e.append(mid[key])
			o.append_array([t[i], e[0], e[2], t[i + 1], e[1], e[0], t[i + 2], e[2], e[1], e[0], e[1], e[2]])
		t = o
	var uv := PackedVector2Array()
	uv.resize(v.size())
	return [PackedVector3Array(v), uv, PackedInt32Array(t)]

func _grid(n: int, s: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var h := n / 2
	for z in range(-h, h):
		for x in range(-h, h):
			if x * x + z * z > h * h: continue
			var k := v.size()
			for i in s[0].size(): v.append(Vector3(x, 0, z))
			nr.append_array(s[0])
			uv.append_array(s[1])
			for i: int in s[2]: idx.append(k + i)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, 0)
	return m
