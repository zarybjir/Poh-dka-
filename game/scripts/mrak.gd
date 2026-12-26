class_name Mrak
extends RefCounted
## Mraky pro fyziku: stejný tvar jako v shaders/clouds.glsl, navíc proudění, poryvy, teplota a viditelnost.

var w: World
var _s: PackedByteArray
var base := 0.0
var thick := 1.0
var th := 0.5
var flat := false
var lift := 4.0   # síla stoupavého proudu v jádru, m/s
var rough := 0.8  # síla poryvů uvnitř
var sigma := 0.05 # zeslabení světla na metr v nejhustším místě
var warm := 15.0  # teplota u hladiny moře

func _init(world: World) -> void:
	w = world
	_s = World.bin_file("cloud_shape_128.bin")
	base = w.weather.base
	thick = w.weather.thick
	th = 1.0 - w.cover
	flat = w.weather.get("kind", 0.0) > 0.5
	lift = w.weather.get("lift", 4.0)
	rough = w.weather.get("rough", 0.8)
	sigma = w.weather.dens
	warm = lerpf(27.0 if w.region.id == "dubaj" else 18.0, 1.0, w.winter)

## Prostorový šum z tvarové textury, souřadnice v násobcích její periody
func noise(x: float, y: float, z: float, ch: int) -> float:
	x = x * 128.0 - 0.5
	y = y * 128.0 - 0.5
	z = z * 128.0 - 0.5
	var xi := floori(x)
	var yi := floori(y)
	var zi := floori(z)
	var fx := x - xi
	var fy := y - yi
	var fz := z - zi
	var x0 := (xi & 127) * 4 + ch
	var x1 := (xi + 1 & 127) * 4 + ch
	var a := (zi & 127) * 65536
	var b := (zi + 1 & 127) * 65536
	var y0 := (yi & 127) * 512
	var y1 := (yi + 1 & 127) * 512
	var c0 := lerpf(lerpf(_s[a + y0 + x0], _s[a + y0 + x1], fx), lerpf(_s[a + y1 + x0], _s[a + y1 + x1], fx), fy)
	var c1 := lerpf(lerpf(_s[b + y0 + x0], _s[b + y0 + x1], fx), lerpf(_s[b + y1 + x0], _s[b + y1 + x1], fx), fy)
	return lerpf(c0, c1, fz) / 255.0

## Hustota mraku v bodě, 0 až 1
func density(p: Vector3) -> float:
	var h := (p.y - base) / thick
	if h <= 0.0 or h >= 1.0: return 0.0
	var x := p.x + w.cloud_off.x
	var z := p.z + w.cloud_off.y
	if flat:
		var k := smoothstep(th - 0.10, th + 0.24, w.weather_cov(p.x, p.z))
		if k <= 0.001: return 0.0
		var mid := noise(x / 1500.0 + 0.2, p.y / 1900.0, z / 1500.0 + 0.6, 1)
		var top := 0.16 + 0.52 * smoothstep(0.25, 0.75, noise(x / 7200.0, 700.0 / 7200.0, z / 7200.0, 1)) + 0.40 * mid + 0.16 * noise(x / 520.0 + 0.6, p.y / 560.0 + 0.1, z / 520.0 + 0.2, 2)
		var hh := h / maxf(top * k, 0.02)
		return clampf(smoothstep(0.0, 0.10, h) * (1.0 - hh) * 5.0, 0.0, 1.0) * (0.55 + 0.45 * mid) if hh < 1.0 else 0.0
	var w0 := noise(x / 1900.0 + 0.21, p.y / 1700.0, z / 1900.0 + 0.63, 1) - 0.5
	var w1 := noise(x / 1900.0 + 0.71, p.y / 1700.0 + 0.4, z / 1900.0 + 0.13, 1) - 0.5
	var sq := 900.0 * sqrt(h)
	var k := smoothstep(th - 0.10, th + 0.24, w.weather_cov(p.x + w0 * sq, p.z + w1 * sq) - 0.24 * pow(h, 1.3))
	if k <= 0.001: return 0.0
	var prof := smoothstep(0.0, 0.07, h) * (1.0 - smoothstep(0.75, 1.0, h))
	var sx := x / 3600.0
	var sy := p.y / 3000.0
	var sz := z / 3600.0
	var gba := noise(sx, sy, sz, 1) * 0.6 + noise(sx, sy, sz, 2) * 0.28 + noise(sx, sy, sz, 3) * 0.12
	var s2 := noise(x / 1150.0 + 0.37, p.y / 1000.0 + 0.37, z / 1150.0 + 0.37, 1) * 0.62 + noise(x / 610.0 + 0.11, p.y / 560.0, z / 610.0 + 0.7, 2) * 0.38
	var b := k * 1.35 - (1.0 - noise(sx, sy, sz, 0)) * 0.45 - (1.0 - gba) * 0.28 - (1.0 - s2) * (0.34 + 0.34 * h)
	var d := clampf(b * prof * 2.4, 0.0, 1.0)
	# průměrné okousání okrajů, které obraz kreslí jemným šumem
	return clampf((d - 0.22) / 0.78, 0.0, 1.0)

## Svislý proud vzduchu, m/s: pod mrakem a v jeho jádru vzhůru, v prstenci kolem něj dolů
func draft(p: Vector3) -> float:
	var h := (p.y - base) / thick
	if h <= -1.1 or h >= 1.15 or flat: return 0.0
	var c := w.weather_cov(p.x, p.z) - 0.10 * maxf(h, 0.0)
	var core := smoothstep(th + 0.02, th + 0.24, c)
	var ring := smoothstep(th - 0.24, th - 0.10, c) * (1.0 - smoothstep(th - 0.10, th + 0.02, c))
	if core <= 0.0 and ring <= 0.0: return 0.0
	var up := smoothstep(-1.1, 0.05, h) * (1.0 - smoothstep(0.72, 1.1, h))
	var side := smoothstep(-0.35, 0.15, h) * (1.0 - smoothstep(0.8, 1.15, h))
	var v := 0.55 + 0.9 * noise((p.x + w.cloud_off.x) / 900.0, p.y / 1300.0, (p.z + w.cloud_off.y) / 900.0, 1) if h > -0.2 else 1.0
	return lift * (core * up * v - 0.38 * ring * side)

## Poryv vázaný na místo, ne na čas: rychlejší letadlo ho projede rychleji
func gust(p: Vector3) -> Vector3:
	var a := p / 420.0
	var b := p / 150.0
	return Vector3(noise(a.x, a.y, a.z, 2) - 0.5, noise(a.x + 0.4, a.y, a.z + 0.2, 1) - 0.5, noise(a.x + 0.7, a.y + 0.3, a.z, 2) - 0.5) * 2.4 \
		+ Vector3(noise(b.x, b.y, b.z, 2) - 0.5, noise(b.x + 0.4, b.y, b.z + 0.2, 1) - 0.5, noise(b.x + 0.7, b.y + 0.3, b.z, 2) - 0.5) * 1.6

func temp(y: float) -> float: return warm - 0.0065 * maxf(w.region.real(y), 0.0)

## Optická tloušťka mraku mezi dvěma místy; nad 3 už není nic vidět
func between(a: Vector3, b: Vector3) -> float:
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	if absf(d.y) < 1.0:
		if a.y < base or a.y > base + thick: return 0.0
	else:
		var u := (base - a.y) / d.y
		var v := (base + thick - a.y) / d.y
		t0 = maxf(minf(u, v), 0.0)
		t1 = minf(maxf(u, v), 1.0)
	if t1 <= t0: return 0.0
	var l := d.length() * (t1 - t0)
	var n := clampi(int(l / 90.0), 3, 9)
	var s := 0.0
	for i in n: s += density(a + d * lerpf(t0, t1, (i + 0.5) / n))
	return s / n * l * sigma
