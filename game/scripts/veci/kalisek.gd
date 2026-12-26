class_name Kalisek
extends Vec
## Kalíšek s barvou. barva = r|b|y. Naplní hráči zásobu té barvy, mísí se až na paletě.
func setup() -> void: m = model("kalisek"); reach = .35; solid(Vector3(.7, .9, .7), Vector3(0, .45, 0)); Mats.tint(part("barva"), Hra.c(p.barva)); L.icon(self, p.barva, 1.75, true)
func paintable() -> bool: return true
func can_use(q: Hrac) -> bool: return q.held == null and (int(q.zas.get(p.barva, 0)) < Hrac.PORCI or q.color != p.barva)
func use(q: Hrac) -> void: dip(q)
func painted(q: Hrac) -> void: dip(q)
func dip(q: Hrac) -> void:
	var c: String = p.barva; q.pridej(c, Hrac.PORCI, true); q.set_color(c); pop(); Zvuk.play("namoceni"); L.burst(global_position + Vector3.UP, Hra.c(c), 14); L.nabral(q)
