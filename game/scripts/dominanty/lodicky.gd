class_name Lodicky
extends Vec
## Papírové lodičky se svíčkou pomalu krouží po vodě. mista = [[x, z, poloměr, model?], ...]
var _l := []
func setup() -> void:
	for q in p.mista: var n := Mats.model(q[3] if q.size() > 3 else p.get("model", "lodicka_svicka"), true); add_child(n); n.scale = Vector3.ONE * float(p.get("meritko", 1.0)); _l.append([n, Vector3(q[0], p.y, q[1]), q[2], q[0] * 1.7, n.find_child("plamen", true, false)])
func tick(_dt: float) -> void:
	if (L.cam.target - global_position).length() > 32.0: return
	for l in _l:
		var a: float = l[3] + t * .16; var n: Node3D = l[0]; n.global_position = l[1] + Vector3(cos(a) * l[2], -.05 + sin(t * 1.4 + l[3]) * .03, sin(a) * l[2]); n.rotation = Vector3(sin(t * 1.1 + l[3]) * .05, -a - PI * .5, sin(t * 1.3 + l[3]) * .06)
		if l[4]: l[4].scale = Vector3(1, 1.0 + .18 * sin(t * 9.0 + l[3]), 1); Mats.glow(l[4], .6)
