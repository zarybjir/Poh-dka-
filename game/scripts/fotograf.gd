class_name Fotograf
extends Node3D
## Nástroj: --obrazovka=ikony --snimek=složka [--jen=a,b] vykreslí modely na průhledné pozadí; --obrazovka=sceny vykreslí obrázky příběhu.
## Volá ho tools/obrazky.py, ve hře se nepoužívá.
static func ikony(m: Main) -> void:
	var out: String = Game.args.snimek; var sv := SubViewport.new(); sv.own_world_3d = true; sv.transparent_bg = true; sv.size = Vector2i(512, 512); sv.msaa_3d = Viewport.MSAA_8X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; m.add_child(sv)
	var env := WorldEnvironment.new(); var e := Styly.environment(Styly.S.les); e.glow_enabled = false; e.ssao_enabled = false; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); env.environment = e; sv.add_child(env); sv.add_child(Styly.sun(Styly.S.les))
	RenderingServer.global_shader_parameter_set("g_malba_vse", 1.0); RenderingServer.global_shader_parameter_set("g_mlha", Vector4(1, 1, 1, -99))
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = .1; cam.far = 60; sv.add_child(cam); var jen: PackedStringArray = Game.args.get("jen", "").split(",", false)
	for f in ResourceLoader.list_directory("res://models"):
		if not f.ends_with(".glb"): continue
		var k := f.trim_suffix(".glb")
		if jen.size() > 0 and k not in jen: continue
		var hold := Node3D.new(); sv.add_child(hold); var n: Node3D
		if k in ["kubik", "anicka", "lucinka", "medved", "kosa", "rak", "kankal", "kankal_barevny", "sova", "zajic", "jezibaba", "brcal", "skvarek", "rampouch", "kral", "princezna", "pernicek", "jezek", "zaba", "permonik", "snehulak", "mysak", "jiskra"]: n = Rig.new(k)
		else: n = Mats.model(k, true)
		hold.add_child(n); await m.get_tree().process_frame; await m.get_tree().process_frame; var a := AABB(); var first := true
		for q in hold.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = q.global_transform * q.get_aabb(); a = b if first else a.merge(b); first = false
		var d := Vector3(.42, .38, 1).normalized() if not k.begins_with("pismeno") and not k.begins_with("slabika") and not k.begins_with("tvar") else Vector3(.16, .12, 1).normalized()
		if k in ["klic", "hreben"]: d = Vector3(.1, .1, 1).normalized()
		cam.size = a.size.length() * 1.05 + .02; cam.look_at_from_position(a.get_center() + d * 25.0, a.get_center())
		for i in 3: await m.get_tree().process_frame
		await RenderingServer.frame_post_draw; sv.get_texture().get_image().save_png("%s/%s.png" % [out, k]); hold.queue_free()
	m.get_tree().quit()

var _cam := Kamera.new()
var _st: Dictionary
func _put(k: String, x: float, y: float, z: float, r := 0.0, s := 1.0) -> Node3D: var n := Mats.model(k, true); add_child(n); n.position = Vector3(x, y, z); n.rotation.y = deg_to_rad(r); n.scale = Vector3.ONE * s; return n
func _who(k: String, x: float, y: float, z: float, r := -45.0, ps := "stoj", s := 1.0, hat := "") -> Rig:
	var g := Rig.new(k); g.pose = ps; add_child(g); g.position = Vector3(x, y, z); g.rotation.y = deg_to_rad(r); g.scale = Vector3.ONE * s
	if hat != "": g.hat(hat)
	return g
func _box(sz: Vector3, p: Vector3, mat: String, c := Color.WHITE) -> void: var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = sz; q.mesh = b; q.material_override = Mats.get_mat(mat, true); q.position = p; add_child(q); q.set_instance_shader_parameter("odstin", c)
func _light(p: Vector3, c: Color, e: float, r: float) -> void: var o := OmniLight3D.new(); o.light_color = c; o.light_energy = e; o.omni_range = r; o.position = p; add_child(o)
func _brush(g: Rig, c: Color) -> void: var b := Mats.model("stetec", true); g.n.dlan_p.add_child(b); b.rotation.x = 2.75 if g.act == "mavnuti" else 1.6; var t := b.find_child("barva", true, false); if t: Mats.tint(t, c)
func _puda() -> void:      # půda domu: prkna, šikmé trámy, okno, police
	for i in 16: _box(Vector3(12, .3, .96), Vector3(0, -.15, -5.5 + i), "drevo", Color(.78, .60, .46).lightened(.08 * (i % 3)))
	for i in 14: _box(Vector3(.95, 7, .25), Vector3(-6 + i, 3.4, -5.6), "drevo", Color(.62, .46, .40).lightened(.06 * (i % 3)))
	for i in 14: _box(Vector3(.25, 7, .95), Vector3(6.1, 3.4, -5.4 + i), "drevo", Color(.58, .43, .40).lightened(.06 * ((i + 1) % 3)))
	_put("okno_vitraz", 0, .7, -5.35, 0, 1.0); _put("regal_knih", -3.6, 0, -4.9); _put("regal_knih", 5.6, 0, 1.6, -90); _put("kniha_hromada", 4.6, 0, -4.2, 20, 1.2); _put("truhla", 3.0, 0, -4.4, -10); _put("svicen", 5.2, 0, -2.6, 0, .9)
	_put("kniha_hromada", -5.0, 0, -2.6, 60, 1.0); _light(Vector3(4.6, 2.2, -2.2), Color(1, .74, .42), 2.2, 7)
func scena(id: String) -> void:
	for c in get_children(): if c != _cam: c.queue_free()
	if _cam.get_parent() == null: add_child(_cam)
	_cam.pitch = 26; _cam.dist = 24; _cam.odst = 24; _cam.current = true; RenderingServer.global_shader_parameter_set("g_malba_vse", 1.0)
	if id in ["uvod_1", "uvod_2", "uvod_4"]:
		_st = Styly.S.jeskyne.duplicate(true); _st.mlha = Color(.16, .11, .20); _st.slunce = Color(1, .84, .66); _st.slunce_e = .85; _st.ambient = Color(.62, .52, .80); _st.ambient_e = .8; _st.mlha_y = -20.0
		if id == "uvod_2": _st.slunce = Color(.60, .66, 1.0); _st.ambient = Color(.44, .42, .80)
		var e := WorldEnvironment.new(); e.environment = Styly.environment(_st); add_child(e); add_child(Styly.sun(_st)); _puda()
	else:
		var d := Dekorace.new(); add_child(d); d.les(); for c in d.get_children(): if c is Rig or (c is Node3D and (c as Node3D).position.is_equal_approx(Vector3(-3.4, 0, 3.0))) or (id != "zaver_3" and c is Node3D and (c as Node3D).position.is_equal_approx(Vector3(.6, 0, -1.6))): c.queue_free()
	match id:
		"uvod_1":
			_put("kniha_velka", .9, 0, -.9, -45, 1.7); _light(Vector3(-.6, 2.4, 1.0), Color(1, .86, .5), 2.6, 6); var i := 0
			for k in ["anicka", "kubik", "lucinka"]: var g := _who(k, -1.7 + i * 1.0, .12, .1 + i * 1.0, -45, "nitky", 1.15); Nitky.na(self, g, 3, 9.0, .6); i += 1
			_cam.dist = 17; _cam.odst = 17; _cam.jump_to(Vector3(-.3, .75, .5))
		"uvod_2":
			_light(Vector3(-.4, 2.8, 1.6), Color(1, .84, .55), 2.8, 7); _box(Vector3(7.5, .3, 3.2), Vector3(.2, .0, .6), "drevo", Color(.86, .42, .36)); var i := 0
			for k in ["kral", "anicka", "kubik", "lucinka", "princezna"]: var g := _who(k, -2.0 + i * 1.0, .2, -1.4 + i * 1.0, -45, "nitky" if i in [1, 2, 3] else "stoj", 1.0); Nitky.na(self, g, 3, 9.0, .6); i += 1
			_cam.dist = 20; _cam.odst = 20; _cam.jump_to(Vector3(.1, .9, .5))
		"uvod_3":
			var kk := _who("kankal", 3.0, 0, .2, 5, "beh", 1.35); kk.speed = 1.0; for q in [[1.4, 1.0, "kanka"], [1.0, -.9, "kanka"], [4.6, -1.0, "letavka"]]: _who(q[2], q[0], 0 if q[2] == "kanka" else 1.3, q[1], -45, "stoj")
			for i in 14: var a := i * 2.4; var k := MeshInstance3D.new(); var pm := SphereMesh.new(); pm.radius = .3 + .4 * fmod(i * .37, 1.0); pm.height = .12; k.mesh = pm; k.material_override = Mats.get_mat("lesk.inkoust", true); add_child(k); k.set_instance_shader_parameter("odstin", Color(.13, .08, .32)); k.position = Vector3(1.6 + cos(a) * (.5 + i * .17), .02, .2 + sin(a) * (.5 + i * .12))
			_cam.dist = 19; _cam.odst = 19; _cam.jump_to(Vector3(2.8, .7, .1))
		"uvod_4":
			_put("kniha_velka", .9, 0, -.9, -45, 1.7); var h := _who("kubik", -.7, .8, .6, 110, "skok"); _brush(h, Color("ff5a4d")); var g := _who("anicka", -2.0, 0, 2.2, 120, "beh"); g.speed = .8; _brush(g, Color("4aa8ff")); var l := _who("lucinka", -2.6, 0, .2, 100, "beh"); l.speed = .9; _brush(l, Color("ffcf3f")); _light(Vector3(.8, 1.8, -.4), Color(1, .9, .6), 5.0, 6); var j := _who("jiskra", .7, 2.2, -.2, -100); j.wings(30, .6); _cam.dist = 21; _cam.odst = 21; _cam.jump_to(Vector3(-.1, .8, .3))
		"zaver_1":
			var i := 0
			for k in ["kubik", "lucinka", "anicka", "kankal_barevny"]: var a := i * TAU / 4 + .4; var g := _who(k, 2.6 + cos(a) * 1.15, 0, .1 + sin(a) * 1.15, -45 + [20, -20, 30, -30][i], "jasa"); g.speed = 0.0; i += 1
			for q in 7: var n := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = .30 + q * .02; t.outer_radius = t.inner_radius + .03; n.mesh = t; n.material_override = Mats.get_mat("hladka", true); add_child(n); n.position = Vector3(1.0 + q * .55, .05 + .015 * (q % 2), 1.6 + sin(q * 2.0) * .5); n.rotation = Vector3(.06, q, 0)
			_cam.dist = 17; _cam.odst = 17; _cam.jump_to(Vector3(2.6, .6, .2))
		"zaver_2":
			var i := 0
			for k in "NEKONEC": var q := _put("pismeno_" + k, 1.35 + i * .58, .1, -2.6 + i * .58, -45, 1.2); Mats.tint(q, Konec._ink(Color.from_hsv(i / 7.0, .65, 1))); Konec._latka(q); i += 1
			var o := _put("oci_konec", 3.09, .5, -.86, -45, .75); o.translate(Vector3(0, .05, .25)); var j := 0
			for k in ["kubik", "sova", "anicka", "kankal_barevny", "lucinka"]: _who(k, 1.0 + j * .8, 0, -.6 + j * .8, 135 - 20 + j * 10, "sedi"); j += 1
			_cam.dist = 20; _cam.odst = 20; _cam.jump_to(Vector3(2.9, .8, .1))
		"pozy":      # kontrola pohybů hrdiny a dlouhých sukní
			var q := 0
			for ps in ["stoj", "beh", "skok", "pad", "drep", "tlaci", "nese"]:
				var h := _who(["kubik", "anicka"][q % 2], -1.6 + q * 1.05, 0, .2 + (q % 2) * 1.5 - q * .05, -45 + 60, ps); _brush(h, Color("ff5a4d")); if q == 0: h.play("mavnuti", 1.4); h.n.dlan_p.get_child(-1).rotation.x = 2.75
				h.speed = 1.0 if ps in ["beh", "tlaci", "nese", "drep"] else 0.0; q += 1
			for k in ["jezibaba", "princezna", "kral", "rampouch"]: var h := _who(k, -3.0 + q * .9 - 5.0, 0, -2.2, 10, "beh"); h.speed = 1.0; q += 1
			_cam.dist = 17; _cam.odst = 17; _cam.jump_to(Vector3(1.6, .5, .2))
		"zaver_3":
			var i := 0
			for k in ["princezna", "snehulak", "permonik", "kubik", "kankal_barevny", "anicka", "lucinka", "jezibaba", "brcal", "rampouch", "skvarek", "zajic"]:
				var a := i * TAU / 12.0; _who(k, 3.0 + cos(a) * 2.6, 0, .1 + sin(a) * 2.4, -45, "jasa"); i += 1
			_cam.dist = 27; _cam.odst = 27; _cam.jump_to(Vector3(2.8, .7, 0))
static func sceny(m: Main) -> void:
	var f := Fotograf.new(); m.swap(f)
	for id in Game.args.get("jen", "uvod_1,uvod_2,uvod_3,uvod_4,zaver_1,zaver_2,zaver_3").split(","):
		f.scena(id); await m.get_tree().create_timer(.7).timeout; await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [Game.args.snimek, id])
	m.get_tree().quit()
## Obrázky do přehledu Jak se hraje: --uroven=u11 (a u12) --vse=1 --volej=zk_nav --snimek=složka/nav.png uloží nav_<karta>.png. mista = [karta, x, z, natočení postavy].
static func navod(L: Level, mista: Array) -> void:
	L.talking = false; for q in L.things: if q is Lekce: q.hotovo = true
	var pl: Hrac = L.player; pl.frozen = false; L.hud.root.visible = true; for c in L.hud.root.get_children(): if c is CanvasItem and not c is Paleta: c.visible = false
	for q in mista:
		pl.global_position = L.floor_pos(Vector3(q[1], 0, q[2])) + Vector3.UP * .05; pl.set_physics_process(true); pl.velocity = Vector3.ZERO; pl.pal = -1.0; pl.call("_set_crouch", false); pl.rig.pose = ""; pl.dir = Vector3(-.7, 0, .7).rotated(Vector3.UP, q[3]).normalized(); L.cam.stale = true; L.cam.vyhledy = []; L.cam.jump_to(pl.global_position); L.zoom = 12.5; L.cam.odst = 12.5; L.cam.dist = 12.5; L.jiskra.visible = q[0] == "rada"
		if q[0] == "stetec": L.nepritel("kanka", q[1] + 1.3, q[2] + .5); L.add_child(L.enemies[-1]); L.enemies[-1].setup()
		if q[0] == "nos": for v in L.things: if v is Nosit and v.p.get("model", "") == "pismeno_M": pl.pick(v); break
		await L.cekej(1.0); pl.set_physics_process(false); L.cam.jump_to(pl.global_position); await L.cekej(.6); L.cam.jump_to(pl.global_position)
		if q[0] == "rada": L.jiskra.set_process(false); L.jiskra.set_physics_process(false); L.jiskra.global_position = pl.global_position + Vector3(.9, 1.0, 0)
		if q[0] == "skok": pl.global_position.y += 1.0; pl.rig.pose = "skok"; await L.cekej(.2)
		if q[0] == "drep": pl.call("_set_crouch", true); pl.rig.pose = "drep"; await L.cekej(.2)
		if q[0] == "paleta": pl.zas = {"r": 3, "b": 3, "y": 3}; pl.pal = .5; await L.cekej(.3)
		if pl.held: pl.rig.pose = "nese"; pl.held.global_position = pl.global_position + Vector3.UP * 1.12; pl.held.rotation.y = pl.rig.rotation.y; await L.cekej(1.0)
		for i in 3: await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png(str(Game.args.snimek).get_base_dir() + "/nav_%s.png" % q[0]); if pl.held: pl.held.visible = false; pl.held = null
	L.get_tree().quit()
