class_name Dokreslovani
extends Control
## Dokreslování do dětského obrázku. Nejdřív se podle předlohy vybere, co chybí, potom jakou pastelkou, nakonec se to štětcem obtáhne.
## Obtahuje se páčkou ve směru čáry, nebo prstem a myší po čáře. Pomáhat smějí všichni hráči, každý má svůj tah.
## volne = poslední prázdná stránka: kreslí se cokoli, výsledek se uloží do user://kresba.png.
signal hotovo(ok: bool)
const SIR := 1080.0
const KR := SIR / 900.0       # jednotka obrázku na obrazovce
static func soubor() -> String: return "user://kresba_zkouska.png" if Game.test else "user://kresba.png"
const PAST := ["r", "o", "y", "g", "b", "p", "h", "k"]
const PC := {"r": Color("d63a34"), "o": Color("ec7e28"), "y": Color("f0ba24"), "g": Color("4a9642"), "b": Color("346ec4"), "p": Color("8050a8"), "h": Color("865838"), "k": Color("3a303e")}
var L: Level
var k := ""
var volne := false
var ma_predlohu := false
var _chyb := 0
var _pap: Control
var _kr := Control.new()     # vrstva s tahy
var _st := Control.new()     # štětce a vodicí čárky
var _cely: TextureRect
var _dole: HBoxContainer
var _tx: Label
var _pred: Control
var _krok := ""
var nutne := false           # nedá se odejít
var _t := []                 # tahy: {b: body, s: kolik je hotovo, d: délka, l: Line2D}
var _kdo := {}               # hráč → číslo tahu
var _c := "k"
var _z := 0.0
var _prst := false
var _pp := Vector2.ZERO
var _cas := 0.0
var _q := 0.0
var _vzor := []              # čáry k obtažení, dokud se vybírá
func _ready() -> void:
	Ui.full(self); theme = Ui.theme(); mouse_filter = MOUSE_FILTER_STOP; Ui.fade(self, .55); var o := Control.new(); o.name = "stul"; add_child(o); o.mouse_filter = MOUSE_FILTER_IGNORE
	var sx := (size.x - (SIR + 40.0 + 500.0)) * .5 if not volne else (size.x - SIR) * .5; _pap = Control.new(); _pap.position = Vector2(sx, 34); _pap.size = Vector2(SIR, SIR * .75); _pap.clip_contents = true; o.add_child(_pap); _pap.gui_input.connect(_ukazatel)
	var b := TextureRect.new(); b.texture = Kresby.obr("prazdna.jpg" if volne else k + ".jpg"); b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; b.size = _pap.size; b.mouse_filter = MOUSE_FILTER_IGNORE; _pap.add_child(b)
	_kr.mouse_filter = MOUSE_FILTER_IGNORE; _pap.add_child(_kr); _st.mouse_filter = MOUSE_FILTER_IGNORE; _st.size = _pap.size
	if not volne: _cely = b.duplicate(); _cely.texture = Kresby.obr(k + "_cele.jpg"); _cely.modulate.a = 0.0; _pap.add_child(_cely)
	_pap.add_child(_st); _st.draw.connect(_kresli); _dole = Ui.hbox(26); _dole.position = Vector2(sx, 34 + SIR * .75 + 18); _dole.size = Vector2(SIR, 290); o.add_child(_dole)
	_pap.pivot_offset = _pap.size * .5; _pap.scale = Vector2.ONE * .6; _pap.rotation = -.05; var t := create_tween().set_parallel(); t.tween_property(_pap, "scale", Vector2.ONE, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(_pap, "rotation", 0.0, .3); Zvuk.play("vytrzena_stranka")
	if volne: _zacni_volne(); return
	var v := Ui.vbox(20); v.position = Vector2(sx + SIR + 40, 34); v.size = Vector2(500, 1130); v.alignment = BoxContainer.ALIGNMENT_BEGIN; o.add_child(v); _pred = Control.new(); _pred.custom_minimum_size = Vector2(500, 460); v.add_child(_pred); _ukaz_predlohu()
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Ui.box("rec", 50, 26)); v.add_child(p); var h := Ui.hbox(14); p.add_child(h); h.add_child(Ui.icon("jiskra", 92)); _tx = Ui.label("", 36); _tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _tx.custom_minimum_size = Vector2(330, 0); h.add_child(_tx)
	var zp := Ui.button("Odejít" if Game.mobil and not Game.pad else "Odejít  (%s)" % (Game.key("drep") if Game.pad else "Esc"), func(): _konec(false), 34); zp.focus_mode = FOCUS_NONE; zp.name = "odejit"; zp.visible = not nutne; v.add_child(zp); _vyber()
func _rekni(id: String) -> void: _tx.text = Zvuk.text(id); Zvuk.say(id)
## Předloha: původní dětský obrázek, který leží někde v úrovni. Kdo ji nenašel, hádá, a po chybách ji přinese Jiskra.
func _ukaz_predlohu() -> void:
	for c in _pred.get_children(): c.queue_free()
	if ma_predlohu: var q := Pribeh.kresba(Kresby.K[k].predloha, 500.0); q.position = Vector2(0, 40); q.rotation = .02; _pred.add_child(q)
	else: var z := Panel.new(); z.add_theme_stylebox_override("panel", Ui.box("karta", 50, 10)); z.position = Vector2(0, 40); z.size = Vector2(500, 375); z.modulate = Color(1, 1, 1, .75); _pred.add_child(z); var l := Ui.label("?", 190, Color(.45, .35, .3, .55), Ui.title()); l.size = z.size; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; z.add_child(l)
func _uklid() -> void: for c in _dole.get_children(): _dole.remove_child(c); c.queue_free()
func _karta(ob: Control, i: int, ok: Callable) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(300, 286); for e in [["normal", "karta"], ["focus", "karta_f"], ["hover", "karta_f"], ["pressed", "karta_f"]]: b.add_theme_stylebox_override(e[0], Ui.box(e[1], 40, 14))
	b.add_child(ob); ob.position = Vector2(38, 30); ob.mouse_filter = MOUSE_FILTER_IGNORE; b.set_meta("i", i); b.focus_entered.connect(func(): Zvuk.play("menu_pohyb"); Ui.wiggle(b)); b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(func():
		if i == 0: Zvuk.play("spravne"); ok.call()
		else: _spatne(b)); return b
func _spatne(b: Button) -> void:
	if b.disabled: return
	Zvuk.play("spatna_barva"); b.disabled = true; b.modulate = Color(1, 1, 1, .35); _chyb += 1; if _chyb >= (1 if Game.diff == 0 else 2) and not ma_predlohu: ma_predlohu = true; _ukaz_predlohu()
	_rekni("dok_ne"); for c: Button in _dole.get_children(): if not c.disabled: c.grab_focus(); break
func _rozdej(n: Array, tvor: Callable, ok: Callable) -> void:
	_uklid(); var ord := range(n.size()); ord.shuffle(); var bs := []
	for i in ord: var b := _karta(tvor.call(n[i]), i, ok); _dole.add_child(b); bs.append(b)
	await get_tree().create_timer(.35).timeout; if is_instance_valid(bs[1]): bs[1].grab_focus()
func _obrazek(tx: Texture2D, s: float) -> TextureRect: var q := TextureRect.new(); q.texture = tx; q.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; q.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; q.size = Vector2(s, s); return q
func _vyber() -> void:
	_vzor = Kresby.tahy(k)
	_krok = "co"; _rekni("dok_co" if ma_predlohu else "dok_co2")
	_rozdej(Kresby.K[k].karty, func(n: String): return _obrazek(Kresby.obr("k_%s.png" % n), 226), func(): if Game.diff > 0 and not Kresby.K[k].barvy.is_empty(): _pastelky() else: _obtahni())
func _pastelky() -> void:
	_krok = "barva"; _rekni("dok_barva"); _rozdej(Kresby.K[k].barvy, func(c: String): return Pastelka.new(PC[c]), _obtahni)
func _obtahni() -> void:
	_krok = "tah"; _uklid(); var d: Dictionary = Kresby.K[k]; _c = d.barvy[0] if not d.barvy.is_empty() else d.get("barva", "k"); _rekni("dok_tah")
	for b: PackedVector2Array in Kresby.tahy(k):
		for i in b.size(): b[i] *= KR
		var l := _cara(PC[_c], float(d.get("sirka", 22.0)) * KR); _t.append({"b": b, "s": 0.0, "d": (b.size() - 1) * 6.0 * KR, "l": l})
	var h := Ui.hbox(20); _dole.add_child(h)
	if not Game.mobil or Game.pad: h.add_child(Smernik.new(self))
	var n := Ui.label("Táhni prstem po čárkách." if Game.mobil and not Game.pad else "Páčkou veď štětec po čárkách." if Game.pad else "Šipkami nebo myší veď štětec po čárkách.", 44, Color(1, .96, .86)); Ui.outlined(n, 12, Color(.2, .12, .2)); h.add_child(n)
func _cara(c: Color, w: float) -> Line2D:
	var l := Line2D.new(); l.width = w; l.default_color = c; l.texture = Kresby.obr("voskovka.png"); l.texture_mode = Line2D.LINE_TEXTURE_TILE; l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED; l.joint_mode = Line2D.LINE_JOINT_ROUND; l.begin_cap_mode = Line2D.LINE_CAP_ROUND; l.end_cap_mode = Line2D.LINE_CAP_ROUND; _kr.add_child(l); return l
func _bod(q: Dictionary, s: float) -> Vector2: var f := clampf(s / (6.0 * KR), 0.0, q.b.size() - 1.0); var i := int(f); return q.b[i].lerp(q.b[mini(i + 1, q.b.size() - 1)], f - i)
func _volny(i: int) -> bool: return _t[i].s < _t[i].d
## Který tah patří hráči: svůj rozdělaný, jinak první, který nikdo nemá, jinak první nehotový.
func _tah(h: int) -> int:
	if _kdo.has(h) and _volny(_kdo[h]): return _kdo[h]
	_kdo.erase(h)
	for i in _t.size(): if _volny(i) and not _kdo.values().has(i): _kdo[h] = i; return i
	for i in _t.size(): if _volny(i): _kdo[h] = i; return i
	return -1
func _process(dt: float) -> void:
	if get_tree().paused or _krok == "konec": return
	_z += dt; _st.queue_redraw()
	if Input.is_action_just_pressed("napoveda") and not volne: _rekni({"co": "dok_co", "barva": "dok_barva", "tah": "dok_tah"}[_krok])
	if not volne and not nutne and _z > .4 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pauza")): _konec(false); return
	if volne: _volne(dt); return
	if _krok != "tah": return
	var kresli := false
	for h in L.hraci:
		var v := h.vst.pohyb(); var i := _tah(h.por); if i < 0: break
		if v.length() < .3: continue
		var q: Dictionary = _t[i]; var a := _bod(q, q.s); var sm: float = maxf(v.normalized().dot((_bod(q, q.s + 10.0) - a).normalized()), v.normalized().dot((_bod(q, q.s + 34.0) - a).normalized()))
		if sm > [.45, .6, .72][Game.diff]: _posun(q, dt * [330.0, 400.0, 460.0][Game.diff] * minf(1.0, v.length())); kresli = true
	if _prst: for q in _t: if q.s < q.d and _k_prstu(q): kresli = true; break
	_q -= dt; if kresli and _q <= 0.0: _q = .42; Zvuk.play("kresleni", randf_range(1.1, 1.35), -9)
	if not range(_t.size()).any(_volny): _hotovo()
func _posun(q: Dictionary, o: float) -> void:
	q.s = minf(q.d, q.s + o); var l: Line2D = q.l; var n := int(q.s / (6.0 * KR)); while l.get_point_count() <= n: l.add_point(q.b[l.get_point_count()])
## Prst smí být kus vedle čáry a čára za ním dojede.
func _k_prstu(q: Dictionary) -> bool:
	var R: float = [130.0, 100.0, 76.0][Game.diff]; var nej := R; var kam := -1.0; var s: float = q.s
	while s <= minf(q.d, q.s + 130.0):
		var v := _bod(q, s).distance_to(_pp)
		if v < nej: nej = v; kam = s
		s += 6.0
	if q.d - q.s < 60.0 and _bod(q, q.d).distance_to(_pp) < R * .8: kam = q.d
	if kam <= float(q.s) + 1.0: return false
	_posun(q, minf(kam - q.s, 26.0)); return true
func _ukazatel(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: _prst = e.pressed; _pp = e.position; _novy = true
	elif e is InputEventMouseMotion: _pp = e.position
func _hotovo() -> void:
	_krok = "konec"; _st.queue_redraw(); _uklid(); Zvuk.play("vyreseno"); var t := create_tween(); t.tween_property(_cely, "modulate:a", 1.0, .5); t.tween_property(_pap, "scale", Vector2.ONE * 1.04, .12); t.tween_property(_pap, "scale", Vector2.ONE, .2); t.tween_interval(.9); await t.finished; _krok = ""; _konec(true)
func _konec(ok: bool) -> void:
	if _krok == "konec": return
	_krok = "konec"; Zvuk.hush(); hotovo.emit(ok); queue_free()
# ---------------------------------------------------------------- štětce a čárky
func _kresli() -> void:
	if volne: _kresli_volne(); return
	if _krok != "tah":
		if _krok != "konec": for q: PackedVector2Array in _vzor: for i in range(0, q.size() - 2, 5): _st.draw_line(q[i] * KR, q[i + 2] * KR, Color(.35, .28, .32, .30 + .22 * sin(_z * 3.0)), 6.0, true)
		return
	for q in _t:
		var od := int(q.s / (6.0 * KR))
		for i in range(od, q.b.size() - 1, 5): _st.draw_line(q.b[i], q.b[mini(i + 3, q.b.size() - 1)], Color(1, 1, 1, .9), 15.0, true); _st.draw_line(q.b[i], q.b[mini(i + 3, q.b.size() - 1)], Color(.25, .18, .25, .85), 8.0, true)
	var ma := {}
	for h in L.hraci:
		var i := _tah(h.por)
		if i >= 0 and not ma.has(i): ma[i] = true; _stetec(_bod(_t[i], _t[i].s), _bod(_t[i], _t[i].s + 40.0), Game.HRAC_C[h.por] if L.hraci.size() > 1 else PC[_c])
func _stetec(a: Vector2, dal: Vector2, c: Color) -> void:
	var s := (dal - a).normalized(); var n := s.orthogonal(); var r := 26.0 + 5.0 * sin(_z * 6.0); _st.draw_circle(a, r + 7.0, Color(1, 1, 1, .9), true, -1.0, true); _st.draw_circle(a, r, c, true, -1.0, true)
	if s != Vector2.ZERO: var p := a + s * (r + 26.0 + 8.0 * sin(_z * 6.0)); for w in [[20.0, Color(1, 1, 1, .95)], [9.0, Color(.25, .15, .25)]]: _st.draw_polyline([p - s * 20.0 + n * 22.0, p + s * 8.0, p - s * 20.0 - n * 22.0], w[1], w[0], true)
# ---------------------------------------------------------------- volná stránka
var _kur := []               # kurzory hráčů: [místo, barva, čára nebo null]
var _tahy := []
var _novy := false
var _pl: Line2D = null
var _pc := 0
func _zacni_volne() -> void:
	_krok = "volne"; for h in L.hraci: _kur.append([_pap.size * .5 + Vector2(h.por * 130.0 - 60.0 * (L.hraci.size() - 1), 0), [4, 0, 3][h.por], null])
	for i in PAST.size():
		var b := Button.new(); b.custom_minimum_size = Vector2(104, 190); b.focus_mode = FOCUS_NONE; for e in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
		var p := Pastelka.new(PC[PAST[i]]); p.scale = Vector2.ONE * .62; p.position = Vector2(-16, 20); b.add_child(p); b.pressed.connect(func(): _pc = i; _kur[0][1] = i; Zvuk.play("menu_pohyb")); _dole.add_child(b)
	_pc = _kur[0][1]; var v := Ui.vbox(10); _dole.add_child(v); var dotyk: bool = Game.mobil and not Game.pad
	var hb := Ui.button("Hotovo" if dotyk else "Hotovo  (%s)" % Game.key("pouzit"), _uloz, 34); hb.focus_mode = FOCUS_NONE; hb.name = "hotovo"; v.add_child(hb); var zp := Ui.button("Vzít zpět" if dotyk else "Vzít zpět  (%s)" % Game.key("drep"), _zpet, 34); zp.focus_mode = FOCUS_NONE; v.add_child(zp)
	if not dotyk: var n := Ui.label("%s kreslí, %s mění pastelku" % [Game.key("skok"), Game.key("stetec")], 34, Color(1, .96, .86)); Ui.outlined(n, 10, Color(.2, .12, .2)); n.position = Vector2(_pap.position.x, 1150); n.size = Vector2(SIR, 44); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; get_node("stul").add_child(n)
## Stisk právě teď. Zařízení se čtou ve fyzikálním kroku, proto se hlídá změna tady.
var _bylo := {}
func _ted(h: Hrac, a: String) -> bool: var n := h.vst.drzi(a); var q := "%d%s" % [h.por, a]; var b: bool = _bylo.get(q, true); _bylo[q] = n; return n and not b
func _zpet() -> void: if not _tahy.is_empty(): (_tahy.pop_back() as Line2D).queue_free(); Zvuk.play("vysati", 1.3, -6)
func _pridej(l: Line2D, q: Vector2) -> void: if l.get_point_count() == 0 or l.get_point_position(l.get_point_count() - 1).distance_to(q) > 5.0: l.add_point(q)
func _volne(dt: float) -> void:
	var kresli := false
	for h in L.hraci:
		var u: Array = _kur[h.por]; u[0] = (u[0] + h.vst.pohyb() * 620.0 * dt).clamp(Vector2(12, 12), _pap.size - Vector2(12, 12))
		if _ted(h, "stetec"):
			u[1] = (u[1] + 1) % PAST.size(); u[2] = null; Zvuk.play("menu_pohyb")
			if h.por == 0: _pc = u[1]
		if _ted(h, "drep"): _zpet(); u[2] = null
		if _ted(h, "pouzit") and _z > .8: _uloz(); return
		if _z > .5 and h.vst.drzi("skok") and not (Game.mobil and not Game.pad and h.vst.d == "vse"):
			if u[2] == null or not is_instance_valid(u[2]): u[2] = _cara(PC[PAST[u[1]]], 24.0); _tahy.append(u[2])
			_pridej(u[2], u[0]); kresli = kresli or h.vst.pohyb().length() > .1
		else: u[2] = null
	if _prst:
		if _novy or not is_instance_valid(_pl): _novy = false; _pl = _cara(PC[PAST[_pc]], 24.0); _tahy.append(_pl)
		_pridej(_pl, _pp); kresli = true
	else: _pl = null
	_q -= dt; if kresli and _q <= 0.0: _q = .42; Zvuk.play("kresleni", randf_range(1.1, 1.35), -9)
func _kresli_volne() -> void:
	if _krok == "konec" or Game.mobil and not Game.pad: return
	for h in L.hraci:
		var u: Array = _kur[h.por]; _st.draw_circle(u[0], 21.0, Color(1, 1, 1, .9), true, -1.0, true); _st.draw_circle(u[0], 15.0, PC[PAST[u[1]]], true, -1.0, true)
		if L.hraci.size() > 1: _st.draw_arc(u[0], 27.0, 0, TAU, 30, Game.HRAC_C[h.por], 7.0, true)
## Uloží stránku. Prázdná se neukládá, „něco“ musí být aspoň čárka.
func _uloz() -> void:
	if _krok == "konec": return
	_krok = "konec"; _st.queue_redraw(); var ok := _tahy.any(func(l): return l.get_point_count() > 1)
	if ok and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var x := get_viewport().get_screen_transform() * _pap.get_global_transform_with_canvas(); var r := Rect2i(Rect2(x.origin, _pap.size * x.get_scale())).intersection(Rect2i(Vector2i.ZERO, im.get_size()))
		if r.has_area(): im = im.get_region(r); im.resize(900, 675, Image.INTERPOLATE_LANCZOS); im.convert(Image.FORMAT_RGB8); im.save_png(soubor())
	Zvuk.play("vyreseno"); hotovo.emit(ok); queue_free()

## Pastelka k výběru.
class Pastelka extends Control:
	var c: Color
	func _init(b: Color) -> void: c = b; size = Vector2(226, 226); mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var T := Color("3a303e"); draw_set_transform(Vector2(113, 113), .5); draw_rect(Rect2(-37, -70, 74, 175), T); draw_rect(Rect2(-28, -62, 56, 158), c); draw_rect(Rect2(-28, -62, 16, 158), c.lightened(.25)); draw_rect(Rect2(-28, -30, 56, 12), T)
		draw_colored_polygon([Vector2(-38, -66), Vector2(38, -66), Vector2(0, -124)], T); draw_colored_polygon([Vector2(-24, -72), Vector2(24, -72), Vector2(0, -108)], Color("f3d6a8")); draw_colored_polygon([Vector2(-10, -93), Vector2(10, -93), Vector2(0, -112)], c)
## Malá páčka, která ukazuje, kam ji naklonit.
class Smernik extends Control:
	var k: Dokreslovani
	func _init(q: Dokreslovani) -> void: k = q; custom_minimum_size = Vector2(130, 130); mouse_filter = MOUSE_FILTER_IGNORE
	func _process(_dt: float) -> void: queue_redraw()
	func _draw() -> void:
		var i := k._tah(0); if i < 0: return
		var q: Dictionary = k._t[i]; var s := (k._bod(q, q.s + 24.0) - k._bod(q, q.s)).normalized(); var m := Vector2(65, 65); draw_circle(m, 60, Color("fff3d6"), true, -1.0, true); draw_arc(m, 60, 0, TAU, 40, Color("3a2030"), 6.0, true); draw_circle(m + s * (26.0 + 6.0 * sin(k._z * 6.0)), 27, Color("e8443a"), true, -1.0, true)
