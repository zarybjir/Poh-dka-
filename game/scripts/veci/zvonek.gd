class_name Zvonek
extends Vec
## Hrací houba nebo zvonek. ton 0..5, melodie = Melodie. Rozezní se štětcem nebo skokem.
const HUE := ["e8443a", "ff8f2e", "ffd23c", "5cbf4a", "3a8fe0", "a266d8"]
var mel: Melodie
var _cd := 0.0
var _l := 0.0
func setup() -> void:
	m = model(p.get("model", "houba_zvuk")); reach = .3; if p.has("mer"): var o := m; m = Node3D.new(); add_child(m); o.reparent(m, false); o.scale = Vector3.ONE * float(p.mer); o.rotation.y = -.785; o.position.y = .6 * float(p.mer)      # pop() mění měřítko obalu, ne modelu
	var c := part("klobouk"); if c == null: c = part("barva")
	if c == null: c = part("poklicka")
	if c: Mats.tint(c, Color(HUE[p.ton]))
func paintable() -> bool: return true
func can_use(q: Hrac) -> bool: return q.held == null
func use(_q: Hrac) -> void: ring(true)
func painted(_q: Hrac) -> void: ring(true)
func ring(by: bool) -> void:
	if _cd > 0 and by: return
	_cd = .35; _l = 1.0; Zvuk.play("zvonek_%d" % (p.ton + 1)); pop(1.35); L.burst(global_position + Vector3.UP * .8, Color(HUE[p.ton]), 8)
	if by and mel: mel.rung(p.ton)
func tick(dt: float) -> void:
	_cd -= dt; _l = maxf(0, _l - dt * 2.5); Mats.flash(m, Color(1, 1, .9, _l * .6));
	for h in L.hraci: var d := h.global_position - global_position; if Vector2(d.x, d.z).length() < .65 and d.y > .35 and d.y < 1.0 and h.velocity.y < -.5: h.bounce(5.0); h.velocity += _stranou(d) * 4.5; h._busy = maxf(h._busy, .3); ring(true)     # odrazí stranou, aby na zvonku nikdo neposkakoval a nekazil melodii
func _stranou(d: Vector3) -> Vector3: return Vector3(d.x * .3, 0, 1.0 if d.z >= -.1 else -1.0).normalized()
