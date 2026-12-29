class_name Dno
extends RefCounted
## Dno jezer, fjordů a moří pro rybaření: hloubka, povaha dna a jména vod. Mapy připravuje tools/terrain/dno.py.

const N := 1024
const VN := 512
const DIR := "res://rybareni/dno/"
const DRUHY := {pisek = "písek", bahno = "bahno", kameny = "kameny", rostliny = "rostliny", skala = "skála"}

var reg: Region
var vody: Array = []  # jména a velikosti vod oblasti
var _d: PackedByteArray
var _v: PackedByteArray
var _n := FastNoiseLite.new()
var _b := FastNoiseLite.new()

static var _j := {}
static func seznam(rid: String) -> Array:
	if _j.is_empty(): _j = JSON.parse_string(FileAccess.get_file_as_string(DIR + "vody.json"))
	return _j.get(rid, [])

func setup(r: Region) -> void:
	reg = r
	vody = seznam(r.id)
	_n.seed = r.id.hash()
	_n.frequency = 1.0 / 34.0
	_n.fractal_octaves = 4
	_b.seed = r.id.hash() + 7
	_b.frequency = 1.0 / 95.0
	_b.fractal_octaves = 3
	if not FileAccess.file_exists(DIR + r.id + ".zst"): return
	_d = FileAccess.get_file_as_bytes(DIR + r.id + ".zst").decompress(N * N * 2, FileAccess.COMPRESSION_ZSTD)
	_v = FileAccess.get_file_as_bytes(DIR + r.id + "_v.zst").decompress(VN * VN, FileAccess.COMPRESSION_ZSTD)

func ok() -> bool: return not _d.is_empty()

func _hruba(x: float, z: float) -> float:
	var u := clampf((x / Region.NEAR + 0.5) * N - 0.5, 0.0, N - 1.001)
	var v := clampf((z / Region.NEAR + 0.5) * N - 0.5, 0.0, N - 1.001)
	var i := int(u)
	var k := int(v)
	var o := (k * N + i) * 2
	return lerpf(lerpf(_d.decode_u16(o), _d.decode_u16(o + 2), u - i), lerpf(_d.decode_u16(o + N * 2), _d.decode_u16(o + N * 2 + 2), u - i), v - k) * 0.1

## Hloubka vody v metrech; na souši 0
func hloubka(x: float, z: float) -> float:
	if _d.is_empty() or not reg.is_water(x, z): return 0.0
	var sd := (reg.mask(x, z).b - 0.5) * 96.0
	var h := _hruba(x, z)
	# u břehu dno plynule vychází k hladině, dál je zvlněné hřbety a prohlubněmi
	h = maxf(h, 0.35)
	h *= 1.0 + 0.16 * _n.get_noise_2d(x, z)
	h += 0.5 * _n.get_noise_2d(x * 3.1 + 500.0, z * 3.1) * minf(h * 0.25, 1.5)
	return clampf(minf(h, 0.25 + maxf(sd, 0.0) * (0.16 + 0.05 * h)), 0.2, 500.0)

## Sklon dna: metry hloubky na metr vzdálenosti
func sklon(x: float, z: float) -> float:
	return Vector2(_hruba(x + 18.0, z) - _hruba(x - 18.0, z), _hruba(x, z + 18.0) - _hruba(x, z - 18.0)).length() / 36.0

func povaha(x: float, z: float) -> String:
	var h := hloubka(x, z)
	var s := sklon(x, z)
	var q := _b.get_noise_2d(x, z)
	if h < 6.5 and q > 0.08 and s < 0.35 and voda(x, z).get("kind", "") != "more": return "rostliny"
	if s > 0.75: return "skala"
	if s > 0.32 or q > 0.32: return "kameny"
	return "bahno" if h > 14.0 or q < -0.12 else "pisek"

## Záznam o vodě pod daným bodem, prázdný pro bezejmenná jezírka
func voda(x: float, z: float) -> Dictionary:
	if _v.is_empty(): return {}
	var u := int((x / Region.NEAR + 0.5) * VN)
	var v := int((z / Region.NEAR + 0.5) * VN)
	if u < 0 or v < 0 or u >= VN or v >= VN: return {}
	for o: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var i := _v[clampi(v + o.y, 0, VN - 1) * VN + clampi(u + o.x, 0, VN - 1)]
		if i == 0: continue
		for w: Dictionary in vody: if int(w.i) == i: return w
	return {}

func jmeno(x: float, z: float) -> String: return voda(x, z).get("name", "Bezejmenná voda")
