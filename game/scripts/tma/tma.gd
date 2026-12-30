class_name Tma
extends Node
## Úplná tma na kus stránky: slunce a okolí zhasnou, každé dítě má kolem sebe jen kruh světla. sila = kolik světla zbude.
var L: Level
var _s := {}
var _l := []
static func zapni(L_: Level, sila := .12) -> Tma:
	var q := Tma.new(); q.L = L_; L_.add_child(q); var e := L_._env.environment; q._s = {"s": L_._slunce.light_energy, "o": e.ambient_light_energy}; Zvuk.play("den_noc", .7); q._na(sila, .3 + sila)
	for h in L_.hraci: var o := OmniLight3D.new(); o.light_color = Color(1, .88, .62); o.light_energy = 1.5; o.omni_range = 6.5; o.position.y = 2.6; h.add_child(o); q._l.append(o)
	return q
func _na(a: float, b: float) -> void: var w := create_tween().set_parallel(); w.tween_property(L._slunce, "light_energy", _s.s * a, L.dl(.8)); w.tween_property(L._env.environment, "ambient_light_energy", _s.o * b, L.dl(.8))
## Tma ustoupí jen zčásti (0 tma, 1 den).
func svetlo(k: float) -> void: _na(lerpf(.12, 1.0, k), lerpf(.42, 1.0, k))
func vypni() -> void:
	_na(1.0, 1.0); for o in _l: if is_instance_valid(o): o.queue_free()
	_l = []; await get_tree().create_timer(1.2, false).timeout; queue_free()
