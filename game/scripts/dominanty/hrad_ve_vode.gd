class_name HradVeVode
extends Vec
## Hrad, který existuje jen v odrazu hladiny. Nad vodou není nic. Okna se rozsvítí, když hráč přijde k vodě.
var _k := 0.0
var _noc: MeshInstance3D
var _nm := ShaderMaterial.new()
func setup() -> void:
	m = model("hrad_voda", true); m.scale = Vector3.ONE * float(p.get("meritko", 1.0)); m.rotation.y = deg_to_rad(-45.0)
	for q: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false): q.layers = Odraz.VRSTVA; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_noc = MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(22, 13.5); _noc.mesh = qm; _nm.shader = preload("res://shaders/noc_ve_vode.gdshader"); _noc.material_override = _nm; _noc.layers = Odraz.VRSTVA; _noc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _noc.rotation.y = deg_to_rad(-45.0); _noc.position = Vector3(0, 6.7, 0) + Kamera.up_dir() * 3.0; add_child(_noc)
func tick(dt: float) -> void:
	var bl := near(p.get("dosah", 12.0), 6.0)
	if bl and _k < .02: Zvuk.play("zvonek_3", .5, -8); Zvuk.play("zrcadlo", .8, -10)
	_k = move_toward(_k, 1.0 if bl else 0.0, dt * .5); Mats.glow(part("okna"), _k * (.9 + .25 * sin(t * 5.0) * sin(t * 1.7)) - .6 * (1.0 - _k))
## Jezero na vyhlídce: hrad je zase jen dole ve vodě, obloha nad ním je prázdná.
static func jezero(L: Level, x: float, z: float, vp: float, dal: float, y: float, mer: float, luna: Vector4) -> void:
	var s: Dictionary = Styly.SV[L.styl.svet].obloha; var j := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(220, dal - 9.0); j.mesh = pm; var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/jezero.gdshader"); for k in ["nahore", "dole", "mrak"]: mt.set_shader_parameter(k, s[k])
	mt.set_shader_parameter("druh", float(s.druh)); mt.set_shader_parameter("luna", luna); mt.set_shader_parameter("luna_barva", Color(1, .78, .42)); mt.set_shader_parameter("breh", (Vector3(x, 0, z) + Kamera.up_dir() * dal).dot(Kamera.up_dir())); mt.set_shader_parameter("hory", (L.styl.vrstvy[2] as Color).lerp(L.styl.vrstvy[1], .3)); j.material_override = mt; j.position = Vector3(x, y, z) + Kamera.up_dir() * (9.0 + dal) * .5; j.rotation.y = deg_to_rad(-45.0); j.layers = Odraz.BEZ; j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; L.ter.add_child(j); L.obri.append(j)
	var h := L.obr("hrad_voda", x, z, vp, dal, y, mer); h.scale = Vector3(mer, -mer, mer)
	for q: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		q.layers = Odraz.BEZ; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; for i in q.mesh.get_surface_count(): var o := ShaderMaterial.new(); o.shader = preload("res://shaders/prelud.gdshader"); o.render_priority = 2; o.set_shader_parameter("svit", 1.0 if q.mesh.surface_get_material(i).resource_name.contains("svit") else 0.0); o.set_shader_parameter("voda", (L.styl.vrstvy[1] as Color).lerp(s.dole, .3)); o.set_shader_parameter("hladina", y); o.set_shader_parameter("vyska", 9.6 * mer); q.set_surface_override_material(i, o)
