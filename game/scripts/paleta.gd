class_name Paleta
extends Control
## Kreslí zásobu barev v rohu (skleničky) a kolo barev kolem hrdiny, když drží tlačítko palety.
## Na kole leží základní barvy r, y, b a mezi každými dvěma ta, která z nich vznikne.
var L: Level
var _t := 0.0
var _k := {}            # hráč → jak moc je kolo rozevřené
var _st := {}           # hráč → střed kola na obrazovce
func _ready() -> void: Ui.full(self); mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(dt: float) -> void:
	_t += dt / maxf(.05, Engine.time_scale)
	for h in L.hraci: _k[h] = move_toward(_k.get(h, 0.0), 1.0 if h.pal > .12 else 0.0, dt / maxf(.05, Engine.time_scale) * 7.0)
	queue_redraw()
var _tex := {}
func _tx(c: String) -> Texture2D:
	if not _tex.has(c): _tex[c] = load("res://ui/ikony/%s.png" % Game.SHAPE[c])
	return _tex[c]
func _draw() -> void:
	if L == null or L.player == null or not L.ma_paletu(): return
	if L.hraci.size() == 1: _zasoba(L.player, Vector2(66, 312), 1.0)
	for h in L.hraci: if h.pal < 0.0 and not h.dead and not L.talking: _nahled(h)
	for h in L.hraci: if _k.get(h, 0.0) > .01: _kolo(h, _k[h])
## U obarvené věci ukáže, co s ní mávnutí udělá: fialová − modrá = červená.
func _nahled(h: Hrac) -> void:
	var v: Vec = null; var d := 2.3
	for t in L.things:
		if not is_instance_valid(t) or not (t is Nacrt or t is Bedna) or t.bar == "" or not t.visible or absf(t.global_position.y - h.global_position.y) > 1.2: continue
		var e := Vector2(t.global_position.x - h.global_position.x, t.global_position.z - h.global_position.z).length(); if e < d: d = e; v = t
	if v == null: return
	var r := h.smichej(v.bar, v.p.get("barva", "")); if r[0] == v.bar or r[0] == "": return
	var o: Vector2 = L.hud._to_ui(L.cam.unproject_position(h.global_position + Vector3.UP * 2.5)); var ubrat: bool = r[1] != "" and r[2] == ""; if r[1] != "" and r[2] != "": return
	var c: Array = [v.bar, r[1] if ubrat else r[2], r[0]]; var b := StyleBoxFlat.new(); b.bg_color = Color(1, .97, .88, .94); b.set_corner_radius_all(34); b.border_color = Ui.INK; b.set_border_width_all(4); draw_style_box(b, Rect2(o - Vector2(142, 36), Vector2(284, 72)))
	for i in 3: var q := o + Vector2((i - 1) * 96.0, 0); draw_circle(q, 27, Ui.INK); draw_circle(q, 23, Hra.c(c[i])); draw_texture_rect(_tx(c[i]), Rect2(q - Vector2.ONE * 16, Vector2.ONE * 32), false)
	for i in 2:
		var q := o + Vector2(i * 96.0 - 48.0, 0); draw_line(q - Vector2(10, 5 if i == 1 else 0), q + Vector2(10, -5 if i == 1 else 0), Ui.INK, 6.0)
		if i == 1: draw_line(q - Vector2(10, -5), q + Vector2(10, 5), Ui.INK, 6.0)
		elif not ubrat: draw_line(q - Vector2(0, 10), q + Vector2(0, 10), Ui.INK, 6.0)
## Sklenička: tvar barvy, výška hladiny podle počtu porcí.
func _sklo(q: Vector2, c: String, n: int, s: float, vyb: bool) -> void:
	var w := 58.0 * s; var v := 78.0 * s; var r := Rect2(q - Vector2(w, v) * .5, Vector2(w, v)); var b := StyleBoxFlat.new(); b.bg_color = Color(1, .97, .88, .92); b.set_corner_radius_all(int(16 * s)); b.border_color = Ui.INK if not vyb else Color("ff8f2e"); b.set_border_width_all(int((8 if vyb else 4) * s)); draw_style_box(b, r)
	var i := r.grow(-8.0 * s); var h := i.size.y * n / Hrac.PORCI
	if n > 0: var f := StyleBoxFlat.new(); f.bg_color = Hra.c(c); f.set_corner_radius_all(int(9 * s)); draw_style_box(f, Rect2(i.position.x, i.end.y - h, i.size.x, h))
	for k in range(1, Hrac.PORCI): var y := i.end.y - i.size.y * k / Hrac.PORCI; draw_line(Vector2(i.position.x + 3, y), Vector2(i.end.x - 3, y), Color(Ui.INK, .35), 2.5 * s)
	draw_texture_rect(_tx(c), Rect2(q - Vector2.ONE * 23 * s, Vector2.ONE * 46 * s), false, Color(1, 1, 1, 1.0 if n > 0 else .35))
func _zasoba(h: Hrac, q: Vector2, s: float) -> void:
	var i := 0
	for c in ["r", "y", "b"]: _sklo(q + Vector2(i * 70 * s, 0), c, h.zas.get(c, 0), s, h.color == c or h.saje == c or Game.Z_CEHO.get(h.color, []).has(c)); i += 1
## Prst na otevřeném kole: vybere barvu pod sebou, vedle kola ho zavře. Vrátí true, když dotyk patřil paletě.
func dotyk(p: Vector2) -> bool:
	for h in L.hraci:
		if h.pal < .12 or not h.vst.d in ["vse", "dotyk"] or not _st.has(h): continue
		var e: Vector2 = p - _st[h]; if e.length() > 270.0 or e.length() < 60.0: continue
		h.pal_c = Hrac.KOLO[posmod(roundi((e.angle() + PI / 2) / (PI / 3)), 6)]; h._potvrd(); return true
	return false
func _kolo(h: Hrac, k: float) -> void:
	var v := get_viewport_rect().size; var o: Vector2 = L.hud._to_ui(L.cam.unproject_position(h.global_position + Vector3.UP * .6)); o = o.clamp(Vector2(230, 230), size - Vector2(230, 230)); var R := 168.0 * (1.0 - pow(1.0 - k, 3.0))
	draw_circle(o, R + 66, Color(.16, .09, .18, .38 * k)); draw_arc(o, R + 66, 0, TAU, 72, Color(1, .97, .88, .85 * k), 6.0, true)
	for i in [1, 3, 5]:      # spojnice: z čeho se barva míchá
		var a := o + Vector2.from_angle(Hrac.uhel(i)) * R; for j in [i - 1, i + 1]: draw_line(a, o + Vector2.from_angle(Hrac.uhel(j)) * R, Color(1, .97, .88, .5 * k), 5.0, true)
	for i in 6:
		var c: String = Hrac.KOLO[i]; var ma := h.ma(c); var cil: bool = c == h.pal_c or h.pal_c == "" and c == (h.color if h.color != "" else h.saje); var q := o + Vector2.from_angle(Hrac.uhel(i)) * R; var r := (58.0 if i % 2 == 0 else 48.0) * k * (1.18 + sin(_t * 9.0) * .03 if cil else 1.0)
		draw_circle(q, r + 6, Color("ff8f2e") if cil else Ui.INK); draw_circle(q, r, Hra.c(c) if ma else Color(.80, .77, .72)); draw_texture_rect(_tx(c), Rect2(q - Vector2.ONE * r * .68, Vector2.ONE * r * 1.36), false, Color(1, 1, 1, 1.0 if ma else .28))
		var n := h.porci(c); for j in n: var e := q + Vector2((j - (n - 1) * .5) * 20.0, r - 4); draw_circle(e, 8.5, Ui.INK); draw_circle(e, 6.0, Color(1, .97, .88))
	_st[h] = o
	if k > .6:      # co s otevřenou paletou dělat
		var tx := "ťuknout na barvu" if Game.mobil and h.vst.d in ["vse", "dotyk"] and not Game.pad else ("vybrat páčkou" if h.vst.d.begins_with("joy") or h.vst.d == "vse" and Game.pad else "vybrat klávesami WASD" if h.vst.d == "kb1" else "vybrat šipkami"); var f := Ui.font(); var w := f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		draw_string_outline(f, o + Vector2(-w * .5, R + 112), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 14, Color(.16, .09, .18, .9)); draw_string(f, o + Vector2(-w * .5, R + 112), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1, .97, .88))
	var c: String = h.pal_c if h.pal_c != "" else h.color
	if c != "" and Game.Z_CEHO.has(c) and not h.ma(c):       # chybějící složka
		for z in Game.Z_CEHO[c]:
			if h.ma(z): continue
			var i := Hrac.KOLO.find(z); draw_arc(o + Vector2.from_angle(Hrac.uhel(i)) * R, 70.0 * k, 0, TAU, 40, Color(1, .35, .3, .6 + .4 * sin(_t * 10.0)), 7.0, true)
