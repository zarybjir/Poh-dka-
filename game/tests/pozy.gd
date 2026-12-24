extends Node3D
## Zkouška kloubů a tvarů: všechny kombinace model x póza x natočení v mřížce. MODELY=a,b POZY=klid,krok,skok,drep,nahoru OTOCE=0,35,90,180 UHLY=8,38 ROZESTUP=1.6 CEPICE=cep_x KLOBOUK_VZDY=1 OUT=x.png
## SLOUPCU = počet sloupců, VYSKA = výška řádku vůči ROZESTUP, STRED = výška středu záběru.
## Modely čte přímo z glb (bez importu). Pro víc úhlů kamery přidá k názvu souboru _<úhel>.
const P := {
	"klid": {}, 
	"krok": {"noha_l": Vector3(-.75, 0, 0), "noha_p": Vector3(.75, 0, 0), "ruka_l": Vector3(.7, 0, 0), "ruka_p": Vector3(-.7, 0, 0), "predlokti_l": Vector3(-.5, 0, 0), "predlokti_p": Vector3(-.7, 0, 0), "hlava": Vector3(.05, .15, 0), "telo": Vector3(.08, 0, 0), "ocas": Vector3(0, .4, 0), "ocas2": Vector3(0, .4, 0)},
	"skok": {"noha_l": Vector3(-1.1, 0, 0), "noha_p": Vector3(.5, 0, 0), "ruka_l": Vector3(0, 0, 1.6), "ruka_p": Vector3(0, 0, -1.6), "predlokti_l": Vector3(0, 0, .5), "predlokti_p": Vector3(0, 0, -.5), "hlava": Vector3(-.25, 0, 0), "kridlo_l": Vector3(0, 0, .6), "kridlo_p": Vector3(0, 0, -.6), "celist": Vector3(.4, 0, 0)},
	"drep": {"telo": Vector3(.35, 0, 0), "hlava": Vector3(-.3, 0, 0), "noha_l": Vector3(-1.2, .3, 0), "noha_p": Vector3(-1.2, -.3, 0), "ruka_l": Vector3(-.6, 0, .2), "ruka_p": Vector3(-.6, 0, -.2), "predlokti_l": Vector3(-1.0, 0, 0), "predlokti_p": Vector3(-1.0, 0, 0)},
	"nahoru": {"ruka_l": Vector3(-.2, 0, 2.4), "ruka_p": Vector3(-.2, 0, -2.4), "hlava": Vector3(-.2, .3, 0), "kridlo_l": Vector3(0, 0, -.6), "kridlo_p": Vector3(0, 0, .6)},
	"nese": {"ruka_l": Vector3(-1.3, 0, 0), "ruka_p": Vector3(-1.3, 0, 0), "predlokti_l": Vector3(-.4, 0, 0), "predlokti_p": Vector3(-.4, 0, 0), "hlava": Vector3(0, -.4, 0)},
	"stetec": {"ruka_p": Vector3(-.9, 0, -.2), "predlokti_p": Vector3(-.8, 0, 0)},
	"mrk": {}}
func ev(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) else d
func glb(n: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(ProjectSettings.globalize_path("res://models/%s.glb" % n), s); var r: Node3D = d.generate_scene(s); Mats.apply(r, true); return r
func _ready() -> void:
	var st: Dictionary = Styly.S[ev("STYL", "les")].duplicate(); st.mlha_y = -50.0
	var we := WorldEnvironment.new(); we.environment = Styly.environment(st); add_child(we); add_child(Styly.sun(st)); RenderingServer.global_shader_parameter_set("g_malba_vse", 1.0)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); fl.mesh = pm; fl.material_override = Mats.get_mat("papir"); fl.set_instance_shader_parameter("odstin", Color(.74, .80, .66)); add_child(fl)
	var L := ev("MODELY", "").split(","); var PZ := ev("POZY", "klid").split(","); var O := ev("OTOCE", "0,35,90,180").split(","); var g := float(ev("ROZESTUP", "1.6")); var R := Kamera.right(); var U := Vector3(.707, 0, -.707); var nn := L.size() * PZ.size() * O.size(); var cols := int(ev("SLOUPCU", str(mini(nn, ceili(sqrt(nn * 1.6 * float(ev("VYSKA", "1.0")) - .01)))))); var rows := ceili(float(nn) / cols); var ix := 0
	var uhly := ev("UHLY", "8,38").split(","); var w := g * cols; var all: Array = []
	for i in L.size():
		for j in PZ.size():
			for k in O.size():
				var m := glb(L[i]); m.rotation.y = deg_to_rad(-45.0 + float(O[k])); add_child(m); all.append([m, ix % cols, ix / cols]); ix += 1
				for n in P[PZ[j]]:
					var x := m.find_child(n, true, false)
					if x: x.rotation = P[PZ[j]][n]
				if PZ[j] == "drep":
					for n in ["telo", "noha_l", "noha_p"]:
						var x := m.find_child(n, true, false)
						if x and x.get_parent().name == "koren": x.position.y -= .1
				if PZ[j] == "mrk":
					for n in ["oko_l", "oko_p"]:
						var x := m.find_child(n, true, false)
						if x: x.scale.y = .1
				if PZ[j] == "stetec":
					var x := m.find_child("dlan_p", true, false)
					if x: var q := glb("stetec"); x.add_child(q); q.rotation = Vector3(1.2, 0, 0)
				if ev("CEPICE", "") != "":
					var x := m.find_child("klobouk", true, false); var c := ev("CEPICE", "").split(","); var cn := c[(k if c.size() > 1 else 0) + i * O.size() if c.size() > O.size() else (k % c.size())]
					if x: x.add_child(glb(cn))
					var y := m.find_child("cupryna", true, false)
					if y and ev("CUPRYNA", "0") == "0": y.visible = false
	for a in uhly:
		var k := Kamera.new(); k.pitch = float(a); add_child(k); k.near = .5; var vr := g * float(ev("VYSKA", "1.0"))
		var asp := get_viewport().get_visible_rect().size.aspect(); var h := maxf(w / asp, rows * vr); k.dist = h * .5 / tan(deg_to_rad(10)) * 1.02
		for e in all:
			if e[0].get_parent() == null: continue
			var row: float = (rows - 1) * .5 - e[2]; e[0].position = R * (e[1] - (cols - 1) * .5) * g
			var kp := deg_to_rad(k.pitch); e[0].position += (Vector3.UP * cos(kp) + U * sin(kp)) * row * vr; fl.visible = rows == 1
		k.jump_to(Vector3(0, float(ev("STRED", str(g * .45 * float(ev("VYSKA", "1.0"))))) - .8, 0)); k.current = true
		for i in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var f := OS.get_environment("OUT"); f = f if uhly.size() == 1 else "%s_%s.%s" % [f.get_basename(), a, f.get_extension()]; var im := get_viewport().get_texture().get_image()
		if f.ends_with("jpg"): im.save_jpg(f, .9)
		else: im.save_png(f)
		k.queue_free()
	get_tree().quit()
