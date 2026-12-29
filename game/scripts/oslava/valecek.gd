class_name Valecek
extends Vec
## Váleček na těsto se kutálí sem a tam po patře dortu. Dá se přeskočit, dotek dítě jen odhodí. body = [[x, z]] je druhý konec dráhy, rychlost.
var _a := Vector3.ZERO
var _b := Vector3.ZERO
var _x := 0.0
var _w := 0.0
func setup() -> void:
	m = Node3D.new(); add_child(m); model("valecek", false, m); _a = global_position; _b = Vector3(p.body[0][0], _a.y, p.body[0][1]); var d := (_b - _a).normalized(); m.rotation.y = atan2(d.x, d.z); _x = p.get("faze", 0.0) * _a.distance_to(_b)
func tick(dt: float) -> void:
	var l := _a.distance_to(_b); _w -= dt; if _w > 0.0: return
	var v: float = p.get("rychlost", 2.6) * Hra.diff(.7, 1.0, 1.25); var s: float = signf(p.get("_s", 1.0)); _x += v * dt * s; if _x > l or _x < 0.0: _x = clampf(_x, 0.0, l); p["_s"] = -s; _w = .7; Zvuk.play("bedna_dopad", 1.2, -14, global_position)
	global_position = _a.lerp(_b, _x / l) + Vector3.UP * .44; (m.get_child(0) as Node3D).rotation.x = _x / .44; if near(6.0): Zvuk.loop("balvan", .12)
	for h in L.hraci:
		var q := m.global_transform.affine_inverse() * h.global_position; if absf(q.x) < 1.3 and absf(q.z) < .62 and q.y < .30 and not h.dead and h.inv <= 0.0:
			h.inv = 1.0; h.velocity = (_b - _a).normalized() * s * 5.0 + Vector3.UP * 6.0; h._busy = .25; Zvuk.play("skok_houba", .9); L.burst(h.global_position + Vector3.UP * .4, Color(1, .95, .85), 12, "prach"); Game.rumble(.3, .3, .15)
