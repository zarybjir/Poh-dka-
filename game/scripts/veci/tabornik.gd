class_name Tabornik
extends Vec
## Vysvobozený host u prostřeného stolu. Kdo ji osloví, s tím půjde; ta, která šla dosud, se vrátí ke stolu.
var rig: Rig
func setup() -> void: rig = Rig.new(p.kdo); add_child(rig); m = rig; reach = .3; rig.scale = Vector3.ONE * Pruvodce.MER.get(p.kdo, 1.0); rig.rotation.y = atan2(float(p.ohen[0]) - position.x, float(p.ohen[1]) - position.z); rig.pose = "sedi"
func tu() -> bool: return p.kdo in L.volni() and not (is_instance_valid(L.pruvodce) and L.pruvodce.druh == p.kdo)
func tick(_dt: float) -> void:
	var o := tu(); if o != visible: visible = o; enabled = o; if L.time > 1.0: L.burst(global_position + Vector3.UP * .6, Color(1, .95, .8), 12, "prach")
	if o: rig.pose = "jasa" if near(2.2) else "sedi"
func can_use(q: Hrac) -> bool: return tu() and q.held == null
func use(_q: Hrac) -> void: Pruvodce.prijmi(L, p.kdo, global_position); Zvuk.play("spravne", 1.2); L.burst(global_position + Vector3.UP, Color(1, .9, .5), 16, "hvezda"); L.jiskra_say("osl_host", true)
