class_name SvickaNaDort
extends Vec
## Svíčka na vršku dortu. Je tu jen ta, kterou děti našly (k). Když platí kdyz, zapálí se mávnutím štětce nebo dotykem.
var hori := false
var _pl: Node3D
var _z := 0.0
func ma() -> bool: return Barvicka.mam(p.k)
func setup() -> void:
	m = model("svicka", true); m.scale = Vector3.ONE * 2.2; reach = .3; var c := Barvicka.barva(p.k); Mats.tint(part("vosk"), c); _pl = part("plamen"); _pl.scale = Vector3.ONE * .001; Mats.glow(_pl, 1.2); solid(Vector3(.6, 2.0, .6), Vector3(0, 1.0, 0)); visible = ma(); if not visible: for q in get_children(): if q is AnimatableBody3D: q.collision_layer = 0
func paintable() -> bool: return ma() and not hori and on()
func painted(_q: Hrac) -> void: zapal()
func tick(_dt: float) -> void:
	if hori: _pl.scale = Vector3(1.0 + .06 * sin(t * 11.0), 1.0 + .10 * sin(t * 8.0), 1.0 + .06 * sin(t * 13.0)); return
	if not ma() or not on(): return
	_z -= _dt; if _z <= 0.0: _z = .9; L.burst(global_position + Vector3.UP * 3.4, Barvicka.barva(p.k).lightened(.3), 3, "hvezda")
	if near(1.0, 1.6): zapal()
func zapal() -> void:
	if hori: return
	hori = true; _pl.scale = Vector3.ONE * .1; create_tween().tween_property(_pl, "scale", Vector3.ONE, .4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); var c := Barvicka.barva(p.k); L.burst(global_position + Vector3.UP * 3.4, c, 34, "hvezda"); L.malba.splash(global_position, 9.0); pop(1.6); Zvuk.play("ohen", 1.6, -4)
	var n := L.things.filter(func(q): return q is SvickaNaDort and q.hori).size(); Zvuk.play("zvonek_%d" % mini(6, n), 1.0 if n < 7 else 1.0 + .12 * (n - 6)); Game.rumble(.3, .4, .2); var l := OmniLight3D.new(); l.light_color = Color(1, .74, .4).lerp(c, .25); l.light_energy = 1.7; l.omni_range = 5.0; l.position.y = 3.4; if not Game.mobil: add_child(l)
	if L.things.filter(func(q): return q is SvickaNaDort and q.ma()).all(func(q): return q.hori): L.set_flag("svicky", true)
