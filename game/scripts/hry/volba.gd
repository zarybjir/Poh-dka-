class_name Volba
extends Vec
## Místo, u kterého si hráč něco vybere Rukou. co = hodnota, vyber = func(co, hráč), jde = func() -> bool, uzel = co na podstavci stojí.
var u: Node3D
func setup() -> void:
	reach = .4
	if p.get("podstavec", true): m = model("podstavec"); solid(Vector3(.85, .7, .85), Vector3(0, .35, 0))
	if p.has("uzel"): u = p.uzel.call(p.co); add_child(u); u.position.y = float(p.get("y", 1.15)); if m == null: m = u
func can_use(q: Hrac) -> bool: return q.held == null and visible and p.jde.call()
func use(q: Hrac) -> void: pop(1.15); p.vyber.call(p.co, q)
func tick(_dt: float) -> void: if u and u.visible: u.position.y = float(p.get("y", 1.15)) + sin(t * 2.2) * .06; u.rotation.y = -.785 + sin(t * 1.1) * .35
