class_name Houbicky
extends Vec
## Řada malých hub podél cesty: každá se rozsvítí a zazvoní, když kolem ní hráč projde.
var _h := []
func setup() -> void:
	for q in p.mista: var n := Mats.model("houby_svitici_male", true); add_child(n); n.global_position = Vector3(q[0], L.floor_at(q[0], q[1]), q[1]); n.scale = Vector3.ONE * 1.5; n.rotation.y = q[0] * 3.0; _h.append([n, 0.0])
func tick(dt: float) -> void:
	for i in _h.size():
		var h: Array = _h[i]; var bl := L.u(h[0].global_position, 1.9)
		if bl and h[1] < .1: Zvuk.play("zvonek_%d" % (1 + (i + int(p.get("ton", 0))) % 6), 1.0, -5); L.burst(h[0].global_position + Vector3.UP * .4, Color(1.6, 1.3, .5), 7, "prach"); var w := create_tween(); w.tween_property(h[0], "scale", Vector3(1.75, 1.2, 1.75), .08); w.tween_property(h[0], "scale", Vector3.ONE * 1.5, .5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		h[1] = 1.0 if bl else maxf(0.0, h[1] - dt * .25); Mats.glow(h[0], h[1] * 1.6)
