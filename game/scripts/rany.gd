class_name Rany
extends RefCounted
## Poškození krajiny: krátery a spáleniště. Seznam zásahů a mřížka, která říká, co na kterém místě leží.
## Stejný tvar počítá grafika (rany.gdshaderinc) i procesor, takže nárazy a přistání odpovídají tomu, co je vidět.

const MAX := 255
const G := 384        # buněk na stranu oblasti
const CELL := 64.0
const PER := 8        # zásahů na buňku
const DOSAH := 3.2    # kam až sahá spálená zem a polámané stromy, v poloměrech kráteru
const VAL := 1.9      # kde končí vyvýšený okraj

var x := PackedFloat32Array()
var z := PackedFloat32Array()
var r := PackedFloat32Array()
var hl := PackedFloat32Array()   # hloubka: 1 hlína, méně skála, 0 jen spáleniště
var sem := PackedFloat32Array()  # natočení nepravidelností
var cas := PackedFloat32Array()  # kdy zásah vznikl, v čase záznamu
var ziv := PackedByteArray()
var poradi: Array[int] = []      # od nejstaršího
var any := false
var t_mapa: ImageTexture
var t_seznam: ImageTexture
var grid := PackedByteArray()
var _list := PackedFloat32Array()
var _dirty := false
var world: World
const KDE := ["terrain.gdshader", "stena.gdshader", "ground.gdshader", "tree_imp.gdshader", "tree_mesh.gdshader"]
var _do := INF                   # přehrávání: později vzniklé zásahy se neukazují

func _init() -> void:
	x.resize(MAX); z.resize(MAX); r.resize(MAX); hl.resize(MAX); sem.resize(MAX); cas.resize(MAX)
	ziv.resize(MAX)
	grid.resize(G * G * PER)
	_list.resize(256 * 2 * 4)

## Předá poškození materiálu, který ho umí kreslit
func use(m: ShaderMaterial) -> void:
	if t_mapa == null or m.shader == null or not m.shader.resource_path.get_file() in KDE: return
	m.set_shader_parameter("t_rany", t_mapa)
	m.set_shader_parameter("t_rany_s", t_seznam)
	m.set_shader_parameter("rany_on", any)

func clear() -> void:
	if poradi.is_empty(): return
	poradi.clear()
	ziv.fill(0)
	_do = INF
	_build()

## Přidá zásah a vrátí jeho číslo. Nový zásah do středu staršího ho jen o něco zvětší.
func add(px: float, pz: float, rad: float, hloubka: float, seed_: float, t := 0.0) -> int:
	if maxf(absf(px), absf(pz)) > 11400.0: return -1
	rad = clampf(rad, 1.0, 26.0)
	for i in poradi:
		var d := Vector2(px - x[i], pz - z[i]).length()
		if d < maxf(r[i], rad) * 0.55 and r[i] > rad * 0.6:
			var n := minf(maxf(r[i], rad) * 1.08, 26.0)
			if n - r[i] < 0.05: return i
			_take(i)
			r[i] = n
			hl[i] = maxf(hl[i], hloubka)
			_put(i)
			_dirty = true
			return i
	var k := -1
	if poradi.size() < MAX: k = ziv.find(0)
	else:
		k = poradi[0]
		_drop(k)
	x[k] = px; z[k] = pz; r[k] = rad; hl[k] = hloubka; sem[k] = seed_; cas[k] = t
	ziv[k] = 1
	poradi.append(k)
	_put(k)
	any = true
	_dirty = true
	return k

func _cells(i: int) -> Rect2i:
	var d := r[i] * DOSAH
	var a := Vector2i(int((x[i] - d) / CELL + G * 0.5), int((z[i] - d) / CELL + G * 0.5))
	var b := Vector2i(int((x[i] + d) / CELL + G * 0.5), int((z[i] + d) / CELL + G * 0.5))
	return Rect2i(a, b - a + Vector2i.ONE).intersection(Rect2i(0, 0, G, G))

func _put(i: int) -> void:
	var q := _cells(i)
	for cz in range(q.position.y, q.end.y):
		for cx in range(q.position.x, q.end.x):
			var o := (cz * G + cx) * PER
			var n := 0
			while n < PER and grid[o + n] != 0: n += 1
			if n == PER:
				# plná buňka: nejstarší zásah zmizí celý, půlka kráteru by byla vidět
				var old := -1
				for p in poradi:
					if grid.slice(o, o + PER).has(p + 1):
						old = p
						break
				_drop(old)
				n = 0
				while n < PER and grid[o + n] != 0: n += 1
			grid[o + n] = i + 1

func _take(i: int) -> void:
	var q := _cells(i)
	for cz in range(q.position.y, q.end.y):
		for cx in range(q.position.x, q.end.x):
			var o := (cz * G + cx) * PER
			var w := 0
			for n in PER:
				var v := grid[o + n]
				if v != i + 1 and v != 0:
					grid[o + w] = v
					w += 1
			while w < PER:
				grid[o + w] = 0
				w += 1

func _drop(i: int) -> void:
	if i < 0: return
	_take(i)
	ziv[i] = 0
	poradi.erase(i)

func _build() -> void:
	grid.fill(0)
	any = false
	for i in poradi.duplicate():
		if cas[i] > _do: continue
		_put(i)
		any = true
	_dirty = true
	flush()

## Přehrávání záznamu: ukáže jen zásahy, které v čase t už existovaly. INF = všechny.
func until(t: float) -> void:
	if t == _do: return
	var a := 0
	var b := 0
	for i in poradi:
		if cas[i] <= _do: a += 1
		if cas[i] <= t: b += 1
	_do = t
	if a != b: _build()

## Pošle změny do grafické paměti, nejvýš jednou za snímek
func flush() -> void:
	if not _dirty or DisplayServer.get_name() == "headless": return
	_dirty = false
	for i in MAX:
		var o := (i + 1) * 4
		_list[o] = x[i]; _list[o + 1] = z[i]; _list[o + 2] = r[i]; _list[o + 3] = hl[i]
		_list[o + 1024] = sem[i]
	var m := Image.create_from_data(G * 2, G, false, Image.FORMAT_RGBA8, grid)
	var s := Image.create_from_data(256, 2, false, Image.FORMAT_RGBAF, _list.to_byte_array())
	if t_mapa == null:
		t_mapa = ImageTexture.create_from_image(m)
		t_seznam = ImageTexture.create_from_image(s)
	else:
		t_mapa.update(m)
		t_seznam.update(s)
	for q in world.mats: use(q)

## Jak daleko je nejbližší zásah, v jeho poloměrech; 9 = žádný v dosahu
func odstup(px: float, pz: float) -> float:
	var cx := int(px / CELL + G * 0.5)
	var cz := int(pz / CELL + G * 0.5)
	var q := 9.0
	if cx < 0 or cz < 0 or cx >= G or cz >= G: return q
	for n in PER:
		var i := grid[(cz * G + cx) * PER + n] - 1
		if i < 0: break
		q = minf(q, Vector2(px - x[i], pz - z[i]).length() / r[i])
	return q

static func _okraj(a: float, s: float) -> float: return 1.0 + 0.11 * sin(a * 3.0 + s) + 0.06 * sin(a * 7.0 + s * 2.3)

## O kolik metrů se v místě změnila výška země
func height(px: float, pz: float) -> float:
	var cx := int(px / CELL + G * 0.5)
	var cz := int(pz / CELL + G * 0.5)
	if cx < 0 or cz < 0 or cx >= G or cz >= G: return 0.0
	var o := (cz * G + cx) * PER
	var h := 0.0
	for n in PER:
		var i := grid[o + n] - 1
		if i < 0: break
		if hl[i] <= 0.0: continue
		var dx := px - x[i]
		var dz := pz - z[i]
		var q := sqrt(dx * dx + dz * dz) / r[i]
		if q > VAL * 1.2: continue
		q /= _okraj(atan2(dz, dx), sem[i])
		var k := r[i] * hl[i]
		if q < 1.0: h += k * (-0.30 + 0.37 * q * q)
		elif q < VAL: h += k * 0.07 * pow(1.0 - (q - 1.0) / (VAL - 1.0), 2.0)
	return maxf(h, -7.0)
