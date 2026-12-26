class_name Dekorace
extends Node3D
## Malá scéna pro titulní obrazovku a závěr (používá stejný terén jako úrovně).
var L := Level.new()
func les(vyhled := false) -> void:
	L.world = 0; L.id = "titul"; L.styl = Styly.S.les.duplicate(true); L.styl.svet = "les"; Mats.svet = "les"; if vyhled: L.ter.vyhledy.append([Vector2(4.4, -1.6), 11.0, 34.0])
	L.pole(-12, -5, 30, 9, 0); L.cesta([[-12, 1], [18, 1]], 2.2); L.voda(9, -5, 3, 9)
	for k in [[2, 0], [-3, -3], [5, -3.4], [8, -2], [-6, 0], [0, -1], [4, 0], [-1, 1], [6, 1]]: L._keep.append(Vector2(k[0], k[1]))
	L._keep.append(Vector2(-3, -3)); L.ter.styl = L.styl; L.ter.build(); L._scatter(); L._water(); add_child(L.ter)
	var e := WorldEnvironment.new(); e.environment = Styly.environment(L.styl); add_child(e); add_child(Styly.sun(L.styl)); RenderingServer.global_shader_parameter_set("g_malba_vse", 1.0)
	_put("chaloupka_pernik", -3.5, -3.2, 20); _put("most_drevo", 10.5, 1, 0); _put("kniha_velka", 4.6, -2.0, -30); _put("kasna", 7.6, -2.8, 0); _put("kalisek", .6, -1.6, 0, Color("e8443a")); _put("houba_pruzna", 6.8, 2.6, 0); _put("lampa", 9.6, 3.0, 0)
	# než příběh skončí, visí děti na nitkách; potom tančí a Kaňkal s nimi
	var konec: bool = Game.save.zaver; var i := 0
	for k: String in ["anicka", "kubik", "lucinka"]:
		var g := _who(k, 1.3 + i * 1.05, -.1 + i * 1.05, -45, "jasa" if konec else "nitky"); g.scale = Vector3.ONE * 1.5; i += 1
		if not konec: g.position.y = .1; Nitky.na(self, g, 3, 12.0, .6)
	if konec: _who("kankal_barevny", .2, -1.0, -45, "jasa").scale = Vector3.ONE * 1.3
	else: _who("kankal", 6.3, -2.6, -45, "stoj").scale = Vector3.ONE * 1.2
	_who("jezek", 6.2, .6, -70, "stoj"); _who("kanka", 8.0, 1.8, -120, "stoj")
	var j := _who("jiskra", 3.6, -.6, -45, "stoj"); j.position.y = 2.2; j.wings(38, .6)
func _put(m: String, x: float, z: float, r: float, c := Color.WHITE) -> void: var n := Mats.model(m); add_child(n); n.position = Vector3(x, 0, z); n.rotation.y = deg_to_rad(r); var b := n.find_child("barva", true, false); if b and c != Color.WHITE: Mats.tint(b, c)
func _who(m: String, x: float, z: float, r: float, ps: String) -> Rig: var g := Rig.new(m); g.pose = ps; add_child(g); g.position = Vector3(x, 0, z); g.rotation.y = deg_to_rad(r); return g
func _exit_tree() -> void: L.things.clear(); L.free.call_deferred()
