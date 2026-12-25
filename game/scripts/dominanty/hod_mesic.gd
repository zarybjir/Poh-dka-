class_name HodMesic
extends Node3D
## 5-2: měsíc je obří ciferník. Ručičky běží, pod ním se točí soukolí, v noci se rozsvítí a hodiny odbijí.
var L: Level
var mes := []             # [uzel, materiál, halo, síla ve dne, v noci]
var kola := []            # [uzel, rychlost, svislé]
var _noc := 0.0
var _cil := -1.0
func _init(l: Level) -> void: L = l; L.add_child(self)
## Ciferník na obzoru vyhlídky.
func mesic(x: float, z: float, vp: float, dal: float, y: float, r: float, sila := 1.0) -> void:
	var n := L.obr("mesic_cifernik", x, z, vp, dal, y, r); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/mesic.gdshader"); for q in n.find_child("tvar", true, false).find_children("*", "MeshInstance3D", true, false) + [n.find_child("tvar", true, false)]: if q is MeshInstance3D: q.material_override = m
	var h := Zar.halo(r * 3.0, Color(1.0, .84, .55), .3); Zar.obr(L, h, Zar.bod(x, z, vp, dal + r * .35, y)); mes.append([n, m, h, sila])
## Ozubené kolo. Ve vyhlídce stojí čelem ke kameře, pod propastí leží naplocho.
func kolo(p: Vector3, r: float, rych: float, lezi := false, opar := Color(0, 0, 0, 0), zed := false) -> Node3D:
	var n := Mats.model("kolo_velke", not lezi and not zed); n.position = p; n.scale = Vector3.ONE * r; n.rotation = Vector3(-PI / 2 + .10, randf() * 6.0, 0) if lezi else Vector3(0, -PI / 4, 0); if opar.a > 0.0: Mats.flash(n, opar)
	if zed: n.rotation = Vector3.ZERO
	if lezi or zed: L.ter.add_child(n)
	else: Zar.obr(L, n)
	kola.append([n, rych]); return n
## Stín obří ručičky, který tiká po podlaze kolem místa p. Samotná ručička je vysoko nad obrazem a není vidět.
func stin(p: Vector3, r: float) -> void:
	var z := Mats.model("mesic_cifernik", true); var n: Node3D = z.find_child("rucicka_m", true, false); n.get_parent().remove_child(n); z.free(); var o: Dictionary = Styly.DOBA[1]; var t := tan(deg_to_rad(o.vyska)); n.position = p + Vector3(o.smer.x / t, 1.0, o.smer.y / t) * 11.0; n.scale = Vector3.ONE * r; L.ter.add_child(n); rucky.append(n)
	for q in n.find_children("*", "MeshInstance3D", true, false) + [n]: if q is MeshInstance3D: q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
var rucky := []
func _process(dt: float) -> void:
	var c := 1.0 if L.get_flag("noc") else 0.0; if _cil < 0.0: _noc = c
	if _cil >= 0.0 and c > _cil: for i in 3: get_tree().create_timer(.5 + i * .9, false).timeout.connect(func(): Zvuk.play("zvonek_1", .42, -6))
	_cil = c; _noc = move_toward(_noc, c, dt * .8); var k := _noc * _noc * (3.0 - 2.0 * _noc)
	for m in mes:
		m[1].set_shader_parameter("noc", k); m[2].set_instance_shader_parameter("sila", lerpf(.25, 1.0 + .06 * sin(L.time * 1.3), k) * m[3])
		if m[0].visible: var s := L.time * (.16 + .5 * k); s = floorf(s * 4.0) / 4.0 + minf(fposmod(s * 4.0, 1.0) * 4.0, 1.0) * .25; m[0].find_child("rucicka_m", true, false).rotation.z = -s; m[0].find_child("rucicka_h", true, false).rotation.z = -s / 12.0 - 1.9
	for n in rucky: if absf(n.position.x - L.cam.target.x) < 26.0: var s := L.time; n.rotation = Vector3(-PI / 2, 0, 0); n.rotate(Vector3.UP, -(floorf(s) + minf(fposmod(s, 1.0) * 6.0, 1.0)) * TAU / 24.0)
	for q in kola: if q[0].visible and (absf(q[0].position.x - L.cam.target.x) < 26.0 or L.cam.pitch < 34.0): q[0].rotate_object_local(Vector3.BACK, dt * q[1])
