class_name Pismeno
extends Vec
## Zlatá slabika, cislo 0..2 v rámci úrovně. k = slovo jiné úrovně (v lese jsou slova tří).
func setup() -> void: m = model(Zlata.model(p.get("k", L.id), p.get("cislo", 0))); m.scale = Vector3.ONE * 1.25; m.position.y = .35
func tick(_dt: float) -> void:
	if not enabled: return
	if p.has("kdyz") and not on(): visible = false; return
	visible = true; m.rotation.y = -.785 + sin(t * 1.4) * .6; m.position.y = .35 + sin(t * 2.2) * .07
	if near(.95, 1.3): enabled = false; visible = false; L.got_letter(p.get("cislo", 0), global_position + Vector3.UP * .5, p.get("k", ""))
