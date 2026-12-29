class_name SvickaNaDort
extends Vec
## Svíčka na dortu. b = barva (r, o, y, g, b, p). Když platí kdyz, zapálí se mávnutím štětce nebo dotykem. Jakmile hoří všechny, zapne příznak „svicky“.
var hori := false
var _pl: Node3D
var _z := 0.0
func _bar() -> Color: return Hra.c(p.b)
func setup() -> void:
	m = model("svicka", true); m.scale = Vector3.ONE * float(p.get("mer", 1.5)); reach = .3; Mats.tint(part("vosk"), _bar()); _pl = part("plamen"); _pl.scale = Vector3.ONE * .001; Mats.glow(_pl, 1.2); solid(Vector3(.34, 1.4, .34), Vector3(0, .7, 0))
func paintable() -> bool: return not hori and on()
func painted(_q: Hrac) -> void: zapal()
func tick(dt: float) -> void:
	if hori: _pl.scale = Vector3(1.0 + .06 * sin(t * 11.0), 1.0 + .10 * sin(t * 8.0), 1.0 + .06 * sin(t * 13.0)); return
	if not on(): return
	_z -= dt; if _z <= 0.0: _z = .9; L.burst(global_position + Vector3.UP * 1.6 * m.scale.y, _bar().lightened(.3), 3, "hvezda")
	if near(1.1, 1.8): zapal()
func zapal() -> void:
	if hori: return
	hori = true; _pl.scale = Vector3.ONE * .1; create_tween().tween_property(_pl, "scale", Vector3.ONE, .4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); var h := 1.6 * m.scale.y; L.burst(global_position + Vector3.UP * h, _bar(), 34, "hvezda"); L.malba.splash(global_position, 9.0); pop(1.6); Zvuk.play("ohen", 1.6, -4)
	var v := L.things.filter(func(q): return is_instance_valid(q) and q is SvickaNaDort); var n := v.filter(func(q): return q.hori).size(); Zvuk.play("zvonek_%d" % mini(6, n), 1.0); Game.rumble(.3, .4, .2)
	if not Game.mobil: var l := OmniLight3D.new(); l.light_color = Color(1, .74, .4).lerp(_bar(), .25); l.light_energy = 1.4; l.omni_range = 4.0; l.position.y = h; add_child(l)
	if n == v.size(): L.set_flag("svicky", true)
