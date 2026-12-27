class_name Hangar
extends Node3D
## Pozadí nabídky: letoun v hangáru.

# letouny s pevným podvozkem: sklon a výška těžiště nad podlahou
const GEAR := {"zlin": [0.1385, 1.011]}

var cam: Camera3D
var spot := Vector3.ZERO
var spot_basis := Basis.IDENTITY
var plane: Node3D
var plane_id := ""
var mats: Array[ShaderMaterial] = []
var t := 0.0
var _from := Transform3D()
var _want := Transform3D()
var _views := {}
var spin := 0.0
var _screen := "main"
var _len := 9.0
var props: Array[Node3D] = []
var extra: Rorys
var vaz: Vazka
var sto: F35
# opěrné body podstavců: x, výška spodku nad počátkem, z
const STAND := {"rorys": [Vector3(-1.45, -0.17, 0.9), Vector3(1.45, -0.17, 0.9), Vector3(0, -0.60, -3.2)],
	"vazka": [Vector3(-0.45, -0.60, 0.9), Vector3(0.45, -0.60, 0.9), Vector3(0, -0.60, -2.6)],
	"f35": [Vector3(-1.35, -0.98, 0.4), Vector3(1.35, -0.98, 0.4), Vector3(0, -0.93, -5.0)]}

func setup() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var hdr := ""
	for f in ["res://textures/hangar_env.hdr", "res://textures/hangar_env.exr"]: if ResourceLoader.exists(f): hdr = f
	if hdr != "":
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = load(hdr)
		sky.sky_material = pm
	else: sky.sky_material = ProceduralSkyMaterial.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.tonemap_white = 8.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.4
	env.ssao_enabled = Game.opt.quality >= 1
	env.ssao_radius = 1.5
	env.ssao_intensity = 2.2
	env.ssr_enabled = Game.opt.quality >= 2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var p := "res://models/env/hangar.glb"
	if ResourceLoader.exists(p):
		var h := (load(p) as PackedScene).instantiate()
		add_child(h)
		var s := h.find_child("PlaneSpot", true, false) as Node3D
		if s:
			spot = s.global_position
			spot_basis = s.global_transform.basis.orthonormalized()
		var i := 0
		for l: Node3D in h.find_children("Lamp*", "Node3D", true, false):
			if l is MeshInstance3D or i > 7: continue
			var sp := SpotLight3D.new()
			sp.light_color = Color(1.0, 0.86, 0.68)
			sp.light_energy = 9.0
			sp.spot_range = 22.0
			sp.spot_angle = 58.0
			sp.spot_attenuation = 1.2
			sp.shadow_enabled = i < 3 and Game.opt.quality >= 2
			add_child(sp)
			sp.global_position = l.global_position
			sp.rotation_degrees = Vector3(-90, 0, 0)
			i += 1
	var sun := DirectionalLight3D.new()
	sun.light_energy = 3.2
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.light_angular_distance = 0.6
	add_child(sun)
	sun.rotation_degrees = Vector3(-24, 205, 0)
	# měkké světlo od vrat
	var fill := OmniLight3D.new()
	fill.light_energy = 4.0
	fill.light_color = Color(0.75, 0.86, 1.0)
	fill.omni_range = 30.0
	add_child(fill)
	fill.position = spot + spot_basis * Vector3(-5, 5, -12)
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.1
	add_child(cam)
	cam.make_current()
	show_plane(Game.save.plane)
	_set_views()
	cam.global_transform = _views.main
	_want = _views.main

func _set_views() -> void:
	var L := _len
	var mk := func(off: Vector3, look: Vector3) -> Transform3D:
		var o: Vector3 = spot + spot_basis * off
		return Transform3D(Basis.looking_at(spot + spot_basis * look - o, Vector3.UP), o)
	_views = {
		main = mk.call(Vector3(L * 0.75, 1.7, -L * 1.45), Vector3(L * 0.33, 1.15, 0.0)),
		campaign = mk.call(Vector3(-L * 1.15, 3.0, -L * 1.25), Vector3(L * 0.32, 1.1, -L * 0.40)),
		hangar = mk.call(Vector3(L * 0.5, 1.9, -L * 1.3), Vector3(L * 0.24, 1.0, 0)),
		options = mk.call(Vector3(L * 0.28, 1.6, -L * 0.72), Vector3(L * 0.1, 1.45, 0)),
	}

func focus(s: String) -> void:
	_screen = s
	var v: String = {"campaign": "campaign", "race": "campaign", "cities": "campaign", "hangar": "hangar", "options": "options", "free": "campaign", "credits": "options"}.get(s, "main")
	_want = _views[v]
	if s != "hangar" and plane_id != Game.save.plane: show_plane(Game.save.plane)

func show_plane(id: String) -> void:
	plane_id = id
	if plane: plane.queue_free()
	plane = Node3D.new()
	add_child(plane)
	var st := Planes.stats(id, {})
	_len = st.length
	mats.clear()
	props.clear()
	if ResourceLoader.exists(st.model):
		var m := (load(st.model) as PackedScene).instantiate()
		plane.add_child(m)
		mats = Mats.convert(m, null)
		for mm in mats:
			# v hangáru bez hor: plné osvětlení
			mm.set_shader_parameter("t_noise", World.noise_tex())
			mm.set_shader_parameter("t_shadow", _black())
			mm.set_shader_parameter("t_far_shadow", _black())
			mm.set_shader_parameter("cloud_a", Vector4(0, 1, 0, 0))
		Planes.paint_mats(mats, Game.save.paint.get(id, 0))
		# postavit na podlahu: na vlastní kola, nebo na podstavce při zasunutém podvozku
		if GEAR.has(st.m):
			var g: Array = GEAR[st.m]
			plane.global_transform = Transform3D(spot_basis * Basis(Vector3.RIGHT, g[0]), spot + Vector3(0, g[1], 0))
		else:
			var lo := 1e9
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				if String(mi.name).begins_with("Prop") or String(mi.get_parent().name).begins_with("Prop"): continue
				var ab: AABB = mi.global_transform * mi.get_aabb()
				lo = minf(lo, ab.position.y)
			plane.global_transform = Transform3D(spot_basis, spot + Vector3(0, -lo + 0.62, 0))
			_stand(-lo + 0.62, STAND.get(st.m, []))
		extra = null
		vaz = null
		sto = null
		if st.get("stovl", false):
			sto = F35.new()
			plane.add_child(sto)
			sto.setup(null, m, mats, null)
		if st.get("vector", false):
			vaz = Vazka.new()
			plane.add_child(vaz)
			vaz.setup(null, m, mats, null)
		if st.get("ring", false):
			extra = Rorys.new()
			plane.add_child(extra)
			extra.setup(null, m, mats, null)
			for mm in extra.robot.mats:
				mm.set_shader_parameter("t_shadow", _black())
				mm.set_shader_parameter("t_far_shadow", _black())
				mm.set_shader_parameter("cloud_a", Vector4(0, 1, 0, 0))
	_set_views()
	if _screen != "": _want = _views.get(_screen, _want)

static var _b: ImageTexture
func _black() -> Texture2D:
	if _b == null:
		var i := Image.create(2, 2, false, Image.FORMAT_RF)
		i.fill(Color(-1000, 0, 0))
		_b = ImageTexture.create_from_image(i)
	return _b

## Montážní podstavce pod letoun se zasunutým podvozkem
func _stand(h: float, at := []) -> void:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.55, 0.36, 0.05)
	mt.roughness = 0.55
	mt.metallic = 0.3
	for q: Vector3 in (at if not at.is_empty() else [Vector3(-1.4, -0.45, 0.2), Vector3(1.4, -0.45, 0.2), Vector3(0, -0.1, _len * 0.36)]):
		var off := Vector3(q.x, 0, q.z)
		var hh := h + q.y
		for k in 3:
			var c := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.028
			cm.bottom_radius = 0.028
			cm.height = hh * 1.08
			c.mesh = cm
			c.material_override = mt
			plane.add_child(c)
			var a := TAU * k / 3.0
			var foot := off + Vector3(cos(a) * 0.38, -h, sin(a) * 0.38)
			var top := off + Vector3(cos(a) * 0.05, -h + hh, sin(a) * 0.05)
			c.position = (foot + top) * 0.5
			c.basis = Basis(Quaternion(Vector3.UP, (top - foot).normalized()))
		var pad := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.13
		pm.bottom_radius = 0.10
		pm.height = 0.07
		pad.mesh = pm
		pad.material_override = mt
		plane.add_child(pad)
		pad.position = off + Vector3(0, -h + hh, 0)

func _process(dt: float) -> void:
	t += dt
	var w := _want
	w.origin += w.basis.x * sin(t * 0.17) * 0.35 + w.basis.y * sin(t * 0.23) * 0.12
	var k := 1.0 - exp(-dt * 2.6)
	if extra and is_instance_valid(extra): extra.visual(dt)
	if vaz and is_instance_valid(vaz): vaz.visual(dt)
	if sto and is_instance_valid(sto): sto.visual(dt)
	cam.global_transform = Transform3D(Basis(cam.global_transform.basis.get_rotation_quaternion().slerp(w.basis.get_rotation_quaternion(), k)), cam.global_position.lerp(w.origin, k))
	if _screen == "hangar" and plane:
		var a := Game._curve(Input.get_axis("look_left", "look_right"))
		plane.rotate_y(a * dt * 1.6)
