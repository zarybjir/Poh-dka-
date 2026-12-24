class_name Hud
extends CanvasLayer
## Srdíčka, štětec, písmena, nápovědy, rozhovory, hádanky, pauza, výsledky.
signal advance
var L: Level
var root := Control.new()
var _hearts := Ui.hbox(4)
var _brush: TextureRect
var _bshape: TextureRect
var _lets := Ui.hbox(2)
var _drops: Label
var _keys := Ui.hbox(2)
var _prompt: Control
var _pl: Label
var _pt: Control
var _wh: PanelContainer
var _whl: Label
var _wt := 0.0
var _sp: PanelContainer
var _spl: Label
var _spn: Label
var _spi: TextureRect
var _spn2 := 0.0
var _top: Control
var _boss: ProgressBar
var _pause: Control
static func font() -> Font: return Ui.font()
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; layer = 5
	var cr := ColorRect.new(); Ui.full(cr); var cm := ShaderMaterial.new(); cm.shader = preload("res://shaders/papir.gdshader"); cm.set_shader_parameter("papir", Mats.tex("papir")); cr.material = cm; cr.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(cr)
	Ui.full(root); root.theme = Ui.theme(); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	_top = Control.new(); Ui.full(_top); _top.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(_top)
	_hearts.position = Vector2(34, 26); _hearts.alignment = BoxContainer.ALIGNMENT_BEGIN; _top.add_child(_hearts)
	_brush = Ui.icon("stetec", 130); _brush.position = Vector2(30, 112); _top.add_child(_brush); _bshape = Ui.icon("tvar_jablko", 74); _bshape.position = Vector2(120, 168); _top.add_child(_bshape); _keys.position = Vector2(34, 262); _top.add_child(_keys)
	var r := Ui.hbox(14); r.set_anchors_preset(Control.PRESET_TOP_RIGHT); r.grow_horizontal = Control.GROW_DIRECTION_BEGIN; r.position = Vector2(-34, 24); r.offset_right = -34; _top.add_child(r); r.add_child(_lets); r.add_child(Ui.icon("kapka", 70)); _drops = Ui.outlined(Ui.label("0", 52)); r.add_child(_drops)
	_prompt = Ui.hbox(8); _pt = Ui.key("Y"); _pl = Ui.outlined(Ui.label("", 34), 12); _prompt.add_child(_pt); _prompt.add_child(_pl); _prompt.visible = false; _top.add_child(_prompt)
	_wh = PanelContainer.new(); _wh.add_theme_stylebox_override("panel", Ui.box("rec", 50, 26)); var h := Ui.hbox(18); _wh.add_child(h); h.add_child(Ui.icon("jiskra", 104)); _whl = Ui.label("", 38); _whl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _whl.custom_minimum_size = Vector2(700, 0); h.add_child(_whl); _wh.visible = false; _wh.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); _wh.grow_vertical = Control.GROW_DIRECTION_BEGIN; _wh.position = Vector2(36, -36); _top.add_child(_wh); _wh.offset_bottom = -36
	_sp = PanelContainer.new(); _sp.add_theme_stylebox_override("panel", Ui.box("rec", 50, 34)); var q := Ui.hbox(28); _sp.add_child(q); _spi = Ui.icon("sova", 190); q.add_child(_spi); var v := Ui.vbox(2); q.add_child(v); _spn = Ui.label("", 40, Color(.72, .25, .16), Ui.title()); v.add_child(_spn); _spl = Ui.label("", 44); _spl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _spl.custom_minimum_size = Vector2(1120, 130); v.add_child(_spl)
	var nx := Ui.key(Game.key("skok")); nx.size_flags_vertical = Control.SIZE_SHRINK_END; q.add_child(nx); nx.name = "dal"
	_sp.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); _sp.grow_horizontal = Control.GROW_DIRECTION_BOTH; _sp.grow_vertical = Control.GROW_DIRECTION_BEGIN; _sp.offset_bottom = -44; _sp.visible = false; root.add_child(_sp)
func refresh() -> void:
	if not is_inside_tree() or L.player == null: return
	for c in _hearts.get_children(): c.free()
	for i in L.player.max_hearts:
		var h := Ui.icon("srdicko", 76)
		if i >= L.player.hearts: h.modulate = Color(.25, .2, .3, .35)
		_hearts.add_child(h)
	if L.player.hearts == 1 and _hearts.get_child_count() > 0: Ui.wiggle(_hearts.get_child(0))
	var c := L.player.color; _bshape.visible = c != ""; if c != "": _bshape.texture = Ui.icon(Game.SHAPE[c]).texture; Ui.wiggle(_bshape)
	for q in _lets.get_children(): q.free()
	for i in 3:
		var t := Ui.icon("pismeno_" + LET(L.id, i), 78)
		if not (float(i) in Game.save.pismena.get(L.id, []) or i in Game.save.pismena.get(L.id, [])): t.modulate = Color(.25, .2, .3, .4)
		_lets.add_child(t)
	_drops.text = str(L.drops_n)
	for q in _keys.get_children(): q.free()
	for i in L.player.keys: _keys.add_child(Ui.icon("klic", 84))
## Zlatá písmena úrovní skládají slova.
static func LET(id: String, i: int) -> String:
	var w := ["LES", "MED", "DUB", "RAK", "SUM", "VOR", "RUD", "SUD", "DRA", "LED", "MRA", "SNI", "HRA", "KEL", "NEJ"]; return w[maxi(0, Game.ORDER.find(id))][i]
func _process(dt: float) -> void:
	if L == null or L.player == null: return
	if Input.is_action_just_pressed("pauza") and not L.finished and _pause == null and not L.talking: pause()
	if _wt > 0: _wt -= dt; if _wt <= 0: _wh.visible = false
	if _sp.visible: _spn2 += dt * 46.0; _spl.visible_characters = int(_spn2)
	var t := L.player._nearest(func(q): return q.accepts(L.player.held) if L.player.held else q.can_use(L.player), 1.6 if not L.player.held else 1.7) if not L.player.frozen and not L.player.dead and L.ready_ else null
	_prompt.visible = t != null and _pause == null
	if t:
		_pl.text = "dát" if L.player.held else ("táhnout" if t is Bedna else ("vzít" if t is Nosit else ("mluvit" if t is Npc else "")))
		(_pt.get_child(0) as Label).text = Game.key("pouzit"); var s := L.cam.unproject_position(t.global_position + Vector3.UP * (1.0 if t is Nosit else 1.75)) * (root.size / Vector2(get_viewport().size)) if false else L.cam.unproject_position(t.global_position + Vector3.UP * (1.0 if t is Nosit else 1.75)); _prompt.position = _to_ui(s) - Vector2(36, 70) + Vector2(0, sin(L.time * 5.0) * 4.0)
func _to_ui(s: Vector2) -> Vector2: return s / get_viewport().get_visible_rect().size * root.size
func whisper(k: String, dur: float) -> void:
	_whl.text = Zvuk.text(k); _wh.visible = Game.set_.titulky or Game.set_.hlas < .01; _wt = maxf(dur, 2.5) + .8; _wh.reset_size(); _wh.offset_bottom = -36; _wh.modulate.a = 0; create_tween().tween_property(_wh, "modulate:a", 1.0, .2)
const WHO := {"vypravec": "", "jiskra": "Jiskra", "sova": "Sova", "vodnik": "Vodník Brčál", "drak": "Drak Škvárek", "kankal": "Kaňkal", "jezibaba": "Ježibaba", "kral": "Král", "princezna": "Princezna", "zajic": "Zajíc", "pernicek": "Perníček", "jezek": "Ježek", "zaba": "Žabka", "permonik": "Permoník", "snehulak": "Sněhulák", "mysak": "Myšák", "rampouch": "Král Rampouch"}
const PIC := {"vodnik": "brcal", "drak": "skvarek", "vypravec": "knizka"}
func speak(k: String, dur: float, _x: bool) -> void:
	var w := Zvuk.who(k); _spn.text = WHO.get(w, w); _spn.visible = _spn.text != ""; _spi.texture = Ui.icon(PIC.get(w, w)).texture; _spl.text = Zvuk.text(k); _spn2 = 0; _spl.visible_characters = 0; _sp.visible = true; _wh.visible = false; _sp.find_child("dal", true, false).get_child(0).text = Game.key("skok"); _sp.reset_size()
	if Game.test: await get_tree().process_frame; return
	var t := 0.0
	while true:
		await get_tree().process_frame; t += get_process_delta_time()
		if t > .25 and (Input.is_action_just_pressed("skok") or Input.is_action_just_pressed("pouzit") or Input.is_action_just_pressed("stetec")):
			if _spl.visible_characters < _spl.text.length() and t < .9: _spn2 = 999; continue
			break
		if t > maxf(dur, _spl.text.length() / 46.0) + 1.1: break
func close_speech() -> void: _sp.visible = false
## Slovní hádanka: h = {ob: [tři ikony], ok: index}
func ask(k: String, h: Dictionary, dur: float) -> bool:
	if Game.test: await get_tree().process_frame; return true
	var r := Control.new(); Ui.full(r); root.add_child(r); Ui.fade(r, .35); var p := PanelContainer.new(); Ui.center(r, p); var v := Ui.vbox(26); p.add_child(v); var top := Ui.hbox(24); v.add_child(top); var kd := Zvuk.who(k); top.add_child(Ui.icon(PIC.get(kd, kd), 170)); var l := Ui.label(Zvuk.text(k), 46); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size = Vector2(1080, 0); top.add_child(l)
	var row := Ui.hbox(34); v.add_child(row); var ord := [0, 1, 2]; ord.shuffle(); var res := [-1]; var bs := []
	for i in ord:
		var b := Button.new(); b.custom_minimum_size = Vector2(330, 390); for e in [["normal", "karta"], ["focus", "karta_f"], ["hover", "karta_f"], ["pressed", "karta_f"]]: b.add_theme_stylebox_override(e[0], Ui.box(e[1], 40, 20))
		var iv := Ui.vbox(4); Ui.full(iv); iv.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(iv); iv.add_child(Ui.icon(h.ob[i], 230)); var n := Ui.label(h.nazvy[i], 42); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; iv.add_child(n); b.pressed.connect(func(): res[0] = i); b.focus_entered.connect(func(): Zvuk.play("menu_pohyb"); Ui.wiggle(b)); b.mouse_entered.connect(b.grab_focus); row.add_child(b); bs.append(b)
	await get_tree().create_timer(minf(1.2, dur)).timeout; bs[1].grab_focus()
	while res[0] < 0: 
		await get_tree().process_frame
		if Input.is_action_just_pressed("napoveda"): Zvuk.say(k)
	r.queue_free(); return res[0] == h.ok
func mix(n: String, a: String, b: String) -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Ui.box("rec", 50, 22)); var h := Ui.hbox(14); p.add_child(h)
	for q in [a, "+", b, "=", n]: h.add_child(Ui.icon(Game.SHAPE[q], 96) if Game.SHAPE.has(q) else Ui.label(q, 64))
	p.set_anchors_preset(Control.PRESET_CENTER_TOP); p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.offset_top = 40; _top.add_child(p); var t := create_tween(); t.tween_interval(3.2); t.tween_property(p, "modulate:a", 0.0, .4); t.tween_callback(p.queue_free)
func fly(from: Vector2, what: String) -> void:
	if Game.test: return
	var i := Ui.icon(what if what != "pismeno" else "pismeno_" + LET(L.id, 0), 120); i.position = _to_ui(from) - Vector2(60, 60); _top.add_child(i); var to := Vector2(40, 262) if what == "klic" else Vector2(root.size.x - 420, 20); var t := create_tween(); t.tween_property(i, "scale", Vector2.ONE * 1.5, .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(i, "position", to, .55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); t.parallel().tween_property(i, "scale", Vector2.ONE * .6, .55); t.tween_callback(i.queue_free)
func boss(v: float) -> void:
	if _boss == null:
		_boss = ProgressBar.new(); _boss.show_percentage = false; _boss.custom_minimum_size = Vector2(760, 54); _boss.max_value = 1.0; var bg := Ui.box("tlac_v", 30, 0); var fg := Ui.box("tlac_f", 30, 0); _boss.add_theme_stylebox_override("background", bg); _boss.add_theme_stylebox_override("fill", fg); _boss.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); _boss.grow_horizontal = Control.GROW_DIRECTION_BOTH; _boss.offset_top = -92; _boss.offset_bottom = -38; _top.add_child(_boss)
	_boss.visible = v > 0.0; create_tween().tween_property(_boss, "value", v, .4)
func pause() -> void:
	get_tree().paused = true; Zvuk.play("stranka"); _pause = Control.new(); Ui.full(_pause); _pause.theme = Ui.theme(); add_child(_pause); _pause_menu()
func _pause_menu() -> void:
	for c in _pause.get_children(): c.queue_free()
	Ui.fade(_pause); var p := PanelContainer.new(); Ui.center(_pause, p); var v := Ui.vbox(14); p.add_child(v); var h := Ui.label("Přestávka", 72, Ui.INK, Ui.title()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h); var n := Ui.label(L.title, 40, Color(.72, .25, .16)); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(n)
	var f := Ui.button("Pokračovat", resume); v.add_child(f); v.add_child(Ui.button("Vrátit bedny a jít ke kašně", func(): resume(); L.to_checkpoint(); L.player.bubble(L.checkpoint, false)))
	v.add_child(Ui.button("Ovládání", _controls)); v.add_child(Ui.button("Nastavení", func(): _swap(Ui.settings(_pause_menu)))); v.add_child(Ui.button("Zpět do knihy", func(): resume(); Main.I.book(L.world))); f.grab_focus()
func _swap(c: Control) -> void:
	for q in _pause.get_children(): q.queue_free()
	Ui.fade(_pause); Ui.center(_pause, c); Ui.focus_first(c)
func _controls() -> void: _swap(controls(_pause_menu))
static func controls(done: Callable) -> Control:
	var p := PanelContainer.new(); var v := Ui.vbox(12); p.add_child(v); var h := Ui.label("Ovládání", 64, Ui.INK, Ui.title()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 40); g.add_theme_constant_override("v_separation", 10); v.add_child(g)
	for e in [["páčka" if Game.pad else "WASD", "chůze a tlačení beden"], [Game.key("skok"), "skok, delší stisk skočí výš"], [Game.key("stetec"), "mávnutí štětcem"], [Game.key("pouzit"), "použít, vzít, hodit, držet bednu"], [Game.key("drep"), "dřep a plazení"], [Game.key("napoveda"), "nápověda od Jiskry"], [Game.key("pauza"), "přestávka"]]: g.add_child(Ui.key(e[0], 60)); g.add_child(Ui.label(e[1], 40))
	v.add_child(Ui.button("Zpět", done)); return p
func resume() -> void:
	get_tree().paused = false; Game.store()
	if _pause: _pause.queue_free(); _pause = null
	if L and L.player: L.player._buf = 0
func results() -> void:
	_top.visible = false; var r := Control.new(); Ui.full(r); root.add_child(r); Ui.fade(r, .30); var p := PanelContainer.new(); Ui.center(r, p); var v := Ui.vbox(20); p.add_child(v)
	var h := Ui.label("Stránka je znovu barevná", 70, Ui.INK, Ui.title()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h); var ls := Ui.hbox(20); v.add_child(ls); var got: Array = Game.save.pismena.get(L.id, [])
	for i in 3:
		var t := Ui.icon("pismeno_" + LET(L.id, i), 200)
		if not (float(i) in got or i in got): t.modulate = Color(.25, .2, .3, .3)
		ls.add_child(t); t.scale = Vector2.ZERO; t.pivot_offset = Vector2(100, 100); var tw := create_tween(); tw.tween_interval(.3 + i * .3); tw.tween_property(t, "scale", Vector2.ONE, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); if i in got or float(i) in got: tw.tween_callback(Zvuk.play.bind("kapka", 1.0 + i * .25))
	var dr := Ui.hbox(12); dr.add_child(Ui.icon("kapka", 84)); dr.add_child(Ui.label("%d" % L.drops_n, 56)); v.add_child(dr)
	var b := Ui.hbox(24); v.add_child(b); var i := Game.ORDER.find(L.id)
	var nx := Ui.button("Závěr příběhu", func(): Main.I.ending()) if L.id == "u53" else Ui.button("Další stránka", func(): Main.I.play(Game.ORDER[i + 1])) if i >= 0 and i + 1 < Game.ORDER.size() and (i % 3) < 2 else Ui.button("Zpět do knihy", func(): Main.I.book(L.world + (1 if i % 3 == 2 and L.world < 4 else 0)))
	b.add_child(nx); if i % 3 < 2: b.add_child(Ui.button("Kniha", func(): Main.I.book(L.world)))
	b.add_child(Ui.button("Znovu", func(): Main.I.play(L.id))); await get_tree().create_timer(.8).timeout; if is_instance_valid(nx): nx.grab_focus()
