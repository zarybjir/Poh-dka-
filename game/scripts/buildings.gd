class_name Buildings
extends Node3D
## Budovy ze skutečných půdorysů, obsazené modely ze stavebnice.

const TILE := 768.0
var world: World
var grid := {} # Vector2i(64 m) -> PackedInt32Array indexů
var b := PackedFloat32Array() # x, z, půlka délky, půlka šířky, cos, sin, spodek, vršek
var count := 0

func setup(w: World) -> void:
	world = w
	var f := Region.base_dir + "/" + w.region.id + "/buildings.bin"
	var jp := "res://models/env/buildings.json"
	if not FileAccess.file_exists(f) or not FileAccess.file_exists(jp): return
	var raw := FileAccess.get_file_as_bytes(f)
	var n := raw.decode_s32(0)
	var a := raw.slice(4).to_float32_array()
	var kit: Array = JSON.parse_string(FileAccess.get_file_as_string(jp)).buildings
	var style := "norwegian" if w.region.id in ["geiranger", "zion", "yosemite", "fitzroy"] else "alpine"
	var by := {"house": [], "barn": [], "large": [], "church": []}
	for k: Dictionary in kit: if k.region == style: by[k.category].append(k)
	if by.large.is_empty(): by.large = by.house.filter(func(k: Dictionary) -> bool: return k.id.contains("white"))
	var tiles := {} # [dlaždice, id] -> Array transformací
	var reg := w.region
	b.resize(n * 8)
	for i in n:
		var x := a[i * 7]
		var z := a[i * 7 + 1]
		var L := a[i * 7 + 2]
		var W := a[i * 7 + 3]
		var rot := a[i * 7 + 4]
		var H := a[i * 7 + 5]
		var ty := int(a[i * 7 + 6])
		if maxf(absf(x), absf(z)) > 11800.0: continue
		var set_: Array = by[["house", "barn", "large", "church"][clampi(ty, 0, 3)]]
		var best: Dictionary = set_[0]
		var bs := 1e9
		var hs := fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0)
		for j in set_.size():
			var k: Dictionary = set_[j]
			var e := absf(log(L / k.footprint[0])) + absf(log(W / k.footprint[1])) + 0.5 * absf(log(H / k.size[2])) + fposmod(hs * 7.0 + j * 0.37, 1.0) * 0.9
			if e < bs:
				bs = e
				best = k
		var c := cos(rot)
		var s := sin(rot)
		var lo := reg.ground(x, z)
		var hi := lo
		for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var g := reg.ground(x + c * q.x * L * 0.5 + s * q.y * W * 0.5, z - s * q.x * L * 0.5 + c * q.y * W * 0.5)
			lo = minf(lo, g)
			hi = maxf(hi, g)
		var sy := clampf(H / float(best.size[2]), 0.55, 1.6)
		var y := minf(lo + 2.4 * sy, hi - 0.1)
		if hi - lo < 1.0: y = lerpf(lo, hi, 0.6)
		var flip := PI if hs > 0.5 else 0.0
		var bs_ := Basis(Vector3.UP, rot + flip) * Basis.from_scale(Vector3(L / best.footprint[0], sy, W / best.footprint[1]))
		var key := [int(floor(x / TILE)), int(floor(z / TILE)), best.id]
		if not tiles.has(key): tiles[key] = []
		tiles[key].append(Transform3D(bs_, Vector3(x, y, z)))
		var o := count * 8
		b[o] = x; b[o + 1] = z; b[o + 2] = L * 0.5 + 0.8; b[o + 3] = W * 0.5 + 0.8; b[o + 4] = c; b[o + 5] = s; b[o + 6] = lo - 3.0; b[o + 7] = y + float(best.size[2]) * sy * 0.92
		var gk := Vector2i(int(floor(x / 64.0)), int(floor(z / 64.0)))
		if not grid.has(gk): grid[gk] = []
		grid[gk].append(count)
		count += 1
	if DisplayServer.get_name() == "headless": return
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/lit.gdshader")
	w.register(mat)
	mat.set_shader_parameter("t_a", load("res://models/env/tex/buildings_albedo.jpg"))
	mat.set_shader_parameter("t_n", load("res://models/env/tex/buildings_normal.jpg"))
	mat.set_shader_parameter("t_mr", load("res://models/env/tex/buildings_orm.jpg"))
	mat.set_shader_parameter("roughness", 1.0)
	mat.set_shader_parameter("ao_strength", 1.0)
	mat.set_shader_parameter("vc", 1.0)
	mat.set_shader_parameter("okna", 0.85 if w.moon else 0.0)
	if w.moon: _lights()
	mat.set_shader_parameter("snowy", 1.0 if w.winter > 0.5 else 0.0)
	mat.set_shader_parameter("wetness", w.weather.rain * (1.0 - w.winter))
	var meshes := {}
	var nearR: float = [220.0, 320.0, 450.0, 650.0][w.quality]
	var farR: float = [3500.0, 5000.0, 7000.0, 9000.0][w.quality]
	for key: Array in tiles:
		var id: String = key[2]
		if not meshes.has(id):
			var r := (load("res://models/env/%s.glb" % id) as PackedScene).instantiate()
			var a_ := r.find_child(id, true, false) as MeshInstance3D
			var f_ := r.find_child(id + "_far", true, false) as MeshInstance3D
			if a_ == null:
				for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false): if not String(m.name).ends_with("_far"): a_ = m
			meshes[id] = [a_.mesh, f_.mesh if f_ else a_.mesh]
			r.free()
		var list: Array = tiles[key]
		var ctr := Vector3.ZERO
		for t: Transform3D in list: ctr += t.origin
		ctr /= list.size()
		for l in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = meshes[id][l]
			mm.instance_count = list.size()
			for i in list.size(): mm.set_instance_transform(i, Transform3D(list[i].basis, list[i].origin - ctr))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = mat
			mi.position = ctr
			var pad := TILE * 0.45
			if l == 0:
				mi.visibility_range_end = nearR + pad
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			else:
				mi.visibility_range_begin = nearR + pad
				mi.visibility_range_end = farR
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)

## Lampy u domů: v noci jsou vesnice vidět i zdálky
func _lights() -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for k in count:
		if r.randf() < 0.3: continue
		var o := k * 8
		var a := r.randf() * TAU
		var d := maxf(b[o + 2], b[o + 3]) + 2.0
		var p := Vector3(b[o] + cos(a) * d, 0.0, b[o + 1] + sin(a) * d)
		p.y = world.region.ground(p.x, p.z) + r.randf_range(3.0, 5.5)
		var col := Color(1.0, r.randf_range(0.55, 0.85), r.randf_range(0.20, 0.60))
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(p)
			uv.append(q)
			c.append(col)
	if v.is_empty(): return
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_COLOR] = c
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pozicni.gdshader")
	m.set_shader_parameter("size", 0.45)
	m.set_shader_parameter("jas", 1.6)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-13000, -500, -13000), Vector3(26000, 6000, 26000))
	add_child(mi)

## Je bod uvnitř budovy
func hit_test(p: Vector3) -> bool:
	if count == 0: return false
	var gx := int(floor(p.x / 64.0))
	var gz := int(floor(p.z / 64.0))
	for j in range(gz - 1, gz + 2):
		for i in range(gx - 1, gx + 2):
			var a: Variant = grid.get(Vector2i(i, j))
			if a == null: continue
			for k: int in a:
				var o := k * 8
				if p.y > b[o + 7] or p.y < b[o + 6]: continue
				var dx := p.x - b[o]
				var dz := p.z - b[o + 1]
				if absf(dx * b[o + 4] - dz * b[o + 5]) < b[o + 2] and absf(dx * b[o + 5] + dz * b[o + 4]) < b[o + 3]: return true
	return false
