class_name Houba
extends Vec
## Pružicí muchomůrka. v = rychlost odrazu (12 ≈ 3,2 m).
func setup() -> void: m = model("houba_pruzna"); reach = .4; if p.has("odstin"): Mats.tint(part("klobouk"), Color(p.odstin))
func tick(_dt: float) -> void:
	for h in L.hraci: _odraz(h)
func _odraz(h: Hrac) -> void:
	var d := h.global_position - global_position
	if Vector2(d.x, d.z).length() < .85 and d.y > .35 and d.y < 1.15 and h.velocity.y <= .5 and not h.dead:
		h.bounce(p.get("v", 12.0)); Zvuk.play("skok_houba", randf_range(.95, 1.05)); pop(1.0); Game.rumble(.2, .3, .12); var tw := create_tween(); m.scale = Vector3(1.3, .5, 1.3); tw.tween_property(m, "scale", Vector3.ONE, .5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
