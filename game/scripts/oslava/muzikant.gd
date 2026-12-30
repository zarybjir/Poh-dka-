class_name Muzikant
extends Vec
## Perníček z oslavní kapely (závěr 1-2). Vypravěč ho pověsí na nitky, každé mávnutí jednu přestřihne. Volný muzikant hned hraje svůj hlas.
## p.nastroj = buben, trubka, housle; p.hlas = 0 rytmus, 1 basa, 2 melodie.
var rig: Rig
var nit: Nitky
var ka: Kapela
var visi := false
var volny := false
var _n: Node3D
var _y := 0.0
var _s := 1.0
func setup() -> void:
	reach = .5; rig = Rig.new("pernicek"); add_child(rig); rig.scale = Vector3.ONE * 1.25; rig.rotation.y = -.785; m = rig; _n = Mats.model(p.nastroj, true); rig.add_child(_n); _n.position = {"buben": Vector3(0, .30, .36), "trubka": Vector3(0, .80, .42)}.get(p.nastroj, Vector3(0, .50, .36)); _s = .68 if p.nastroj == "buben" else .95; _n.scale = Vector3.ONE * _s; rig.pose = "stoj"
func paintable() -> bool: return visi
func vodit() -> Dictionary: return {"v": self, "u": "stetec", "tx": "přestřihnout"}
## Nitky ho vytáhnou do vzduchu.
func poves() -> void: visi = true; nit = Nitky.na(self, rig, Hra.diff(2, 2, 3)); rig.pose = "nitky"; Zvuk.play("nitka", .6)
func painted(_q: Hrac) -> void:
	nit.strihni(1); rig.play("au", .4); Zvuk.play("spravne")
	if nit.drzi() > 0: return
	visi = false; volny = true; rig.pose = "pad"; var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_property(self, "_y", 0.0, .3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); await tw.finished
	rig.squash(-.45); Zvuk.play("dopad"); L.dust(global_position, 8); L.burst(global_position + Vector3.UP, Color(1, .85, .4), 18, "hvezda"); L.malba.splash(global_position, 5.0); rig.pose = "stoj"; solid(Vector3(.6, 1, .6), Vector3(0, .5, 0)); flag(); ka.uvolnen()
## Tón zahraje celé tělo.
func hraj() -> void: rig.squash(.16); var tw := _n.create_tween(); tw.tween_property(_n, "scale", Vector3.ONE * _s * 1.18, .06); tw.tween_property(_n, "scale", Vector3.ONE * _s, .16); if randf() < .5: L.burst(_n.global_position + Vector3.UP * .4, Color.from_hsv(randf(), .55, 1), 2, "hvezda")
func tick(dt: float) -> void:
	if visi: _y = move_toward(_y, .95 + sin(t * 1.7) * .1, dt * 3.0); rig.rotation.z = sin(t * 1.3) * .12
	else:
		rig.rotation.z = lerpf(rig.rotation.z, 0.0, .2); if volny: var d := pl().global_position - global_position; rig.rotation.y = lerp_angle(rig.rotation.y, atan2(d.x, d.z) if d.length() < 7.0 else -.785, .06)
	rig.position.y = _y
