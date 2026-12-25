class_name Kresleni
extends Node3D
## 6-2: svět vzniká a mizí před očima. Na obzoru guma maže půl krajiny a tužka ji zase kreslí; při běhu tužka uhání napřed a obtahuje trať.
var L: Level
var ho: Hon
var obraz := ShaderMaterial.new()
var ruka: Node3D
var tuzka: Node3D
var bezec: Node3D
var obrys := ShaderMaterial.new()
var _st := Vector3.ZERO
var _t := 3.6
var _us := []
var _d := 0.0
func _init(l: Level) -> void: L = l; L.add_child(self)
const DAL := 30.0; const DALO := 60.0
func vyjev(x: float, z: float) -> void:
	_st = Vector3(x, 0, z); ruka = Node3D.new(); var g := Hon.gumak(); ruka.add_child(g); var f := Vector3(-.46, .80, .36).normalized(); var y := (Vector3(0, 0, 1) - f * f.z).normalized(); var bx := y.cross(f).normalized(); g.transform = Transform3D(Basis(bx, y, bx.cross(y)).scaled(Vector3.ONE * 2.7), Vector3.ZERO)
	tuzka = Node3D.new(); var t := Mats.model("tuzka_obri", true); t.scale = Vector3.ONE * 2.1; t.rotation = Vector3(.45, .4, -.62); tuzka.add_child(t)
	for n in [ruka, tuzka]: n.rotation.y = -PI / 4; Zar.obr(L, n)
	var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(80, 56); q.mesh = m; q.rotation.y = -PI / 4; obraz.shader = preload("res://shaders/obzor_guma.gdshader"); q.material_override = obraz; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ; Zar.obr(L, q, Zar.bod(x, z, 0, DALO, 2.0))
## Obrys trati z obdélníků [x, šířka, z, výška, hloubka] a tužka, která ho táhne.
func trat(us: Array) -> void:
	_us = us; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for u in us:
		var a := Vector2(u[0] + .10, u[2] - u[4] * .5 + .10); var b := Vector2(u[0] + u[1] - .10, u[2] + u[4] * .5 - .10); var ro := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
		for i in 4:
			var p: Vector2 = ro[i]; var r: Vector2 = ro[(i + 1) % 4]; var d := (r - p).normalized(); var o := Vector2(-d.y, d.x) * .08; p -= d * .35; r += d * .35   # tahy se v rozích kříží
			for c in [[p + o, 0], [r + o, 0], [r - o, 1], [p + o, 0], [r - o, 1], [p - o, 1]]: st.set_uv(Vector2(0, c[1])); st.add_vertex(Vector3(c[0].x, u[3] + .10, c[0].y))
	obrys.shader = preload("res://shaders/obrys_trati.gdshader"); var q := MeshInstance3D.new(); q.mesh = st.commit(); q.material_override = obrys; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ; add_child(q)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var cm := CapsuleMesh.new(); cm.radius = .055; cm.height = .34; cm.radial_segments = 8; cm.rings = 2; mm.mesh = cm; mm.instance_count = us.size() * 6; var r := RandomNumberGenerator.new(); r.seed = 62   # drobky po gumě
	for i in mm.instance_count: var u: Array = us[i / 6]; mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(PI / 2, r.randf() * TAU, 0)).scaled(Vector3.ONE * r.randf_range(.6, 1.3)), Vector3(u[0] + r.randf() * u[1], u[3] + .06, u[2] + (u[4] * .5 - r.randf_range(.3, 1.1)) * (1 if i % 2 else -1))))
	var dr := MultiMeshInstance3D.new(); dr.multimesh = mm; dr.material_override = Mats.get_mat("hladka"); Mats.tint(dr, Color("e88aa0")); dr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(dr)
	bezec = Node3D.new(); var t := Mats.model("tuzka_obri", true); var d := (Kamera.right() * -.90 + Kamera.up_dir() * -.42 + Vector3.UP * .62).normalized(); var e := d.cross(Kamera.DIR).normalized(); t.transform = Transform3D(Basis(e, d, e.cross(d)).scaled(Vector3.ONE * .56), Vector3.ZERO); bezec.add_child(t); add_child(bezec)
## Vzdálenější okraj trati v místě x.
func _okraj(x: float) -> Vector3:
	for u in _us: if x < u[0] + u[1]: return Vector3(x, u[3] + .05, u[2] - u[4] * .5 + .1)
	return Vector3(x, 0, 0)
func _process(dt: float) -> void:
	if L.player == null or bezec == null: return
	var hx := L.player.global_position.x; _d = maxf(_d, hx + 5.0) if absf(hx + 5.0 - _d) < 30.0 else hx + 5.0; var x := bezec.position.x + (_d - bezec.position.x) * (1.0 - exp(-dt * 5.0)); var c := _okraj(x); bezec.position = Vector3(x, lerpf(bezec.position.y, c.y, 1.0 - exp(-dt * 12.0)), lerpf(bezec.position.z, c.z, 1.0 - exp(-dt * 9.0))); bezec.rotation = Vector3(sin(L.time * 13.0) * .05, 0, sin(L.time * 9.0) * .06); obrys.set_shader_parameter("do_", x); obrys.set_shader_parameter("od", ho.m.global_position.x - .6 if ho and ho.bezi else -99.0); bezec.visible = L.cam.pitch > 30.0
	if L.cam.pitch >= 34.0 or ruka == null: return
	_t += dt; var f := fposmod(_t, 26.0); var maze := f < 13.0; var k := smoothstep(0.0, 1.0, fposmod(f, 13.0) / 12.0); var vp := lerpf(-21.0, 21.0, k); var kmit := sin(_t * 7.0)
	ruka.visible = maze; tuzka.visible = not maze; var n := ruka if maze else tuzka; n.position = Zar.bod(_st.x, _st.z, vp + kmit * (1.5 if maze else .9), DAL, 7.4 + sin(_t * 1.1) * 2.4 + kmit * (1.7 if maze else -1.3)); n.rotation.z = kmit * .05
	obraz.set_shader_parameter("hrana", (vp + (-.4 if maze else 0.0)) * (34.0 + DALO) / (34.0 + DAL)); obraz.set_shader_parameter("smer", 1.0 if maze else -1.0)
