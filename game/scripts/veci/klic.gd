class_name Klic
extends Vec
var _y := 0.0
func setup() -> void: m = model("klic"); m.position.y = .5; if p.has("kdyz"): visible = false
func tick(_dt: float) -> void:
	if not enabled: return
	if p.has("kdyz"):
		if not visible and on(): visible = true; pop(1.6); Zvuk.play("spravne"); L.burst(global_position + Vector3.UP * .5, Color(1, .85, .3), 14)
		if not visible: return
	m.rotation.y = t * 1.8; m.position.y = .5 + sin(t * 2.5) * .08
	if near(.9, 1.4): enabled = false; pl().keys += 1; flag(); Zvuk.play("klic"); L.fly_to_hud(global_position, "klic"); visible = false; L.hud.refresh()
