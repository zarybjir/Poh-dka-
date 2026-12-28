class_name GroundCover
extends Node3D
## Balvany a keře na zemi kolem letadla. Dávají nízkému letu měřítko a pocit rychlosti.

const TOP := 520.0 # nad touto výškou nad zemí se nic nekreslí
var world: World
var mats: Array[ShaderMaterial] = []
var view := 1.0
var _parts: Array = [] # díly sítě: [instance, střed v buňkách, poloměr v buňkách, velikost buňky, poslední buňka]
const PART := 12 # buněk na stranu dílu
const FAR := 450.0 # dál má balvan jen pár bodů obrazu a stačí mu jednoduchý tvar

func setup(w: World) -> void:
	world = w
	_build()

## Změna vzdálenosti podrobností postaví síť znovu
func set_view(k: float) -> void:
	if is_equal_approx(k, view): return
	view = k
	_build()

func _build() -> void:
	var w := world
	for c in get_children(): c.queue_free()
	_parts.clear()
	mats.clear()
	if DisplayServer.get_name() == "headless": return
	var q := w.quality
	var tm: ShaderMaterial = w.terrain.mat
	for shrub: bool in [false, true]:
		if shrub and w.winter > 0.5: continue
		var cell := 10.5 if shrub else 9.0
		var n: int = [48, 72, 100, 120][q] if shrub else [30, 44, 60, 72][q]
		n = int(n * (1.0 + (view - 1.0) * (0.6 if shrub else 0.7)) / 4.0) * 4
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ground.gdshader")
		w.register(m)
		for k in ["t_albedo", "t_normal", "t_sk_a", "t_sk_n", "sk_mean", "snow_line", "vscale", "rock_own", "rock_tint", "winter"]:
			m.set_shader_parameter(k, tm.get_shader_parameter(k))
		m.set_shader_parameter("shrub", shrub)
		if w.region.meta.has("airfield"):
			var af: Dictionary = w.region.meta.airfield
			var hd := deg_to_rad(float(af.heading))
			m.set_shader_parameter("draha", Vector4(af.x, af.z, sin(hd), -cos(hd)))
			m.set_shader_parameter("draha_r", Vector2(float(af.length) * 0.5 + 60.0, 34.0))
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
			_add(n, cell, _quad(), m, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		else:
			_add(n, cell, _ball(1), m, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, _ball(0), [_ball([1, 2, 2, 3][q]), _ball([1, 1, 1, 2][q])])
			# stín vrhá zjednodušený tvar
			_add(n, cell, _ball(0), m, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, [], [_ball([0, 1, 1, 2][q]), _ball(0)])
		mats.append(m)

var _turn := 0
var _last_c := Vector3(1e9, 0, 0)
func update_cam(c: Vector3) -> void:
	if mats.is_empty(): return
	visible = c.y - world.region.surface(c.x, c.z) < TOP
	if not visible: return
	for m in mats: m.set_shader_parameter("cam_pos", c)
	# díly se posouvají s kamerou; skutečná obálka dovolí vynechat ty mimo záběr
	var all := c.distance_squared_to(_last_c) > 400.0
	_last_c = c
	_turn = (_turn + 1) % 4
	for j in _parts.size():
		if not all and j % 4 != _turn: continue # obálka má rezervu na čtyři snímky letu
		var p: Array = _parts[j]
		var i := Vector2(floorf(c.x / p[3]), floorf(c.z / p[3]))
		if i == p[4]: continue
		p[4] = i
		var a: Vector2 = (i + p[1]) * p[3]
		var r: float = (p[2] + 1.0) * p[3] + 14.0
		var y := _range(a, r)
		RenderingServer.instance_set_custom_aabb(p[0], AABB(Vector3(a.x - r, y.x - 6.0, a.y - r), Vector3(r * 2.0, y.y - y.x + 14.0, r * 2.0)))

## Nejnižší a nejvyšší místo terénu v okolí bodu, z předpočítaných dlaždic 192 m
func _range(a: Vector2, r: float) -> Vector2:
	var o := Vector2(1e9, -1e9)
	var h := Region.FAR * 0.5
	for z in range(int((a.y - r + h) / 192.0), int((a.y + r + h) / 192.0) + 1):
		for x in range(int((a.x - r + h) / 192.0), int((a.x + r + h) / 192.0) + 1):
			if x < 0 or z < 0 or x > 511 or z > 511: continue
			var q := world.terrain._mm(0, x, z)
			o = Vector2(minf(o.x, q.x), maxf(o.y, q.y))
	return o if o.x < o.y else Vector2(-1e4, 1e4)

func _add(n: int, cell: float, s: Array, mat: ShaderMaterial, sh: GeometryInstance3D.ShadowCastingSetting, far := [], close := []) -> void:
	var h := n / 2
	for z in range(-h, h, PART):
		for x in range(-h, h, PART):
			var near := Vector2(maxi(maxi(x, -x - PART), 0), maxi(maxi(z, -z - PART), 0)).length() * cell
			var t := far if near > FAR and not far.is_empty() else s
			if not close.is_empty() and near < 120.0: t = close[0] if near == 0.0 else close[1] # u kamery má kámen skutečné hrany
			var m := _grid(h, t, x, z, mini(x + PART, h), mini(z + PART, h))
			if m == null: continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = mat
			mi.cast_shadow = sh
			add_child(mi)
			_parts.append([mi.get_instance(), Vector2(x, z) + Vector2.ONE * (PART * 0.5), PART * 0.5 + 0.5, cell, Vector2.INF])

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

func _grid(h: int, s: Array, x0: int, z0: int, x1: int, z1: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for z in range(z0, z1):
		for x in range(x0, x1):
			if x * x + z * z > h * h: continue
			var k := v.size()
			for i in s[0].size(): v.append(Vector3(x, 0, z))
			nr.append_array(s[0])
			uv.append_array(s[1])
			for i: int in s[2]: idx.append(k + i)
	if v.is_empty(): return null
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, 0)
	return m
