class_name Krystal
extends Vec
## Cíl paprsku. barva = rozsvítí ho jen paprsek téhle barvy.
var v := false
var _c := Color(1, .9, .4)
func setup() -> void:
	m = model("krystal_cil"); solid(Vector3(.7, 1.0, .7), Vector3(0, .5, 0)); Mats.tint(part("barva"), Color(.5, .5, .6)); if p.has("barva"): _c = Hra.c(p.barva); L.recept(L.icon(self, p.barva, 2.0), p.barva)
func lit(o: bool) -> void:
	if o == v: return
	v = o; flag(v); Mats.tint(part("barva"), _c if v else Color(.5, .5, .6)); if v: Zvuk.play("spravne"); pop(1.2); L.burst(global_position + Vector3.UP, _c, 16)
