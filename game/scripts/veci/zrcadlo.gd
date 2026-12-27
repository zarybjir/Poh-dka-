class_name Zrcadlo
extends Vec
## Otočné zrcadlo pro paprsek. uhel = natočení po 45° (0: normála k +x), po = krok ve stupních.
## barvi = jde obarvit a paprsek si z něj barvu odnese (dvě barvy se v paprsku smíchají). Suchý štětec barvu vezme zpátky.
var a := 0
var bar := ""
var _od := -9.0
func paintable() -> bool: return p.get("barvi", false)
func painted(q: Hrac) -> void:
	if q.boj or L.time - _od < .5: return
	if q.color == "" and bar == "": nope(); L.jiskra_say("bez_barvy"); return
	if q.color == bar: pop(1.06); _od = L.time; Zvuk.play("rozliti", 1.5, -10); return      # tuhle barvu už má: mokrý štětec ji nesmaže
	var st := bar; bar = q.color; _od = L.time
	if st != "": q.pridej(st); Zvuk.play("vysati", 1.3, -4)
	if bar != "": q.utrat(bar); Zvuk.play("rozliti", 1.3, -4); L.burst(global_position + Vector3.UP * .8, Hra.c(bar), 18)
	_vzhled(); pop(1.12); L.beams_dirty = true
func _vzhled() -> void:
	var h := part("hlava"); if h == null: h = m
	Mats.flash(h, Color(Hra.c(bar), .85) if bar != "" else Color(.93, .92, .97, .72))
func setup() -> void:
	m = model("zrcadlo"); reach = .35; solid(Vector3(.7, 1.0, .7), Vector3(0, .5, 0)); a = p.get("uhel", 0); _rot(true)
	if p.get("barvi", false): _vzhled()
func can_use(_q: Hrac) -> bool: return not p.get("pevne", false)
func use(_q: Hrac) -> void: a = (a + 1) % 8; _rot(false); Zvuk.play("zrcadlo"); L.beams_dirty = true
func normal() -> Vector3: var r := a * PI / 4; return Vector3(cos(r), 0, sin(r))
func _rot(now: bool) -> void:
	var h := part("hlava"); if h == null: h = m
	var g := PI / 2 - a * PI / 4
	if now: h.rotation.y = g
	else: var o := h.rotation.y; create_tween().tween_method(func(k: float): h.rotation.y = lerp_angle(o, g, k), 0.0, 1.0, .25)
