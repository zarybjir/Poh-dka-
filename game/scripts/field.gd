class_name Field
extends RefCounted
## Místo k přistání: dráha letiště nebo paluba letadlové lodi. Směr dir míří po směru přistání.

var name := ""
var deck := false
var pos := Vector3.ZERO # střed dráhy ve výšce povrchu
var dir := Vector3.FORWARD
var right := Vector3.RIGHT
var length := 850.0
var width := 24.0
var ship := Transform3D.IDENTITY
var poly := PackedVector2Array() # obrys paluby v osách lodi
var tower: Array = []            # [x, z, poloměr, výška]
var wires: Array = []
var cat: Array[Dictionary] = []  # katapulty: pos, dir, len
var lens := Vector3.INF
var reg: Region
var bend := 0.0  # odklon údolí, kterým se přilétá, od osy dráhy
var slope := 3.5 # úhel sestupu; nad vyšším terénem strmější

## Kde kotví loď: x, z, kurz přídě
const SHIPS := {"newyork": [-3000.0, 3600.0, 20.0], "dubaj": [300.0, -5700.0, 208.0], "geiranger": [-1200.0, -6000.0, 187.0]}

static func all(r: Region) -> Array[Field]:
	var o: Array[Field] = []
	if r.meta.has("airfield"):
		var a: Dictionary = r.meta.airfield
		var f := Field.new()
		f.reg = r
		f.name = a.name
		f.length = float(a.length)
		var h := deg_to_rad(float(a.heading))
		f._orient(Vector3(a.x, r.ground(a.x, a.z) + 0.18, a.z), Vector3(sin(h), 0, -cos(h)))
		var p0: Array = f._way()
		var there := f.dir
		f._orient(f.pos, -f.dir)
		var p1: Array = f._way()
		if p0[0] <= p1[0] + 0.5:
			f._orient(f.pos, there)
			p1 = p0
		f.bend = p1[1]
		f.slope = clampf(p1[2], 3.5, 6.5)
		if Game.args.has("stopa"): print("dráha ", f.name, " odklon ", int(rad_to_deg(f.bend)), " sestup ", snappedf(p1[2], 0.1))
		o.append(f)
	if SHIPS.has(r.id) and ResourceLoader.exists("res://models/env/carrier.glb"): o.append(carrier(r))
	return o

static func carrier(r: Region) -> Field:
	var f := Field.new()
	f.reg = r
	f.deck = true
	f.name = "Letadlová loď"
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://models/env/carrier.json"))
	var s: Array = SHIPS[r.id]
	var wy := r.water_level(s[0], s[1]) if r.is_water(s[0], s[1]) else 0.0
	f.ship = Transform3D(Basis(Vector3.UP, -deg_to_rad(s[2])), Vector3(s[0], wy, s[1]))
	var h := deg_to_rad(float(j.strip.heading))
	f.length = float(j.strip.length)
	f.width = float(j.strip.width)
	f._orient(f.ship * Vector3(j.strip.x, j.deck_y, j.strip.z), f.ship.basis * Vector3(sin(h), 0, -cos(h)))
	for p: Array in j.deck_poly: f.poly.append(Vector2(p[0], p[1]))
	f.tower = j.get("tower", [])
	f.wires = j.wires
	for c: Dictionary in j.cat:
		var a := deg_to_rad(float(c.heading))
		f.cat.append({pos = f.ship * Vector3(c.x, j.deck_y, c.z), dir = f.ship.basis * Vector3(sin(a), 0, -cos(a)), len = float(c.length)})
	if j.has("lens"): f.lens = f.ship * Vector3(j.lens[0], j.lens[1], j.lens[2])
	return f

## Nejvolnější přílet: [známka, odklon od osy, úhel překážek v ose]
func _way() -> Array:
	var best := [1e9, 0.0, 0.0]
	var axis := 0.0
	for a: float in [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0]:
		var d := dir.rotated(Vector3.UP, deg_to_rad(a))
		var m := 0.0
		for i in range(1, 32):
			var q := pos - dir * (length * 0.5 - aim() + FINAL) - d * i * 100.0
			m = maxf(m, rad_to_deg(atan((reg.obstacle(q.x, q.z) - pos.y + 35.0) / (i * 100.0 + FINAL))))
		if m + absf(a) * 0.15 < best[0]: best = [m + absf(a) * 0.15, deg_to_rad(a), 0.0]
	for i in range(6, 60):
		# na přímém úseku i koruny stromů a rezerva
		var d := i * 40.0
		var q := pos - dir * (length * 0.5 - aim() + minf(d, FINAL)) - dir.rotated(Vector3.UP, best[1]) * maxf(d - FINAL, 0.0)
		axis = maxf(axis, rad_to_deg(atan((reg.obstacle(q.x, q.z) - pos.y + reg.mask(q.x, q.z).r * 17.0 + 5.0 + d * 0.012) / d)))
	best[2] = maxf(axis, 0.0)
	return best

const FINAL := 1100.0 # přímý úsek před bodem dotyku

## Bod na příletu ve vzdálenosti d od bodu dotyku; za přímým úsekem se stáčí do volného údolí
func path(d: float) -> Vector3:
	var p := pos + dir * (aim() - length * 0.5 - minf(d, FINAL))
	if d > FINAL: p -= dir.rotated(Vector3.UP, bend) * (d - FINAL)
	p.y = pos.y + maxf(d, 0.0) * tan(deg_to_rad(slope))
	return p

func _orient(p: Vector3, d: Vector3) -> void:
	pos = p
	dir = d.normalized()
	right = dir.cross(Vector3.UP).normalized()

## x = metry od začátku dráhy, y = výška nad povrchem, z = odchylka od osy (+ vpravo)
func local(p: Vector3) -> Vector3:
	var d := p - pos
	return Vector3(d.dot(dir) + length * 0.5, p.y - height(p), d.dot(right))

func height(p: Vector3) -> float: return pos.y if deck else reg.ground(p.x, p.z) + 0.18

## Je bod nad pojízdnou plochou?
func over(p: Vector3, margin := 0.0) -> bool:
	if deck:
		var q := ship.affine_inverse() * p
		return Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), poly)
	var l := local(p)
	return l.x > -20.0 - margin and l.x < length + 20.0 + margin and absf(l.z) < width * 0.5 + 9.0 + margin

## Náraz do trupu nebo nástavby lodi
func blocks(p: Vector3) -> bool:
	if not deck: return false
	var q := ship.affine_inverse() * p
	if absf(q.x) > 60.0 or absf(q.z) > 170.0 or q.y > 70.0: return false
	if q.y < pos.y - ship.origin.y - 0.6 and Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), poly): return true
	for t: Array in tower:
		if q.y < float(t[3]) and Vector2(q.x - t[0], q.z - t[1]).length() < float(t[2]): return true
	return false

## Bod dotyku a sestupová rovina
func aim() -> float: return float(wires[0]) + 12.0 if deck and not wires.is_empty() else 130.0
func glide(p: Vector3) -> float: # úhel, pod kterým je letoun vidět od bodu dotyku
	var l := local(p)
	return rad_to_deg(atan2(p.y - pos.y, maxf(aim() - l.x, 1.0)))

func start(i := 0) -> Array: # místo pro vzlet: poloha a směr
	if deck: return [cat[i % cat.size()].pos, cat[i % cat.size()].dir]
	return [pos - dir * (length * 0.5 - 18.0 - 26.0 * (i / 2)) + right * (0.0 if i == 0 else 7.0) , dir]
