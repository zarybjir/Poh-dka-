class_name Krystal
extends Vec
## Cíl paprsku.
var v := false
func setup() -> void: m = model("krystal_cil"); solid(Vector3(.7, 1.0, .7), Vector3(0, .5, 0)); Mats.tint(part("barva"), Color(.5, .5, .6))
func lit(o: bool) -> void:
	if o == v: return
	v = o; flag(v); Mats.tint(part("barva"), Color(1, .9, .4) if v else Color(.5, .5, .6)); if v: Zvuk.play("spravne"); pop(1.2); L.burst(global_position + Vector3.UP, Color(1, .9, .4), 16)
