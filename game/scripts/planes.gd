class_name Planes
## Parametry letadel. Vzhled a rozměry pocházejí z index.json u modelů.

static var _idx := {}

const PLAYER := [
	{id = "p1", m = "zlin", tilt = 4.0, price = 0, vmax = 118.0, vstall = 27.0, accel = 10.5, gmax = 9.0, pitch = 1.75, roll = 4.6, yaw = 0.75, hp = 90.0, rof = 16.0, dmg = 3.0, bullet_v = 800.0, boost_t = 5.0, missiles = 2, flares = 5},
	{id = "p2", m = "trojan", tilt = 7.0, eye = Vector3(0, -0.16, 0.0), price = 5000, vmax = 150.0, vstall = 35.0, accel = 10.5, gmax = 8.5, pitch = 1.45, roll = 3.3, yaw = 0.6, hp = 125.0, rof = 26.0, dmg = 3.2, bullet_v = 850.0, boost_t = 6.0, missiles = 4, flares = 6},
	{id = "p3", m = "warhawk", tilt = 4.0, price = 11000, vmax = 164.0, vstall = 38.0, accel = 11.5, gmax = 8.5, pitch = 1.40, roll = 3.6, yaw = 0.55, hp = 145.0, rof = 30.0, dmg = 3.4, bullet_v = 880.0, boost_t = 7.0, missiles = 4, flares = 7},
	{id = "p4", m = "mb5", tilt = 5.0, price = 19000, vmax = 172.0, vstall = 41.0, accel = 12.0, gmax = 8.0, pitch = 1.25, roll = 3.0, yaw = 0.5, hp = 200.0, rof = 22.0, dmg = 6.5, bullet_v = 860.0, boost_t = 7.0, missiles = 6, bombs = 4, flares = 8, cannon = true},
	{id = "p5", m = "viper", tilt = 10.0, price = 32000, vmax = 225.0, vstall = 50.0, accel = 15.0, gmax = 9.0, pitch = 1.35, roll = 3.8, yaw = 0.45, hp = 175.0, rof = 28.0, dmg = 6.0, bullet_v = 980.0, boost_t = 9.0, missiles = 8, flares = 10, cannon = true, jet = true},
	{id = "p6", m = "rorys", tilt = 6.0, price = 0, vmax = 535.0, vstall = 46.0, accel = 62.0, gmax = 20.0, pitch = 1.65, roll = 4.4, yaw = 0.5, hp = 190.0, rof = 18.0, dmg = 11.5, bullet_v = 2600.0, boost_t = 12.0, boost_k = 1.15, missiles = 6, flares = 8, laser = true, jet = true, ring = true, gsuit = 3.0, cam = 0.76, cam_h = 0.36},
	{id = "p7", m = "vazka", tilt = 6.0, price = 0, vmax = 290.0, vstall = 24.0, accel = 46.0, gmax = 30.0, pitch = 2.8, roll = 5.6, yaw = 1.5, resp = 9.0, hp = 160.0, rof = 20.0, dmg = 8.0, bullet_v = 2600.0, boost_t = 8.0, boost_k = 1.0, missiles = 6, flares = 10, laser = true, jet = true, vector = true, gimbal = 9.0, gsuit = 4.5, cam = 0.62, cam_h = 0.29},
	{id = "p8", m = "f35", tilt = 7.0, price = 0, vmax = 330.0, vstall = 40.0, accel = 23.0, gmax = 17.0, pitch = 2.1, roll = 4.9, yaw = 0.7, resp = 7.0, hp = 190.0, rof = 38.0, dmg = 6.5, bullet_v = 1050.0, boost_t = 10.0, boost_k = 0.85, missiles = 10, bombs = 6, flares = 12, cannon = true, jet = true, stovl = true, gsuit = 2.0, cam = 0.66, cam_h = 0.29},
	{id = "p9", m = "ledna", tilt = 5.0, price = 0, vmax = 92.0, vstall = 22.0, accel = 8.2, gmax = 6.0, pitch = 1.25, roll = 2.4, yaw = 0.6, hp = 130.0, rof = 14.0, dmg = 3.0, bullet_v = 800.0, boost_t = 6.0, missiles = 0, flares = 4, plovaky = true, cam = 0.92, cam_h = 0.24},
]
const UPG := {
	engine = ["Motor", "Rychlost a zrychlení", [1000, 2500, 5000]],
	frame = ["Drak", "Odolnost a povolené přetížení", [1000, 2500, 5000]],
	guns = ["Zbraně", "Kadence a účinek", [1200, 3000, 6000]],
	pods = ["Výzbroj", "Rakety, světlice a zaměřování", [1200, 3000, 6000]],
}
const PAINTS := [["Původní", Color.WHITE, 0.0], ["Rudá", Color(0.55, 0.02, 0.02), 0.85], ["Ocelová modř", Color(0.05, 0.13, 0.30), 0.85], ["Tmavá", Color(0.035, 0.04, 0.045), 0.9], ["Žlutá", Color(0.75, 0.42, 0.01), 0.85], ["Bílá", Color(0.78, 0.79, 0.80), 0.8], ["Lesní zeleň", Color(0.06, 0.12, 0.045), 0.85]]

static func index(dir: String) -> Array:
	if not _idx.has(dir):
		var p := "res://models/%s/index.json" % dir
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else []
		if j is Dictionary: j = j.get("models", j.values())
		_idx[dir] = j
	return _idx[dir]

static func info(dir: String, id: String) -> Dictionary:
	for e: Dictionary in index(dir):
		if e.id == id: return e
	if ResourceLoader.exists("res://models/%s/%s.glb" % [dir, id]): return {id = id, file = id + ".glb"}
	return {}

static func base(id: String) -> Dictionary:
	for p: Dictionary in PLAYER:
		if p.id == id: return p
	return PLAYER[0]

static func _path(dir: String, e: Dictionary, key := "file") -> String:
	var f: String = str(e.get(key, ""))
	return f if f.begins_with("res://") else "res://models/%s/%s" % [dir, f.get_file()]

static func stats(id: String, upg: Dictionary) -> Dictionary:
	var s: Dictionary = base(id).duplicate()
	var e := info("aircraft", s.m)
	s.name = e.get("name", id)
	s.about = e.get("description", "")
	s.model = _path("aircraft", e)
	s.length = float(e.get("length", 9.0))
	s.span = float(e.get("wingspan", e.get("span", 10.0)))
	s.radius = maxf(s.length, s.span) * 0.42
	var en: int = upg.get("engine", 0)
	var fr: int = upg.get("frame", 0)
	var gu: int = upg.get("guns", 0)
	var po: int = upg.get("pods", 0)
	s.vmax *= 1.0 + 0.045 * en
	s.accel *= 1.0 + 0.08 * en
	s.boost_t *= 1.0 + 0.15 * en
	s.hp *= 1.0 + 0.18 * fr
	s.gmax += 0.4 * fr
	s.rof *= 1.0 + 0.10 * gu
	s.dmg *= 1.0 + 0.12 * gu
	s.heat = 0.20 - 0.04 * gu
	s.missiles += po * 2
	if s.has("bombs"): s.bombs += po
	s.flares += po * 2
	s.lock_time = 1.6 - 0.25 * po
	s.lock_range = 2400.0 + 300.0 * po
	return s

## Rychlost, se kterou letoun začíná ve vzduchu
static func cruise(s: Dictionary) -> float: return minf(float(s.vmax) * 0.72, 250.0)

static func apply_paint(a: Aircraft, id: String, i := -1) -> void:
	paint_mats(a.mats, Game.save.paint.get(id, 0) if i < 0 else i)

static func paint_mats(mats: Array[ShaderMaterial], i: int) -> void:
	for m in mats:
		if m.resource_name.contains("glass"): continue
		m.set_shader_parameter("paint", PAINTS[i][1])
		m.set_shader_parameter("paint_mix", PAINTS[i][2])

const ENEMY := {
	"scout": {id = "e1", vmax = 118.0, vstall = 32.0, accel = 9.0, gmax = 6.5, pitch = 1.15, roll = 2.6, yaw = 0.5, hp = 42.0, rof = 9.0, dmg = 1.6, bullet_v = 780.0, boost_t = 5.0, flares = 0, missiles = 0, worth = 200},
	"fighter": {id = "e2", vmax = 140.0, vstall = 36.0, accel = 10.0, gmax = 7.0, pitch = 1.25, roll = 2.9, yaw = 0.5, hp = 60.0, rof = 12.0, dmg = 1.9, bullet_v = 820.0, boost_t = 6.0, flares = 1, missiles = 0, worth = 300},
	"ace": {id = "e3", vmax = 172.0, vstall = 40.0, accel = 12.0, gmax = 7.8, pitch = 1.35, roll = 3.2, yaw = 0.5, hp = 95.0, rof = 14.0, dmg = 2.3, bullet_v = 860.0, boost_t = 7.0, flares = 2, missiles = 2, worth = 600},
	"drone": {id = "drone", vmax = 128.0, vstall = 28.0, accel = 11.0, gmax = 8.5, pitch = 1.6, roll = 3.4, yaw = 0.6, hp = 26.0, rof = 7.0, dmg = 1.5, bullet_v = 780.0, boost_t = 4.0, flares = 0, missiles = 0, worth = 150},
}

static func enemy(t: String) -> Dictionary:
	var s: Dictionary = ENEMY[t].duplicate()
	var e := info("enemies", s.id)
	s.name = e.get("name", t)
	s.model = _path("enemies", e, "file")
	s.length = float(e.get("length", 9.0))
	s.span = float(e.get("wingspan", e.get("span", 10.0)))
	s.radius = maxf(maxf(s.length, s.span) * 0.5, 4.5)
	return s

const CAP := {
	"bomber": {id = "bomber", kind = "bomber", hp = 420.0, speed = 82.0, worth = 900},
	"transport": {id = "bomber", kind = "transport", hp = 520.0, speed = 76.0, worth = 0, mat = {paint = Color(0.72, 0.73, 0.74), paint_mix = 0.75}},
	"airship": {id = "airship", kind = "airship", hp = 3000.0, speed = 24.0, worth = 5000, part_hp = 230.0},
}
static func capital(t: String) -> Dictionary:
	var s: Dictionary = CAP[t].duplicate()
	var e := info("enemies", s.id)
	s.name = "Dopravní letoun" if t == "transport" else str(e.get("name", t))
	s.model = _path("enemies", e, "file")
	var L := float(e.get("length", 20.0 if t != "airship" else 180.0))
	var S := float(e.get("wingspan", e.get("span", 28.0 if t != "airship" else 44.0)))
	var H := float(e.get("height", 5.0 if t != "airship" else 44.0))
	s.half = Vector3(S * 0.5, maxf(H * 0.5, 1.8), L * 0.5)
	s.radius = maxf(L, S) * 0.52
	return s
