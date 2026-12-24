class_name Zrcadlo
extends Vec
## Otočné zrcadlo pro paprsek. uhel = natočení po 45° (0: normála k +x), po = krok ve stupních.
var a := 0
func setup() -> void: m = model("zrcadlo"); reach = .35; solid(Vector3(.7, 1.0, .7), Vector3(0, .5, 0)); a = p.get("uhel", 0); _rot(true)
func can_use(_q: Hrac) -> bool: return not p.get("pevne", false)
func use(_q: Hrac) -> void: a = (a + 1) % 8; _rot(false); Zvuk.play("zrcadlo"); L.beams_dirty = true
func normal() -> Vector3: var r := a * PI / 4; return Vector3(cos(r), 0, sin(r))
func _rot(now: bool) -> void:
	var h := part("hlava"); if h == null: h = m
	var g := PI / 2 - a * PI / 4
	if now: h.rotation.y = g
	else: var o := h.rotation.y; create_tween().tween_method(func(k: float): h.rotation.y = lerp_angle(o, g, k), 0.0, 1.0, .25)
