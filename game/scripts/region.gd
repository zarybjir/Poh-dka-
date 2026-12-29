class_name Region
extends RefCounted
## Data oblasti: výšky, masky, předpočítané stíny a normály. Dotazy na výšku z CPU.

const NEAR := 24576.0
const FAR := 98304.0
const N := 4096
const FN := 2048

static var base_dir := "res://regions"

var id := ""
var meta := {}
var h_min := 0.0
var h_rng := 1.0
var vscale := 1.0
var vbase := 0.0
var valley := 0.0 # výška údolních den, u které leží opar
var raw: PackedByteArray
var far_raw: PackedByteArray
var wl_raw: PackedByteArray
var masks_img: Image
var mask_n := 4096
var t_height: ImageTexture
var t_far_height: ImageTexture
var t_water: ImageTexture
var t_far_water: ImageTexture
var t_albedo: Texture2D
var t_far_albedo: Texture2D
var t_masks: Texture2D
var t_normal: ImageTexture
var t_far_normal: ImageTexture
var t_shadow: ImageTexture
var t_far_shadow: ImageTexture
var t_gi: ImageTexture
var shadow_img: Image # hranice stínu hor 1024² pro výpočty na CPU
var gi_img: Image
var minmax: Image # 512², listy 192 m přes FAR
var mm_levels: Array[PackedFloat32Array] = []
var t_hmax: ImageTexture
var _rd: RenderingDevice
var _near_tex: RID
var _far_tex: RID
var _top_tex: RID
var _samp: RID
var _shader := {}
# města: výšky včetně střech, letecký podklad a pokrytí
var city := false
var top_raw: PackedByteArray
var t_city: ImageTexture
var t_zem: ImageTexture

## Skutečná nadmořská výška -> výška ve hře a zpět
func up(h: float) -> float: return vbase + (h - vbase) * vscale
func real(y: float) -> float: return vbase + (y - vbase) / vscale

static func _zst(path: String, size: int) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path).decompress(size, FileAccess.COMPRESSION_ZSTD)

static func _tex(path_noext: String, mip := true) -> Texture2D:
	for e in ["webp", "png", "jpg"]:
		var p: String = path_noext + "." + e
		if ResourceLoader.exists(p):
			return load(p)
		if FileAccess.file_exists(p):
			var im := Image.load_from_file(p)
			if mip: im.generate_mipmaps()
			return ImageTexture.create_from_image(im)
	push_error("Chybí textura " + path_noext)
	return null

func load_region(rid: String) -> void:
	id = rid
	var d := base_dir + "/" + rid + "/"
	meta = JSON.parse_string(FileAccess.get_file_as_string(d + "meta.json"))
	if meta.get("sea_level") == null: meta.erase("sea_level")
	# převýšení: skutečné výšky se kolem vztažné hladiny násobí, aby hory z letadla působily jako ve skutečnosti
	vscale = float(meta.get("vscale", 1.0))
	if Game.args.has("vscale"): vscale = float(Game.args.vscale)
	vbase = float(meta.get("vbase", meta.sea_level if meta.has("sea_level") else meta.h_min))
	h_min = up(meta.h_min)
	h_rng = up(meta.h_max) - h_min
	raw = _zst(d + "height.zst", N * N * 2)
	var hs := PackedInt32Array()
	for j in range(40, N, 64):
		for i in range(40, N, 64): hs.append(raw.decode_u16((j * N + i) * 2))
	hs.sort()
	valley = h_min + hs[int(hs.size() * 0.07)] / 65535.0 * h_rng
	far_raw = _zst(d + "far_height.zst", FN * FN * 2)
	wl_raw = _zst(d + "water_level.zst", 1024 * 1024 * 2)
	t_height = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_R16, raw))
	t_far_height = ImageTexture.create_from_image(Image.create_from_data(FN, FN, false, Image.FORMAT_R16, far_raw))
	t_water = ImageTexture.create_from_image(Image.create_from_data(1024, 1024, false, Image.FORMAT_R16, wl_raw))
	if FileAccess.file_exists(d + "far_water_level.zst"):
		t_far_water = ImageTexture.create_from_image(Image.create_from_data(1024, 1024, false, Image.FORMAT_R16, _zst(d + "far_water_level.zst", 1024 * 1024 * 2)))
	city = FileAccess.file_exists(d + "budovy.json")
	if city:
		top_raw = _zst(d + "mesto_vyska.zst", N * N * 2)
		t_city = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_R16, top_raw))
		if DisplayServer.get_name() != "headless": t_zem = _zem(d)
	else: t_albedo = _tex(d + "albedo")
	t_far_albedo = _tex(d + "far_albedo")
	t_masks = _tex(d + "masks")
	masks_img = t_masks.get_image()
	if masks_img.is_compressed(): masks_img.decompress()
	mask_n = masks_img.get_width()

func precompute(sun: Vector3) -> void:
	_rd = RenderingServer.create_local_rendering_device()
	if _rd == null:
		# běh bez grafiky (testy)
		var im0 := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		t_normal = ImageTexture.create_from_image(im0)
		t_far_normal = t_normal
		t_shadow = t_normal
		t_far_shadow = t_normal
		t_gi = t_normal
		return
	var ss := RDSamplerState.new()
	ss.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	ss.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_samp = _rd.sampler_create(ss)
	_near_tex = _mk_tex(N, raw)
	_far_tex = _mk_tex(FN, far_raw)
	if city: _top_tex = _mk_tex(N, top_raw)
	var f: RDShaderFile = load("res://shaders/precompute.glsl")
	for v in ["f32", "r32", "u8"]:
		_shader[v] = _rd.shader_create_from_spirv(f.get_spirv(v))
	var im := _run("u8", 1, NEAR, 4096, sun, Image.FORMAT_RGBA8)
	im.generate_mipmaps()
	t_normal = ImageTexture.create_from_image(im)
	im = _run("u8", 1, FAR, 2048, sun, Image.FORMAT_RGBA8)
	im.generate_mipmaps()
	t_far_normal = ImageTexture.create_from_image(im)
	var ground_tex := _near_tex
	if city: _near_tex = _top_tex # stíny a otevřenost ulic počítají s domy
	var sh_im := _run("r32", 0, NEAR, 4096 if Game.quality() >= 2 else 2048, sun, Image.FORMAT_RF)
	sh_im.convert(Image.FORMAT_RH)
	t_shadow = ImageTexture.create_from_image(sh_im)
	shadow_img = sh_im
	shadow_img.resize(1024, 1024, Image.INTERPOLATE_NEAREST)
	gi_img = _run("u8", 3, NEAR, 2048 if city else 1024, sun, Image.FORMAT_RGBA8)
	t_gi = ImageTexture.create_from_image(gi_img)
	if city: gi_img.resize(1024, 1024, Image.INTERPOLATE_BILINEAR)
	_near_tex = ground_tex
	t_far_shadow = ImageTexture.create_from_image(_run("r32", 0, FAR, 1024, sun, Image.FORMAT_RF))
	minmax = _run("f32", 2, FAR, 512, sun, Image.FORMAT_RGBAF)
	_build_pyramid()
	if city:
		# odrazy na vodě hledají i domy, obálky dílů terénu ne
		var keep := mm_levels.duplicate()
		var kt := _near_tex
		_near_tex = _top_tex
		minmax = _run("f32", 2, FAR, 512, sun, Image.FORMAT_RGBAF)
		_near_tex = kt
		_build_pyramid()
		var hi := mm_levels.duplicate()
		mm_levels.assign(keep)
		keep = hi
		_hmax(keep)
	else: _hmax(mm_levels)
	for r: RID in _shader.values(): _rd.free_rid(r)
	for r: RID in [_near_tex, _far_tex, _samp, _top_tex]:
		if r.is_valid(): _rd.free_rid(r)
	_rd.free()
	_rd = null
	_shader.clear()

func _hmax(lv: Array) -> void:
	# nejvyšší místa dlaždic pro rychlé odrazy na vodě
	var hm := PackedFloat32Array()
	for l in lv.size():
		var n := 512 >> l
		for i in n * n: hm.append(lv[l][i * 2 + 1])
	if not city:
		# les přidává dlaždicím výšku korun
		var mi := masks_img.duplicate() as Image
		if not mi.has_mipmaps(): mi.generate_mipmaps()
		var k := int(round(log(mi.get_width() / 128.0) / log(2.0)))
		var off := mi.get_mipmap_offset(k)
		var dat := mi.get_data()
		var bpp := 4 if mi.get_format() == Image.FORMAT_RGBA8 else 3
		for z in 128:
			for x in 128: if dat[off + (z * 128 + x) * bpp] > 1: hm[(z + 192) * 512 + x + 192] += 26.0
		var a := 0
		for l in range(1, lv.size()):
			var n := 512 >> l
			var b := a + n * n * 4
			for z in n:
				for x in n:
					var q := a + (z * 2) * n * 2 + x * 2
					hm[b + z * n + x] = maxf(maxf(hm[q], hm[q + 1]), maxf(hm[q + n * 2], hm[q + n * 2 + 1]))
			a = b
	t_hmax = ImageTexture.create_from_image(Image.create_from_data(512, 512, true, Image.FORMAT_RF, hm.to_byte_array()))

func _mk_tex(n: int, data: PackedByteArray) -> RID:
	var tf := RDTextureFormat.new()
	tf.width = n
	tf.height = n
	tf.format = RenderingDevice.DATA_FORMAT_R16_UNORM
	tf.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
	return _rd.texture_create(tf, RDTextureView.new(), [data])

func _run(variant: String, mode: int, size: float, n: int, sun: Vector3, fmt: int) -> Image:
	var tf := RDTextureFormat.new()
	tf.width = n
	tf.height = n
	tf.format = {"f32": RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT, "r32": RenderingDevice.DATA_FORMAT_R32_SFLOAT, "u8": RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM}[variant]
	tf.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var out := _rd.texture_create(tf, RDTextureView.new())
	var us: Array[RDUniform] = []
	for i in 2:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		u.binding = i
		u.add_id(_samp)
		u.add_id(_near_tex if i == 0 else _far_tex)
		us.append(u)
	var o := RDUniform.new()
	o.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	o.binding = 2
	o.add_id(out)
	us.append(o)
	var sh: RID = _shader[variant]
	var uset := _rd.uniform_set_create(us, sh, 0)
	var pipe := _rd.compute_pipeline_create(sh)
	# Po pásech, aby na slabší grafice nevypršel čas příkazu
	var band := 512
	var y := 0
	while y < n:
		var pc := PackedFloat32Array([sun.x, sun.y, sun.z, 0.0, h_min, h_rng, size, float(n)]).to_byte_array()
		pc.append_array(PackedInt32Array([mode]).to_byte_array())
		pc.append_array(PackedFloat32Array([float(y), 1.0 if city else 0.0, 0.0]).to_byte_array())
		var cl := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(cl, pipe)
		_rd.compute_list_bind_uniform_set(cl, uset, 0)
		_rd.compute_list_set_push_constant(cl, pc, pc.size())
		_rd.compute_list_dispatch(cl, int(ceil(n / 8.0)), int(ceil(mini(band, n - y) / 8.0)), 1)
		_rd.compute_list_end()
		_rd.submit()
		_rd.sync()
		y += band
	var data := _rd.texture_get_data(out, 0)
	_rd.free_rid(out)
	return Image.create_from_data(n, n, false, fmt, data)

func _build_pyramid() -> void:
	mm_levels.clear()
	var src := minmax.get_data().to_float32_array()
	var a := PackedFloat32Array()
	a.resize(512 * 512 * 2)
	for i in 512 * 512:
		a[i * 2] = src[i * 4]
		a[i * 2 + 1] = src[i * 4 + 1]
	mm_levels.append(a)
	var n := 256
	while n >= 1:
		var p: PackedFloat32Array = mm_levels[-1]
		var b := PackedFloat32Array()
		b.resize(n * n * 2)
		var w := n * 2
		for y in n:
			for x in n:
				var k0 := (y * 2 * w + x * 2) * 2
				var k1 := k0 + w * 2
				b[(y * n + x) * 2] = minf(minf(p[k0], p[k0 + 2]), minf(p[k1], p[k1 + 2]))
				b[(y * n + x) * 2 + 1] = maxf(maxf(p[k0 + 1], p[k0 + 3]), maxf(p[k1 + 1], p[k1 + 3]))
		mm_levels.append(b)
		n >>= 1

func _bil(a: PackedByteArray, n: int, u: float, v: float) -> float:
	u = clampf(u * n - 0.5, 0.0, n - 1.001)
	v = clampf(v * n - 0.5, 0.0, n - 1.001)
	var x := int(u)
	var y := int(v)
	var fx := u - x
	var fy := v - y
	var k := (y * n + x) * 2
	var k2 := k + n * 2
	var h0 := lerpf(a.decode_u16(k), a.decode_u16(k + 2), fx)
	var h1 := lerpf(a.decode_u16(k2), a.decode_u16(k2 + 2), fx)
	return h_min + lerpf(h0, h1, fy) / 65535.0 * h_rng

## Krátery ve výšce země; bez poškození prázdné
var rany: Rany

## Výška dna / terénu
func ground(x: float, z: float) -> float:
	return _zem_h(x, z) + (rany.height(x, z) if rany != null and rany.any else 0.0)

func _zem_h(x: float, z: float) -> float:
	var m := maxf(absf(x), absf(z))
	if m < 11600.0:
		return _bil(raw, N, x / NEAR + 0.5, z / NEAR + 0.5)
	var f := _bil(far_raw, FN, x / FAR + 0.5, z / FAR + 0.5)
	if m > 12200.0:
		return f
	return lerpf(_bil(raw, N, x / NEAR + 0.5, z / NEAR + 0.5), f, smoothstep(11600.0, 12200.0, m))

## Táž vyhlazená plocha, jakou kreslí terén (height_smooth v terrain_common.gdshaderinc). Jen uvnitř podrobné oblasti.
func zem_hladka(x: float, z: float) -> float:
	if maxf(absf(x), absf(z)) > 11500.0: return ground(x, z)
	var u := (x / NEAR + 0.5) * N - 0.5
	var v := (z / NEAR + 0.5) * N - 0.5
	var i := int(floorf(u))
	var j := int(floorf(v))
	var fx := u - i
	var fy := v - j
	var wx := _spl(fx)
	var wy := _spl(fy)
	var o := 0.0
	for b in 4:
		var k := (clampi(j + b - 1, 0, N - 1) * N + i - 1) * 2
		o += wy[b] * (wx.x * raw.decode_u16(k) + wx.y * raw.decode_u16(k + 2) + wx.z * raw.decode_u16(k + 4) + wx.w * raw.decode_u16(k + 6))
	return h_min + o / 65535.0 * h_rng + (rany.height(x, z) if rany != null and rany.any else 0.0)

static func _spl(f: float) -> Vector4:
	var f2 := f * f
	var f3 := f2 * f
	return Vector4(1.0 - 3.0 * f + 3.0 * f2 - f3, 4.0 - 6.0 * f2 + 3.0 * f3, 1.0 + 3.0 * f + 3.0 * f2 - 3.0 * f3, f3) / 6.0

func water_level(x: float, z: float) -> float:
	return _bil(wl_raw, 1024, x / NEAR + 0.5, z / NEAR + 0.5)

## Zdvih vln proti klidové hladině
var vlny: Vlny
func vlna(x: float, z: float) -> float: return vlny.h(x, z) if vlny else 0.0

func mask(x: float, z: float) -> Color:
	var u := int((x / NEAR + 0.5) * mask_n)
	var v := int((z / NEAR + 0.5) * mask_n)
	if u < 0 or v < 0 or u >= mask_n or v >= mask_n: return Color(0, 0, 0, 0)
	return masks_img.get_pixel(u, v)

func is_water(x: float, z: float) -> bool:
	return mask(x, z).b > 0.5

## Nejvyšší bod v místě včetně střech, bez měst totéž co terén
func roof(x: float, z: float) -> float:
	if not city or maxf(absf(x), absf(z)) >= 12200.0: return ground(x, z)
	var u := clampi(int((x / NEAR + 0.5) * N), 0, N - 1)
	var v := clampi(int((z / NEAR + 0.5) * N), 0, N - 1)
	return maxf(top_raw.decode_u16((v * N + u) * 2) / 65535.0 * 1000.0 - 20.0, ground(x, z))

## Podklad města 16384² složený z osmi dílů. V souborech je WebP, v grafické paměti BC1.
func _zem(d: String) -> ImageTexture:
	var im: Array[Image] = []
	im.resize(8)
	var id_ := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var q := Image.new()
		q.load_webp_from_buffer(FileAccess.get_file_as_bytes(d + "zem_%d.bin" % i))
		q.convert(Image.FORMAT_RGBA8)
		q.generate_mipmaps()
		im[i] = q, 8, 4)
	WorkerThreadPool.wait_for_group_task_completion(id_)
	var rd := RenderingServer.create_local_rendering_device()
	var f: RDShaderFile = load("res://shaders/bc1.glsl")
	var sh := rd.shader_create_from_spirv(f.get_spirv())
	var pipe := rd.compute_pipeline_create(sh)
	var smp := rd.sampler_create(RDSamplerState.new())
	var W := 4096 # bloků na šířku celého podkladu
	var tot := 0
	for l in 15: tot += maxi(W >> l, 1) * maxi(W >> l, 1) * 8
	var out := PackedByteArray()
	for i in 8:
		var tf := RDTextureFormat.new()
		tf.width = im[i].get_width()
		tf.height = im[i].get_height()
		tf.mipmaps = im[i].get_mipmap_count() + 1
		tf.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
		tf.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
		var tx := rd.texture_create(tf, RDTextureView.new(), [im[i].get_data()])
		im[i] = null
		for l in 11:
			var bw := 2048 >> l
			var bh := 1024 >> l
			var buf := rd.storage_buffer_create(bw * bh * 8)
			var u0 := RDUniform.new()
			u0.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
			u0.add_id(smp)
			u0.add_id(tx)
			var u1 := RDUniform.new()
			u1.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
			u1.binding = 1
			u1.add_id(buf)
			var us := rd.uniform_set_create([u0, u1], sh, 0)
			var pc := PackedInt32Array([l, bw, bh, 0]).to_byte_array()
			var cl := rd.compute_list_begin()
			rd.compute_list_bind_compute_pipeline(cl, pipe)
			rd.compute_list_bind_uniform_set(cl, us, 0)
			rd.compute_list_set_push_constant(cl, pc, pc.size())
			rd.compute_list_dispatch(cl, int(ceil(bw / 8.0)), int(ceil(bh / 8.0)), 1)
			rd.compute_list_end()
			rd.submit()
			rd.sync()
			var data := rd.buffer_get_data(buf)
			_rows_l[l * 2 + i % 2] = data
			rd.free_rid(us)
			rd.free_rid(buf)
		rd.free_rid(tx)
		if i % 2 == 1:
			var ty := i / 2
			for l in 11:
				var bw := 2048 >> l
				var bh := 1024 >> l
				var a: PackedByteArray = _rows_l[l * 2]
				var b: PackedByteArray = _rows_l[l * 2 + 1]
				var o := PackedByteArray()
				for y in bh:
					o.append_array(a.slice(y * bw * 8, (y + 1) * bw * 8))
					o.append_array(b.slice(y * bw * 8, (y + 1) * bw * 8))
				_parts[l * 4 + ty] = o
	_rows_l.clear()
	for l in 11:
		for ty in 4: out.append_array(_parts[l * 4 + ty])
	# nejmenší úrovně: jeden blok z poslední spočítané
	var last := out.slice(out.size() - 8)
	while out.size() < tot: out.append_array(last)
	_parts.clear()
	for r: RID in [pipe, sh, smp]: rd.free_rid(r)
	rd.free()
	return ImageTexture.create_from_image(Image.create_from_data(16384, 16384, true, Image.FORMAT_DXT1, out))

var _rows_l := {}
var _parts := {}

## Povrch včetně vodní hladiny
func surface(x: float, z: float) -> float:
	var g := ground(x, z)
	if maxf(absf(x), absf(z)) < 12000.0 and is_water(x, z):
		return maxf(g, water_level(x, z))
	return g

## Povrch, kterému se má let vyhnout: ve městě střechy
func obstacle(x: float, z: float) -> float:
	return maxf(roof(x, z), surface(x, z)) if city else surface(x, z)

## Přímé slunce v bodě: 0 ve stínu hor, 1 na světle
func sun_at(p: Vector3, soft := 40.0) -> float:
	if shadow_img == null: return 1.0
	var u := int((p.x / NEAR + 0.5) * 1024.0)
	var v := int((p.z / NEAR + 0.5) * 1024.0)
	if u < 0 or v < 0 or u > 1023 or v > 1023: return 1.0
	return smoothstep(-soft, soft, p.y - shadow_img.get_pixel(u, v).r)

## Podíl oblohy viditelný ze země
func openness(x: float, z: float) -> float:
	if gi_img == null: return 1.0
	var u := int((x / NEAR + 0.5) * 1024.0)
	var v := int((z / NEAR + 0.5) * 1024.0)
	if u < 0 or v < 0 or u > 1023 or v > 1023: return 1.0
	return gi_img.get_pixel(u, v).r

func normal(x: float, z: float) -> Vector3:
	var e := 8.0
	return Vector3(ground(x - e, z) - ground(x + e, z), 2.0 * e, ground(x, z - e) - ground(x, z + e)).normalized()

## Průsečík paprsku s terénem, vrací vzdálenost nebo -1
func raycast(o: Vector3, d: Vector3, maxd: float) -> float:
	var t := 0.0
	var prev := 0.0
	while t < maxd:
		var p := o + d * t
		var c := p.y - (roof(p.x, p.z) if city else ground(p.x, p.z))
		if c < 0.0:
			var a := prev
			var b := t
			for i in 8:
				var m := (a + b) * 0.5
				var q := o + d * m
				if q.y < (roof(q.x, q.z) if city else ground(q.x, q.z)): b = m
				else: a = m
			return a
		prev = t
		t += maxf(6.0, c * 0.4)
	return -1.0
