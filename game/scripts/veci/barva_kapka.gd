class_name BarvaKapka
extends Vec
## Kapka barvy po zahnané kaňce: jedna porce na paletu.
var _s := Vector3.ZERO
var _vek := 0.0
func setup() -> void:
	m = model("kapka", true); Mats.tint(m, Hra.c(p.barva)); Mats.glow(m, .5); m.scale = Vector3.ONE * 1.5; _s = global_position
func tick(dt: float) -> void:
	_vek += dt; m.position.y = .35 + absf(sin(t * 2.4)) * .14 + maxf(0.0, sin(minf(1.0, _vek * 2.2) * PI)) * .8; m.rotation.y = t * 2.0
	if _vek < .35: return
	for h in L.hraci:
		if u_mne(h, 1.15, 1.6) and h.unese(p.barva): h.pridej(p.barva); Zvuk.play("namoceni", 1.3, -4); L.burst(global_position + Vector3.UP * .5, Hra.c(p.barva), 10); enabled = false; L.things.erase(self); queue_free(); return
	if _vek > 25.0: L.things.erase(self); queue_free()
