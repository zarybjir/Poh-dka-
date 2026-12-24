class_name Tunel
extends Vec
## Nízký průlez: nadedná se jen v podřepu. delka v ose x nebo z, sirka.
func setup() -> void:
	var l: float = p.get("delka", 2.0); var w: float = p.get("sirka", 3.0); var ax: bool = p.get("osa", "x") == "x"; var h: float = p.get("h", 1.5); var mm: String = p.get("model", "kmen_tunel"); reach = 0
	solid(Vector3(l, h, w) if ax else Vector3(w, h, l), Vector3(0, .66 + h * .5, 0), 1); m = Mats.model(mm); add_child(m); m.scale = Vector3(l / 2.0, 1, w / 3.0); if not ax: m.rotation.y = PI / 2
