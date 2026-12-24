class_name Vedro
extends Vec
func setup() -> void: m = model("vedro"); reach = .3; solid(Vector3(.6, .6, .6), Vector3(0, .3, 0))
func paintable() -> bool: return true
func can_use(q: Hrac) -> bool: return q.held == null and q.color != ""
func use(q: Hrac) -> void: painted(q)
func painted(q: Hrac) -> void: q.set_color(""); pop(); Zvuk.play("vymyti"); L.burst(global_position + Vector3.UP * .6, Color(.8, .95, 1), 12)
