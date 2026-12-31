class_name CloudEffect
extends CompositorEffect
## Objemové mraky, opar a údolní mlha s paprsky světla. Běží na vykreslovacím vlákně.

var steps := 40
var div := 2
var sun_dir := Vector3.UP
var cover := 0.4
var sun_e := Vector3(12, 12, 12)
var mie := 4e-6
var amb := Vector3(0.3, 0.4, 0.6)
var flash := 0.0
var bolt := Vector4.ZERO
var base := 2600.0
var thick := 900.0
var dens := 0.05
var time := 0.0
var off := Vector2.ZERO
var h_min := 0.0
var h_rng := 1.0
var fog := Vector4.ZERO
var overcast := 0.0
var kind := Vector4(0, 1, 9, 0)
var planes: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var expo := Vector4(1, 1, 0, 0) # přizpůsobení oka, základní expozice
var shadow_rid: RID
var far_shadow_rid: RID
var weather_rid: RID
var blue_rid: RID
var town := Vector4.ZERO
var paprsky := 0.0 # světlo mezerami v mracích
var opar := 14 # kroky oparu
var vlhko := 2.0
var town_tex: Texture2D
var shape_data: PackedByteArray
var detail_data: PackedByteArray

var vektory := 15 # 1 pohyb mraků pro rekonstrukci obrazu, 2 historie podle nejbližšího okraje, 4 posun snímku, 8 pevnější historie okrajů; jinak jen pro porovnání v testech

var _rd: RenderingDevice
var _sh := {}
var _pipe := {}
var _s_lin: RID
var _s_rep: RID
var _shape: RID
var _detail: RID
var _ubo: RID
# závoj pro průhledné věci je globální, dva pohledy se o něj dělí: každý ho přepíše těsně před jejich kreslením
static var veil: Texture2DRD
static var _veil: RID
static var _veil_n := 0
static var _clear: ImageTexture
var _low := {}
var _size := Vector2i.ZERO
var _frame := 0
var _prev_vp := Projection()
var _hist_ok := false
var _scene: RID # údaje scény, obsahují projekci s posunem snímku
var _no_vel: RID # náhrada, když obraz vektory pohybu nemá

func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT
	access_resolved_color = false
	access_resolved_depth = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for d: Dictionary in [_low, _sh]:
			for v: RID in d.values(): _rd.free_rid(v)
		for r: RID in [_s_lin, _s_rep, _shape, _detail, _ubo, _no_vel]:
			if r.is_valid(): _rd.free_rid(r)
		_veil_n -= 1
		if _veil_n == 0:
			# bez mraků (hangár) závoj nic nezakrývá
			var im := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
			im.fill(Color.WHITE)
			_clear = ImageTexture.create_from_image(im)
			RenderingServer.global_shader_parameter_set("t_mrak", _clear)

## Jen pro ladění: překlad mraků ze zdrojového souboru za běhu.
func reload_source(dir: String) -> void:
	var src := FileAccess.get_file_as_string(dir + "/clouds.glsl")
	var inc := FileAccess.get_file_as_string(dir + "/atmo.gdshaderinc")
	src = src.substr(src.find("#version 450")).replace('#include "atmo.gdshaderinc"', inc)
	for v in ["march", "temporal", "compose", "veil"]:
		var ss := RDShaderSource.new()
		ss.source_compute = src.replace("#VERSION_DEFINES", "#define PASS_" + v.to_upper())
		var sp := _rd.shader_compile_spirv_from_source(ss)
		if sp.compile_error_compute != "":
			print(v, ": ", sp.compile_error_compute)
			continue
		_sh[v] = _rd.shader_create_from_spirv(sp)
		_pipe[v] = _rd.compute_pipeline_create(_sh[v])
	_hist_ok = false

func _free_low() -> void:
	for v in _low.values(): _rd.free_rid(v)
	_low.clear()

func _setup() -> void:
	_rd = RenderingServer.get_rendering_device()
	var f: RDShaderFile = load("res://shaders/clouds.glsl")
	for v in ["march", "temporal", "compose", "veil"]:
		_sh[v] = _rd.shader_create_from_spirv(f.get_spirv(v))
		_pipe[v] = _rd.compute_pipeline_create(_sh[v])
	var ss := RDSamplerState.new()
	ss.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	ss.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_s_lin = _rd.sampler_create(ss)
	ss.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
	ss.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
	ss.repeat_w = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
	_s_rep = _rd.sampler_create(ss)
	_shape = _tex3(shape_data, 128)
	_detail = _tex3(detail_data, 32)
	_ubo = _rd.uniform_buffer_create(128 + 16 * 21)
	_no_vel = _mk(1, 1, RenderingDevice.DATA_FORMAT_R16G16_SFLOAT)
	_veil_n += 1
	if not _veil.is_valid(): _veil = _mk(480, 300, RenderingDevice.DATA_FORMAT_R16G16_SFLOAT)
	_show_veil.call_deferred()

func _show_veil() -> void:
	if veil == null: veil = Texture2DRD.new()
	veil.texture_rd_rid = _veil
	RenderingServer.global_shader_parameter_set("t_mrak", veil)

func _tex3(data: PackedByteArray, n: int) -> RID:
	var tf := RDTextureFormat.new()
	tf.texture_type = RenderingDevice.TEXTURE_TYPE_3D
	tf.width = n
	tf.height = n
	tf.depth = n
	tf.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
	tf.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
	return _rd.texture_create(tf, RDTextureView.new(), [data])

func _mk(w: int, h: int, fmt: int) -> RID:
	var tf := RDTextureFormat.new()
	tf.width = w
	tf.height = h
	tf.format = fmt as RenderingDevice.DataFormat
	tf.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	return _rd.texture_create(tf, RDTextureView.new())

func _us(b: int, tex: RID, s: RID) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	u.binding = b
	u.add_id(s)
	u.add_id(tex)
	return u

func _ui(b: int, tex: RID) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	u.binding = b
	u.add_id(tex)
	return u

func _ub() -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER
	u.binding = 0
	u.add_id(_ubo)
	return u

func _usc() -> RDUniform:
	var x := RDUniform.new()
	x.uniform_type = RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER
	x.binding = 12
	x.add_id(_scene)
	return x

static func _pack_proj(a: PackedFloat32Array, p: Projection) -> void:
	for c in 4:
		var v: Vector4 = p[c]
		a.append_array([v.x, v.y, v.z, v.w])

func _render_callback(_type: int, data: RenderData) -> void:
	var rsb: RenderSceneBuffersRD = data.get_render_scene_buffers()
	var sd: RenderSceneDataRD = data.get_render_scene_data()
	if rsb == null or sd == null: return
	if not shadow_rid.is_valid(): return
	if _rd == null: _setup()
	var full := rsb.get_internal_size()
	if full.x == 0 or full.y == 0: return
	var low := Vector2i((full.x + div - 1) / div, (full.y + div - 1) / div)
	if low != _size or _low.is_empty():
		_free_low()
		_size = low
		_low.col = _mk(low.x, low.y, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
		_low.dep = _mk(low.x, low.y, RenderingDevice.DATA_FORMAT_R32G32_SFLOAT)
		_low.h0 = _mk(low.x, low.y, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
		_low.h1 = _mk(low.x, low.y, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
		_hist_ok = false
	var cam := sd.get_cam_transform()
	var pr := sd.get_cam_projection()
	# matice už má obrácenou hloubku: d = (b - a z) / z
	var near: float = pr.w.z
	var far: float = pr.z.z
	var p00: float = pr.x.x
	var p11 := absf(pr.y.y)
	var np := Projection(Vector4(p00, 0, 0, 0), Vector4(0, p11, 0, 0), Vector4(0, 0, 0, -1), Vector4(0, 0, 1, 0))
	var vp := np * Projection(cam.affine_inverse())
	_frame = (_frame + 1) % 1024
	var a := PackedFloat32Array()
	_pack_proj(a, Projection(cam))
	_pack_proj(a, _prev_vp)
	a.append_array([p00, p11, near, far, sun_dir.x, sun_dir.y, sun_dir.z, cover, sun_e.x, sun_e.y, sun_e.z, mie,
		amb.x, amb.y, amb.z, flash, base, thick, dens, time, off.x, off.y, h_min, h_rng, fog.x, fog.y, fog.z, fog.w,
		float(low.x), float(low.y), float(full.x), float(full.y), float(_frame), float(steps), 1.0 if _hist_ok else 0.0, overcast,
		bolt.x, bolt.y, bolt.z, bolt.w, expo.x, expo.y, expo.z, expo.w, kind.x, kind.y, kind.z, kind.w])
	for v: Vector4 in planes: a.append_array([v.x, v.y, v.z, v.w])
	a.append_array([town.x, town.y, town.z, town.w])
	var mv := rsb.has_texture(&"render_buffers", &"velocity")
	a.append_array([1.0 if mv and _hist_ok and vektory & 1 else 0.0, 1.0 if vektory & 2 else 0.0, 1.0 if vektory & 4 else 0.0, 0.7 if vektory & 8 else 0.0, paprsky, float(opar), vlhko, 0.0])
	_prev_vp = vp
	var bytes := a.to_byte_array()
	_rd.buffer_update(_ubo, 0, bytes.size(), bytes)
	var depth := rsb.get_depth_layer(0)
	var color := rsb.get_color_layer(0)
	var sh := RenderingServer.texture_get_rd_texture(shadow_rid)
	var fsh := RenderingServer.texture_get_rd_texture(far_shadow_rid)
	var we := RenderingServer.texture_get_rd_texture(weather_rid)
	var bl := RenderingServer.texture_get_rd_texture(blue_rid)
	_scene = sd.get_uniform_buffer()
	var tw := RenderingServer.texture_get_rd_texture(town_tex.get_rid()) if town_tex else bl
	var hin: RID = _low.h0 if _frame % 2 == 0 else _low.h1
	var hout: RID = _low.h1 if _frame % 2 == 0 else _low.h0
	var gl := Vector2i(ceili(low.x / 8.0), ceili(low.y / 8.0))
	_pass("march", [_ub(), _usc(), _us(1, depth, _s_lin), _us(2, _shape, _s_rep), _us(3, _detail, _s_rep), _us(4, we, _s_rep), _us(5, sh, _s_lin), _us(6, bl, _s_rep), _ui(7, _low.col), _ui(8, _low.dep), _us(9, fsh, _s_lin), _us(10, tw, _s_lin)], gl)
	_pass("temporal", [_ub(), _us(1, _low.col, _s_lin), _us(2, _low.dep, _s_lin), _us(3, hin, _s_lin), _ui(4, hout)], gl)
	_pass("compose", [_ub(), _usc(), _us(1, depth, _s_lin), _us(2, hout, _s_lin), _us(3, _low.dep, _s_lin), _ui(4, color), _ui(5, rsb.get_velocity_layer(0) if mv else _no_vel)], Vector2i(ceili(full.x / 8.0), ceili(full.y / 8.0)))
	_pass("veil", [_ub(), _us(1, hout, _s_lin), _us(2, _low.dep, _s_lin), _ui(3, _veil)], Vector2i(60, 38))
	_hist_ok = true

func _pass(v: String, us: Array, g: Vector2i) -> void:
	var arr: Array[RDUniform] = []
	arr.assign(us)
	var set_ := UniformSetCacheRD.get_cache(_sh[v], 0, arr)
	var cl := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(cl, _pipe[v])
	_rd.compute_list_bind_uniform_set(cl, set_, 0)
	_rd.compute_list_dispatch(cl, g.x, g.y, 1)
	_rd.compute_list_end()
