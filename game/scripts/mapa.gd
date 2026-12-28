class_name Mapa
extends PanelContainer
## Mapa v přestávce: kresba úrovně shora. Kde hráči byli, je barevná, jinde zůstala bílá. Hvězda = nalezené tajné místo.
const SIR := 1500.0
const VYS := 620.0
var L: Level
func _init(l: Level, zpet: Callable) -> void:
	L = l; var v := Ui.vbox(14); add_child(v); var h := Ui.label("Mapa", 64, Ui.INK, Ui.title()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h)
	var k := Kresba.new(); k.L = l; k.custom_minimum_size = Vector2(SIR, VYS); v.add_child(k)
	var tx := "Bílá místa zatím nikdo neprozkoumal."
	if not l.tajna.is_empty(): tx = "Tajná místa: %d z %d" % [l.nalezena().size(), l.tajna.size()]
	if l.otevreny: tx = "Pastelky: %d z 8.  %s" % [Barvicka.kolik(), tx]
	var q := Ui.label(tx, 38, Color(.4, .28, .36)); q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(q); var b := Ui.button("Zpět", zpet); v.add_child(b)
class Kresba extends Control:
	var L: Level
	const BARVY := [["8ccf63", "e8c27a", "c9b8a4"], ["7cc9a0", "e2c48c", "b9c4c9"], ["9a86c9", "c9a27c", "a9a2bd"], ["dcecf7", "a9d4ee", "bcc4d8"], ["b98bb0", "d9b06c", "a79aa8"]]
	func _draw() -> void:
		var c: Dictionary = L.ter.cells; var a := Vector2(1e9, 1e9); var b := -a; var hh := Vector2(1e9, -1e9)
		for q: Vector2i in c: a = a.min(Vector2(q)); b = b.max(Vector2(q) + Vector2.ONE); hh = Vector2(minf(hh.x, c[q][0]), maxf(hh.y, c[q][0]))
		var k := minf((size.x - 40.0) / (b.x - a.x), (size.y - 40.0) / (b.y - a.y)); var o := (size - (b - a) * k) * .5 - a * k; var tuz := Color(.33, .24, .30); var pal: Array = BARVY[L.world]
		for q: Vector2i in c: draw_rect(Rect2(o + Vector2(q) * k + Vector2(3, 4), Vector2(k, k) + Vector2.ONE), Color(.3, .2, .3, .16))
		for q: Vector2i in c:
			var r := Rect2(o + Vector2(q) * k, Vector2(k, k) + Vector2.ONE * .6); var s: float = (c[q][0] - hh.x) / maxf(1.0, hh.y - hh.x)
			draw_rect(r, Color(pal[clampi(c[q][1], 0, 2)]).darkened(.18 - .18 * s).lightened(.16 * s) if L.byl_tu(q) else Color(1, .99, .96))
		for q: Vector2i in c:      # tužka obtáhne okraje a stupně
			var p := o + Vector2(q) * k; for e in [[Vector2i(1, 0), Vector2(k, 0), Vector2(k, k)], [Vector2i(0, 1), Vector2(0, k), Vector2(k, k)], [Vector2i(-1, 0), Vector2.ZERO, Vector2(0, k)], [Vector2i(0, -1), Vector2.ZERO, Vector2(k, 0)]]:
				var n = c.get(q + e[0]); if n == null: draw_line(p + e[1], p + e[2], tuz, 2.6, true)
				elif c[q][0] - n[0] > .9: draw_line(p + e[1], p + e[2], Color(tuz, .55), 1.8, true)
		for t in L.things:
			if not is_instance_valid(t): continue
			var p := o + Vector2(t.global_position.x, t.global_position.z) * k
			if t is Stranka and t.visible and L.byl_tu(Vector2i(floori(t.global_position.x), floori(t.global_position.z))): draw_circle(p, 5.0, Color(.72, .25, .16))
		if L.otevreny: for t in L.things: if is_instance_valid(t) and t is Barvicka: _pastelka(o + Vector2(t.global_position.x, t.global_position.z) * k, Barvicka.barva(t.p.k), Barvicka.mam(t.p.k))
		for q in L.nalezena(): for t in L.tajna: if t[0] == q: _obr("ui/ikony/tvar_hvezda.png", o + t[1] * k, 46.0)
		for h in L.hraci: var p := o + Vector2(h.global_position.x, h.global_position.z) * k; draw_circle(p, 15.0, Color.WHITE); draw_circle(p, 11.0, Game.HRAC_C[h.por % 3])
	## Nalezená pastelka je barevná, ztracená jen obrys: tady někde se má hledat.
	func _pastelka(p: Vector2, c: Color, ma: bool) -> void:
		var t := PackedVector2Array(); for q in [Vector2(-9, -10), Vector2(0, -26), Vector2(9, -10), Vector2(9, 24), Vector2(-9, 24)]: t.append(p + q)
		draw_colored_polygon(t, c if ma else Color(1, 1, 1, .85)); t.append(t[0]); draw_polyline(t, Color(.33, .24, .30), 3.0, true)
	func _obr(n: String, p: Vector2, s: float) -> void: draw_texture_rect(load("res://" + n), Rect2(p - Vector2(s, s) * .5, Vector2(s, s)), false)
