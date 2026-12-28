class_name Terrain
extends Node3D
## Kvadrantový strom dlaždic s plynulým přechodem detailů (CDLOD).

const LEAF := 192.0
const LEVELS := 9 # 192 m * 2^9 = 98304 m
var jemne := 0 # kolikrát se nejmenší dlaždice u kamery ještě půlí, aby se skalní stěny daly vytvarovat (0 = krok 3 m, 2 = 0,75 m)
var region: Region
var mat: ShaderMaterial
var mesh: ArrayMesh
var lod_k := 2.6
var _pool: Array[RID] = []
var _keys: Dictionary = {} # klíč dlaždice -> index v poolu
var _free: Array[int] = []
var _last_cam := Vector3(1e9, 0, 0)
var _want: Dictionary = {}
var horizon: Horizon
var hidden_n := 0

func setup(r: Region, m: ShaderMaterial, k: float) -> void:
	region = r
	mat = m
	lod_k = k
	mat.set_shader_parameter("lod_k", k)
	mesh = _grid_mesh(64)

func set_lod(k: float) -> void:
	lod_k = k
	mat.set_shader_parameter("lod_k", k)
	_last_cam = Vector3(1e9, 0, 0)

func _grid_mesh(n: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for z in n + 1:
		for x in n + 1:
			v.append(Vector3(x, 0, z))
	var w := n + 1
	for z in n:
		for x in n:
			var a := z * w + x
			if (x + z) % 2 == 0:
				idx.append_array([a, a + 1, a + w + 1, a, a + w + 1, a + w])
			else:
				idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

var _c2 := Vector3.ZERO # druhý hráč; při hře jednoho totéž místo
func update_cam(c: Vector3, force := false, c2 := Vector3.INF) -> void:
	if not c2.is_finite(): c2 = c
	mat.set_shader_parameter("cam_pos", c)
	mat.set_shader_parameter("cam_pos2", c2)
	if not force and c.distance_squared_to(_last_cam) < 16.0 and c2.distance_squared_to(_c2) < 16.0:
		return
	_last_cam = c
	_c2 = c2
	_want.clear()
	_select(LEVELS, 0, 0, c)
	for k in _keys.keys():
		if not _want.has(k):
			var i: int = _keys[k]
			RenderingServer.instance_set_visible(_pool[i], false)
			_free.append(i)
			_keys.erase(k)
	for k in _want:
		if _keys.has(k): continue
		var i := _acquire()
		_keys[k] = i
		var q: Vector3i = k
		var s := LEAF * pow(2.0, q.x)
		var x0 := q.y * s - Region.FAR * 0.5
		var z0 := q.z * s - Region.FAR * 0.5
		var cell := s / 64.0
		var rid := _pool[i]
		RenderingServer.instance_set_transform(rid, Transform3D(Basis.from_scale(Vector3(cell, 1, cell)), Vector3(x0, 0, z0)))
		var mm := _mm(q.x, q.y, q.z)
		RenderingServer.instance_set_custom_aabb(rid, AABB(Vector3(-4.0 / cell, mm.x - 8.0, -4.0 / cell), Vector3(64 + 8.0 / cell, mm.y - mm.x + 43.0, 64 + 8.0 / cell)))
		RenderingServer.instance_set_visible(rid, not _hid(q))
		RenderingServer.instance_teleport(rid)

func _hid(q: Vector3i) -> bool:
	if horizon == null or not horizon.ready_: return false
	var s := LEAF * pow(2.0, q.x)
	return horizon.hidden(q.y * s - Region.FAR * 0.5, q.z * s - Region.FAR * 0.5, s, _mm(q.x, q.y, q.z).y + 5.0)

## Po novém výpočtu zákrytu skryje díly za hřebeny a ukáže ty, které se vynořily
func apply_hidden() -> void:
	hidden_n = 0
	for q: Vector3i in _keys:
		var h := _hid(q)
		if h: hidden_n += 1
		RenderingServer.instance_set_visible(_pool[_keys[q]], not h)

func _mm(l: int, x: int, z: int) -> Vector2:
	if l < 0:
		x >>= -l
		z >>= -l
		l = 0
	var a := region.mm_levels[l]
	var n := 512 >> l
	var k := (z * n + x) * 2
	return Vector2(a[k], a[k + 1])

func _acquire() -> int:
	if not _free.is_empty(): return _free.pop_back()
	var rid := RenderingServer.instance_create2(mesh.get_rid(), get_world_3d().scenario)
	RenderingServer.instance_geometry_set_material_override(rid, mat.get_rid())
	RenderingServer.instance_geometry_set_cast_shadows_setting(rid, RenderingServer.SHADOW_CASTING_SETTING_OFF)
	_pool.append(rid)
	return _pool.size() - 1

func _select(l: int, x: int, z: int, c: Vector3) -> void:
	if l > -jemne:
		var s := LEAF * pow(2.0, l)
		var x0 := x * s - Region.FAR * 0.5
		var z0 := z * s - Region.FAR * 0.5
		var mm := _mm(l, x, z)
		var dx := maxf(maxf(x0 - c.x, c.x - x0 - s), 0.0)
		var dz := maxf(maxf(z0 - c.z, c.z - z0 - s), 0.0)
		var dy := maxf(maxf(mm.x - c.y, c.y - mm.y), 0.0)
		var r := s * 0.5 * lod_k
		var e := dx * dx + dy * dy + dz * dz
		if _c2 != c:
			dx = maxf(maxf(x0 - _c2.x, _c2.x - x0 - s), 0.0)
			dz = maxf(maxf(z0 - _c2.z, _c2.z - z0 - s), 0.0)
			dy = maxf(maxf(mm.x - _c2.y, _c2.y - mm.y), 0.0)
			e = minf(e, dx * dx + dy * dy + dz * dz)
		if e < r * r:
			var x2 := x * 2
			var z2 := z * 2
			_select(l - 1, x2, z2, c)
			_select(l - 1, x2 + 1, z2, c)
			_select(l - 1, x2, z2 + 1, c)
			_select(l - 1, x2 + 1, z2 + 1, c)
			return
	_want[Vector3i(l, x, z)] = true

func _exit_tree() -> void:
	for r in _pool: RenderingServer.free_rid(r)
	_pool.clear()
	_keys.clear()
