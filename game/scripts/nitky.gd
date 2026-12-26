class_name Nitky
extends Node3D
## Loutkové nitky od těla k nebi. Přestřižená nitka vyletí nahoru.
var _b := []                       # [uzel, posun, síť, doba od přestřižení (-1 = drží), kam nahoru]
var vys := 15.0
var _t := randf() * 9.0
static var _m: StandardMaterial3D
static func mat() -> StandardMaterial3D:
	if _m == null: _m = StandardMaterial3D.new(); _m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _m.albedo_color = Color(1, .98, .92)
	return _m
## Přiváže postavu za ruce a hlavu (nebo za body nit_*). n = počet nitek.
static func na(par: Node, rig: Rig, n := 3, vyska := 15.0, h := 1.0) -> Nitky:
	var q := Nitky.new(); q.vys = vyska; q.top_level = true; par.add_child(q); var body := []
	for k in [["nit_hlava", "hlava"], ["nit_l", "dlan_l"], ["nit_p", "dlan_p"]]:
		var u: Node = rig.m.find_child(k[0], true, false); if u == null: u = rig.m.find_child(k[1], true, false)
		body.append([u, Vector3.ZERO] if u else [rig, Vector3([0.0, .35, -.35][body.size()] * h, h, 0)])
	for i in n: var e: Array = body[i % 3]; q.pridej(e[0], e[1] + (Vector3.ZERO if i < 3 else Vector3(.12 * (i - 2), 0, .1)), i)
	return q
func pridej(u: Node3D, off: Vector3, i: int) -> void:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.034, 1, .034); m.mesh = b; m.material_override = mat(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.top_level = true; m.extra_cull_margin = 30; add_child(m); _b.append([u, off, m, -1.0, Vector3([0.0, .5, -.5, .25, -.25, .8][i % 6], vys, [0.0, .2, -.2, .4, -.4, 0][i % 6])])
func drzi() -> int: return _b.filter(func(e): return e[3] < 0.0).size()
func strihni(n := 1) -> void:
	for e in _b:
		if n <= 0: break
		if e[3] < 0.0: e[3] = 0.0; n -= 1; Zvuk.play("nitka", randf_range(.9, 1.15)); if Hra.L and is_instance_valid(e[0]): Hra.L.burst(e[0].global_position, Color(1, 1, 1), 8, "hvezda")
## Nitky dorostou shora zpátky: dokud platí připsaná role, stříhat nestačí.
var _dor := 0.0
func dorost() -> void:
	for e in _b: e[3] = -1.0; e[2].visible = true
	Zvuk.play("nitka", .55); _dor = 1.0; create_tween().tween_property(self, "_dor", 0.0, .7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
func _process(dt: float) -> void:
	_t += dt; var zije := false
	for e in _b:
		var m: MeshInstance3D = e[2]
		if not is_instance_valid(e[0]): m.visible = false; continue
		if e[3] >= 0.0: e[3] += dt
		if e[3] > .7: m.visible = false; continue
		zije = true; var a: Vector3 = e[0].global_transform * e[1]; var z: Vector3 = a + e[4]; z.x = lerpf(a.x, z.x, 1.0)
		if _dor != 0.0: a = a.lerp(z, clampf(_dor, 0.0, .98))
		if e[3] >= 0.0: a = a.lerp(z, smoothstep(0, .7, e[3])) + Vector3(sin(e[3] * 30.0), 0, cos(e[3] * 26.0)) * .25 * e[3]
		var y := z - a; var x := y.cross(Vector3.FORWARD).normalized(); m.global_transform = Transform3D(Basis(x, y, x.cross(y).normalized()), (a + z) * .5)
	visible = zije
