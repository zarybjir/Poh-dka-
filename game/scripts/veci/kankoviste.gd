class_name Kankoviste
extends Vec
## Převržený kalamář: když kolem není žádná kaňka, vyleze z něj nová. Dítě tak nemůže o svoje nářadí přijít. druh, okruh = kam až se kaňky počítají.
var _e: Nepritel
var _c := 1.0
func setup() -> void: m = model("kankoviste"); m.rotation.y = -.785; reach = .5; solid(Vector3(.8, .8, .8), Vector3(.25, .4, -.25))
func tick(dt: float) -> void:
	if not L.ready_ or not near(16.0, 6.0) or L.talking or L._spech(): return
	var r: float = p.get("okruh", 8.0)
	if is_instance_valid(_e) and not _e.dead or L.things.any(func(q): return q is Kamarad and not q.nese and q.global_position.distance_to(global_position) < r) or L.hraci.any(func(h): return h.held is Kamarad): _c = 3.0; return
	_c -= dt; if _c > 0.0: return
	_c = 6.0; var g := global_position + Kamera.right() * -.9 - Kamera.up_dir() * .9; if not L.is_floor(g.x, g.z): g = global_position
	pop(1.12); Zvuk.play("kanka_skok", .8, -4, global_position); L.burst(g + Vector3.UP * .3, Color("3a2a8c"), 14)
	_e = Nepritel.new(); _e.L = L; _e.druh = p.get("druh", "kanka"); _e.p = {"hned": true}; _e.position = Vector3(g.x, L.floor_at(g.x, g.z), g.z); L.enemies.append(_e); L.add_child(_e); _e.setup()
