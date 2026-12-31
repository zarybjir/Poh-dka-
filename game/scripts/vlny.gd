class_name Vlny
extends RefCounted
## Vlny na hladině. Grafika (vlny.gdshaderinc) i procesor sčítají totéž, takže člun, letoun a splávek leží přesně na tom, co je vidět.
## Výšku určuje vítr a délka otevřené vody proti němu: v bouři je na velkém jezeře nebo ve fjordu rozbouřeno, na plese jen neklid.

const POCET := 10
const M := 256       # mapa otevřené vody, dílek 96 m
const OSTROST := 1.2 # špičaté hřebeny a ploché údolí mezi nimi
const POSUN := 0.4196 # střední hodnota exp(s (sin - 1)) pro tuto ostrost
const ROZSAH := 2.2
const DELKY := [1.0, 0.81, 0.64, 0.50, 0.39, 0.30, 0.235, 0.18, 0.14, 0.108]
const SMERY := [0.05, 0.42, -0.33, 0.70, -0.62, 0.20, -0.95, 1.05, -0.15, 0.55]
const OKRAJ := Vector2(11200.0, 11700.0) # u kraje podrobné oblasti vlny doznívají

var vyska := 0.0 # výška větších vln na otevřené vodě v metrech, od údolí po hřeben
var bourka := 0.0 # 0 klid až 1 rozbouřená voda
var smer := Vector2(1, 0)
var sit := 3.0 # krok sítě terénu u kamery; kratší vlny síť nezobrazí, proto je nepočítá ani procesor
var w: World
var k := PackedVector4Array() # vlnový vektor x, z, úhlová rychlost, výška
var _sila := PackedVector2Array() # a jak kolísá její síla
var _faz := PackedVector2Array() # jak se u které vlny posouvá fáze
var _bliz := PackedFloat32Array() # podíl vlny, který síť u kamery zobrazí
var mapa := PackedFloat32Array()
var t_mapa: ImageTexture

func setup(world: World) -> void:
	w = world
	var u: float = w.weather.wind
	vyska = 0.0142 * u * u * (1.0 + 0.4 * smoothstep(8.0, 13.0, u))
	bourka = smoothstep(0.6, 2.1, vyska)
	smer = Vector2(w.wind.x, w.wind.z).normalized()
	sit = Terrain.LEAF / 64.0 / pow(2.0, 0 if w.region.city else World.JEMNE[w.quality])
	var l0 := 6.0 + 2.35 * u
	var s2 := 0.0
	for i in POCET:
		var l: float = l0 * DELKY[i]
		var kk := TAU / l
		var d := smer.rotated(SMERY[i])
		# doba kmitu dělí hodinu beze zbytku, čas v grafice se po hodině vrací na nulu
		var om := roundf(sqrt(9.81 * kk) * 3600.0 / TAU) * TAU / 3600.0
		var h := pow(DELKY[i], 0.95)
		s2 += h * h * 0.47
		k.append(Vector4(d.x * kk, d.y * kk, om, h))
		_faz.append(Vector2.from_angle(i * 2.4) * (3.3 + 0.4 * i))
		_sila.append(Vector2.from_angle(i * 2.4 + 1.9))
		_bliz.append(smoothstep(2.5 * sit, 5.0 * sit, l))
	var n := vyska * 0.25 / sqrt(s2)
	for i in POCET: k[i].w *= n
	_otevrena_voda()

func na_material(m: ShaderMaterial) -> void:
	m.set_shader_parameter("vl_k", k)
	m.set_shader_parameter("vl_vyska", vyska)
	m.set_shader_parameter("vl_bourka", bourka)
	m.set_shader_parameter("vl_smer", smer)
	m.set_shader_parameter("vl_sit", sit)
	m.set_shader_parameter("t_vlny", t_mapa)

## Rozběh vln: kolik metrů vody leží proti větru, zčásti i šikmo k němu
func _otevrena_voda() -> void:
	var r := w.region
	var c := Region.NEAR / M
	var voda := PackedByteArray()
	voda.resize(M * M)
	for z in M:
		for x in M: voda[z * M + x] = 1 if r.is_water((x + 0.5) * c - Region.NEAR * 0.5, (z + 0.5) * c - Region.NEAR * 0.5) else 0
	mapa.resize(M * M)
	for q: Array in [[0.0, 0.5], [0.9, 0.25], [-0.9, 0.25]]:
		var d := smer.rotated(q[0])
		# řádek po řádku ve směru, kterým se vlna šíří nejrychleji; hodnota přichází z místa o řádek proti větru
		var svisle := absf(d.y) > absf(d.x)
		var a := d.y if svisle else d.x
		var bok := (d.x if svisle else d.y) / absf(a)
		var krok := c * sqrt(1.0 + bok * bok)
		var L := PackedFloat32Array()
		L.resize(M)
		L.fill(6000.0) # za okrajem oblasti voda pokračuje
		for i in M:
			var rada := i if a > 0.0 else M - 1 - i
			var N := PackedFloat32Array()
			N.resize(M)
			for j in M:
				var p := rada * M + j if svisle else j * M + rada
				if voda[p] == 0: continue
				var s := clampf(j - bok, 0.0, M - 1.001)
				var b := int(s)
				N[j] = lerpf(L[b], L[b + 1], s - b) + krok
				mapa[p] += float(q[1]) * N[j]
			L = N
	for i in mapa.size(): if mapa[i] > 0.0: mapa[i] = lerpf(1.0 - exp(-mapa[i] / lerpf(800.0, 450.0, bourka)), 1.0, lerpf(0.12, 0.42, bourka))
	t_mapa = ImageTexture.create_from_image(Image.create_from_data(M, M, false, Image.FORMAT_RF, mapa.to_byte_array()))

static func _mezi(a: float, b: float, c: float, d: float, fx: float, fy: float) -> float: return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)

## Podíl plné výšky vln v místě, 0 na souši a u břehu
func misto(x: float, z: float) -> float:
	var o := maxf(absf(x), absf(z))
	if o >= OKRAJ.y or vyska <= 0.0: return 0.0
	var im := w.region.masks_img
	var n := w.region.mask_n
	var u := clampf((x / Region.NEAR + 0.5) * n - 0.5, 0.0, n - 1.001)
	var v := clampf((z / Region.NEAR + 0.5) * n - 0.5, 0.0, n - 1.001)
	var i := int(u)
	var j := int(v)
	var b := _mezi(im.get_pixel(i, j).b, im.get_pixel(i + 1, j).b, im.get_pixel(i, j + 1).b, im.get_pixel(i + 1, j + 1).b, u - i, v - j)
	var s := clampf((b - 0.5) * 96.0 / 42.0, 0.0, 1.0)
	if s <= 0.0: return 0.0
	u = clampf((x / Region.NEAR + 0.5) * M - 0.5, 0.0, M - 1.001)
	v = clampf((z / Region.NEAR + 0.5) * M - 0.5, 0.0, M - 1.001)
	i = int(u)
	j = int(v)
	var q := j * M + i
	return s * (2.0 - s) * _mezi(mapa[q], mapa[q + 1], mapa[q + M], mapa[q + M + 1], u - i, v - j) * (1.0 - smoothstep(OKRAJ.x, OKRAJ.y, o))

## Zdvih hladiny proti klidové výšce; po = o kolik sekund dopředu
func h(x: float, z: float, po := 0.0) -> float:
	var m := misto(x, z)
	if m <= 0.0: return 0.0
	var t := fmod(w.wtime + po, 3600.0)
	# rozladění fází a skupiny vln, táž čísla jako vl_rozlad v shaderu
	var ra := (sin(0.0121 * x + 0.0163 * z + 0.3) + sin(-0.0274 * x + 0.0187 * z + 1.9) + sin(0.0098 * x - 0.0391 * z + 4.1)) / 3.0
	var rb := (sin(-0.0148 * x + 0.0129 * z + 2.2) + sin(0.0311 * x + 0.0226 * z + 0.7) + sin(0.0367 * x - 0.0143 * z + 5.3)) / 3.0
	var rc := (sin(0.0207 * x + 0.0119 * z + 0.9 - t * 0.099484) + sin(-0.0093 * x + 0.0231 * z + 3.4 - t * 0.050615) + sin(0.0053 * x - 0.0081 * z + 1.1 + t * 0.020944)) / 3.0
	var o := 0.0
	for i in POCET:
		var q := k[i]
		if _bliz[i] > 0.0: o += q.w * _bliz[i] * maxf(1.0 + _sila[i].x * ra + _sila[i].y * rb, 0.15) * (exp(OSTROST * (sin(q.x * x + q.y * z - q.z * t + _faz[i].x * ra + _faz[i].y * rb) - 1.0)) - POSUN)
	return o * m * ROZSAH * (1.0 + 0.45 * rc)

## Plovoucí věc délky d a šířky s s přídí ve směru f: x zdvih, y sklon přídě vzhůru, z náklon doprava dolů (radiány)
func plave(p: Vector3, f: Vector2, d: float, s: float) -> Vector3:
	var b := Vector2(-f.y, f.x) # pravý bok
	var x := p.x
	var z := p.z
	var a := h(x + f.x * d * 0.5, z + f.y * d * 0.5)
	var c := h(x - f.x * d * 0.5, z - f.y * d * 0.5)
	var r := h(x + b.x * s * 0.5, z + b.y * s * 0.5)
	var l := h(x - b.x * s * 0.5, z - b.y * s * 0.5)
	return Vector3((a + c + r + l) * 0.25, atan2(a - c, d), atan2(l - r, s))

## Totéž pro loď v provozu: daleko od kamery se vlny nepočítají, velká loď se kýve málo
func lod(p: Vector3, f: Vector2, d: float) -> Vector3:
	if vyska < 0.1 or w.eyes.is_empty() or not w.eyes[0].pos.is_finite() or w.eyes[0].pos.distance_squared_to(p) > 2.25e6 and (w.eyes.size() < 2 or not w.eyes[1].pos.is_finite() or w.eyes[1].pos.distance_squared_to(p) > 2.25e6): return Vector3.ZERO
	return plave(p, f, d, d * 0.3)
