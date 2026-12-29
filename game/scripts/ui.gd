class_name Ui
## Vzhled rozhraní: písma, panely, tlačítka.
const INK := Color(.23, .15, .23)
static var _f := {}
static func font(k := "baloo-2", w := 800) -> Font:
	var key := k + str(w)
	if not _f.has(key):
		var a: FontFile = load("res://ui/pisma/%s-latin-%d-normal.woff2" % [k, w]); var b: FontFile = load("res://ui/pisma/%s-latin-ext-%d-normal.woff2" % [k, w]); var v := FontVariation.new(); v.base_font = a; v.fallbacks = [b]; _f[key] = v
	return _f[key]
static func title() -> Font: return font("berkshire-swash", 400)
static func box(n: String, m := 40, pad := 24) -> StyleBoxTexture:
	var s := StyleBoxTexture.new(); s.texture = load("res://ui/%s.png" % n); s.set_texture_margin_all(m); s.set_content_margin_all(pad); return s
static func theme() -> Theme:
	if _f.has("theme"): return _f.theme
	var t := Theme.new(); t.default_font = font(); t.default_font_size = 40
	for c in ["Label", "Button"]: t.set_color("font_color", c, INK)
	t.set_stylebox("panel", "PanelContainer", box("panel", 56, 44))
	for e in [["normal", "tlac"], ["hover", "tlac_f"], ["pressed", "tlac_f"], ["focus", "tlac_f"], ["disabled", "tlac_v"]]: var b := box(e[1], 36, 10); b.content_margin_left = 44; b.content_margin_right = 44; b.content_margin_bottom = 18; t.set_stylebox(e[0], "Button", b)
	for k in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(k, "Button", Color(.30, .10, .08))
	t.set_color("font_disabled_color", "Button", Color(.23, .15, .23, .45)); _f.theme = t; return t
static func label(tx: String, size := 40, col := INK, f: Font = null) -> Label:
	var l := Label.new(); l.text = tx; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); if f: l.add_theme_font_override("font", f)
	return l
static func outlined(l: Label, w := 10, c := Color(1, .97, .88)) -> Label: l.add_theme_constant_override("outline_size", w); l.add_theme_color_override("font_outline_color", c); return l
static func button(tx: String, cb: Callable, size := 42) -> Button:
	var b := Button.new(); b.text = tx; b.add_theme_font_size_override("font_size", int(size * 1.14) if Game.mobil else size); b.custom_minimum_size = Vector2(0, 120 if Game.mobil else 92)
	b.pressed.connect(func(): Zvuk.play("menu_ok"); cb.call()); b.focus_entered.connect(func(): Zvuk.play("menu_pohyb", 1, -8); wiggle(b)); b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus()); return b
static func wiggle(c: Control) -> void:
	c.pivot_offset = c.size * .5; var t := c.create_tween(); t.tween_property(c, "scale", Vector2.ONE * 1.06, .07); t.tween_property(c, "scale", Vector2.ONE, .18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
static func icon(n: String, s := 80.0) -> TextureRect:
	var t := TextureRect.new(); var p := "res://ui/ikony/%s.png" % n; if ResourceLoader.exists(p): t.texture = load(p)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(s, s); t.size = Vector2(s, s); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t
## Malá svíčka jako znak. Bez barvy je z ní jen obrys.
static func pastelka(c: Color, ma: bool, s := 78.0) -> Control:
	var q := Control.new(); q.custom_minimum_size = Vector2(s * .5, s); q.size = q.custom_minimum_size; q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.draw.connect(func():
		var w := s * .30; var x := s * .10; var t := s * .36; var ob := Color(.25, .2, .3, 1.0 if ma else .35); var sx := x + w * .5; var tl := maxf(2.0, s * .045)
		var vosk := PackedVector2Array([Vector2(x, t + s * .03), Vector2(x + w * .3, t), Vector2(x + w * .7, t + s * .02), Vector2(x + w, t), Vector2(x + w, s * .94), Vector2(x, s * .94)])
		q.draw_colored_polygon(vosk, c if ma else Color(.25, .2, .3, .14))
		if ma:
			for i in 3: q.draw_line(Vector2(x, t + s * (.20 + i * .17)), Vector2(x + w, t + s * (.10 + i * .17)), c.lightened(.45), s * .05)
			var pl := PackedVector2Array(); for i in 14: var a := i * TAU / 14.0; var y := -cos(a); pl.append(Vector2(sx + sin(a) * s * .085 * (1.0 if y > 0.0 else 1.0 + y * .45), s * .19 + y * s * (.10 if y > 0.0 else .16)))
			q.draw_colored_polygon(pl, Color("ffc02e")); pl.append(pl[0]); q.draw_polyline(pl, ob, tl * .7, true)
		q.draw_line(Vector2(sx, t), Vector2(sx, t - s * .07), ob, tl); vosk.append(vosk[0]); q.draw_polyline(vosk, ob, tl, true))
	return q
static func hbox(sep := 16) -> HBoxContainer: var b := HBoxContainer.new(); b.add_theme_constant_override("separation", sep); b.alignment = BoxContainer.ALIGNMENT_CENTER; return b
static func vbox(sep := 16) -> VBoxContainer: var b := VBoxContainer.new(); b.add_theme_constant_override("separation", sep); b.alignment = BoxContainer.ALIGNMENT_CENTER; return b
static func key(k: String, s := 58) -> Control:
	var p := PanelContainer.new(); var b: StyleBox; var f := StyleBoxFlat.new()
	if k.length() == 1: f.bg_color = Color("fff3d6"); f.border_color = INK; f.set_border_width_all(4); f.set_corner_radius_all(s); f.content_margin_left = 3; f.content_margin_right = 3; f.content_margin_top = 1; f.content_margin_bottom = 5; b = f
	else:
		f.bg_color = Color("fff3d6"); f.border_color = INK; f.set_border_width_all(4); f.border_width_bottom = 8; f.set_corner_radius_all(int(s * .32)); f.content_margin_left = 18; f.content_margin_right = 18; f.content_margin_top = 2; f.content_margin_bottom = 6; b = f
	p.add_theme_stylebox_override("panel", b); var l := label(k, int(s * .62)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.custom_minimum_size = Vector2(s, s); p.add_child(l); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; return p
## Změní text klávesy v nápovědě. U dotyku má značka barvu a tvar podle tlačítka na obrazovce.
static func znacka(p: Control, tx: String) -> void:
	var l := p.get_child(0) as Label; if l.text == tx and not Game.mobil: return
	l.text = tx
	if Game.mobil and p.get_meta("zn", "") != tx:
		p.set_meta("zn", tx); var f := StyleBoxFlat.new(); f.bg_color = Color("fff3d6"); f.border_color = INK; f.set_border_width_all(4); f.set_corner_radius_all(40); f.content_margin_left = 20 if tx.length() > 1 else 4; f.content_margin_right = f.content_margin_left; f.content_margin_bottom = 4
		for a in Dotyk.SLOVA: if Dotyk.SLOVA[a] == tx: f.bg_color = Dotyk.BARVY[a]
		p.add_theme_stylebox_override("panel", f); p.reset_size()
static func metru(n: int) -> String: return "%d %s" % [n, "metr" if n == 1 else ("metry" if n in [2, 3, 4] else "metrů")]
static func full(c: Control) -> Control: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return c
static func center(par: Node, c: Control) -> Control: var cc := CenterContainer.new(); full(cc); par.add_child(cc); cc.add_child(c); return cc
static func fade(par: Node, a := .45) -> ColorRect: var r := ColorRect.new(); r.color = Color(.2, .13, .22, a); full(r); par.add_child(r); return r
static func focus_first(n: Node) -> void:
	for b in n.find_children("*", "BaseButton", true, false): if b.focus_mode != Control.FOCUS_NONE and not b.disabled and b.is_visible_in_tree(): b.grab_focus(); return
## Nastavení se používá v menu i v pauze.
static func settings(done: Callable) -> Control:
	var p := PanelContainer.new(); var v := vbox(12); p.add_child(v); var h := label("Nastavení", 60, INK, title()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h)
	var S: Dictionary = Game.set_
	var ch := func(tx: String, k: String, opts: Array):
		var b := button("", func(): pass, 36); var up := func(): b.text = "%s:  %s" % [tx, opts[int(S[k])]]
		b.pressed.connect(func():
			S[k] = (int(S[k]) + 1) % opts.size()
			if k in ["pomoc_smer", "titulky", "vibrace", "cela_obrazovka", "aktualizace"]: S[k] = bool(S[k])
			up.call(); Game.apply_settings())
		up.call(); b.custom_minimum_size = Vector2(860, 96 if Game.mobil else 78); v.add_child(b)
	var vol := func(tx: String, k: String):
		var b := button("", func(): pass, 36); var up := func(): b.text = "%s:  %s" % [tx, "●".repeat(roundi(S[k] * 5)) + "○".repeat(5 - roundi(S[k] * 5))]
		b.pressed.connect(func():
			S[k] = snappedf(S[k], .2) + .2
			if S[k] > 1.01: S[k] = 0.0
			up.call(); Game.apply_settings())
		up.call(); b.custom_minimum_size = Vector2(860, 96 if Game.mobil else 78); v.add_child(b)
	if Game.hraci.size() == 1:
		var kd: String = Game.hraci[0].h; var b := button("", func(): pass, 36); var up := func(): var i: int = Game.stupen(kd) + 1; b.text = "Obtížnost:  %s (%s)" % [Game.STUPNE[i], Game.STUPNE_OD[i]]
		b.pressed.connect(func(): Game.save.vek[kd] = posmod(Game.stupen(kd) + 2, 4) - 1; up.call()); up.call(); b.custom_minimum_size = Vector2(860, 96 if Game.mobil else 78); v.add_child(b)
	vol.call("Hudba", "hudba"); vol.call("Zvuky", "zvuky"); vol.call("Hlas", "hlas")
	ch.call("Obraz", "kvalita", ["úsporný", "krásný", "nejkrásnější"]); ch.call("Pomoc se směrem chůze", "pomoc_smer", ["vypnuto", "zapnuto"]); ch.call("Titulky", "titulky", ["vypnuto", "zapnuto"]); ch.call("Vibrace", "vibrace", ["vypnuto", "zapnuto"])
	if not Game.mobil: ch.call("Celá obrazovka", "cela_obrazovka", ["vypnuto", "zapnuto"])
	if Aktualizace.slozka() != "" or Game.args.has("obrazovka") and not Game.mobil: ch.call("Automatické aktualizace", "aktualizace", ["vypnuto", "zapnuto"])
	p.tree_exiting.connect(func(): Game.apply_settings.call_deferred(true))
	v.add_child(button("Hotovo", func(): Game.store(); Aktualizace.zjisti(); done.call())); return p
