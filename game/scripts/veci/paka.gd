class_name Paka
extends Vec
## Páka. druh: "prepinac" (výchozí), "jednou", cas = sekundy, po kterých se vrátí.
var v := false
var _tl := 0.0
func setup() -> void: m = model("paka"); reach = .3; solid(Vector3(.5, .8, .4), Vector3(0, .4, 0)); v = p.get("stav", false); if v: flag.call_deferred(true)
func can_use(_q: Hrac) -> bool: return not (p.get("druh", "") == "jednou" and v)
func use(_q: Hrac) -> void:
	if p.get("reset", false):
		Zvuk.play("paka"); v = true; _tl = .5; for q in L.things: if q is Bedna and not q.moving and q.global_position.distance_to(global_position) < p.get("dosah", 16.0) and q.global_position.distance_to(q.home) > .1: q.go_home()
		return
	v = not v; flag(v); Zvuk.play("paka"); Game.rumble(.2, .1, .1)
	if v and p.has("cas"): _tl = p.cas * Hra.diff(1.6, 1.15, 1.0)
func tick(dt: float) -> void:
	var r := part("rameno")
	if r: r.rotation.z = lerp_angle(r.rotation.z, -.7 if v else .7, .2)
	if _tl > 0:
		_tl -= dt
		if fmod(_tl, 1.0) < dt: Zvuk.play("menu_pohyb", 1.4, -6)
		if _tl <= 0: v = false; flag(false); Zvuk.play("paka", .8)
