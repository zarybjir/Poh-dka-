class_name Permonicek
extends Vec
## Permoníček se zhasnutou lampičkou. Ve tmě jsou vidět jen jeho oči. Po mávnutí se lampička rozsvítí.
var rig: Rig
var sviti := false
var _oci := []
var _z := randf() * 5.0
func setup() -> void:
	reach = .55; rig = Rig.new("permonik"); add_child(rig); rig.scale = Vector3.ONE * .85; rig.rotation.y = -.785; rig.pose = "smutny"; m = rig; Mats.flash(rig, Color(.03, .03, .08, .86))
	for s in [-1, 1]: var o := MeshInstance3D.new(); var k := SphereMesh.new(); k.radius = .075; k.height = .15; k.radial_segments = 10; k.rings = 6; o.mesh = k; o.material_override = Fx.glow_mat(Color(1, .95, .6), 1.4, false); add_child(o); o.position = Vector3(-.36, .74, .36) + Vector3(.707, 0, .707) * .13 * s; _oci.append(o)
func paintable() -> bool: return not sviti and L.get_flag("lamp_tma")
func painted(_q: Hrac) -> void: rozsvit()
func vodit() -> Dictionary: return {"v": self, "u": "stetec", "tx": "rozsvítit"}
func rozsvit() -> void:
	if sviti: return
	sviti = true; for o in _oci: o.queue_free()
	_oci = []; create_tween().tween_method(func(k: float): Mats.flash(rig, Color(.03, .03, .08, k)), .86, 0.0, .5); var la := Mats.model("lucerna", true); rig.add_child(la); la.position = Vector3(.42, .28, .2); la.scale = Vector3.ONE * .7; Mats.glow(la, .5)
	var s := OmniLight3D.new(); s.light_color = Color(1, .78, .4); s.omni_range = 7.0; s.light_energy = 0.0; s.position = Vector3(0, 1.6, 0); add_child(s); create_tween().tween_property(s, "light_energy", 2.2, .5); L.malba.splash(global_position, 6.5); Zvuk.play("lucerna"); Zvuk.play("spravne"); L.burst(global_position + Vector3.UP, Color(1, .85, .4), 20, "hvezda"); rig.pose = "jasa"; rig.squash(-.3); flag()
func tick(dt: float) -> void:
	if sviti: var v := pl().global_position - global_position; rig.rotation.y = lerp_angle(rig.rotation.y, atan2(v.x, v.z) if v.length() < 7.0 else -.785, .05); return
	var mrk := fposmod(t + _z, 3.4) < .14; for o in _oci: o.scale.y = .1 if mrk else 1.0
	_z += 0.0; if near(.95, 1.5) and L.get_flag("lamp_tma") and pl().um <= 0: rozsvit(); return      # menším dětem stačí dojít až k němu
	if near(7.0, 3.0) and fposmod(t + _z, 2.6) < dt: Zvuk.play("zvonek_5", 1.7, -12.0 + 9.0 * (1.0 - clampf(global_position.distance_to(pl().global_position) / 7.0, 0, 1))); rig.squash(.15)
