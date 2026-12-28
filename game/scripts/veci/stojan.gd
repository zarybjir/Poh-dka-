class_name Stojan
extends Vec
## Stojan na osm pastelek před domem ježibaby. Když jich je dost (dost = [lehká, střední, těžká]), zapne příznak id. Kolik jich ještě chybí, ukazují prázdné otvory s pruhem pod nimi.
var _p := {}
var _l: Label3D
func dost() -> int: return p.get("dost", [4, 5, 5])[Game.diff]
func setup() -> void:
	m = model("stojan_pastelek"); m.rotation.y = -.785; reach = 1.6; solid(Vector3(1.2, .6, 1.2), Vector3(0, .3, 0)); var i := 0
	for k: String in Barvicka.BARVY: var q := Mats.model("pastelka_velka", true); m.add_child(q); q.scale = Vector3.ONE * .62; q.position = Vector3(-1.47 + i * .42, .40, 0); Mats.tint(q, Barvicka.barva(k)); q.visible = false; _p[k] = q; i += 1
	_l = Label3D.new(); _l.font = Hud.font(); _l.font_size = 130; _l.outline_size = 40; _l.pixel_size = .004; _l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _l.modulate = Color(1, .9, .55); _l.outline_modulate = Color(.25, .15, .25); _l.position.y = 2.1; add_child(_l)
func tick(_dt: float) -> void:
	for k in _p:
		if not _p[k].visible and Barvicka.mam(k) and (L.time < 1.0 or near(6.0)): _p[k].visible = true; if L.time > 1.0: Zvuk.play("kapka", 1.0 + .1 * _p.keys().find(k)); L.burst(_p[k].global_position + Vector3.UP * .8, Barvicka.barva(k), 10); break
	var n := _p.values().filter(func(q): return q.visible).size(); _l.text = "%d / %d" % [n, dost()]; _l.visible = n < dost()
	if n >= dost(): flag()
