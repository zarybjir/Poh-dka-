class_name Srdicko
extends Vec
func setup() -> void: m = model("srdicko"); m.position.y = .4
func tick(_dt: float) -> void:
	if not enabled: return
	m.rotation.y = t * 1.5; m.position.y = .4 + sin(t * 3.0) * .06
	for h in L.hraci: if enabled and u_mne(h, .85, 1.3) and h.heal(): enabled = false; visible = false; Zvuk.play("srdicko"); L.burst(global_position + Vector3.UP * .5, Color(1, .4, .5), 12)
