class_name Steny
extends Node3D
## Skutečné skalní stěny z leteckých laserových mračen bodů (tools/terrain/steny.py). Výšková mapa má na jednom místě jen jednu výšku,
## svislou stěnu proto neumí; tady je z ní trojúhelníková síť ve čtyřech stupních podrobnosti a terén za ni ustoupí.

const DOSAH := [420.0, 1150.0, 3600.0] # do jaké vzdálenosti platí 1. až 3. stupeň podrobnosti
const BLOK := 192.0
const FMT := RenderingServer.ARRAY_FORMAT_VERTEX | RenderingServer.ARRAY_FORMAT_COLOR | RenderingServer.ARRAY_FORMAT_CUSTOM0 | RenderingServer.ARRAY_FORMAT_INDEX \
	| (Mesh.ARRAY_CUSTOM_RGBA8_SNORM << RenderingServer.ARRAY_FORMAT_CUSTOM0_SHIFT) | RenderingServer.ARRAY_FLAG_COMPRESS_ATTRIBUTES | RenderingServer.ARRAY_FLAG_FORMAT_CURRENT_VERSION

var t_zona: Texture2D
var mat: ShaderMaterial
var region: Region
var _rid: Array[RID] = []
var _mesh: Array[RID] = []
var _box: Array[Vector4] = [] # x, z, velikost, nejvyšší místo
var _dno := PackedFloat32Array()
var _id := PackedInt32Array()
var _lod := PackedInt32Array()
var _k := 1.0
var _na := 0
var _blok := PackedInt32Array() # bloky 192 m, u každého díly podle stupně, obal, střed a právě kreslený stupeň (4 = žádný)
var _dily := {}
var _obal := {}
var _stred := {}
var _stav := PackedInt32Array()
var _skryt := {}

static func jsou(r: Region) -> bool: return FileAccess.file_exists(r.base_dir + "/" + r.id + "/steny.json") and not Game.args.has("bez_sten")

func setup(r: Region, m: ShaderMaterial, k: float) -> void:
	region = r
	mat = m
	var d := r.base_dir + "/" + r.id + "/"
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + "steny.json"))
	var z := PackedByteArray()
	for i in int(info.casti): z.append_array(FileAccess.get_file_as_bytes(d + "steny_%d.zst" % i))
	var b := z.decompress(int(info.raw), FileAccess.COMPRESSION_ZSTD)
	t_zona = ImageTexture.create_from_image(Image.create_from_data(2048, 2048, false, Image.FORMAT_R8, Region._zst(d + "steny_zona.zst", 2048 * 2048)))
	var n := b.decode_s32(0)
	var o0 := 8 + n * 56
	var sc := get_world_3d().scenario
	var vs := r.vscale
	for i in n:
		var t := 8 + i * 56
		var l := b.decode_s32(t)
		var nv := b.decode_s32(t + 4)
		var ni := b.decode_s32(t + 8)
		var o := o0 + b.decode_s32(t + 12)
		var p := Vector3(b.decode_float(t + 16), b.decode_float(t + 20), b.decode_float(t + 24))
		var s := Vector3(b.decode_float(t + 28), b.decode_float(t + 32), b.decode_float(t + 36))
		var box := AABB(Vector3.ZERO, s)
		var me := RenderingServer.mesh_create_from_surfaces([{primitive = RenderingServer.PRIMITIVE_TRIANGLES, format = FMT, vertex_count = nv, index_count = ni, aabb = box,
			vertex_data = b.slice(o, o + nv * 8), attribute_data = b.slice(o + nv * 8, o + nv * 16), index_data = b.slice(o + nv * 16, o + nv * 16 + ni * 2)}])
		var g := RenderingServer.instance_create2(me, sc)
		# převýšení krajiny platí i pro stěny
		RenderingServer.instance_set_transform(g, Transform3D(Basis.from_scale(Vector3(1.0, vs, 1.0)), Vector3(p.x, r.up(p.y), p.z)))
		RenderingServer.instance_geometry_set_material_override(g, m.get_rid())
		RenderingServer.instance_geometry_set_cast_shadows_setting(g, RenderingServer.SHADOW_CASTING_SETTING_OFF)
		_rid.append(g)
		_mesh.append(me)
		_lod.append(l)
		_dno.append(r.up(p.y))
		_id.append(int((p.x + s.x * 0.5 + 12288.0) / BLOK) + 128 * int((p.z + s.z * 0.5 + 12288.0) / BLOK))
		RenderingServer.instance_set_visible(g, false)
		_box.append(Vector4(p.x, p.z, maxf(s.x, s.z), r.up(p.y + s.y)))
	for i in n:
		var c := _id[i]
		if not _dily.has(c):
			_dily[c] = [[], [], [], []]
			_blok.append(c)
			_obal[c] = Vector4((c % 128) * BLOK - 12288.0, (c / 128) * BLOK - 12288.0, BLOK, -1e9)
			_stred[c] = Vector3(_obal[c].x + BLOK * 0.5, 1e9, _obal[c].y + BLOK * 0.5)
		_dily[c][_lod[i]].append(_rid[i])
		_obal[c].w = maxf(_obal[c].w, _box[i].w)
		_stred[c].y = minf(_stred[c].y, _dno[i])
	for c in _blok: _stred[c].y = (_stred[c].y + _obal[c].w) * 0.5
	set_lod(k)

func set_lod(k: float) -> void:
	_k = k
	if _stav.size() != _blok.size():
		_stav.resize(_blok.size())
		_stav.fill(-1)

## Podrobnost vybírá celý blok naráz: vzdálenost se měří od jednoho místa, takže žádný jeho díl nechybí ani není dvakrát.
func update_cam(c: Vector3, c2: Vector3, vse := false) -> void:
	var n := _blok.size()
	for q in (n if vse else mini(n, n / 6 + 1)):
		_na = (_na + 1) % n
		var id := _blok[_na]
		var m: Vector3 = _stred[id]
		var d := minf(c.distance_to(m), c2.distance_to(m)) / _k
		var l := _stav[_na]
		var u := 0 if d < DOSAH[0] else (1 if d < DOSAH[1] else (2 if d < DOSAH[2] else 3))
		if l >= 0 and u > l and d < DOSAH[l] * 1.04: u = l # u hranice nepřeskakuje sem a tam
		var o := _skryt.has(id)
		var chci := 4 if o else u
		if chci == l: continue
		_stav[_na] = chci
		var di: Array = _dily[id]
		for j in 4:
			for r: RID in di[j]: RenderingServer.instance_set_visible(r, j == chci)

## Bloky schované za hřebeny se nekreslí
func apply_hidden(h: Horizon) -> void:
	if h == null or not h.ready_: return
	for id: int in _blok:
		var q: Vector4 = _obal[id]
		if h.hidden(q.x, q.y, q.z, q.w + 5.0): _skryt[id] = true
		else: _skryt.erase(id)

func _exit_tree() -> void:
	for g in _rid: RenderingServer.free_rid(g)
	for m in _mesh: RenderingServer.free_rid(m)
	_rid.clear()
	_blok.clear()
	_mesh.clear()
