class_name City
extends Node3D
## Město: budovy ze skutečných půdorysů a výšek, silnice s provozem a noční světla.
## Sítě obsahují jen pořadová čísla, tvar skládá shader ze záznamů v texturách. Vzdálené malé domy se vynechávají po třídách velikosti.

const TILE := 768.0
const PAD := 384.0
const NT := 32
const FAC := 32
# dosah tříd velikosti budov v metrech (poloviční, výška) a tříd silnic
const REACH := [40000.0, 15000.0, 10000.0, 6500.0, 4200.0, 2400.0]
const ROAD_REACH := [14000.0, 9000.0, 5000.0, 2400.0]

var world: World
var ok := false
var mats: Array[ShaderMaterial] = []
var m_bld: ShaderMaterial
var m_road: ShaderMaterial
var m_pts: ShaderMaterial
var t_top: ImageTexture
var t_glow: Texture2D
var _idx := {} # počet čtyřúhelníků -> síť
var _rids: Array[RID] = []
var _far: Array = [] # [rid, střed, poloměr, dosah]
var info := {}
var roads := {}
var style: Array = []
var traffic: Traffic
var things: CityThings
var landmarks: Array[Dictionary] = []

static func has_city(id: String) -> bool:
	return FileAccess.file_exists(Region.base_dir + "/" + id + "/budovy.json")

static func _wide(raw: PackedByteArray, texels: int, per: int) -> ImageTexture:
	# texely RGBA16, šířka násobek počtu texelů na záznam
	var w := 4096 - 4096 % per
	var h := int(ceil(texels / float(w)))
	raw.resize(w * h * 8)
	return ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGBA16, raw))

func setup(w: World) -> void:
	world = w
	if DisplayServer.get_name() == "headless": return
	var d := Region.base_dir + "/" + w.region.id + "/"
	info = JSON.parse_string(FileAccess.get_file_as_string(d + "budovy.json"))
	roads = JSON.parse_string(FileAccess.get_file_as_string(d + "cesty.json"))
	t_top = w.region.t_city
	t_glow = Region._tex(d + "svetelna", false)
	_facades()
	m_bld = _mat("city")
	var n := int(info.records)
	m_bld.set_shader_parameter("t_rec", _wide(Region._zst(d + "budovy.zst", n * 24), n * 3, 3))
	var nb := int(info.buildings)
	m_bld.set_shader_parameter("t_tab", _wide(Region._zst(d + "budovy_tab.zst", nb * 24), nb * 3, 3))
	for c: Array in info.chunks: _chunk(c, m_bld, REACH[int(c[1])], true)
	m_road = _mat("road")
	var nr := int(roads.records)
	var rb := Region._zst(d + "cesty.zst", nr * 32)
	var t := _wide(rb.duplicate(), nr * 4, 4)
	m_road.set_shader_parameter("t_rec", t)
	for c: Array in roads.chunks: _chunk(c, m_road, ROAD_REACH[int(c[1])], _raised(c)) # mosty a nadjezdy vrhají stín
	if ResourceLoader.exists("res://shaders/body.gdshader") and world.night > 0.0:
		m_pts = _mat("body")
		var nl := int(roads.lights)
		m_pts.set_shader_parameter("t_rec", _wide(Region._zst(d + "svetla.zst", nl * 8), nl, 1))
		for c: Array in roads.light_tiles: _chunk([c[0], 0, c[1], c[2], 380, 1160, 380, 1160, -5.0, 500.0], m_pts, 26000.0, false)
	if Game.args.has("casy"): print("dílků silnic se stínem ", stiny, " z ", roads.chunks.size())
	traffic = Traffic.new()
	add_child(traffic)
	traffic.setup(w, rb, roads, _mat("auto", false))
	things = CityThings.new()
	add_child(things)
	things.setup(w, self, d)
	ok = true

func _mat(n: String, keep := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	for k in world.common: m.set_shader_parameter(k, world.common[k])
	if keep:
		world.register(m)
		mats.append(m)
	m.set_shader_parameter("t_glow", t_glow)
	m.set_shader_parameter("t_top", t_top)
	m.set_shader_parameter("noc", world.night)
	m.set_shader_parameter("svit", world.LIGHT)
	m.set_shader_parameter("vecer", world.dusk)
	m.set_shader_parameter("sky_amb", world.amb)
	m.set_shader_parameter("quality", world.quality)
	m.set_shader_parameter("sh_max", 600.0)
	m.set_shader_parameter("ny", 1.0 if world.region.id == "newyork" else 0.0)
	m.set_shader_parameter("wet", world.weather.rain * (1.0 - world.winter))
	m.set_shader_parameter("t_det_a", World._det_a)
	m.set_shader_parameter("t_det_n", World._det_n)
	if _arr:
		for k: String in _arr: m.set_shader_parameter(k, _arr[k])
	return m

static var _arr := {}

static func _layers(names: Array, blank: Color) -> Texture2DArray:
	var im: Array[Image] = []
	for f: String in names:
		var i: Image
		if ResourceLoader.exists(f): i = (load(f) as Texture2D).get_image()
		elif FileAccess.file_exists(f): i = Image.load_from_file(f)
		else:
			i = Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
			i.fill(blank)
		im.append(i)
	# všechny vrstvy musí mít stejný formát
	var fm := im[0].get_format()
	var same := im.all(func(i: Image) -> bool: return i.get_format() == fm and i.has_mipmaps() == im[0].has_mipmaps())
	if not same or not im[0].has_mipmaps():
		for i in im:
			if i.is_compressed(): i.decompress()
			i.convert(Image.FORMAT_RGBA8)
			i.generate_mipmaps()
	var a := Texture2DArray.new()
	a.create_from_images(im)
	return a

func _facades() -> void:
	if not _arr.is_empty(): return
	var b := "res://textures/city/"
	var st: Array = JSON.parse_string(FileAccess.get_file_as_string(b + "styly.json"))
	style = st
	var a := []
	var n := []
	var m := []
	for s: Dictionary in st:
		for k in 3: [a, n, m][k].append(b + "fas_%02d_%s.webp" % [int(s.id), "anm"[k]])
	_arr.t_fa = _layers(a, Color(0.4, 0.4, 0.4, 0.5))
	_arr.t_fn = _layers(n, Color(0.5, 0.5, 1.0))
	_arr.t_fm = _layers(m, Color(0.6, 0.0, 1.0, 0.0))
	var ra := []
	var rn := []
	for i in 7:
		ra.append(b + "strecha_%d_a.webp" % i)
		rn.append(b + "strecha_%d_n.webp" % i)
	_arr.t_ra = _layers(ra, Color(0.5, 0.5, 0.5, 0.9))
	_arr.t_rn = _layers(rn, Color(0.5, 0.5, 1.0))
	if ResourceLoader.exists(b + "pokoje.webp"): _arr.t_room = load(b + "pokoje.webp")
	var f := PackedVector4Array()
	var w := PackedVector4Array()
	var g := PackedVector4Array()
	for i in FAC:
		var s: Dictionary = st[mini(i, st.size() - 1)]
		f.append(Vector4(s.bays, s.floors, s.bay_m, s.floor_m))
		var q: Array = s.wall
		w.append(Vector4(q[0], q[1], q[2], s.depth))
		g.append(Vector4(s.glass, s.refl, s.coat, s.per))
	_arr.fas = f
	_arr.fas_w = w
	_arr.fas_g = g
	var rm := PackedFloat32Array()
	for v: float in st[0].roof_mean: rm.append(v)
	rm.append(0.3)
	_arr.roof_mean = rm

func _quads(n: int) -> RID:
	if _idx.has(n): return _idx[n]
	var ix := PackedInt32Array()
	ix.resize(n * 6)
	for i in n:
		var k := i * 4
		var o := i * 6
		ix[o] = k; ix[o + 1] = k + 1; ix[o + 2] = k + 2
		ix[o + 3] = k + 2; ix[o + 4] = k + 1; ix[o + 5] = k + 3
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_INDEX] = ix
	var m := RenderingServer.mesh_create()
	RenderingServer.mesh_add_surface_from_arrays(m, RenderingServer.PRIMITIVE_TRIANGLES, a, [], {}, RenderingServer.ARRAY_FLAG_USES_EMPTY_VERTEX_ARRAY)
	_idx[n] = m
	return m

## Vede dílek silnic vysoko nad zemí? Jen takové vrhají stín.
func _raised(c: Array) -> bool:
	if int(c[1]) > 2: return false
	var ox := int(c[0]) % NT * TILE - Region.NEAR * 0.5 - PAD
	var oz := int(c[0]) / NT * TILE - Region.NEAR * 0.5 - PAD
	var h := -1e9
	for j in 5:
		for i in 5: h = maxf(h, world.region.ground(ox + lerpf(c[4], c[5], i / 4.0), oz + lerpf(c[6], c[7], j / 4.0)))
	if float(c[9]) < h + 6.0: return false
	stiny += 1
	return true
var stiny := 0

func _chunk(c: Array, m: ShaderMaterial, reach: float, shadow: bool) -> void:
	var tx := int(c[0]) % NT
	var tz := int(c[0]) / NT
	var o := Vector3(tx * TILE - Region.NEAR * 0.5, float(c[2]), tz * TILE - Region.NEAR * 0.5)
	var lo := Vector3(float(c[4]) - PAD, float(c[8]) - o.y, float(c[6]) - PAD)
	var hi := Vector3(float(c[5]) - PAD, float(c[9]) - o.y, float(c[7]) - PAD)
	var r := RenderingServer.instance_create2(_quads(int(c[3])), get_world_3d().scenario)
	RenderingServer.instance_set_transform(r, Transform3D(Basis.IDENTITY, o))
	RenderingServer.instance_set_custom_aabb(r, AABB(lo, hi - lo))
	RenderingServer.instance_geometry_set_material_override(r, m.get_rid())
	RenderingServer.instance_geometry_set_cast_shadows_setting(r, RenderingServer.SHADOW_CASTING_SETTING_ON if shadow else RenderingServer.SHADOW_CASTING_SETTING_OFF)
	_rids.append(r)
	var ce := (lo + hi) * 0.5 + o
	_far.append([r, Vector2(ce.x, ce.z), Vector2(hi.x - lo.x, hi.z - lo.z).length() * 0.5, reach, true])

var _last := Vector3(1e9, 0, 0)
var _k := 1.0
var _pos := 0

var _last2 := Vector3.INF
func update_cam(c: Vector3, c2 := Vector3.INF) -> void:
	if not ok: return
	for m in mats: m.set_shader_parameter("wtime", fmod(world.wtime, 3600.0))
	traffic.update_cam(c, _last.x > 1e8, c2)
	things.update_cam(c, c2)
	var two := c2.is_finite()
	if _pos >= _far.size():
		if c.distance_squared_to(_last) < 10000.0 and (not two or c2.distance_squared_to(_last2) < 10000.0): return
		_pos = 0
	# dílky se kontrolují po částech, při skoku kamery všechny najednou
	var n := _far.size() if c.distance_squared_to(_last) > 1e6 or two and not c2.distance_squared_to(_last2) < 1e6 else 900
	if _pos == 0:
		_last = c
		_last2 = c2
	var p := Vector2(c.x, c.z)
	var p2 := Vector2(c2.x, c2.z)
	var end := mini(_pos + n, _far.size())
	for i in range(_pos, end):
		var q: Array = _far[i]
		var on: bool = (minf(p.distance_to(q[1]), p2.distance_to(q[1])) if two else p.distance_to(q[1])) - float(q[2]) < float(q[3]) * _k
		if on != q[4]:
			q[4] = on
			RenderingServer.instance_set_visible(q[0], on)
	_pos = end

func set_view(k: float, shadow: float) -> void:
	_k = 0.8 + 0.2 * k
	if traffic:
		traffic.reach = minf(560.0 + 160.0 * k, 1000.0)
		m_road.set_shader_parameter("cars_from", traffic.reach)
		things.set_view(k)
	_pos = 0
	_last = Vector3(1e9, 0, 0)
	for m in mats:
		m.set_shader_parameter("sh_max", shadow)
		m.set_shader_parameter("view_k", k)

## Je bod uvnitř budovy
func hit_test(p: Vector3) -> bool:
	if world.region.roof(p.x, p.z) > p.y + 0.5 and p.y > world.region.ground(p.x, p.z) + 1.0: return true
	for b: Array in things.boxes if things else []:
		# [střed, poloměr², x, z osy, poloviny, y0, y1]
		var q := Vector2(p.x - b[0].x, p.z - b[0].y)
		if q.length_squared() > b[1] or p.y < b[4] or p.y > b[5]: continue
		if absf(q.dot(b[2])) < b[3].x and absf(q.x * -b[2].y + q.y * b[2].x) < b[3].y: return true
	return false

func _exit_tree() -> void:
	for r in _rids: RenderingServer.free_rid(r)
	for r: RID in _idx.values(): RenderingServer.free_rid(r)
	_rids.clear()
	_idx.clear()
