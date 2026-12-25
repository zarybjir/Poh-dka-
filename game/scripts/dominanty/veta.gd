class_name Veta
extends Node3D
## 6-1: nedopsaná věta přes celou oblohu. Chybí jí tři tečky: každá probuzená se rozsvítí jako měsíc a všechno se odráží v inkoustu dole.
const MORE := -3.2
var L: Level
var pis: Array[ShaderMaterial] = []
var tecky := []          # [uzel, halo, obrys, vlajka, svit]
var more: ShaderMaterial
var _st := Vector3.ZERO
var _uzly: Array[Node3D] = []
var _noc := 0.0
var _hot := 0.0
func _init(l: Level) -> void: L = l; L.add_child(self)
func vyjev(x: float, z: float, vp: float, dal: float, y: float) -> void:
	_st = Vector3(x, 0, z); var tm := TextMesh.new(); tm.text = "A co bylo dál"; tm.font = Ui.title(); tm.font_size = 100; tm.pixel_size = .036; tm.depth = .12; tm.curve_step = 1.0; var w := tm.get_aabb().size.x
	for i in 2:
		var g := Node3D.new(); var o := Zar.bod(x, z, vp, dal, y); if i: o.y = 2.0 * MORE - y
		g.transform = Transform3D(Basis(Vector3.UP, -PI / 4) * Basis.from_scale(Vector3(1, -1 if i else 1, 1)), o); Zar.obr(L, g); _uzly.append(g)
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/veta.gdshader"); m.set_shader_parameter("sirka", w * 1.12); pis.append(m); _mi(g, tm, m, Vector3(-4.0, 0, 0))
		for j in 3:
			var d := Node3D.new(); d.position = Vector3(w * .5 - 4.0 + 1.6 + j * (2.55 + j * .16), -.55 + j * .34, 0); g.add_child(d); d.scale = Vector3.ONE * (.92 + j * .17); var t := Mats.model("tecka_mesic", true); t.rotation_degrees = Vector3(0, 0, -6 + j * 7); d.add_child(t)
			var tor := TorusMesh.new(); tor.inner_radius = .86; tor.outer_radius = .98; tor.rings = 40; tor.ring_segments = 6; var ob := _mi(d, tor, m, Vector3.ZERO); ob.rotation.x = PI / 2; var h := Zar.halo(4.2, Color(1.0, .72, .34), 0.0); h.rotation.y = 0; h.position.z = -.6; d.add_child(h); tecky.append([t, h, ob, ["te0", "te1", "tecky"][j], 0.0])
func _mi(p: Node3D, mesh: Mesh, m: Material, o: Vector3) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.position = o; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(n); return n
## Na konci visí věta nad cílovou loukou.
func presun(x: float, z: float) -> void:
	for n in _uzly: n.position += Vector3(x, 0, z) - _st
	_st = Vector3(x, 0, z); _hot = 0.0
func _process(dt: float) -> void:
	var k := 1.0 if L.get_flag("noc") else 0.0; _noc = move_toward(_noc, k, dt * 1.1); 
	if _uzly.is_empty(): return
	if more: _nebe(_noc)
	if L.cam.pitch < 34.0 and _hot < 1.0: _hot = minf(1.0, _hot + dt * .30)
	for m in pis: m.set_shader_parameter("hotovo", _hot * 1.02); m.set_shader_parameter("noc", _noc)
	for q in tecky:
		q[4] = move_toward(q[4], 1.0 if L.get_flag(q[3]) and _hot > .9 else 0.0, dt * 1.2); var s: float = q[4]; q[0].visible = s > .01; q[2].visible = s < .99 and _hot > .9; q[0].scale = Vector3.ONE * maxf(.01, s * (1.0 + .35 * sin(s * PI))) * (1.0 + .02 * sin(L.time * 1.7)); q[1].set_instance_shader_parameter("sila", s * (.35 + .6 * _noc))
func _nebe(k: float) -> void:
	var s := 0.0; for i in 3: s += tecky[i][4] / 3.0
	more.set_shader_parameter("nahore", Color(.20, .30, .60).lerp(Color(.02, .02, .10), k)); more.set_shader_parameter("dole", Color(.80, .62, .66).lerp(Color(.13, .08, .27), k)); more.set_shader_parameter("svit", lerpf(.25, .30 + .9 * s, k)); more.set_shader_parameter("sloup", 1.0 + 1.1 * k * s); more.set_shader_parameter("lampa", tecky[1][0].global_position)
