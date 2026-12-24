class_name Pismeno
extends Vec
## Zlaté písmeno, cislo 0..2 v rámci úrovně.
func setup() -> void: m = model("pismeno_" + str(Hud.LET(L.id, p.get("cislo", 0)))); m.position.y = .35
func tick(_dt: float) -> void:
	if not enabled: return
	if p.has("kdyz") and not on(): visible = false; return
	visible = true; m.rotation.y = -.785 + sin(t * 1.4) * .6; m.position.y = .35 + sin(t * 2.2) * .07
	if near(.95, 1.3): enabled = false; visible = false; L.got_letter(p.get("cislo", 0), global_position + Vector3.UP * .5)
