class_name Nora
extends Vec
## Králičí nora: zkratka na druhý konec lesa. Dokud ji zajíc nevyhrabe, je tu jen hromádka hlíny. kam = [x, z], kdyz = příznak, kterým se vyhrabe.
var _o := false
var _h: Node3D
func setup() -> void: m = model("nora"); m.rotation.y = -.785; m.visible = false; reach = .7
func tick(_dt: float) -> void:
	if _o or not on(): return
	_o = true; m.visible = true
	if L.time > 1.0: L.kresli(m, .8); L.burst(global_position + Vector3.UP * .5, Color("a87848"), 24, "prach")
func can_use(q: Hrac) -> bool: return _o and q.held == null
func use(_q: Hrac) -> void: Zvuk.play("drep", .8); if L.pruvodce: L.pruvodce._schovej(); L.prenes(Vector3(p.kam[0], 0, p.kam[1]))
