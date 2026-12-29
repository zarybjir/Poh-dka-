class_name Forest
extends Node3D
## Les: vzdálené stromy jako natočené snímky rozmístěné na GPU, blízké jako sítě.

const CH := 384.0
const MC := 48.0 # dlaždice sítí; menší se přesněji ořízne záběrem i hranicí, kde začíná plochá podoba
var world: World
var ok := false
var CELL := 8.0 # rozestup stromů; vyšší kvalita má hustší les
var NC := 48 # buněk na dlaždici
var m1: ShaderMaterial
var m2: ShaderMaterial
var mm_mat: ShaderMaterial
var mesh1: ArrayMesh
var mesh2: ArrayMesh
var has_: PackedByteArray # dlaždice s lesem
var _inst := {} # klíč -> [rid, lod, stín]
var _pool: Array[RID] = []
var _last := Vector3(1e9, 0, 0)
var _row := -1 # řádek rozpracovaného prohledávání
var _seen := {}
var dist := Vector4(170, 1200, 3200, 0)
var _dist0 := dist
var sh_dist := 420.0
var spec: Array[Vector4] = []
var tree_line := 1750.0
var tri_mesh: Array[Mesh] = []
var base_h: Array[float] = []
var _cells := {} # Vector2i -> Array[MultiMeshInstance3D]
var tint_mul := 1.0
var horizon: Horizon
var _jobs := {} # dlaždice počítané na pozadí: klíč -> [úloha, výsledek]
var hidden_n := 0
var bits := PackedInt32Array() # kde stojí stromy: jeden bit na místo v mřížce
var words := 0
var _lohi := PackedVector2Array() # nejnižší a nejvyšší místo každé dlaždice
var order := PackedInt32Array() # místa v dlaždici od nejbližšího slunci
var _thin := {} # dlaždice -> [úloha, výsledek]; kreslení bez prázdných míst se připravuje na jiném jádru

func setup(w: World) -> void:
	world = w
	if not FileAccess.file_exists("res://textures/trees.json"): return
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textures/trees.json"))
	if not info.has("impostor"): return
	var q := w.quality
	CELL = 6.0 if q >= 2 else 8.0
	NC = int(CH / CELL)
	_dist0 = [Vector4(90, 800, 2200, 0), Vector4(130, 1100, 3000, 0), Vector4(180, 1500, 4200, 0), Vector4(220, 2200, 6000, 0)][q]
	dist = _dist0
	var im: Dictionary = info.impostor
	var A := Vector2(im.atlas_size[0], im.atlas_size[1])
	var xy: Array[Vector4] = []
	var sz: Array[Vector4] = []
	var names: Array[String] = []
	for v: Dictionary in im.variants:
		names.append(v.name)
		base_h.append(v.height_m)
		for e: Dictionary in v.views:
			xy.append(Vector4(e.x0 / A.x, e.y0 / A.y, e.cell_w / A.x, e.cell_h / A.y))
			sz.append(Vector4(e.width_m, e.height_m, e.pivot_v_from_bottom, 0))
	# zastoupení druhů: podíl, výška, od, do (nadmořská výška)
	var mix_: Dictionary = {
		"hallstatt": {spruce_a = [3.0, 0, 9000], spruce_b = [2.4, 0, 9000], spruce_c = [2.0, 0, 1500], beech_a = [2.2, 0, 1050], birch_a = [0.4, 0, 1100], pine_a = [0.7, 0, 9000]},
		"glockner": {spruce_a = [3.0, 0, 9000], spruce_b = [3.0, 0, 9000], spruce_c = [2.0, 0, 1800], beech_a = [0.0, 0, 1], birch_a = [0.3, 0, 1300], pine_a = [1.3, 1300, 9000]},
		"geiranger": {spruce_a = [0.8, 0, 350], spruce_b = [0.7, 0, 450], spruce_c = [0.3, 0, 300], beech_a = [0.0, 0, 1], birch_a = [4.0, 0, 9000], pine_a = [2.0, 0, 600]},
		"eiger": {spruce_a = [3.2, 0, 9000], spruce_b = [2.8, 0, 9000], spruce_c = [1.8, 0, 1600], beech_a = [1.6, 0, 1150], birch_a = [0.4, 0, 1200], pine_a = [0.6, 1200, 9000]},
		"zion": {spruce_a = [0.3, 2100, 9000], spruce_b = [0.4, 2000, 9000], spruce_c = [0.0, 0, 1], beech_a = [1.2, 0, 1400], birch_a = [0.6, 0, 1450], pine_a = [3.4, 0, 9000]},
		"yosemite": {spruce_a = [1.0, 1300, 9000], spruce_b = [1.5, 1200, 9000], spruce_c = [0.3, 0, 1500], beech_a = [1.0, 0, 1450], birch_a = [0.2, 0, 1400], pine_a = [3.4, 0, 9000]},
		"fitzroy": {spruce_a = [0.0, 0, 1], spruce_b = [0.0, 0, 1], spruce_c = [0.0, 0, 1], beech_a = [3.6, 0, 9000], birch_a = [0.9, 0, 9000], pine_a = [0.0, 0, 1]},
		"newyork": {spruce_a = [0.05, -9000, 9000], spruce_b = [0.0, 0, 1], spruce_c = [0.0, 0, 1], beech_a = [3.0, -9000, 9000], birch_a = [1.2, -9000, 9000], pine_a = [0.2, -9000, 9000]},
		"dubaj": {spruce_a = [0.0, 0, 1], spruce_b = [0.0, 0, 1], spruce_c = [0.0, 0, 1], beech_a = [1.0, -9000, 9000], birch_a = [0.6, -9000, 9000], pine_a = [0.0, 0, 1]},
	}[w.region.id]
	tree_line = {"newyork": 9000.0, "dubaj": 9000.0, "hallstatt": 1800.0, "glockner": 2050.0, "geiranger": 850.0, "eiger": 1900.0, "zion": 3200.0, "yosemite": 3050.0, "fitzroy": 1150.0}[w.region.id]
	tree_line = w.region.up(tree_line)
	for i in names.size():
		var s: Array = mix_.get(names[i], [0.0, 0, 9000])
		if w.winter > 0.5 and names[i] in ["beech_a", "birch_a"]: s = [0.0, 0, 1]
		spec.append(Vector4(s[0], base_h[i], w.region.up(s[1]), w.region.up(s[2])))
	if DisplayServer.get_name() == "headless": return # kde stojí stromy, ví hra i bez kreslení
	var snowy := w.winter > 0.5
	var leaf: Array[Vector4] = w.leaf_colors(names)
	for k in 2:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/tree_imp.gdshader")
		w.register(m)
		_town(m)
		m.set_shader_parameter("t_a", w._load_tex("tree_imp_snow_albedo" if snowy else "tree_imp_albedo"))
		m.set_shader_parameter("snowy", 1.0 if snowy else 0.0)
		m.set_shader_parameter("podzim_c", leaf)
		m.set_shader_parameter("t_n", w._load_tex("tree_imp_normal"))
		m.set_shader_parameter("view_xy", xy)
		m.set_shader_parameter("view_sz", sz)
		m.set_shader_parameter("species", spec)
		m.set_shader_parameter("dist", dist)
		m.set_shader_parameter("stride", 1 + k)
		m.set_shader_parameter("side", NC / (1 + k))
		m.set_shader_parameter("CELL", CELL)
		m.set_shader_parameter("vscale", w.region.vscale)
		m.set_shader_parameter("tree_line", tree_line)
		if k == 0: m1 = m
		else: m2 = m
	mesh1 = _quads(NC)
	mesh2 = _quads(NC / 2)
	_find_trees()
	# dlaždice, které obsahují les
	var mi := w.region.masks_img
	if not mi.has_mipmaps():
		mi = mi.duplicate()
		mi.generate_mipmaps()
	var lv := int(round(log(mi.get_width() / 64.0) / log(2.0)))
	var off := mi.get_mipmap_offset(lv)
	var dat := mi.get_data()
	has_.resize(64 * 64)
	var bpp := 4 if mi.get_format() == Image.FORMAT_RGBA8 else 3
	for i in 64 * 64: has_[i] = 1 if dat[off + i * bpp] > 1 else 0
	_lohi.resize(64 * 64)
	for i in 64 * 64:
		if has_[i] == 0: continue
		var lo := 1e9
		var hi := -1e9
		for j in 4:
			var q2 := w.terrain._mm(0, 192 + (i & 63) * 2 + (j & 1), 192 + (i >> 6) * 2 + (j >> 1))
			lo = minf(lo, q2.x)
			hi = maxf(hi, q2.y)
		_lohi[i] = Vector2(lo, hi)
	if info.has("mid") and ResourceLoader.exists("res://models/env/trees_mid.glb"):
		var r := (load("res://models/env/trees_mid.glb") as PackedScene).instantiate()
		for n in names:
			var x := r.find_child(n, true, false) as MeshInstance3D
			tri_mesh.append(x.mesh if x else null)
		r.free()
		mm_mat = ShaderMaterial.new()
		mm_mat.shader = load("res://shaders/tree_mesh.gdshader")
		w.register(mm_mat)
		_town(mm_mat)
		mm_mat.set_shader_parameter("t_a", w._load_tex("tree_mid_albedo"))
		if snowy: mm_mat.set_shader_parameter("t_s", w._load_tex("tree_mid_snow_albedo"))
		mm_mat.set_shader_parameter("snowy", 1.0 if snowy else 0.0)
		mm_mat.set_shader_parameter("podzim_c", leaf)
		mm_mat.set_shader_parameter("t_n", w._load_tex("tree_mid_normal"))
		mm_mat.set_shader_parameter("thr", dist.x)
		mm_mat.set_shader_parameter("wind", clampf(w.weather.wind / 5.0, 0.3, 2.0))
	else:
		dist.x = 0.0
		for m in [m1, m2]: m.set_shader_parameter("dist", dist)
	ok = true

func _town(m: ShaderMaterial) -> void:
	if world.night <= 0.0 or not world.region.city: return
	m.set_shader_parameter("noc", world.night)
	m.set_shader_parameter("t_glow", Region._tex(Region.base_dir + "/" + world.region.id + "/svetelna", false))

## Místa se stromem spočítá grafika naráz pro celou oblast. Když to nejde, kreslí se dlaždice celé jako dřív.
func _find_trees() -> void:
	bits.clear()
	var rd := RenderingServer.create_local_rendering_device()
	if rd == null: return
	var f: RDShaderFile = load("res://shaders/trees_where.glsl")
	var sh := rd.shader_create_from_spirv(f.get_spirv())
	if not sh.is_valid():
		rd.free()
		return
	words = int(ceil(NC * NC / 32.0))
	var im := world.region.masks_img.duplicate() as Image
	im.clear_mipmaps()
	im.convert(Image.FORMAT_R8)
	var tf := RDTextureFormat.new()
	tf.width = im.get_width()
	tf.height = im.get_height()
	tf.format = RenderingDevice.DATA_FORMAT_R8_UNORM
	tf.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
	var tex := rd.texture_create(tf, RDTextureView.new(), [im.get_data()])
	var smp := rd.sampler_create(RDSamplerState.new())
	var size := 4096 * words * 4
	var buf := rd.storage_buffer_create(size)
	var u0 := RDUniform.new()
	u0.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	u0.binding = 0
	u0.add_id(smp)
	u0.add_id(tex)
	var u1 := RDUniform.new()
	u1.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	u1.binding = 1
	u1.add_id(buf)
	var us := rd.uniform_set_create([u0, u1], sh, 0)
	var pipe := rd.compute_pipeline_create(sh)
	for y in range(0, 4096, 1024):
		var pc := PackedByteArray()
		pc.resize(16)
		pc.encode_u32(0, NC)
		pc.encode_u32(4, words)
		pc.encode_u32(8, y)
		pc.encode_float(12, CELL)
		var cl := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(cl, pipe)
		rd.compute_list_bind_uniform_set(cl, us, 0)
		rd.compute_list_set_push_constant(cl, pc, 16)
		rd.compute_list_dispatch(cl, int(ceil(words / 64.0)), 1024, 1)
		rd.compute_list_end()
		rd.submit()
		rd.sync()
	# Stromy blíž ke slunci se kreslí první: do mapy stínů se pak ty zakryté za nimi vůbec nepočítají.
	var s := Vector2(world.sun_dir.x, world.sun_dir.z).normalized()
	var by := []
	if not Game.args.has("rada"):
		for i in NC * NC: by.append([-(s.x * (i % NC) + s.y * (i / NC)), i])
		by.sort()
	else: for i in NC * NC: by.append([0, i])
	order.resize(NC * NC)
	for i in by.size(): order[i] = by[i][1]
	bits = rd.buffer_get_data(buf).to_int32_array()
	for r: RID in [us, pipe, buf, smp, tex, sh]: if r.is_valid(): rd.free_rid(r)
	rd.free()

## Pořadová čísla vrcholů jen pro místa, kde strom stojí
func _thin_idx(key: Vector3i, res: Array) -> void:
	var o := PackedInt32Array()
	var base := (key.y * 64 + key.x) * words
	var n := NC / 2
	for c in order:
		if (bits[base + (c >> 5)] >> (c & 31)) & 1 == 0: continue
		if key.z == 2:
			var x := c % NC
			var z := c / NC
			if (x | z) & 1: continue
			c = (z >> 1) * n + (x >> 1)
		var k := c * 4
		o.append(k); o.append(k + 1); o.append(k + 2); o.append(k); o.append(k + 2); o.append(k + 3)
	res.append(o)

func _thin_start(key: Vector3i) -> void:
	if bits.is_empty() or _thin.has(key): return
	var res := []
	_thin[key] = [WorkerThreadPool.add_task(_thin_idx.bind(key, res)), res]

## Hotové dlaždice nahradí ty celé; obraz je stejný, ubudou jen prázdná místa
func _thin_take(most: int) -> void:
	var t0 := Time.get_ticks_usec()
	var live_ := most < 1000
	for key: Vector3i in _thin.keys():
		var t: Array = _thin[key]
		if not WorkerThreadPool.is_task_completed(t[0]):
			if most < 1000: continue
		WorkerThreadPool.wait_for_task_completion(t[0])
		_thin.erase(key)
		if not _inst.has(key): continue
		var idx: PackedInt32Array = t[1][0]
		if idx.is_empty():
			RenderingServer.instance_set_base(_inst[key][0], RID())
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_INDEX] = idx
		var m := RenderingServer.mesh_create()
		RenderingServer.mesh_add_surface_from_arrays(m, RenderingServer.PRIMITIVE_TRIANGLES, a, [], {}, RenderingServer.ARRAY_FLAG_USES_EMPTY_VERTEX_ARRAY)
		RenderingServer.instance_set_base(_inst[key][0], m)
		_inst[key][3] = m
		most -= 1
		if most <= 0 or live_ and Time.get_ticks_usec() - t0 > 1000: return

func _quads(n: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for z in n:
		for x in n:
			var k := v.size()
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				v.append(Vector3(x, 0, z))
				uv.append(c)
			idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Údaje, podle kterých se do mapy stínů nekreslí stromy, jejichž stín není nikde vidět
var no_near := false
func _shadow_view(c: Vector3, c2: Vector3) -> void:
	if not world.sun.shadow_enabled: return
	var pl: Array[Vector4] = []
	var dal: Array[Vector4] = []
	var clear := true
	for i in 2:
		var e: World.Eye = world.eyes[mini(i, world.eyes.size() - 1)]
		var cam := e.cam if e.cam else get_viewport().get_camera_3d()
		if cam == null: return
		var f := cam.get_frustum() # blízká, vzdálená, levá, horní, pravá, dolní
		for k: int in [0, 2, 3, 4, 5]: pl.append(Vector4(f[k].normal.x, f[k].normal.y, f[k].normal.z, f[k].d))
		var fw := -cam.global_transform.basis.z
		dal.append(Vector4(fw.x, fw.y, fw.z, fw.dot(cam.global_position) + 42.0))
		# roh záběru v hloubce prvního dílu stínů je dál než jeho střed
		var sz := cam.get_viewport().get_visible_rect().size
		var t := tan(deg_to_rad(cam.fov) * 0.5)
		var reach := 38.0 * sqrt(1.0 + t * t * (1.0 + pow(sz.x / maxf(sz.y, 1.0), 2.0)))
		if clear and (i == 0 or world.eyes.size() > 1): clear = _clear(c if i == 0 else c2, reach + 12.0)
	no_near = clear
	if Game.args.has("vsechny_stiny"):
		for m in [m1, m2]: m.set_shader_parameter("bez_blizko", -1.0)
		return
	for m in [m1, m2]:
		m.set_shader_parameter("zaber", pl)
		m.set_shader_parameter("dal", dal)
		m.set_shader_parameter("bez_blizko", 1.0 if clear else 0.0)

## Je kolem kamery volno, tedy žádná země ani koruna stromu blíž než r?
func _clear(c: Vector3, r: float) -> bool:
	var reg := world.region
	if maxf(absf(c.x), absf(c.z)) > Region.NEAR * 0.5 - 200.0: return false
	if c.y - reg.ground(c.x, c.z) - 38.0 < r: return false
	var top := -1e9
	for j in 2:
		for i in 2:
			var q := world.terrain._mm(0, int((c.x + (i * 2 - 1) * r + Region.FAR * 0.5) / 192.0), int((c.z + (j * 2 - 1) * r + Region.FAR * 0.5) / 192.0))
			top = maxf(top, q.y)
	if c.y - top - 38.0 > r: return true
	var st := r / 3.0
	for j in range(-3, 4):
		for i in range(-3, 4):
			var h := Vector2(i, j).length() * st - st * 0.7
			if h > r: continue
			var g := maxf(c.y - reg.ground(c.x + i * st, c.z + j * st) - 38.0, 0.0)
			if maxf(h, 0.0) * maxf(h, 0.0) + g * g < r * r: return false
	return true

var _last2 := Vector3.INF
func update_cam(c: Vector3, c2 := Vector3.INF) -> void:
	if not ok: return
	var two := c2.is_finite()
	for m in [m1, m2, mm_mat]:
		if m:
			(m as ShaderMaterial).set_shader_parameter("cam_pos", c)
			(m as ShaderMaterial).set_shader_parameter("cam_pos2", c2 if two else c)
	if mm_mat: mm_mat.set_shader_parameter("wtime", fmod(world.wtime, 3600.0))
	_shadow_view(c, c2 if two else c)
	_mesh_cells([c, c2] if two else [c])
	_thin_take(4 if world.wtime > 0.5 else 100000)
	# prohledání okolí se dělí do několika snímků, aby žádný nebyl delší
	var all := world.wtime <= 0.5 or c.distance_squared_to(_last) > 250000.0 or (two and (not _last2.is_finite() or c2.distance_squared_to(_last2) > 250000.0))
	if _row < 0 or all:
		if not all and c.distance_squared_to(_last) < 900.0 and (not two or c2.distance_squared_to(_last2) < 900.0): return
		_last = c
		_last2 = c2
		_seen.clear()
		_row = 0
	var es: Array[Vector3] = [_last]
	if two: es.append(_last2)
	var seen := _seen
	var r := int(ceil(dist.z / CH)) + 1
	var per := r * 2 + 1
	var left := 1000 if all else 3 * es.size()
	while _row < per * es.size() and left > 0:
		var ei := _row / per
		var q := es[ei]
		var cx := int(floor((q.x + Region.NEAR * 0.5) / CH))
		var z := int(floor((q.z + Region.NEAR * 0.5) / CH)) - r + _row % per
		_row += 1
		if z < 0 or z > 63: continue
		left -= 1
		for x in range(maxi(cx - r, 0), mini(cx + r, 63) + 1):
			if has_[z * 64 + x] == 0: continue
			var x0 := x * CH - Region.NEAR * 0.5
			var z0 := z * CH - Region.NEAR * 0.5
			var lo := _lohi[z * 64 + x].x
			var hi := _lohi[z * 64 + x].y
			var d := 1e9
			for e in es:
				var dx := maxf(maxf(x0 - e.x, e.x - x0 - CH), 0.0)
				var dz := maxf(maxf(z0 - e.z, e.z - z0 - CH), 0.0)
				var dy := maxf(maxf(lo - e.y, e.y - hi - 25.0), 0.0)
				d = minf(d, sqrt(dx * dx + dz * dz + dy * dy))
			if d > dist.z: continue
			var lod := 1 if d < dist.y else 2
			var sh := d < sh_dist + 40.0 and world.sun.shadow_enabled
			var key := Vector3i(x, z, lod)
			if ei > 0 and seen.has(key): continue
			seen[key] = true
			if _inst.has(key):
				if _inst[key][1] != sh:
					_inst[key][1] = sh
					RenderingServer.instance_geometry_set_cast_shadows_setting(_inst[key][0], RenderingServer.SHADOW_CASTING_SETTING_ON if sh else RenderingServer.SHADOW_CASTING_SETTING_OFF)
				continue
			var rid: RID = _pool.pop_back() if not _pool.is_empty() else RenderingServer.instance_create()
			RenderingServer.instance_set_base(rid, (mesh1 if lod == 1 else mesh2).get_rid())
			RenderingServer.instance_set_scenario(rid, get_world_3d().scenario)
			RenderingServer.instance_geometry_set_material_override(rid, (m1 if lod == 1 else m2).get_rid())
			RenderingServer.instance_set_transform(rid, Transform3D(Basis.IDENTITY, Vector3(x0, 0, z0)))
			RenderingServer.instance_set_custom_aabb(rid, AABB(Vector3(-8, lo - 4.0, -8), Vector3(CH + 16, hi - lo + 44.0, CH + 16)))
			RenderingServer.instance_geometry_set_cast_shadows_setting(rid, RenderingServer.SHADOW_CASTING_SETTING_ON if sh else RenderingServer.SHADOW_CASTING_SETTING_OFF)
			RenderingServer.instance_set_visible(rid, not (horizon and horizon.hidden(x0, z0, CH, hi + 32.0)))
			RenderingServer.instance_teleport(rid)
			_inst[key] = [rid, sh, hi + 32.0, RID()]
			_thin_start(key)
	if _row < per * es.size(): return
	_row = -1
	for k in _inst.keys():
		if not seen.has(k):
			RenderingServer.instance_set_visible(_inst[k][0], false)
			if (_inst[k][3] as RID).is_valid():
				RenderingServer.instance_set_base(_inst[k][0], RID())
				RenderingServer.free_rid(_inst[k][3])
			_pool.append(_inst[k][0])
			_inst.erase(k)

## Vzdálenost podrobností: jak daleko stojí stromy v plném tvaru, v plné hustotě a jak daleko sahají stíny
func set_view(k: float, shadow: float) -> void:
	sh_dist = shadow
	if not ok: return
	var x := _dist0.x if mm_mat else 0.0 # obě podoby stromu vypadají stejně, větší dosah by jen stál výkon
	dist = Vector4(x, _dist0.y * (1.0 + (k - 1.0) * 0.3), _dist0.z * (1.0 + (k - 1.0) * 0.4), 0)
	for m in [m1, m2]:
		m.set_shader_parameter("dist", dist)
		m.set_shader_parameter("sh_dist", shadow)
	if mm_mat: mm_mat.set_shader_parameter("thr", dist.x)
	_last = Vector3(1e9, 0, 0)

## Dílů je přes tisíc, za letu se proto kontrola dělí na poloviny (cast 0 a 1), -1 = všechny naráz
func apply_hidden(cast := -1) -> void:
	if cast < 1: hidden_n = 0
	for k: Vector3i in _inst:
		if cast >= 0 and (k.x + k.y) & 1 != cast: continue
		var e: Array = _inst[k]
		var h := horizon.hidden(k.x * CH - Region.NEAR * 0.5, k.y * CH - Region.NEAR * 0.5, CH, e[2])
		if h: hidden_n += 1
		RenderingServer.instance_set_visible(e[0], not h)

static func _h(x: int, z: int) -> int:
	var u := (x * 1664525 + z * 1013904223 + 77) & 0xffffffff
	u ^= u >> 16
	u = (u * 0x7feb352d) & 0xffffffff
	u ^= u >> 15
	u = (u * 0x846ca68b) & 0xffffffff
	return u ^ (u >> 16)

## Nejstrmější viditelný sklon kolem kmene, stejně jako v tree_common.gdshaderinc
func _svah(x: float, z: float, y: float) -> float:
	var reg := world.region
	var a := reg.ground(x + 8.0, z) - y
	var b := y - reg.ground(x - 8.0, z)
	var c := reg.ground(x, z + 8.0) - y
	var d := y - reg.ground(x, z - 8.0)
	return maxf(Vector2(a + b, c + d).length() * 0.5, maxf(maxf(absf(a), absf(b)), maxf(absf(c), absf(d))) * 0.92) / 8.0

## Strom v buňce: {} když tam není, jinak pozice, druh, měřítko
func tree_at(x: int, z: int) -> Dictionary:
	var h := _h(x, z)
	var h2 := _h(z + 9176, x + 311)
	var f := func(v: int, s: int) -> float: return ((v >> s) & 255) / 255.0
	var px: float = (x + 0.5 + (f.call(h, 0) - 0.5) * 0.9) * CELL - Region.NEAR * 0.5
	var pz: float = (z + 0.5 + (f.call(h, 8) - 0.5) * 0.9) * CELL - Region.NEAR * 0.5
	var reg := world.region
	var d := reg.mask(px, pz).r
	if f.call(h, 16) >= d * (2.0 - d) * 1.22 - 0.03: return {}
	var y := reg.ground(px, pz)
	if _svah(px, pz, y) > 0.78 + 0.26 * f.call(h2, 16): return {}
	var al: float = y + (f.call(h2, 16) - 0.5) * 160.0
	var tot := 0.0
	for s in spec: if al > s.z and al < s.w: tot += s.x
	var r: float = f.call(h2, 8) * tot
	var acc := 0.0
	var sp := 0
	for i in spec.size():
		var s := spec[i]
		if not (al > s.z and al < s.w) or s.x <= 0.0: continue
		acc += s.x
		sp = i
		if r <= acc: break
	var grow: float = (0.50 + 0.62 * f.call(h, 24)) * lerpf(1.0, 0.5, smoothstep(tree_line - 350.0, tree_line + 50.0, y)) * lerpf(0.75, 1.0, d)
	return {p = Vector3(px, y - 0.35, pz), sp = sp, s = grow, yaw = f.call(h2, 24) * TAU, r = f.call(h2, 0), tint = f.call(h2, 4), j = f.call(h2, 12)}

var _kolo := 0
func _mesh_cells(es: Array) -> void:
	if tri_mesh.is_empty(): return
	var R := dist.x * 1.19 + 40.0
	var r := int(ceil(R / MC)) + 1
	var live := world.wtime > 0.5 # za letu se dlaždice počítají na jiném jádru
	var took := 0
	var t0 := Time.get_ticks_usec()
	for k: Vector2i in _jobs.keys():
		if not WorkerThreadPool.is_task_completed(_jobs[k][0]): continue
		WorkerThreadPool.wait_for_task_completion(_jobs[k][0])
		_cells[k] = _build_cell(_jobs[k][1][0])
		_jobs.erase(k)
		took += 1
		if took >= 4 or live and Time.get_ticks_usec() - t0 > 1000: break # nejvýš čtyři hotové a jedna milisekunda na snímek
	# buňky, kde už jsou všechny stromy dál než hranice sítí, se nekreslí vůbec
	_kolo = (_kolo + 1) % 4
	if not live or _kolo == 0: for k: Vector2i in _cells:
		var on := false
		for c: Vector3 in es:
			var ex := maxf(absf((k.x + 0.5) * MC - Region.NEAR * 0.5 - c.x) - MC * 0.5 - 1.0, 0.0)
			var ez := maxf(absf((k.y + 0.5) * MC - Region.NEAR * 0.5 - c.z) - MC * 0.5 - 1.0, 0.0)
			if ex * ex + ez * ez < dist.x * dist.x * 1.42: on = true
		for n: MultiMeshInstance3D in _cells[k]: if n.visible != on: n.visible = on
	for c: Vector3 in es:
		var cx := int(floor((c.x + Region.NEAR * 0.5) / MC))
		var cz := int(floor((c.z + Region.NEAR * 0.5) / MC))
		if c.y - world.region.ground(c.x, c.z) > R + 60.0: continue
		for z in range(cz - r, cz + r + 1):
			for x in range(cx - r, cx + r + 1):
				var k := Vector2i(x, z)
				if _cells.has(k) or _jobs.has(k) or x < 0 or z < 0 or x >= int(Region.NEAR / MC) or z >= int(Region.NEAR / MC): continue
				var mx := (x + 0.5) * MC - Region.NEAR * 0.5 - c.x
				var mz := (z + 0.5) * MC - Region.NEAR * 0.5 - c.z
				if mx * mx + mz * mz > (R + MC) * (R + MC): continue
				if not live:
					_cells[k] = _build_cell(_cell_data(x, z))
					continue
				if _jobs.size() >= 10: return
				var res := []
				_jobs[k] = [WorkerThreadPool.add_task(_job.bind(x, z, res)), res]
	if _cells.size() > (280 + int(R * R * 0.0016)) * es.size():
		for k: Vector2i in _cells.keys():
			if es.all(func(c: Vector3) -> bool: return maxi(absi(k.x - int(floor((c.x + Region.NEAR * 0.5) / MC))), absi(k.y - int(floor((c.z + Region.NEAR * 0.5) / MC)))) > int(ceil(R / MC)) + 2):
				for n in _cells[k]: n.queue_free()
				_cells.erase(k)

## Stromy jedné dlaždice jako hotová data pro grafiku; smí běžet na jiném jádru
func _cell_data(x: int, z: int) -> Dictionary:
	var by := {}
	if has_[int(z * MC / CH) * 64 + int(x * MC / CH)] == 0: return by
	var n := int(MC / CELL)
	for j in n:
		for i in n:
			var t := tree_at(x * n + i, z * n + j)
			if t.is_empty() or tri_mesh[t.sp] == null: continue
			if not by.has(t.sp): by[t.sp] = PackedFloat32Array()
			var b := Basis(Vector3.UP, t.yaw).scaled(Vector3.ONE * t.s)
			by[t.sp].append_array([b.x.x, b.y.x, b.z.x, t.p.x, b.x.y, b.y.y, b.z.y, t.p.y, b.x.z, b.y.z, b.z.z, t.p.z, t.r, t.tint, float(t.sp), t.j])
	return by

func _build_cell(by: Dictionary) -> Array:
	var out := []
	for sp: int in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = tri_mesh[sp]
		mm.instance_count = by[sp].size() / 16
		mm.buffer = by[sp]
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = mm_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		out.append(m)
	return out

func _job(x: int, z: int, res: Array) -> void:
	res.append(_cell_data(x, z))

func _exit_tree() -> void:
	for k in _jobs: WorkerThreadPool.wait_for_task_completion(_jobs[k][0])
	_jobs.clear()
	for k in _thin: WorkerThreadPool.wait_for_task_completion(_thin[k][0])
	_thin.clear()
	for k in _inst:
		RenderingServer.free_rid(_inst[k][0])
		if (_inst[k][3] as RID).is_valid(): RenderingServer.free_rid(_inst[k][3])
	for r in _pool: RenderingServer.free_rid(r)
	_inst.clear()
	_pool.clear()
