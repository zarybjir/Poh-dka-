class_name Visici
extends Vec
## Kamarád visící na nitkách. Objeví se, až platí kdyz. Každé mávnutí přestřihne jednu nitku.
var rig: Rig
var nit: Nitky
var koho := ""
var done := false
var _y := 13.0
var _tu := false
func setup() -> void: koho = L.jini()[int(p.get("kolikaty", 0))]; enabled = false; reach = .5
func paintable() -> bool: return _tu and not done
func painted(_q: Hrac) -> void:
	nit.strihni(1); rig.play("au", .4); Zvuk.play("spravne")
	if nit.drzi() == 0: done = true; _pad()
func _pad() -> void:
	L.scena(global_position + Vector3.UP * .5); var tw := create_tween(); tw.tween_property(self, "_y", 0.0, L.dl(.3)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); rig.pose = "pad"; await tw.finished; rig.squash(-.45); Zvuk.play("dopad"); L.dust(global_position, 8); rig.pose = "stoj"; await L.cekej(.6); rig.pose = "jasa"; L.fountain(global_position + Vector3.UP); Zvuk.play("vyreseno"); await L.cekej(1.1); rig.pose = "stoj"
	L.herci[koho] = rig; for k in p.vety: await L.rekni(k.replace("*", koho))
	flag(); L.konec_sceny(); solid(Vector3(.6, 1, .6), Vector3(0, .5, 0)); rig.pose = "stoj"
func tick(dt: float) -> void:
	if not _tu:
		if on(): _tu = true; enabled = true; rig = Rig.new(koho); add_child(rig); Mats.pruhledna(rig); m = rig; rig.pose = "nitky"; nit = Nitky.na(self, rig, 3); rig.rotation.y = -.785; Zvuk.play("nitka", .6)
		else: return
	if not done: _y = move_toward(_y, 1.05 + sin(t * 1.7) * .12, dt * 5.0); rig.rotation.z = sin(t * 1.3) * .12
	rig.position.y = _y
	if done: rig.rotation.z = lerpf(rig.rotation.z, 0, .2); var d := pl().global_position - global_position; rig.rotation.y = lerp_angle(rig.rotation.y, atan2(d.x, d.z), .1)
