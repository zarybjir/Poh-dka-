class_name Cil
extends Vec
func setup() -> void: m = model("cil"); reach = 1.0
func tick(_dt: float) -> void: 
	if p.has("kdyz") and not on(): visible = false; return
	visible = true; if near(1.7, 1.6) and not L.finished: L.finish()
