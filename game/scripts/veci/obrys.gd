class_name Obrys
extends Vec
## Papír, na kterém se hráč nechá obkreslit. Obrys pak zopakuje jeho pohyb a zůstane stát tam, kde hráč skončil (drží desky).
## Pohádka: nahrává se, dokud hráč nestojí na desce nebo znovu nepoužije tlačítko. Jinak nejvýš cas sekund. Hrdina: po dojití obrys chvíli drží a začne znovu.
var _h: Hrac = null
var _z := []
var _i := 0
var _r: Rig = null
var _drz := 0.0
var _rek := false
var _ram: Node3D
func setup() -> void:
	reach = .5; m = Node3D.new(); add_child(m); var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1.7, .06, 1.7); q.mesh = b; q.material_override = Mats.get_mat("papir", true); q.position.y = .03; m.add_child(q)
	for i in 4: var l := MeshInstance3D.new(); var c := BoxMesh.new(); c.size = Vector3(1.86, .10, .12); l.mesh = c; l.material_override = Mats.get_mat("drevo", true); Mats.tint(l, Color("c98a52")); l.position = Vector3(0, .05, .87).rotated(Vector3.UP, i * PI / 2); l.rotation.y = i * PI / 2; m.add_child(l)
	_ram = model("stetec", true); _ram.rotation = Vector3(0, .6, 1.3); _ram.position = Vector3(1.05, .16, .3); var ik := Ikona.new(); add_child(ik); ik.position.y = 1.7; ik.setup("stetec", .8)      # fialový tvar tu sváděl k barvení
func can_use(q: Hrac) -> bool: return _h == null and q.held == null and near(1.3)
func use(q: Hrac) -> void:
	if _r: _r.queue_free(); _r = null
	L.duchove.erase(self); _h = q; _z = []; _i = 0; Zvuk.play("obrys"); q.rig.squash(-.3); L.burst(q.global_position + Vector3.UP * .5, Color(1, 1, 1), 16, "hvezda"); pop(1.1); if not _rek: _rek = true; L.jiskra_say("obrys_1")
## Místo, které obrys drží (pro desky).
func stopa() -> Vector3: return _r.global_position if is_instance_valid(_r) and _i >= _z.size() - 1 else Vector3(0, -999, 0)
func tick(dt: float) -> void:
	if _h:
		if _h.dead: _h = null; _z = []; return
		var g := _h.rig; _z.append([_h.global_position, g.rotation.y, g.pose, g.speed]); if Engine.get_physics_frames() % 5 == 0: L.tecka(_h.global_position)
		var stoji: bool = L.things.any(func(d): return d is Deska and d.v and d.u_mne(_h, .75, .6)) and Vector2(_h.velocity.x, _h.velocity.z).length() < .3
		if _z.size() > 30 and (stoji and t - _sto > .8 or _z.size() * dt > float(p.get("cas", 14.0))): _hotovo()
		if not stoji: _sto = t
	elif _r and is_instance_valid(_r):
		if _i < _z.size() - 1:
			_i += 1; var e: Array = _z[_i]; _r.global_position = e[0]; _r.rotation.y = e[1]; _r.pose = e[2]; _r.speed = e[3]
			if _i == _z.size() - 1: _r.pose = "stoj"; _r.speed = 0.0; _drz = 0.0; Zvuk.play("razitko", 1.4, -8)
		else:
			_drz += dt
			if not _ohlas and _drz > .5 and L.ticho():      # až když opravdu dojde a stojí
				_ohlas = true; if L.things.any(func(d): return d is Deska and d.v and d.global_position.distance_to(_r.global_position) < .85): L.jiskra_say("obrys_2", true)
				elif not L.things.any(func(d): return d is Deska and d.v and d.u_mne(L.hrac(global_position), .75, .6)): L.jiskra_say("obrys_3")
			if p.get("dokola", Game.diff == 2) and _drz > float(p.get("drzi", 6.0)): _i = 0
var _sto := 0.0
var _ohlas := true          # už zaznělo, jak obrys dopadl
func _hotovo() -> void:
	var k := _h.kdo; _h = null; _r = Rig.new(k); L.add_child(_r); L.sketchify(_r.m, Color("7a6cf0")); _i = _z.size() - 1; _r.global_position = _z[_i][0]; _r.rotation.y = _z[_i][1]; _r.pose = "stoj"; L.duchove.append(self); Zvuk.play("vyreseno", 1.2, -4); L.burst(_r.global_position + Vector3.UP * .6, Color("b9b0ff"), 20, "hvezda"); _ohlas = false; flag()
	if Game.diff == 2: _i = 0
