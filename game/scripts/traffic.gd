class_name Traffic
extends Node3D
## Auta z blízka: polohy počítá vlákno na pozadí několikrát za sekundu, mezi tím je po silnici posouvá shader.
## Vzorec pro místa aut je stejný jako v traffic.gdshaderinc, takže dál od kamery plynule přebírá kresba ve vozovce.

const V := "res://models/city/veci/"
const TYPES := {"newyork": ["sedan", "suv", "taxi_ny", "dodavka", "pickup", "sport", "autobus_ny", "nakladak"], "dubaj": ["sedan", "suv", "taxi_dubaj", "dodavka", "pickup", "sport", "autobus_ny", "nakladak"]}
const NEAR := 110.0
const TILE := 768.0

var w: World
var raw: PackedByteArray
var by_tile := {}   # dlaždice -> [[od, počet], ...]
var tiles := {}     # dlaždice -> pole silnic
var reach := 800.0
var mat: ShaderMaterial
var far_mm: MultiMesh
var near_mm: MultiMesh
var sh_mm: MultiMesh
var types: Array
var _task := -1
var _out := []
var _seeds := {}
var _t0 := 0.0
var ny := true

func setup(world: World, bytes: PackedByteArray, info: Dictionary, m: ShaderMaterial) -> void:
	w = world
	raw = bytes
	mat = m
	ny = w.region.id == "newyork"
	types = TYPES[w.region.id]
	for c: Array in info.chunks:
		var k := int(c[0])
		if not by_tile.has(k): by_tile[k] = []
		by_tile[k].append([int(c[2]), int(c[3])])
	var im_n := _pack(types, "")
	var im_f := _pack(types, "_dal")
	near_mm = _mm(im_n, false)
	far_mm = _mm(im_f)
	# stín blízkých aut vrhá jejich jednoduchý tvar
	sh_mm = _mm(im_f)
	(sh_mm.get_meta("uzel") as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _pack(names: Array, suf: String) -> Array:
	var most := 0
	var all := []
	for n: String in names:
		var r := (load(V + n + suf + ".glb") as PackedScene).instantiate()
		var mi: MeshInstance3D = r.find_children("*", "MeshInstance3D", true, false)[0]
		var a := mi.mesh.surface_get_arrays(0)
		r.free()
		all.append(a)
		most = maxi(most, a[Mesh.ARRAY_INDEX].size())
	var d := PackedFloat32Array()
	d.resize(4095 * 2 * names.size() * 4)
	for t in names.size():
		var a: Array = all[t]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in ix.size():
			var v := ix[i]
			var o := (4095 * 2 * t + i * 3) * 4
			var p: Vector3 = a[Mesh.ARRAY_VERTEX][v]
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][v]
			var c: Color = a[Mesh.ARRAY_COLOR][v]
			var u: Vector2 = a[Mesh.ARRAY_TEX_UV2][v]
			d[o] = p.x; d[o + 1] = p.y; d[o + 2] = p.z; d[o + 3] = u.x
			d[o + 4] = n.x; d[o + 5] = n.y; d[o + 6] = n.z; d[o + 7] = u.y
			d[o + 8] = c.r; d[o + 9] = c.g; d[o + 10] = c.b; d[o + 11] = c.a
	return [ImageTexture.create_from_image(Image.create_from_data(4095, 2 * names.size(), false, Image.FORMAT_RGBAF, d.to_byte_array())), most]

func _mm(pk: Array, shadow := true) -> MultiMesh:
	var ix := PackedInt32Array()
	for i in int(pk[1]): ix.append(i)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USES_EMPTY_VERTEX_ARRAY)
	me.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 15, 40))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = me
	var x := MultiMeshInstance3D.new()
	x.multimesh = mm
	var mt := mat.duplicate() as ShaderMaterial
	mt.set_shader_parameter("t_auta", pk[0])
	w.register(mt)
	w.city.mats.append(mt)
	x.material_override = mt
	x.custom_aabb = AABB(Vector3(-13000, -50, -13000), Vector3(26000, 700, 26000))
	if not shadow: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(x)
	mm.set_meta("uzel", x)
	mm.set_meta("mat", mt)
	return mm

static func h32(x: int) -> int:
	x &= 0xffffffff
	x ^= x >> 16
	x = (x * 0x7feb352d) & 0xffffffff
	x ^= x >> 15
	x = (x * 0x846ca68b) & 0xffffffff
	return x ^ (x >> 16)
static func uf(x: int) -> float: return (h32(x) >> 8) / 16777216.0

## Silnice dlaždice: [seed, hw, lanes, speed, flags, body (s, x, y, z)...]
func _load(k: int) -> Array:
	var o := []
	var cx := (k % 32) * TILE - 12288.0 - 384.0
	var cz := (k / 32) * TILE - 12288.0 - 384.0
	var K := 1536.0 / 65535.0
	for c: Array in by_tile.get(k, []):
		for i in range(c[0], c[0] + c[1]):
			var b := i * 32
			var kf := raw.decode_u16(b + 14)
			if kf & 255: continue
			var hw := raw.decode_u16(b + 12) / 100.0
			if hw < 3.0: continue
			var fl := kf >> 8
			var ls := raw.decode_u16(b + 30)
			var p := PackedFloat32Array([raw.decode_u16(b + 16) / 10.0, raw.decode_u16(b + 18) / 10.0,
				raw.decode_u16(b) * K + cx, raw.decode_u16(b + 8) / 65.535 - 20.0, raw.decode_u16(b + 2) * K + cz,
				raw.decode_u16(b + 4) * K + cx, raw.decode_u16(b + 10) / 65.535 - 20.0, raw.decode_u16(b + 6) * K + cz])
			if fl & 4 == 0:
				p[3] = w.region.ground(p[2], p[4])
				p[6] = w.region.ground(p[5], p[7])
			p[3] += 0.18
			p[6] += 0.18
			o.append([raw.decode_u16(b + 22), hw, ls & 15, float(ls >> 4), fl, p])
	return o

var _c2 := Vector3.INF
func _calc(c: Vector3, t: float) -> void:
	var R := reach
	var need := {}
	if _c2.is_finite():
		for z in range(int((_c2.z - R + 12288.0) / TILE), int((_c2.z + R + 12288.0) / TILE) + 1):
			for x in range(int((_c2.x - R + 12288.0) / TILE), int((_c2.x + R + 12288.0) / TILE) + 1):
				if x >= 0 and z >= 0 and x < 32 and z < 32: need[z * 32 + x] = true
	for z in range(int((c.z - R + 12288.0) / TILE), int((c.z + R + 12288.0) / TILE) + 1):
		for x in range(int((c.x - R + 12288.0) / TILE), int((c.x + R + 12288.0) / TILE) + 1):
			if x >= 0 and z >= 0 and x < 32 and z < 32: need[z * 32 + x] = true
	for k in tiles.keys(): if not need.has(k): tiles.erase(k)
	var nb := PackedFloat32Array()
	var fb := PackedFloat32Array()
	for k in need:
		if not tiles.has(k): tiles[k] = _load(k)
		for r: Array in tiles[k]:
			var p: PackedFloat32Array = r[5]
			var mx := (p[2] + p[5]) * 0.5 - c.x
			var mz := (p[4] + p[7]) * 0.5 - c.z
			var ln := p[1] - p[0]
			if ln < 0.2: continue
			if mx * mx + mz * mz > (R + ln) * (R + ln):
				if not _c2.is_finite(): continue
				mx += c.x - _c2.x
				mz += c.z - _c2.z
				if mx * mx + mz * mz > (R + ln) * (R + ln): continue
			_road(r, p, ln, c, t, nb, fb, R)
	_out = [nb, fb, t]

func _road(r: Array, p: PackedFloat32Array, ln: float, c: Vector3, t: float, nb: PackedFloat32Array, fb: PackedFloat32Array, R: float) -> void:
	var seed_: int = r[0]
	var hw: float = r[1]
	var lanes: int = r[2]
	var fl: int = r[4]
	var one := fl & 1 != 0
	var mot := fl & 2 != 0
	var park := fl & 32 != 0
	var a := Vector3(p[2], p[3], p[4])
	var d := (Vector3(p[5], p[6], p[7]) - a) / ln
	var lat := Vector3(-d.z, 0, d.x).normalized()
	var drive := hw - (2.2 if park else (1.2 if mot else 0.5))
	if lanes > 0:
		var tot := lanes if one else lanes * 2
		var lw := 2.0 * drive / tot
		var g := (34.0 if mot else (26.0 if lanes > 1 else 48.0)) * (0.75 + 0.7 * uf(seed_ + 3))
		var pres := 0.55 if w.night > 0.5 else 0.72
		for li in tot:
			var dir := 1.0 if one or li >= lanes else -1.0
			var v := float(r[3]) * (0.85 + 0.3 * uf(seed_ + li * 17))
			var x0 := (p[0] if dir > 0.0 else -p[1]) - v * t
			for k in range(int(floor(x0 / g - 0.75)), int(floor((x0 + ln) / g - 0.25)) + 1):
				var h := h32((k + 70000) * 131 + seed_ * 13 + li * 977)
				if (h & 1023) / 1023.0 > pres: continue
				var q := (k + 0.25 + 0.5 * ((h >> 10) & 1023) / 1023.0) * g - x0
				if q < 0.0 or q >= ln: continue
				var s := q if dir > 0.0 else ln - q
				_put(a + d * s + lat * (-drive + (li + 0.5) * lw), d * dir, ((h >> 20) & 1023) / 1023.0, h >> 5, v, c, R, nb, fb, mot)
	if park:
		# zaparkovaná auta u obrubníků
		for sd: float in [-1.0, 1.0]:
			for k in range(int(ceil(p[0] / 6.1 - 0.5)), int(floor(p[1] / 6.1 - 0.5)) + 1):
				var h := uf((k + 4096) * 31 + seed_ * 7 + (991 if sd > 0.0 else 0))
				if h > 0.72: continue
				_put(a + d * ((k + 0.5) * 6.1 - p[0]) + lat * sd * (hw - 1.15), d * (1.0 if sd > 0.0 or one else -1.0), fposmod(h * 7.31, 1.0), int(h * 7919.0), 0.0, c, R * 0.62, nb, fb, false)

func _put(p: Vector3, d: Vector3, col: float, h: int, v: float, c: Vector3, R: float, nb: PackedFloat32Array, fb: PackedFloat32Array, mot: bool) -> void:
	var e := p.distance_squared_to(c)
	if _c2.is_finite(): e = minf(e, p.distance_squared_to(_c2))
	if e > R * R: return
	# taxi má barvu z modelu, ostatní typy podle náhody
	var u := (h % 97) / 97.0
	var ty := 2 if ny and col < 0.16 or not ny and u < 0.10 else (0 if u < 0.42 else (1 if u < 0.76 else (3 if u < 0.86 else (4 if u < 0.95 else 5))))
	if v > 0.0 and h % 41 == 0: ty = 7 if mot or h % 82 == 0 else 6
	var x := d.cross(Vector3.UP).normalized()
	var y := x.cross(d)
	var arr := PackedFloat32Array([x.x, y.x, -d.x, p.x, x.y, y.y, -d.y, p.y, x.z, y.z, -d.z, p.z, float(ty), col, v, 0.0])
	if e < NEAR * NEAR: nb.append_array(arr)
	else: fb.append_array(arr)

func update_cam(c: Vector3, now: bool, c2 := Vector3.INF) -> void:
	if _task >= 0:
		if not now and not WorkerThreadPool.is_task_completed(_task): return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_show()
	_c2 = c2
	if c.y - w.region.ground(c.x, c.z) > reach and (not c2.is_finite() or c2.y - w.region.ground(c2.x, c2.z) > reach):
		near_mm.visible_instance_count = 0
		far_mm.visible_instance_count = 0
		sh_mm.visible_instance_count = 0
		return
	if now:
		_calc(c, fmod(w.wtime, 3600.0))
		_show()
		return
	_t0 = fmod(w.wtime, 3600.0)
	_task = WorkerThreadPool.add_task(_calc.bind(c, _t0 + 0.1))

func _show() -> void:
	for i in 3:
		var mm: MultiMesh = [near_mm, far_mm, sh_mm][i]
		var b: PackedFloat32Array = (_out[i % 2] as PackedFloat32Array).duplicate()
		var n := b.size() / 16
		if n > mm.instance_count: mm.instance_count = n + 256
		mm.visible_instance_count = n
		if n == 0: continue
		b.resize(mm.instance_count * 16)
		mm.buffer = b
		(mm.get_meta("mat") as ShaderMaterial).set_shader_parameter("t_ref", _out[2])

func _exit_tree() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)
