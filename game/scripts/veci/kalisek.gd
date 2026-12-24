class_name Kalisek
extends Vec
## Kalíšek s barvou. barva = r|b|y
func setup() -> void: m = model("kalisek"); reach = .35; solid(Vector3(.7, .9, .7), Vector3(0, .45, 0)); Mats.tint(part("barva"), Hra.c(p.barva)); L.icon(self, p.barva, 1.75, true)
func paintable() -> bool: return true
func can_use(q: Hrac) -> bool: return q.held == null and q.color != p.barva
func use(q: Hrac) -> void: dip(q)
func painted(q: Hrac) -> void: dip(q)
func dip(q: Hrac) -> void:
	var c: String = p.barva; var o := q.color
	if o == c: Zvuk.play("namoceni", 1.2, -6); return
	var n: String = Game.MIX.get(o + c, c); q.set_color(n); pop(); Zvuk.play("namoceni"); L.burst(global_position + Vector3.UP, Hra.c(n), 14)
	if n != c: L.toast_color(n, o, c)
	L.emit_signal("dipped", n)
