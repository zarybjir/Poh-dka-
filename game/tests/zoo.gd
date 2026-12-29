extends Node3D
## Zvěř bez světa: rychlý náhled srsti a postojů. -- --out=soubor.png --stav=chuze|klus|beh|pase|utok|mrtvy [--druhy=jelen,vlk] [--dal=6] [--strana=60]
class Z extends Chodec:
	var sk := 0.0
	func teren(x: float, _z: float) -> float: return x * sk
func _ready() -> void:
	var a := {}
	for q in OS.get_cmdline_user_args(): if q.begins_with("--"): a[q.trim_prefix("--").get_slice("=", 0)] = q.get_slice("=", 1)
	var ch := Z.new()
	ch.sk = float(a.get("svah", "0"))
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.55, 0.62, 0.68)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.6, 0.7, 0.8)
	e.environment.ambient_light_energy = 0.7
	e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(e)
	var sl := DirectionalLight3D.new()
	sl.rotation = Vector3(-0.75, 0.9, 0)
	sl.light_energy = 2.6
	sl.shadow_enabled = true
	add_child(sl)
	for q in [Vector3(-9, 7, 9), Vector3(8, 5, 10)]: # slunce světa tu není, svítí lampy
		var lm := OmniLight3D.new()
		lm.position = q
		lm.omni_range = 60.0
		lm.omni_attenuation = 0.3
		lm.light_energy = 1.9 if q.x < 0.0 else 0.7
		add_child(lm)
	var ze := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ze.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.22, 0.24, 0.15)
	ze.material_override = sm
	ze.rotation.z = atan(ch.sk)
	add_child(ze)
	var z := Zver.new()
	add_child(z)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/srst.gdshader")
	z.c = ch
	z.w = null
	var D: PackedStringArray = str(a.get("druhy", "jelen,lan,vlk,medved")).split(",")
	var dal := float(a.get("dal", "6"))
	var u := deg_to_rad(float(a.get("strana", "65")))
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	var t0 := Time.get_ticks_msec()
	for d in D: if not z._vz.has(d): z._vz[d] = z._model(d, m)
	print("sestavení vrstev ", Time.get_ticks_msec() - t0, " ms")
	var stavy: PackedStringArray = str(a.get("stav", "pase")).split(",")
	var i := 0
	for s in stavy:
		for d in D:
			var q := {d = d, q = Zver.DB[d], p = Vector3((i - (D.size() * stavy.size() - 1) * 0.5) * float(a.get("roz", "2.6")), 0, 0), yaw = u, v = 0.0, stav = s, t = 1.0, faze = 0.17 * i, krk = 0.0, oto = 0.0, vzpor = 0.0, pad = 0.0, strana = 1.0, dy = {}, kles = 0.0, s = 1.0, sipy = 0}
			q.p.y = ch.teren(q.p.x, 0)
			q.v = {chuze = q.q.v[0], klus = q.q.v[1], beh = q.q.v[2]}.get(s, 0.0)
			if s == "pase": q.krk = 1.0
			if s == "hlida": q.krk = -0.12
			if s == "varuje": q.vzpor = 1.0
			if s == "mrtvy": q.pad = 1.0
			q.n = z._uzel(d)
			z.add_child(q.n)
			z.L.append(q)
			i += 1
	cam.position = Vector3(0, float(a.get("vys", "1.6")), dal)
	cam.look_at(Vector3(0, float(a.get("cil", "0.9")), 0))
	var n := int(a.get("kroku", "40"))
	for k in n:
		for q in z.L:
			var l := cam.position.distance_to(q.p)
			var sk := q.n.get_node("Sk") as Skeleton3D
			(sk.get_node("blizko") as Node3D).visible = l < 13.0 and not a.has("bez")
			(sk.get_node("dal") as Node3D).visible = l >= 13.0 and not a.has("bez")
			z._t += 0.01
			z._poza(q, sk, l, 1.0 / 60.0)
	for k in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.get("out", "/tmp/zoo.png"))
	get_tree().quit()
