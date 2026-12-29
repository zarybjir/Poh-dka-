class_name Obzor
extends Node3D
## Pozadí vyhlídky: vystřižené papírové hory ve vrstvách a malovaná obloha. Vidět je jen při snížené kameře.
var L: Level
var p := {}
var _nebe: MeshInstance3D
var _mn := ShaderMaterial.new()
var _hor: Array[ShaderMaterial] = []
var _noc := 0.0
func _init(l: Level, q: Dictionary) -> void: L = l; p = q
func _ready() -> void:
	var v: Dictionary = Styly.SV[L.styl.svet]; var o: Dictionary = v.get("obloha", {}).merged(p.get("nebe", {}), true); var dole: Color = o.get("opar", o.get("dole", v.obzor)); var ml: Color = L.styl.mlha; var r := RandomNumberGenerator.new(); r.seed = hash(L.id) + 5
	global_transform = Transform3D(Basis(Vector3(.707, 0, .707), Vector3.UP, Vector3(-.707, 0, .707)), Vector3(p.x, p.y, p.z)); var vrs: Array = L.styl.vrstvy
	for i in range(int(p.get("od", p.get("hory_od", 0))), int(p.get("hory", 5))):
		var k := float(i) / 4.0; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/obzor.gdshader"); _hor.append(m); var b: Color = (vrs[mini(1 + i / 2, 4)] as Color).lerp(dole, .10 + k * .62); m.set_shader_parameter("barva", b); m.set_shader_parameter("mlhy", ml.lerp(dole, .20 + k * .7)); m.set_shader_parameter("svit", (o.get("mrak", Color.WHITE) as Color))
		var mi := MeshInstance3D.new(); mi.mesh = _hory(r, i, float(p.get("amp", 1.0)) * (5.0 + i * 3.2), .2 + i * 1.0); mi.material_override = m; mi.position = Vector3(0, float(p.get("dno", -3.0)), -(17.0 + i * 12.0)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.layers = Odraz.BEZ; add_child(mi)
	_mn.shader = preload("res://shaders/obzor_nebe.gdshader"); for q in [["nahore", o.get("nahore", v.nebe)], ["dole", o.get("dole", v.obzor)], ["mrak", o.get("mrak", Color.WHITE)], ["druh", float(o.get("druh", 0))], ["mlhy", ml], ["luna", p.get("luna", Vector4.ZERO)], ["luna_barva", p.get("luna_barva", Color(1, .985, .935))]]: _mn.set_shader_parameter(q[0], q[1])
	_nebe = MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(260, 130); _nebe.mesh = qm; _nebe.material_override = _mn; _nebe.position = Vector3(0, 12, -88); _nebe.layers = Odraz.BEZ; _nebe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_nebe)
## Pozadí patří jen ke své vyhlídce, u jiné by hory stály uprostřed cesty.
func _process(dt: float) -> void:
	var c: Vector3 = L.cam.focus if L.cam.focus != null else L.cam.target; var pt := L.cam.pitch + L.cam._nak; visible = pt < 32.0 and (not p.has("r") or Vector2(c.x - p.x, c.z - p.z).length() < float(p.r) + 9.0)
	if visible: _mn.set_shader_parameter("vidno", smoothstep(30.0, 18.0, pt))
	var n := 1.0 if L.get_flag("noc") else 0.0
	if _noc != n: _noc = move_toward(_noc, n, dt); _mn.set_shader_parameter("noc", _noc); for m in _hor: m.set_shader_parameter("noc", _noc)
## Obrys pásu hor podle světa: kopce se stromy, kopce s topoly, krápníky, ledové štíty, stohy knih a věže.
func _hory(r: RandomNumberGenerator, i: int, amp: float, y0: float) -> Mesh:
	var n := FastNoiseLite.new(); n.seed = r.randi(); n.frequency = .035; var t: int = L.world; var P := PackedVector2Array(); var x := -75.0
	while x < 75.0:
		var h := y0 + amp * (.35 + .5 * n.get_noise_1d(x)); match t:
			0, 1: h += absf(sin(x * 1.9 + i)) * .5; if r.randf() < .34: var s := r.randf_range(.8, 2.3) * (1.0 + i * .12); P.append_array(_strom(x, h, s, t)); x += s * .9; continue
			2, 3: h += (absf(fposmod(x * .11 + n.get_noise_1d(x * 3.0) * .6, 2.0) - 1.0) - .4) * amp * .9
			4:
				var s := r.randf_range(1.5, 4.5); h += r.randf_range(-.25, .55) * amp; P.append_array([Vector2(x, h), Vector2(x + s, h)] if r.randf() < .7 else [Vector2(x, h), Vector2(x + s * .5, h + s * 1.3), Vector2(x + s, h)]); x += s; continue
		P.append(Vector2(x, h)); x += .8
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in P.size() - 1:
		var a := P[j]; var b := P[j + 1]; if b.x - a.x < .001: continue
		var bod := func(q: Vector2, dl: float) -> void: st.set_uv(Vector2(q.x, dl)); st.add_vertex(Vector3(q.x, q.y - dl, 0))
		for k in [[0.0, 1.0], [1.0, 5.0], [5.0, 34.0]]: for q in [[a, k[0]], [b, k[0]], [b, k[1]], [a, k[0]], [b, k[1]], [a, k[1]]]: bod.call(q[0], q[1])
	return st.commit()
func _strom(x: float, h: float, s: float, t: int) -> Array:
	var o := []; var u := 7
	if t == 0 and int(x * 7.0) % 2 == 0: return [Vector2(x, h), Vector2(x + s * .12, h + s * .5), Vector2(x + s * .08, h + s * .5), Vector2(x + s * .28, h + s * 1.1), Vector2(x + s * .24, h + s * 1.1), Vector2(x + s * .45, h + s * 1.9), Vector2(x + s * .66, h + s * 1.1), Vector2(x + s * .82, h + s * .5), Vector2(x + s * .9, h)]
	for k in u + 1: var a := PI - PI * k / u; o.append(Vector2(x + s * (.45 + cos(a) * (.44 if t == 0 else .24)), h + s * (.45 if t == 0 else .2) + sin(a) * s * (.62 if t == 0 else 1.9)))
	return o
