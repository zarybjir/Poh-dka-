class_name World
extends Node3D
## Krajina, obloha, světlo a počasí jedné oblasti.

## Síla umělého světla ve městech, v jednotkách slunečního světla hry
const LIGHT := 2.1 # svítidla a okna proti okolní tmě

static var tex_dir := "res://textures"

var region: Region
var terrain: Terrain
var steny: Steny # skutečné skalní stěny z laserového měření, jen tam, kde existuje
## Pohled jednoho hráče: vlastní expozice, historie mraků, zákryt hor, tráva a déšť kolem kamery
class Eye:
	var cam: Camera3D
	var env: Environment
	var clouds: CloudEffect
	var precip: Precip
	var cover: GroundCover
	var horizon: Horizon
	var adapt := 1.0      # přizpůsobení oka: ve stínu údolí nad 1, na sněhu a slunci pod 1
	var adapt_to := 1.0
	var adapt_t := 0.0
	var glare := 0.0      # přímé slunce v místě kamery, 0 až 1
	var pos := Vector3.INF
	var vel := Vector3.ZERO
var eyes: Array[Eye] = [Eye.new()]
var env: Environment:
	get: return eyes[0].env
	set(v): eyes[0].env = v
var we: WorldEnvironment
var sun: DirectionalLight3D
var clouds: CloudEffect:
	get: return eyes[0].clouds
	set(v): eyes[0].clouds = v
var mrak: Mrak
var sky_mat: ShaderMaterial
var mats: Array[ShaderMaterial] = []
var _prune := 8.0
var sun_dir := Vector3(0.4, 0.7, 0.3).normalized()
var weather := {}
var winter := 0.0
var autumn := 0.0 # zbarvené listí a modříny
var wind := Vector3(4, 0, 2)
var wtime := 0.0
var cover := 0.4
var oko := 1.0 # o kolik víc si oko chodce přivyklo šeru pod stromy
var snezna := 2700.0 # výška, od které leží sníh
var cloud_off := Vector2.ZERO
var t_weather: Texture2D
var weather_img: Image
var t_blue: Texture2D
var sun_col := Vector3.ONE
var amb := Vector3.ONE
var quality := 2
var view := 0
var forest: Forest
var buildings: Node3D
var city: City
var night := 0.0      # 0 den, 1 noc: rozsvícená města
var dusk := 0.0       # 1 hned po západu slunce, 0 hluboká noc
var sun_e := 11.0     # osvětlení nad ovzduším; v noci měsíc
var moon := false
var town_tex: ImageTexture
var town_map: Image # zmenšená mapa světel pro oba pohledy
var zare := 0.0 # polární záře
var city_glow := Vector3.ZERO # záře města odražená od ovzduší
var common := {}
var cam: Camera3D
var precip: Precip:
	get: return eyes[0].precip
	set(v): eyes[0].precip = v
var cover_: GroundCover:
	get: return eyes[0].cover
	set(v): eyes[0].cover = v
var props: Props
var brazdy: Brazdy # brázdy a tříšť lodí
var svetla: Svetla # noční světla lodí a letadel
var fields: Array[Field] = [] # místa k přistání
var birds: Birds
var horizon: Horizon:
	get: return eyes[0].horizon
	set(v): eyes[0].horizon = v
var glow_threshold := 2.2
var base_exposure := 1.0
var tvrde := 0.0 # tvrdost světla: 1 za jasného dne, 0 pod mraky a v noci

const WEATHER := {
	"jasno": {cover = 0.22, base = 3300.0, thick = 700.0, dens = 0.045, mie = 1.4e-5, fog = Vector3(0, 0, 100), over = 0.0, rain = 0.0, wind = 3.0, turb = 0.15, lift = 2.5, rough = 0.6},
	"polojasno": {cover = 0.42, base = 2900.0, thick = 1100.0, dens = 0.05, mie = 2.4e-5, fog = Vector3(0, 0, 100), over = 0.0, rain = 0.0, wind = 5.0, turb = 0.3, lift = 5.0, rough = 0.9},
	"kupy": {cover = 0.37, base = 2050.0, thick = 3000.0, dens = 0.055, mie = 1.8e-5, fog = Vector3(0, 0, 100), over = 0.0, rain = 0.0, wind = 5.0, turb = 0.4, lift = 13.0, rough = 1.7},
	"moře": {cover = 1.02, base = 1000.0, thick = 750.0, dens = 0.045, mie = 1.6e-5, fog = Vector3(0, 0, 100), over = 0.0, rain = 0.0, wind = 2.5, turb = 0.05, lift = 0.0, rough = 0.25, kind = 1.0},
	"inverze": {cover = 0.25, base = 3600.0, thick = 600.0, dens = 0.04, mie = 3e-5, fog = Vector3(0.0016, 100, 90), over = 0.0, rain = 0.0, wind = 1.0, turb = 0.05},
	"opar": {cover = 0.35, base = 2700.0, thick = 900.0, dens = 0.05, mie = 8.5e-5, fog = Vector3(0.00012, 150, 260), over = 0.0, rain = 0.0, wind = 2.0, turb = 0.15},
	"zataženo": {cover = 0.78, base = 2500.0, thick = 1000.0, dens = 0.05, mie = 5e-5, fog = Vector3(0.00008, 100, 300), over = 0.6, rain = 0.0, wind = 7.0, turb = 0.45, lift = 2.0, rough = 0.6},
	"déšť": {cover = 0.74, base = 2050.0, thick = 1250.0, dens = 0.055, mie = 3.8e-5, fog = Vector3(0.00009, 100, 320), over = 0.56, rain = 0.74, wind = 6.0, turb = 0.32, lift = 1.0, rough = 0.95},
	"protrhané": {cover = 0.60, base = 1900.0, thick = 1500.0, dens = 0.07, mie = 2.6e-5, fog = Vector3(0.00010, 60, 300), over = 0.12, rain = 0.0, wind = 11.0, turb = 0.55, lift = 7.0, rough = 1.7, paprsky = 1.0, jas = 0.60, stin = 0.62},
	"bouře": {cover = 0.86, base = 2150.0, thick = 1700.0, dens = 0.07, mie = 3.6e-5, fog = Vector3(0.00007, 100, 300), over = 0.85, rain = 1.0, wind = 13.0, turb = 1.0, lift = 15.0, rough = 2.6},
	"sněžení": {cover = 0.80, base = 2900.0, thick = 1100.0, dens = 0.05, mie = 6e-5, fog = Vector3(0.00026, 400, 900), over = 0.75, rain = 1.0, wind = 10.0, turb = 0.7, lift = 3.0, rough = 0.9},
}

## Základna oblačnosti podle krajiny: moře mraků plní údolí, ve městě z něj ční věže
const CLOUD_AT := {
	"moře": {"hallstatt": 950.0, "glockner": 1950.0, "geiranger": 480.0, "zion": 1500.0, "eiger": 1500.0, "yosemite": 1850.0, "fitzroy": 1150.0, "newyork": 45.0, "dubaj": 45.0},
	"kupy": {"hallstatt": 1900.0, "glockner": 2900.0, "geiranger": 1300.0, "zion": 2350.0, "eiger": 2900.0, "yosemite": 3000.0, "fitzroy": 2100.0, "newyork": 900.0, "dubaj": 1050.0},
}

static func sun_from(elev_deg: float, az_deg: float) -> Vector3:
	var e := deg_to_rad(elev_deg)
	var a := deg_to_rad(az_deg) # 0 sever, 90 východ
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e)).normalized()

func build(cfg: Dictionary, progress: Callable = Callable()) -> void:
	var t0 := [Time.get_ticks_msec()]
	var step := func(p: float, s: String) -> void:
		if Game.args.has("casy"): print("čas ", Time.get_ticks_msec() - int(t0[0]), " ms, dál: ", s)
		t0[0] = Time.get_ticks_msec()
		if progress.is_valid(): await progress.call(p, s)
	weather = WEATHER[cfg.get("weather", "polojasno")].duplicate()
	winter = cfg.get("winter", 0.0)
	autumn = cfg.get("autumn", 0.0) if winter < 0.5 and cfg.region != "dubaj" else 0.0
	var se: float = cfg.get("sun_elev", 38.0)
	moon = cfg.get("night", false)
	if moon:
		# v noci svítí měsíc, město si svítí samo
		se = clampf(cfg.get("moon_elev", 38.0), 12.0, 70.0)
		# nad horami je exponováno na měsíc, ve městě na umělé světlo
		sun_e = 0.022 if City.has_city(cfg.region) else 0.85
	sun_dir = sun_from(se, cfg.get("sun_az", 200.0))
	night = 1.0 if moon else smoothstep(9.0, 2.0, se)
	dusk = 0.35 if moon else 1.0
	cover = weather.cover
	quality = cfg.get("quality", 2)
	view = clampi(int(cfg.get("view", 1)), 0, 3)
	await step.call(0.05, "Načítání výškových dat")
	region = Region.new()
	region.load_region(cfg.region)
	region.rany = Rany.new()
	region.rany.world = self
	fields = Field.all(region)
	var wx: String = cfg.get("weather", "polojasno")
	if CLOUD_AT.has(wx):
		weather.base = region.up(CLOUD_AT[wx].get(region.id, weather.base))
		if wx == "moře" and region.city: weather.thick = 185.0 if region.id == "newyork" else 230.0
	else: weather.base = region.up(weather.base) + float({"eiger": 1150.0, "zion": 500.0, "yosemite": 1100.0, "fitzroy": 900.0}.get(region.id, 0.0)) # mraky zůstávají u stejných štítů
	await step.call(0.3, "Výpočet stínů hor")
	region.precompute(sun_dir)
	if not region.city:
		night = 0.0
	elif moon: city_glow = Vector3(0.0036, 0.0041, 0.0060) * (1.0 + 0.9 * weather.over + 0.5 * cover) * (1.0 if region.id == "newyork" else 0.8)
	await step.call(0.55, "Příprava povrchu")
	_common()
	_sky(cfg)
	_terrain(cfg)
	region.vlny = Vlny.new()
	region.vlny.setup(self)
	region.vlny.na_material(terrain.mat)
	await step.call(0.7, "Rozmístění lesů a staveb")
	forest = Forest.new()
	add_child(forest)
	forest.setup(self)
	cover_ = GroundCover.new()
	add_child(cover_)
	cover_.view = VIEW_K[view]
	if not region.city: cover_.setup(self)
	if region.city:
		city = City.new()
		buildings = city
		add_child(city)
		city.setup(self)
	else:
		buildings = Buildings.new()
		add_child(buildings)
		buildings.setup(self)
	props = Props.new()
	add_child(props)
	props.setup(self)
	brazdy = Brazdy.new()
	brazdy.setup(self)
	if Svetla.patri(self):
		svetla = Svetla.new()
		add_child(svetla)
		svetla.setup(self)
		for b in props.boats: svetla.lod(b.n, Svetla.box(b.n), Vector3.RIGHT, not b.sail)
		if city and city.things: for b in city.things.boats: svetla.lod(b.n, Svetla.box(b.n), Vector3.FORWARD, float(b.v) != 3.0)
	if DisplayServer.get_name() != "headless":
		birds = Birds.new()
		add_child(birds)
		birds.setup(self, cfg.get("start", Missions.REGIONS[region.id].start if Missions.REGIONS.has(region.id) else [0, 0]))
	await step.call(0.85, "Počasí")
	_clouds()
	# bez deště nese stejný systém drobný prach a pyl, viditelný jen v rychlém nízkém letu
	precip = Precip.new()
	add_child(precip)
	precip.setup(self)
	set_view(view)

func _load_tex(n: String) -> Texture2D:
	for e in ["webp", "png"]:
		var p := "res://textures/%s.%s" % [n, e]
		if ResourceLoader.exists(p): return load(p)
	var fp := tex_dir + "/" + n + ".png"
	if not FileAccess.file_exists(fp):
		if not Game.args.has("fresh"): push_warning("Chybí textura " + n)
		var e0 := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		e0.fill(Color(0.5, 0.5, 1.0))
		return ImageTexture.create_from_image(e0)
	var im := Image.load_from_file(fp)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

static func bin_file(n: String) -> PackedByteArray:
	var p := "res://textures/" + n
	if not FileAccess.file_exists(p): p = tex_dir + "/" + n
	return FileAccess.get_file_as_bytes(p)

static var _noise: ImageTexture
## Náhodná čísla 256 × 256 pro šum v shaderech
static func noise_tex() -> ImageTexture:
	if _noise == null:
		var r := RandomNumberGenerator.new()
		r.seed = 77
		var a := PackedFloat32Array()
		a.resize(256 * 256)
		for i in a.size(): a[i] = r.randf()
		var im := Image.create_from_data(256, 256, false, Image.FORMAT_RF, a.to_byte_array())
		im.convert(Image.FORMAT_RH)
		_noise = ImageTexture.create_from_image(im)
	return _noise

func _common() -> void:
	t_weather = _load_tex("weather")
	weather_img = t_weather.get_image()
	if weather_img.is_compressed(): weather_img.decompress()
	t_blue = _load_tex("blue_noise_128")
	mrak = Mrak.new(self)
	tvrde = 0.0 if moon else (1.0 - smoothstep(0.25, 0.75, float(weather.over))) * lerpf(1.0, 0.45, winter)
	var h := region.h_min + 700.0
	var tr := Atmo.sun_trans(h, sun_dir.y, weather.mie)
	# světlo prošlé hustou oblačností je studenější
	var cool := Vector3.ONE.lerp(Vector3(0.82, 0.97, 1.16), smoothstep(0.4, 0.85, float(weather.over)))
	sun_col = tr * sun_e * (1.0 - weather.over * 0.85) * cool
	amb = Vector3.ZERO
	if region.city: h = 300.0
	var dirs := [Vector3(0, 1, 0), Vector3(1, 0.7, 0), Vector3(-1, 0.7, 0), Vector3(0, 0.7, 1), Vector3(0, 0.7, -1), Vector3(1, .25, 1), Vector3(-1, .25, -1)]
	for d: Vector3 in dirs: amb += Atmo.radiance(h, d.normalized(), sun_dir, weather.mie) * sun_e / dirs.size()
	var cl: Vector3 = (tr * sun_e * maxf(sun_dir.y, 0.05) * 0.16 + amb * 1.1)
	amb = amb.lerp(cl, clampf(cover * 0.6 + weather.over * 0.5, 0.0, 1.0)) * lerpf(1.0, 0.55, weather.over)
	amb *= float(weather.get("stin", 1.0)) # protržená obloha: osluněná místa vystupují z temné krajiny
	if moon:
		# měsíc je chladnější, zbytek světla nad městem je teplý
		sun_col *= Vector3(0.80, 0.93, 1.12)
		amb = amb * Vector3(0.8, 0.95, 1.2) + city_glow + Vector3(0.0013, 0.0021, 0.0042) * (0.3 if region.city else 1.0)
	common = {
		rain_film = float(weather.rain) * (1.0 - winter), t_noise = noise_tex(), podzim = autumn,
		amb_col = amb * lerpf(1.0, 0.35, winter) * lerpf(1.0, 0.8, tvrde),
		t_height = region.t_height, t_far_height = region.t_far_height, t_shadow = region.t_shadow, t_far_shadow = region.t_far_shadow,
		t_masks = region.t_masks, t_gi = region.t_gi,
		gi_amb = amb * lerpf(lerpf(0.22, 0.11, tvrde), 0.60, winter),
		gi_sun = Vector3(sun_col.x, sun_col.y * 0.93, sun_col.z * 0.82) / PI * lerpf(0.36, 0.78, winter) * (1.0 - cover * 0.35), t_weather = t_weather, h_range = Vector2(region.h_min, region.h_rng), sun_dir = sun_dir,
		cloud_a = Vector4(weather.base, weather.thick, cover, 0.82 * (1.0 - weather.over)), cloud_off = cloud_off,
	}

## Barva podzimního listí a podíl zbarvených stromů: rgb násobí jas listu
const LEAF := {
	"birch_a": Vector4(2.45, 1.72, 0.20, 1.0), "beech_a": Vector4(2.20, 1.16, 0.20, 0.97),
	"spruce_c": Vector4(2.45, 1.62, 0.16, 0.62), "spruce_b": Vector4(2.40, 1.58, 0.16, 0.16), "pine_a": Vector4(2.50, 1.64, 0.16, 0.42)}
func leaf_colors(names: Array[String]) -> Array[Vector4]:
	var o: Array[Vector4] = []
	for n in names:
		var c: Vector4 = LEAF.get(n, Vector4.ZERO)
		match region.id:
			"newyork": if n == "beech_a": c = Vector4(2.35, 0.86, 0.20, 0.98)
			"zion": # topoly u řeky a osiky, borovice zůstávají
				if n == "beech_a": c = Vector4(2.50, 1.62, 0.18, 1.0)
				elif n != "birch_a": c = Vector4.ZERO
			"geiranger": # mezi břízami nejsou modříny
				if n == "birch_a": c = Vector4(2.45, 1.50, 0.20, 0.97)
				else: c = Vector4.ZERO
			"glockner": if n == "spruce_b": c.w = 0.24
			"yosemite": # duby na dně údolí zežloutnou, borovice a jedle zůstávají
				if n == "beech_a": c = Vector4(2.45, 1.40, 0.18, 1.0)
				elif n != "birch_a": c = Vector4.ZERO
			"fitzroy": # pabuky lenga rudnou od korun po úpatí ledovců
				if n == "beech_a": c = Vector4(2.60, 0.62, 0.16, 1.0)
				elif n == "birch_a": c = Vector4(2.55, 0.92, 0.18, 1.0)
		o.append(c)
	return o

## Barva zalesněných svahů z dálky: dole listnáče, výš modříny; w = pokrytí
func far_leaves() -> Array:
	return {"hallstatt": [Vector4(2.2, 1.1, 0.25, 0.42), Vector4(2.4, 1.36, 0.2, 0.20), 1050.0], "eiger": [Vector4(2.2, 1.1, 0.25, 0.36), Vector4(2.4, 1.36, 0.2, 0.26), 1150.0], "glockner": [Vector4(2.3, 1.4, 0.2, 0.24), Vector4(2.4, 1.36, 0.2, 0.36), 1400.0],
		"geiranger": [Vector4(2.3, 1.45, 0.25, 0.60), Vector4(2.3, 1.35, 0.25, 0.85), 420.0], "zion": [Vector4(2.4, 1.6, 0.2, 0.40), Vector4(1.0, 1.0, 1.0, 0.0), 1450.0],
		"yosemite": [Vector4(2.4, 1.5, 0.2, 0.22), Vector4(1.0, 1.0, 1.0, 0.0), 1450.0], "fitzroy": [Vector4(2.55, 0.80, 0.18, 0.95), Vector4(2.6, 0.62, 0.16, 0.98), 750.0]}.get(region.id, [Vector4(2.2, 0.95, 0.25, 0.8), Vector4(2.2, 0.95, 0.25, 0.8), 9000.0])

## Materiál dostane společné textury a bude se mu obnovovat posun mraků.
func register(m: ShaderMaterial) -> ShaderMaterial:
	for k in common: m.set_shader_parameter(k, common[k])
	mats.append(m)
	if region and region.rany: region.rany.use(m)
	return m

## Světlo od země pod letadlem; na nízké kvalitě chybí
func svetlo_zeme(m: ShaderMaterial) -> void:
	var p := {ok_dal = region.t_far_albedo, ok_barva = region.t_albedo if region.t_albedo else region.t_far_albedo, ok_blizko = region.t_albedo != null,
		ok_mesto = town_tex != null, ok_ulice = town_tex,
		ok_zeme = quality > 0, ok_slunce = sun_col, ok_obloha = amb, ok_zima = winter}
	for k: String in p: m.set_shader_parameter(k, p[k])

## Barevné ladění: mírná S-křivka, teplá světla a nepatrně chladné stíny. Nejtmavší místa neztmavuje.
func _grade(k: float, warm: float) -> ImageTexture:
	var im := Image.create(256, 1, false, Image.FORMAT_RGBAH)
	for i in 256:
		var c := i / 255.0
		var y := c
		if c > 0.36: y = 1.0 - 0.64 * pow((1.0 - c) / 0.64, 1.0 + 0.25 * k)
		else: y = lerpf(c, 0.36 * pow(c / 0.36, 1.0 + 0.22 * k), smoothstep(0.05, 0.30, c))
		var w := smoothstep(0.35, 0.90, c) * (1.0 - c) * 2.0 * warm
		var s := clampf(1.0 - c / 0.45, 0.0, 1.0) * clampf(c / 0.12, 0.0, 1.0)
		im.set_pixel(i, 0, Color(clampf(y + 0.035 * w - 0.004 * s, 0.0, 1.0), clampf(y + 0.012 * w, 0.0, 1.0), clampf(y - 0.045 * w + 0.010 * s, 0.0, 1.0)))
	return ImageTexture.create_from_image(im)

func _sky(cfg: Dictionary) -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("sun_d", sun_dir)
	sky_mat.set_shader_parameter("sun_e", Vector3.ONE * sun_e)
	sky_mat.set_shader_parameter("mie", weather.mie)
	sky_mat.set_shader_parameter("alt", region.h_min + 900.0)
	sky_mat.set_shader_parameter("cover", cover)
	sky_mat.set_shader_parameter("overcast", weather.over)
	sky_mat.set_shader_parameter("stars", (0.38 if region.city else 0.75) if moon else clampf(1.0 - sun_dir.y * 12.0, 0.0, 1.0) * 0.5)
	sky_mat.set_shader_parameter("glow", city_glow)
	sky_mat.set_shader_parameter("moon", 1.0 if moon else 0.0)
	# polární záře patří k severským fjordům, pod souvislými mraky není vidět
	zare = clampf(1.0 - float(weather.over) * 1.4, 0.0, 1.0) if moon and region.id == "geiranger" else 0.0
	sky_mat.set_shader_parameter("zare", zare)
	sky_mat.set_shader_parameter("ground", Vector3(0.6, 0.63, 0.68) if winter > 0.5 else Vector3(0.10, 0.12, 0.08))
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# stíny nejsou čistě modré: část světla se odráží od okolní krajiny
	env.ambient_light_sky_contribution = lerpf(0.72, 0.60, tvrde)
	var al := amb.dot(Vector3(0.3, 0.6, 0.1))
	env.ambient_light_color = Color(al * 1.10, al, al * 0.86).linear_to_srgb()
	env.ambient_light_energy = lerpf(1.24, 0.80, tvrde) # za jasna je stín výrazně tmavší než slunce
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var ex: float = cfg.get("exposure", 1.0)
	# kompenzace nízkého slunce a zatažené oblohy
	var lum := sun_col.dot(Vector3(0.3, 0.6, 0.1)) / PI * maxf(sun_dir.y, 0.15) + amb.dot(Vector3(0.3, 0.6, 0.1))
	env.tonemap_exposure = clampf(1.4 / pow(maxf(lum, 0.02), 0.72), 0.3, 3.0) * ex * lerpf(1.0, 0.63, winter) * lerpf(1.0, 0.72, smoothstep(0.6, 0.85, float(weather.over)) * (1.0 - winter))
	if moon: env.tonemap_exposure = NIGHT_EX * ex
	env.tonemap_exposure *= lerpf(1.0, float(weather.get("jas", 1.0)), 0.6 if moon else 1.0)
	base_exposure = env.tonemap_exposure
	env.tonemap_white = 12.0
	env.tonemap_agx_contrast = lerpf(1.45, 1.62, tvrde)
	env.tonemap_agx_white = lerpf(13.0, 11.0, tvrde)
	glow_threshold = 1.15 if moon else 2.2
	# Odrazy skutečné scény v loužích, jen při nejvyšší kvalitě za deště.
	env.ssr_enabled = quality == 3 and weather.rain > 0.0 and winter < 0.5
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = lerpf(0.38, 0.32, tvrde)
	env.glow_strength = 1.0
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = glow_threshold / env.tonemap_exposure
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07 + 0.11 * tvrde + 0.10 * smoothstep(0.6, 0.85, float(weather.over))
	env.adjustment_saturation = lerpf(1.24, 1.32, tvrde)
	# Při nízkém slunci už atmosféra barví světlo do oranžova.
	var teplo := (1.0 - float(weather.over)) * (0.75 - 0.4 * winter)
	if not moon: teplo *= lerpf(0.28, 0.85, smoothstep(0.04, 0.50, sun_dir.y))
	var krivka := 1.0 - 0.5 * float(weather.over) 
	if moon:
		# Tma je skutečně tmavá a svítidla z ní vystupují, barva zdrojů zůstává i při vysokém jasu.
		env.adjustment_contrast = 1.06
		env.adjustment_saturation = 1.22
		env.tonemap_agx_contrast = 1.44
		env.tonemap_agx_white = 14.0
		env.glow_bloom = 0.0
		env.glow_intensity = 0.62
		teplo = 0.0
		krivka = 0.6
	env.adjustment_color_correction = _grade(krivka, teplo)
	we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(sun_dir * 100.0, Vector3.ZERO, Vector3.UP if absf(sun_dir.y) < 0.98 else Vector3.RIGHT)
	var e := sun_col / PI
	var m := maxf(e.x, maxf(e.y, e.z))
	sun.light_color = Color(e.x / m, e.y / m, e.z / m).linear_to_srgb()
	sun.light_energy = m
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = quality > 0
	_shadows()
	sun.directional_shadow_fade_start = 0.8
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY

static var _det_a: Texture2DArray
static var _det_n: Texture2DArray
static var _relief: Texture2DArray
static var _sk_a: Texture2DArray # skalní stěny ve 4K
static var _sk_n: Texture2DArray
static var _sk_mean := PackedVector3Array()
static var _sk_size := PackedFloat32Array()
static var _det_mean := PackedVector3Array()
static var _det_size := PackedFloat32Array()
const LAYERS := ["rock_cliff", "rock_scree", "grass_alpine", "forest_floor", "snow", "ice", "asphalt", "grass_rocky", "hlina"]

static func _load_layers() -> void:
	if _det_a: return
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textures/terrain.json"))
	var a: Array[Image] = []
	var n: Array[Image] = []
	for l in LAYERS:
		for k in 2:
			var im: Image = (load("res://textures/%s_%s.webp" % [l, ["ah", "nr"][k]]) as Texture2D).get_image()
			if not im.has_mipmaps(): im.generate_mipmaps()
			(a if k == 0 else n).append(im)
		var e: Dictionary = info.layers[l]
		var m: Array = e.mean_linear
		_det_mean.append(Vector3(m[0], m[1], m[2]))
		_det_size.append(8.0 if l == "rock_scree" else float(e.tile_m))
	var rl: Array[Image] = []
	for f in ["stena_a", "stena_b", "skala_c"]: rl.append((load("res://textures/relief_%s.png" % f) as Texture2D).get_image())
	_relief = Texture2DArray.new()
	_relief.create_from_images(rl)
	_det_a = Texture2DArray.new()
	_det_a.create_from_images(a)
	_det_n = Texture2DArray.new()
	_det_n.create_from_images(n)
	var st: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textures/stena.json"))
	var sa: Array[Image] = []
	var sn: Array[Image] = []
	for l: String in ["kvadry", "lomy"]:
		sa.append((load("res://textures/stena_%s_ah.webp" % l) as Texture2D).get_image())
		sn.append((load("res://textures/stena_%s_nr.webp" % l) as Texture2D).get_image())
		var m: Array = st[l].mean_linear
		_sk_mean.append(Vector3(m[0], m[1], m[2]))
		_sk_size.append(float(st[l].tile_m))
	_sk_a = Texture2DArray.new()
	_sk_a.create_from_images(sa)
	_sk_n = Texture2DArray.new()
	_sk_n.create_from_images(sn)

func _terrain(cfg: Dictionary) -> void:
	_load_layers()
	if region.city:
		_city_ground()
		return
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/terrain.gdshader")
	register(m)
	m.set_shader_parameter("t_albedo", region.t_albedo)
	m.set_shader_parameter("t_far_albedo", region.t_far_albedo)
	m.set_shader_parameter("t_normal", region.t_normal)
	m.set_shader_parameter("t_far_normal", region.t_far_normal)
	m.set_shader_parameter("t_water", region.t_water)
	if region.t_hmax: m.set_shader_parameter("t_hmax", region.t_hmax)
	m.set_shader_parameter("t_det_a", _det_a)
	m.set_shader_parameter("t_det_n", _det_n)
	m.set_shader_parameter("det_mean", _det_mean)
	m.set_shader_parameter("t_relief", _relief)
	m.set_shader_parameter("t_sk_a", _sk_a)
	m.set_shader_parameter("t_sk_n", _sk_n)
	m.set_shader_parameter("sk_mean", _sk_mean)
	m.set_shader_parameter("sk_size", _sk_size)
	m.set_shader_parameter("tvar", mini(_jemne(), 1))
	m.set_shader_parameter("det_size", _det_size)
	m.set_shader_parameter("t_wn_a", _load_tex("water_normal_a"))
	m.set_shader_parameter("t_wn_b", _load_tex("water_normal_b"))
	m.set_shader_parameter("t_foam", _load_tex("foam"))
	m.set_shader_parameter("winter", winter)
	if autumn > 0.0:
		var fl := far_leaves()
		m.set_shader_parameter("podzim_dole", fl[0])
		m.set_shader_parameter("podzim_nahore", fl[1])
		m.set_shader_parameter("podzim_y", region.up(fl[2]))
	snezna = region.up(cfg.get("snow_line", {"yosemite": 3700.0, "fitzroy": 1900.0}.get(region.id, 2700.0)))
	m.set_shader_parameter("snow_line", snezna)
	m.set_shader_parameter("vscale", region.vscale)
	m.set_shader_parameter("wet", weather.rain * (1.0 - winter))
	if region.t_far_water:
		m.set_shader_parameter("t_far_water", region.t_far_water)
		m.set_shader_parameter("far_water", 1.0)
	m.set_shader_parameter("wind", clampf(weather.wind / 6.0, 0.4, 1.9))
	m.set_shader_parameter("sea_level", region.meta.get("sea_level", -1000.0))
	m.set_shader_parameter("sun_col", sun_col)
	m.set_shader_parameter("sky_amb", amb)
	m.set_shader_parameter("mesic", 1.0 if moon else 0.0)
	m.set_shader_parameter("quality", quality)
	# Podle fotografií: yosemitská žula je světlá, hladká a svisle pruhovaná od vody, žula Fitz Roye nahnědlá a rozpukaná, vápenec Dachsteinu je neutrálně šedý a leží v lavicích, Glockner a Eiger jsou studeně šedé,
	# norská rula a zionský pískovec pukají svisle a mají svislé stékance. [lavice, stékance, barva, vlastní barva, svisle, kresba, rez]
	var rk: Array = {"hallstatt": [0.5, 0.45, Vector3(0.935, 0.98, 1.045), 0.0, 0.0, 0.7, 0.15], "glockner": [0.4, 0.25, Vector3(0.675, 0.755, 0.815), 0.0, 0.0, 0.75, 0.5], "geiranger": [0.3, 0.8, Vector3(0.98, 0.99, 0.99), 0.0, 1.0, 0.65, 0.15],
		"eiger": [0.45, 0.5, Vector3(0.69, 0.735, 0.80), 0.0, 0.0, 0.7, 0.2], "zion": [0.35, 0.8, Vector3(1.55, 0.92, 0.62), 1.0, 1.0, 0.5, 0.75],
		"yosemite": [0.05, 0.95, Vector3(1.03, 0.985, 0.92), 0.0, 1.0, 0.5, 0.1], "fitzroy": [0.05, 0.45, Vector3(0.83, 0.765, 0.70), 0.0, 1.0, 0.75, 0.4]}[region.id]
	m.set_shader_parameter("strata", rk[0])
	m.set_shader_parameter("stain", rk[1])
	m.set_shader_parameter("rock_tint", rk[2])
	barva_skaly = rk[2]
	var vy: float = {"hallstatt": 1250.0, "glockner": 1500.0, "geiranger": 420.0, "eiger": 1250.0, "yosemite": 1250.0}.get(region.id, -9999.0)
	if vy > -9000.0: m.set_shader_parameter("udoli_y", region.up(vy))
	m.set_shader_parameter("rock_own", rk[3]) # pískovec si nechává barvu ze snímku
	m.set_shader_parameter("svisle", rk[4])
	m.set_shader_parameter("kresba", rk[5])
	m.set_shader_parameter("rez", rk[6])
	terrain = Terrain.new()
	add_child(terrain)
	terrain.jemne = _jemne()
	terrain.setup(region, m, LOD[quality])
	if Steny.jsou(region) and DisplayServer.get_name() != "headless":
		steny = Steny.new()
		add_child(steny)
		var sm: ShaderMaterial = m.duplicate()
		sm.shader = load("res://shaders/stena.gdshader")
		register(sm)
		steny.setup(region, sm, STENY_K[quality])
		m.set_shader_parameter("t_steny", steny.t_zona)
		m.set_shader_parameter("steny_on", true)

func _city_ground() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/city_ground.gdshader")
	register(m)
	var p := {t_zem = region.t_zem, t_far_albedo = region.t_far_albedo, t_normal = region.t_normal, t_far_normal = region.t_far_normal, t_water = region.t_water, t_far_water = region.t_far_water,
		t_top = region.t_city, t_hmax = region.t_hmax, t_det_a = _det_a, t_det_n = _det_n, det_mean = _det_mean, t_wn_a = _load_tex("water_normal_a"), t_wn_b = _load_tex("water_normal_b"), t_foam = _load_tex("foam"),
		t_glow = Region._tex(Region.base_dir + "/" + region.id + "/svetelna", false), wind = clampf(weather.wind / 6.0, 0.4, 1.9), wet = weather.rain * (1.0 - winter), ny = 1.0 if region.id == "newyork" else 0.0, quality = quality, sun_col = sun_col, sky_amb = amb,
		noc = night, svit = LIGHT, vecer = dusk}
	for k: String in p: m.set_shader_parameter(k, p[k])
	terrain = Terrain.new()
	add_child(terrain)
	terrain.setup(region, m, LOD[quality])

func _clouds() -> void:
	clouds = _cloud_effect()
	we.compositor = _comp(clouds)

func _comp(e: CloudEffect) -> Compositor:
	var c := Compositor.new()
	c.compositor_effects = [e]
	return c

func _cloud_effect() -> CloudEffect:
	var clouds := CloudEffect.new()
	clouds.shape_data = bin_file("cloud_shape_128.bin")
	clouds.detail_data = bin_file("cloud_detail_32.bin")
	clouds.sun_dir = sun_dir
	clouds.kind.x = weather.get("kind", 0.0)
	clouds.cover = cover
	clouds.sun_e = Vector3.ONE.lerp(Vector3(0.82, 0.97, 1.16), smoothstep(0.4, 0.85, float(weather.over))) * sun_e * (1.0 - weather.over * 0.7)
	clouds.mie = weather.mie
	clouds.amb = amb + city_glow * 0.35
	clouds.base = weather.base
	clouds.thick = weather.thick
	clouds.dens = weather.dens
	clouds.h_min = region.h_min
	clouds.h_rng = region.h_rng
	clouds.overcast = weather.over
	var fg: Vector3 = weather.fog
	# za jasna leží v údolích ranní a podvečerní opar, v němž jsou vidět sluneční paprsky
	if fg.x <= 0.0: fg = Vector3(0.00011 * clampf(1.35 - sun_dir.y * 2.0, 0.2, 1.0), 60.0, 260.0)
	clouds.fog = Vector4(fg.x, maxf(region.h_min + 0.0, region.valley) + fg.y, fg.z, 0)
	clouds.steps = [20, 28, 40, 56][quality]
	clouds.div = 3 if quality == 0 else 2
	# paprsky mezerami v mracích; pod souvislou vrstvou a bez mraků nejsou
	clouds.paprsky = weather.get("paprsky", 0.22 * smoothstep(0.2, 0.42, cover) * (1.0 - float(weather.over)) * (0.0 if weather.get("kind", 0.0) > 0.5 else 1.0))
	clouds.vlhko = 15.0 if moon else 1.7 # měsíční světlo potřebuje víc vlhkosti, aby bylo ve vzduchu znát
	if clouds.paprsky > 0.5: clouds.opar = [14, 18, 24, 32][quality]
	clouds.shadow_rid = region.t_shadow.get_rid()
	clouds.far_shadow_rid = region.t_far_shadow.get_rid()
	clouds.weather_rid = t_weather.get_rid()
	clouds.blue_rid = t_blue.get_rid()
	if moon and region.city and city.t_glow:
		# rozostřená mapa světel: světlo se v mraku rozptýlí do okolí
		if town_map == null:
			town_map = city.t_glow.get_image()
			if town_map.is_compressed(): town_map.decompress()
			town_map.convert(Image.FORMAT_RGBA8)
			town_map.resize(96, 96, Image.INTERPOLATE_LANCZOS)
			town_tex = ImageTexture.create_from_image(town_map)
		clouds.town_tex = town_tex
		clouds.town = Vector4(0.86, 0.88, 1.0, 1.5)
	return clouds

## Druhý pohled do téhož světa pro hru dvou hráčů na rozdělené obrazovce
func split(cams: Array[Camera3D]) -> void:
	for i in cams.size():
		if i >= eyes.size():
			var e := Eye.new()
			eyes.append(e)
			e.cover = GroundCover.new()
			add_child(e.cover)
			e.cover.view = VIEW_K[view]
			if not region.city: e.cover.setup(self)
			e.precip = Precip.new()
			e.precip.quiet = true
			add_child(e.precip)
			e.precip.setup(self)
			if DisplayServer.get_name() != "headless":
				e.env = env.duplicate()
				e.clouds = _cloud_effect()
				cams[i].environment = e.env
				cams[i].compositor = _comp(e.clouds)
		eyes[i].cam = cams[i]
		# tráva a kapky kolem jednoho hráče nejsou vidět v obraze druhého
		for root: Node in [eyes[i].cover, eyes[i].precip]:
			for v: VisualInstance3D in root.find_children("*", "VisualInstance3D", true, false): v.layers = 1 << (10 + i)
		cams[i].cull_mask = 0xFFFFF & ~(3 << 10) | (1 << (10 + i))

## Dosah stínů podle vzdálenosti podrobností; první díl zůstává stejně jemný
func _shadows() -> void:
	var d: float = [420.0, 600.0, 780.0, 1000.0][view]
	if quality >= 3: d *= 1.4
	sun.directional_shadow_max_distance = d
	if quality < 3:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_split_1 = 38.0 / d
	else:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_split_1 = 38.0 / d
		sun.directional_shadow_split_2 = 130.0 / d
		sun.directional_shadow_split_3 = 380.0 / d

const NIGHT_EX := 2.4
const VIEW_K := [1.0, 1.5, 2.2, 3.2]
# Hustota sítě terénu. Víc už není vidět: trojúhelníky menší než bod obrazu jen nutí grafiku počítat povrch několikrát.
const STENY_K := [0.6, 0.8, 1.0, 1.15]
const LOD := [1.7, 2.1, 2.3, 2.4]
## Kolikrát se dlaždice terénu u kamery půlí navíc, aby skalní stěny zblízka skutečně vystupovaly
const JEMNE := [0, 1, 2, 2]
func _jemne() -> int: return 0 if Game.args.has("bez_tvaru") else JEMNE[quality]

## Vzdálenost podrobností 0 až 3. Dá se měnit i za letu.
func set_view(v: int) -> void:
	view = clampi(v, 0, 3)
	if DisplayServer.get_name() == "headless": return
	var k: float = VIEW_K[view]
	_shadows()
	(terrain.mat as ShaderMaterial).set_shader_parameter("view_k", k)
	if not region.city and terrain.jemne != _jemne():
		terrain.jemne = _jemne()
		terrain.mat.set_shader_parameter("tvar", mini(_jemne(), 1))
	terrain.set_lod(LOD[quality])
	if steny:
		steny.mat.set_shader_parameter("view_k", k)
		steny.set_lod(STENY_K[quality] * sqrt(k))
	forest.set_view(k, sun.directional_shadow_max_distance)
	if city: city.set_view(k, sun.directional_shadow_max_distance)
	if not region.city:
		for e in eyes: e.cover.set_view(k)
	for root: Node3D in [buildings, props]:
		for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
			if g.visibility_range_end <= 0.0: continue
			if not g.has_meta("vis"): g.set_meta("vis", Vector2(g.visibility_range_begin, g.visibility_range_end))
			var b: Vector2 = g.get_meta("vis")
			var near := 1.0 + (k - 1.0) * 0.6
			var full := 1.0 + (k - 1.0) * 0.8
			g.visibility_range_begin = b.x * near
			# podrobná stavba končí přesně tam, kde začíná zjednodušená
			g.visibility_range_end = b.y * (near if root == buildings and b.x <= 0.0 else full)

## Voda, na kterou smí lodní provoz: mimo okolí letadlové lodi a jejího přiblížení
func sail(x: float, z: float, m := 0.0) -> bool:
	if not region.is_water(x, z): return false
	for f in fields:
		if not f.deck: continue
		var q := f.ship.affine_inverse() * Vector3(x, f.ship.origin.y, z)
		if absf(q.x) < 120.0 + m and q.z > -260.0 - m and q.z < 900.0 + m: return false
	return true

## Nový výpočet zákrytu se promítne do krajiny postupně ve čtyřech snímcích, naráz by jeden snímek prodloužil o několik milisekund
var _zakryt := 4
func _zakryj(i: int, hned := false) -> void:
	if hned: _zakryt = 4
	match i:
		0: terrain.apply_hidden()
		1: if steny: steny.apply_hidden(horizon)
		_: forest.apply_hidden(i - 2)

## V podzemí krajina nic nekreslí ani nepočítá, zůstane jen tma a vlastní světla jeskyně
var _skryto: Array[Node3D] = []
var pod_zemi := false
func vchod(v: Vector2) -> void: if terrain: terrain.mat.set_shader_parameter("vchod", v)
var barva_skaly := Vector3.ONE # odstín skály v této oblasti, pro balvany u vchodů a závalů
func podzemi(on: bool) -> void:
	if on == pod_zemi: return
	pod_zemi = on
	if on:
		for n in get_children():
			if n is Node3D and (n as Node3D).visible:
				(n as Node3D).visible = false
				_skryto.append(n)
	else:
		for n in _skryto: if is_instance_valid(n): n.visible = true
		_skryto.clear()
	if env == null: return
	env.background_mode = Environment.BG_COLOR if on else Environment.BG_SKY
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if on else Environment.AMBIENT_SOURCE_SKY
	if on:
		_amb0 = [env.ambient_light_color, env.ambient_light_energy]
		env.ambient_light_color = Color(0.55, 0.62, 0.75)
		env.ambient_light_energy = 0.008 / maxf(base_exposure, 0.3)
	elif not _amb0.is_empty():
		env.ambient_light_color = _amb0[0]
		env.ambient_light_energy = _amb0[1]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if on else Environment.REFLECTION_SOURCE_SKY
	if DisplayServer.get_name() == "headless": return
	we.compositor = null if on else _comp(clouds)
	if on:
		env.tonemap_exposure = maxf(base_exposure, 0.3)
		env.glow_hdr_threshold = glow_threshold / env.tonemap_exposure
	else: eyes[0].adapt = eyes[0].adapt_to * oko * (1.0 if moon else 2.1) # venku chvíli oslňuje světlo

var _amb0 := []
var _ma_cas := {} # shader -> má parametr času
func _cas_materialu() -> void:
	var t := fmod(wtime, 3600.0)
	for m in mats:
		if m.shader == null: continue
		if not _ma_cas.has(m.shader): _ma_cas[m.shader] = m.shader.get_shader_uniform_list().any(func(q: Dictionary) -> bool: return q.name == "wtime")
		if _ma_cas[m.shader]: m.set_shader_parameter("wtime", t)

func update(c: Vector3, dt: float, c2 := Vector3.INF) -> void:
	wtime += dt
	cloud_off += Vector2(-wind.x, -wind.z) * dt * 1.5
	if DisplayServer.get_name() == "headless": return
	if zare > 0.0: RenderingServer.global_shader_parameter_set("cas_oblohy", fmod(wtime, 3600.0))
	_cas_materialu()
	if pod_zemi: return
	region.rany.flush()
	var fresh := false
	for i in (2 if c2.is_finite() and eyes.size() > 1 else 1):
		var e := eyes[i]
		var p := c if i == 0 else c2
		_adapt(e, p, dt)
		if e.horizon == null:
			e.horizon = Horizon.new()
			e.horizon.setup(region)
			if i == 0:
				terrain.horizon = horizon
				forest.horizon = horizon
			else: horizon.other = e.horizon
		if dt > 0.0 and e.pos.is_finite(): e.vel = e.vel.lerp((p - e.pos) / dt, 0.3) if (p - e.pos).length() < 30.0 else Vector3.ZERO
		e.pos = p
		if e.horizon.update(p, e.vel): fresh = true
		if not region.city: e.cover.update_cam(p)
		if e.precip: e.precip.update_cam(p, dt)
		e.clouds.off = cloud_off
		e.clouds.time = wtime
	terrain.update_cam(c, false, c2)
	forest.update_cam(c, c2)
	if steny: steny.update_cam(c, c2, dt <= 0.0)
	if fresh:
		if dt <= 0.0 or not horizon.ready_: for i in 4: _zakryj(i, true)
		else: _zakryt = 0
	if _zakryt < 4:
		_zakryj(_zakryt)
		_zakryt += 1
	props.step(dt)
	brazdy.step(dt, c)
	if svetla: svetla.step(dt, c)
	birds.step(c, dt)
	if city: city.update_cam(c, c2)
	(terrain.mat as ShaderMaterial).set_shader_parameter("wtime", fmod(wtime, 3600.0))
	for m in mats: m.set_shader_parameter("cloud_off", cloud_off)
	# materiály zničených letadel, které už nikdo jiný nedrží
	_prune -= dt
	if _prune < 0.0:
		_prune = 8.0
		var i := mats.size() - 1
		while i >= 0:
			if mats[i].get_reference_count() <= 1: mats.remove_at(i)
			i -= 1

# Podíl přímého světla pod pohyblivou oblačností, stejně jako v terrain_common.
func _cloud_light(p: Vector3) -> float:
	var mid := float(weather.base) + float(weather.thick) * 0.35
	if p.y >= mid: return 1.0
	var at := p + sun_dir * ((mid - p.y) / maxf(sun_dir.y, 0.12))
	var shade := smoothstep(0.98 - cover, 1.16 - cover, weather_cov(at.x, at.z))
	var depth := smoothstep(0.0, maxf(0.25 * float(weather.thick), 1.0), mid - p.y)
	return 1.0 - 0.82 * (1.0 - float(weather.over)) * depth * shade

## Oko se přizpůsobuje světlu krajiny před kamerou: do stínu pomaleji, na světlo rychleji.
## Jas se odhaduje z mapy stínů hor, nečte se z obrazu, takže neblikají výbuchy ani mraky.
func _adapt(e: Eye, c: Vector3, dt: float) -> void:
	e.adapt_t -= dt
	if e.adapt_t <= 0.0 or dt <= 0.0:
		e.adapt_t = 0.15
		var cv := e.cam if e.cam else get_viewport().get_camera_3d()
		var f := -cv.global_basis.z.normalized() if cv else Vector3.FORWARD
		e.glare = region.sun_at(c, 60.0) * (1.0 - smoothstep(0.35, 0.8, in_cloud(c))) * (1.0 - float(weather.over)) * (0.3 if moon else 1.0)
		e.glare *= _cloud_light(c)
		e.adapt_to = _night_meter(c, f, e.glare) if moon else _measure(c, f)
		# V protisvětle mírně přiclonit, jen když slunce nezakrývá hora nebo mrak.
		if not moon:
			e.adapt_to *= 1.0 - 0.16 * e.glare * smoothstep(0.82, 0.99, f.dot(sun_dir))
	var target := e.adapt_to if moon else e.adapt_to * oko
	if dt <= 0.0: e.adapt = target
	else:
		# Plynulý přechod v expozičních stupních i při rychlém výletu ze stínu.
		var tau := 1.35 if target > e.adapt else 0.55
		e.adapt = exp(lerpf(log(maxf(e.adapt, 0.001)), log(maxf(target, 0.001)), 1.0 - exp(-dt / tau)))
	e.env.tonemap_exposure = base_exposure * e.adapt
	e.env.glow_hdr_threshold = glow_threshold / e.env.tonemap_exposure
	e.clouds.expo = Vector4(e.adapt, base_exposure, 0.0, 0.0)

# Světlo města vzorkujeme pod kamerou i před ní. Mimo město oko přivyká tmě.
func _night_meter(c: Vector3, f: Vector3, glare: float) -> float:
	var light := 0.0
	if town_map:
		for d: float in [0.0, 250.0, 600.0, 1200.0]:
			var p := c + f * d
			var uv := (Vector2(p.x, p.z) / 24576.0 + Vector2(0.5, 0.5)) * 96.0
			if uv.x >= 0.0 and uv.y >= 0.0 and uv.x < 96.0 and uv.y < 96.0:
				light += town_map.get_pixel(int(uv.x), int(uv.y)).get_luminance() * 0.25
	light *= 1.0 - smoothstep(0.10, 0.70, f.y)
	var lit := smoothstep(0.025, 0.26, light)
	var shade := 1.0 - clampf(glare / 0.3, 0.0, 1.0)
	return lerpf(1.12 + 0.18 * shade, 0.89, lit)

func _measure(c: Vector3, f: Vector3) -> float:
	var y := Vector3(0.3, 0.6, 0.1)
	var direct := sun_col.dot(y) / PI
	var ls := direct * (1.0 - cover * 0.35)
	var la := amb.dot(y)
	var deck := 0.0 # nad oslněným mořem mraků, nebo pod ním v šeru
	if mrak.flat: deck = lerpf(-1.0, 1.0, smoothstep(mrak.base, mrak.base + mrak.thick * 0.6, c.y))
	if deck < 0.0: ls *= 1.0 + 0.75 * deck
	var a0 := atan2(f.x, -f.z)
	# Při střemhlavém letu přiblížit vzorky k místu přímo pod kamerou.
	var dosah := 1.0 - smoothstep(0.65, 1.0, -f.y)
	var s := 0.0
	var n := 0.0
	for d: float in [90.0, 300.0, 800.0, 1800.0, 3600.0]:
		for k: float in [-0.5, -0.17, 0.17, 0.5]:
			var p := Vector3(c.x + sin(a0 + k) * d * dosah, 0.0, c.z - cos(a0 + k) * d * dosah)
			p.y = region.ground(p.x, p.z)
			# Terén mimo záběr nemá řídit jas oblohy. Střed obrazu má největší váhu.
			var vaha := smoothstep(0.55, 0.96, f.dot((p - c).normalized()))
			if vaha <= 0.0: continue
			var sunlight := ls if mrak.flat else direct * _cloud_light(p)
			var e := sunlight * maxf(region.normal(p.x, p.z).dot(sun_dir), 0.0) * region.sun_at(p + Vector3(0, 8, 0), 12.0) + la * lerpf(0.35, 1.0, region.openness(p.x, p.z))
			# les odráží asi polovinu světla louky
			e *= lerpf(1.0, 0.5, region.mask(p.x, p.z).r)
			e *= lerpf(1.0, 1.9, maxf(region.mask(p.x, p.z).g, winter * 0.5) * tvrde) # ledovce a sníh
			if deck > 0.0 and p.y < mrak.base + mrak.thick * 0.5: e = lerpf(e, (ls + la) * 1.7, deck)
			s += vaha * log(maxf(e, 0.0001))
			n += vaha
	# podíl geometrického průměru k rovné osluněné krajině, na kterou je nastavená základní expozice
	var ref := ls / (1.0 + 0.75 * minf(deck, 0.0)) * maxf(sun_dir.y, 0.15) + la
	# oko se přizpůsobí jen zčásti, údolí ve stínu zůstane tmavší než osluněný svah
	# Při pohledu do nebe plynule přejít na základní expozici.
	var q := exp((n * log(maxf(ref, 0.0001)) - s) / maxf(n, 6.0))
	# nad osluněným sněhem se clona zavře víc, jinak by splynul do bílé plochy
	return clampf(pow(q, lerpf(0.50, 0.70 if q < 1.0 else 0.36, tvrde)), lerpf(0.88, 0.70, tvrde) - 0.10 * maxf(deck, 0.0), lerpf(2.6, 1.8, tvrde))

func _exit_tree() -> void:
	for e in eyes:
		if e.horizon: e.horizon.stop()

func weather_cov(x: float, z: float) -> float:
	var s := weather_img.get_width()
	var u := fposmod((x + cloud_off.x) / 21000.0, 1.0)
	var v := fposmod((z + cloud_off.y) / 21000.0, 1.0)
	var a := weather_img.get_pixel(int(u * s) % s, int(v * s) % s).r
	var u2 := fposmod((x + cloud_off.x) / 21000.0 * 3.7 + 0.31, 1.0)
	var v2 := fposmod((z + cloud_off.y) / 21000.0 * 3.7 + 0.31, 1.0)
	return a * 0.72 + weather_img.get_pixel(int(u2 * s) % s, int(v2 * s) % s).g * 0.28

## Hustota mraku v bodě, 0 až 1
func in_cloud(p: Vector3) -> float: return mrak.density(p) if mrak else 0.0
