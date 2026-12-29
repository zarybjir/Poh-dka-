class_name Kniha
extends Node
## Kniha pohádek: výběr stránek (úrovní), šatna, úvodní a závěrečné vyprávění.
var w := 0
var start_ := ""
var _ui := CanvasLayer.new()
var _root := Control.new()
var _bk := Control.new()
var _busy := false
var _mode := ""
var _tok := 0
static var NAMES := {"u10": "Les osmi pastelek", "u61": "Tři tečky", "u62": "Velká honička", "u11": "Na kraji lesa", "u12": "Muchomůrková stezka", "u13": "Perníková chaloupka", "u21": "Leknínová tůň", "u22": "Mlýnský náhon", "u23": "Vodníkův dvůr", "u31": "Dračí brána", "u32": "Krystalový sál", "u33": "Škvárkovo hnízdo", "u41": "Zasněžená pláň", "u42": "Klouzavý labyrint", "u43": "Palác krále Rampoucha", "u51": "Zakletá knihovna", "u52": "Věž s hodinami", "u53": "Inkoustový trůn"}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_ui); Ui.full(_root); _root.theme = Ui.theme(); _ui.add_child(_root)
	var bg := TextureRect.new(); bg.texture = Mats.tex("drevo"); bg.stretch_mode = TextureRect.STRETCH_TILE; Ui.full(bg); bg.modulate = Color(.52, .34, .27); _root.add_child(bg); var g := TextureRect.new(); var gr := GradientTexture2D.new(); var gg := Gradient.new(); gg.set_color(0, Color(1, .85, .6, .30)); gg.set_color(1, Color(.08, .03, .10, .75)); gr.gradient = gg; gr.fill = GradientTexture2D.FILL_RADIAL; gr.fill_from = Vector2(.5, .42); gr.fill_to = Vector2(1.08, .95); g.texture = gr; Ui.full(g); _root.add_child(g)
	_bk.custom_minimum_size = Vector2(1760, 1100); _bk.size = Vector2(1760, 1100); _root.add_child(_bk); var bt := TextureRect.new(); bt.texture = load("res://ui/kniha.png"); bt.size = _bk.size; _bk.add_child(bt); _root.resized.connect(_place); _place.call_deferred(); Zvuk.music("menu"); Zvuk.ambient("")
	if start_ == "uvod" or (not Game.save.uvod and start_ == "" and not Game.test): story(["uvod_1", "uvod_3", "uvod_4"], func(): Game.save.uvod = true; Game.store(); page())
	elif start_ == "zaver": story(["zaver_1", "zaver_2", "zaver_3"].slice(int(Game.args.get("strana", "0"))), func(): Game.save.zaver = true; Game.store(); w = 4; Main.I.menu())
	elif start_ == "kapitola": kapitola()
	elif start_ == "satna": wardrobe()
	elif start_ == "album": album()
	elif start_ == "kramek": kramek()
	elif start_ == "stripky": stripky()
	elif start_ == "slova": slova()
	else: page()
func _place() -> void: var s := minf(_root.size.x / 1800.0, _root.size.y / 1130.0); _bk.scale = Vector2(s, s); _bk.position = (_root.size - _bk.size * s) * .5
func _clear() -> void: _tok += 1; for c in _bk.get_children().slice(1): c.queue_free()
func _pic(n: String, r: Rect2, col := true) -> TextureRect:
	var t := TextureRect.new(); var p := "res://ui/obrazky/%s.jpg" % n; t.texture = load(p) if ResourceLoader.exists(p) else Mats.tex("trava"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.position = r.position; t.size = r.size; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/obrazek.gdshader"); m.set_shader_parameter("maska", load("res://ui/maska.png")); m.set_shader_parameter("srafa", Mats.tex("srafa")); m.set_shader_parameter("barva", 1.0 if col else 0.0); var ts := t.texture.get_size(); var k := maxf(r.size.x / ts.x, r.size.y / ts.y); m.set_shader_parameter("vyrez", Vector2(r.size.x / (ts.x * k), r.size.y / (ts.y * k))); t.material = m; return t
func _lab(tx: String, r: Rect2, s: int, f: Font = null, c := Ui.INK, al := HORIZONTAL_ALIGNMENT_CENTER) -> Label: var l := Ui.label(tx, s, c, f); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = r.size.x; l.horizontal_alignment = al; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _bk.add_child(l); l.position = r.position; l.size = r.size; return l
func page() -> void:
	_clear(); _mode = "strana"; var any := Game.unlocked("u%d1" % (w + 1)); var alldone := range(1, 4).all(func(i): return Game.save.hotovo.has("u%d%d" % [w + 1, i]))
	_bk.add_child(_pic("svet_%d" % (w + 1), Rect2(80, 190, 770, 620), alldone)); _lab(Game.WORLD_NAMES[w], Rect2(80, 80, 760, 110), 78, Ui.title(), Color(.55, .16, .14)); _lab(Zvuk.text("svet_%d" % (w + 1)), Rect2(110, 805, 710, 130), 33, Ui.font("baloo-2", 600))
	var y := 92.0; var first: Button = null
	if w == 0: first = _les(y)
	for i in range(1, 4) if w > 0 else []:
		var id := "u%d%d" % [w + 1, i]; var un := Game.unlocked(id); var done: bool = Game.save.hotovo.has(id); var b := Button.new(); b.position = Vector2(915, y); b.size = Vector2(765, 262); b.disabled = not un; for e in [["normal", "karta"], ["focus", "karta_f"], ["hover", "karta_f"], ["pressed", "karta_f"], ["disabled", "tlac_v"]]: b.add_theme_stylebox_override(e[0], Ui.box(e[1], 36, 16))
		_bk.add_child(b); b.add_child(_pic(id, Rect2(14, 14, 330, 230), done)); var l := Ui.label("%d.  %s" % [i, NAMES[id]] if un else "?", 37); l.add_theme_constant_override("line_spacing", -14); l.position = Vector2(356, 22); l.size = Vector2(395, 104); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(l)
		var got: Array = Game.save.pismena.get(id, []); for k in 3: var t := Ui.icon(Zlata.model(id, k), 88); t.position = Vector2(356 + k * 92, 144); t.modulate = Color.WHITE if (k in got or float(k) in got) else Color(.25, .2, .3, .28); b.add_child(t)
		if not un: var z := Ui.icon("zamek", 130); z.position = Vector2(118, 66); b.add_child(z)
		b.focus_entered.connect(func(): Zvuk.play("menu_pohyb", 1, -6); Ui.wiggle(b)); b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus()); b.pressed.connect(func(): if not _busy: Zvuk.play("menu_ok"); Main.I.play(id)); y += 278
		if un and (first == null or not done and Game.save.hotovo.has("u%d%d" % [w + 1, i - 1])): first = b
	var bar := Ui.hbox(18); bar.position = Vector2(80, 948); bar.size = Vector2(1600, 90); _bk.add_child(bar)
	var pv := Ui.button("◀", func(): turn(-1), 40); var nx := Ui.button("▶", func(): turn(1), 40); pv.disabled = w == 0; nx.disabled = w == 4
	for q in [pv, Ui.button("Hráči", func(): _mode = "hraci"; await Vyber.otevri(_ui); page(), 38), Ui.button("Šatna", wardrobe, 38), Ui.button("Krámek", kramek, 38), Ui.button("Album", album, 38), Ui.button("Titul", func(): Main.I.menu(), 38), nx]: q.custom_minimum_size.y = 82; bar.add_child(q)
	var ic := Ui.icon("kapka", 62); bar.add_child(ic); bar.add_child(Ui.label(str(Game.save.kapky), 42)); bar.add_child(Ui.icon("pismeno_A", 62)); bar.add_child(Ui.label("%d / 45" % Game.stars(), 42))
	if first: first.grab_focus()
	else: pv.grab_focus()
## První svět je jedna velká mapa: místo tří stránek jedna karta s pastelkami, které už děti našly.
func _les(y: float) -> Button:
	var b := Button.new(); b.position = Vector2(915, y); b.size = Vector2(765, 712); for e in [["normal", "karta"], ["focus", "karta_f"], ["hover", "karta_f"], ["pressed", "karta_f"]]: b.add_theme_stylebox_override(e[0], Ui.box(e[1], 36, 16))
	_bk.add_child(b); b.add_child(_pic("u10", Rect2(18, 18, 729, 380), Game.save.hotovo.has("u13") or Barvicka.kolik() > 0)); var l := Ui.label(NAMES.u10, 52); l.position = Vector2(20, 398); l.size = Vector2(725, 70); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_child(l)
	var i := 0; for k: String in Barvicka.BARVY: var q := Ui.pastelka(Barvicka.barva(k), Barvicka.mam(k), 116); q.position = Vector2(130 + i * 66, 470); b.add_child(q); i += 1
	i = 0
	for id in ["u11", "u12", "u13"]:
		var got: Array = Game.save.pismena.get(id, []); for k in 3: var t := Ui.icon(Zlata.model(id, k), 72); t.position = Vector2(20 + i * 246 + k * 76, 606); t.modulate = Color.WHITE if (k in got or float(k) in got) else Color(.25, .2, .3, .28); b.add_child(t)
		i += 1
	b.focus_entered.connect(func(): Zvuk.play("menu_pohyb", 1, -6); Ui.wiggle(b)); b.mouse_entered.connect(b.grab_focus); b.pressed.connect(func(): if not _busy: Zvuk.play("menu_ok"); Main.I.play("u10"))
	var ma: bool = Barvicka.kolik() > 0 or not Game.save.les.is_empty()      # les už je rozehraný
	if ma: var pk := Ui.button("Les od začátku", _les_znovu, 38); pk.position = Vector2(915, y + 728); pk.size = Vector2(374, 90); _bk.add_child(pk)
	var jh := Ui.button("Jak se hraje", navod, 38); jh.position = Vector2(1306 if ma else 1110, y + 728); jh.size = Vector2(374, 90); _bk.add_child(jh); return b
## Pastelky se vrátí do lesa a brány se zavřou. Slabiky, stránky, kapky a vysvobozené postavy zůstanou.
func _les_znovu() -> void:
	_clear(); _mode = "album"; var c := CenterContainer.new(); c.size = _bk.size; _bk.add_child(c); var p := PanelContainer.new(); c.add_child(p); var v := Ui.vbox(20); p.add_child(v); v.add_child(Ui.label("Pastelky se vrátí do lesa a výuka začne znovu.", 46))
	v.add_child(Ui.button("Nechat les, jak je", page)); v.add_child(Ui.button("Začít les od začátku", func(): Game.save.pastelky = []; Game.save.les = ["znovu"]; Game.store(); Main.I.play("u10"))); Ui.focus_first(p)
func navod() -> void:
	_clear(); _mode = "album"; var c := CenterContainer.new(); c.size = _bk.size; _bk.add_child(c); var n := Navod.new(page); c.add_child(n); Ui.focus_first(n)
func turn(d: int) -> void:
	if _busy or w + d < 0 or w + d > 4: return
	_busy = true; w += d; Zvuk.play("stranka"); var fl := ColorRect.new(); fl.color = Color(.97, .92, .80); fl.size = Vector2(840, 1000); fl.position = Vector2(880 if d > 0 else 40, 50); fl.pivot_offset = Vector2(0 if d > 0 else 840, 0); _bk.add_child(fl); fl.scale.x = 0.0 if d < 0 else 1.0
	var t := create_tween(); fl.scale.x = 1; fl.modulate.a = 0; t.tween_property(fl, "modulate:a", 1.0, .12); t.tween_property(fl, "scale:x", -1.0, .42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await t.finished; page(); _busy = false
func _input(e: InputEvent) -> void:
	if _mode != "strana" or _busy: 
		if _mode in ["satna", "album"] and e.is_action_pressed("ui_cancel"): Zvuk.play("menu_zpet"); page()
		return
	var f := get_viewport().gui_get_focus_owner()
	if f and f.get_parent() == _bk:
		if e.is_action_pressed("ui_right"): turn(1); get_viewport().set_input_as_handled()
		elif e.is_action_pressed("ui_left"): turn(-1); get_viewport().set_input_as_handled()
	if e.is_action_pressed("ui_cancel"): Main.I.menu()
	if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]: turn(-1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
## Vyprávění s obrázky.
func story(ids: Array, done: Callable) -> void:
	_mode = "pribeh"; Zvuk.music("menu" if ids[0].begins_with("uvod") else "zaver")
	for id in ids:
		_clear(); var tk := _tok; var pic := _pic(id, Rect2(70, 110, 790, 860), true); _bk.add_child(pic); if id == "zaver_2" and Pribeh.vlastni(): var vk := Pribeh.kresba("vlastni", 430.0); vk.position = Vector2(330, 520); vk.rotation = .07; pic.add_child(vk)
		if id == "zaver_3": var dp := Zlata.pokoj(470.0, true); dp.position = Vector2(290, 480); dp.rotation = .05; pic.add_child(dp)      # děti, které knihu nakreslily, jdou spát
		var m: ShaderMaterial = pic.material; create_tween().tween_method(func(v: float): m.set_shader_parameter("barva", v), 0.0 if id != "uvod_2" else 1.0, 1.0 if id not in ["uvod_2", "uvod_3"] else 0.0, 3.0)
		var l := _lab(Zvuk.text(id), Rect2(950, 200, 610, 560), 46, Ui.font("baloo-2", 600), Ui.INK, HORIZONTAL_ALIGNMENT_LEFT); l.visible_characters = 0; var k := Ui.key("Dál" if Game.mobil and not Game.pad else Game.key("skok"), 64); k.position = Vector2(1580, 900); _bk.add_child(k); Zvuk.play("stranka"); var dur := maxf(Zvuk.say(id), 2.0); var t := 0.0; var pis := clampf(l.text.length() / maxf(dur - .4, 1.0), 10.0, 34.0)   # text se píše s hlasem
		while tk == _tok:
			await get_tree().process_frame; t += get_process_delta_time(); l.visible_characters = int(t * pis); k.modulate.a = .5 + .5 * sin(t * 5.0)
			if t > .5 and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("skok") or Input.is_action_just_pressed("pouzit")): break
			if t > dur + 1.8 and t > l.text.length() / pis + 1.5: break
	Zvuk.hush(); done.call()
## Závěr kapitoly: obrázek světa se vybarví před očima, přibudou tři dokončené stránky a vypravěč otiskne své oblíbené slovo.
## Slovo KONEC ho prozrazuje (viz 5-3). Ve čtvrté kapitole mu ho Kaňkal škrtne.
## Závěr prvního světa: obrázek lesa, nalezené pastelky a zlaté slabiky.
func _les_zaver() -> Array:
	var st := []; var y := [70.0, 420.0, 560.0]
	for i in 3: var r := Control.new(); r.position = Vector2(935, y[i]); r.size = Vector2(730, [330, 120, 90][i]); r.pivot_offset = r.size * .5; r.scale = Vector2.ZERO; _bk.add_child(r); st.append(r)
	st[0].add_child(_pic("u10", Rect2(90, 0, 550, 330), true)); var i := 0
	for k: String in Barvicka.BARVY: var q := Ui.pastelka(Barvicka.barva(k), Barvicka.mam(k), 116); q.position = Vector2(112 + i * 66, 0); st[1].add_child(q); i += 1
	i = 0
	for id in ["u11", "u12", "u13"]:
		var got: Array = Game.save.pismena.get(id, []); for q in 3: var t := Ui.icon(Zlata.model(id, q), 72); t.position = Vector2(i * 246 + q * 76, 0); t.modulate = Color.WHITE if (q in got or float(q) in got) else Color(.25, .2, .3, .28); st[2].add_child(t)
		i += 1
	return st
func kapitola() -> void:
	_mode = "kapitola"; _clear(); var tk := _tok; Zvuk.music("vitezstvi"); Zvuk.play("stranka"); var v := "kap_%d" % (w + 1)
	var pic := _pic("svet_%d" % (w + 1), Rect2(80, 220, 770, 620), false); _bk.add_child(pic); var ma: ShaderMaterial = pic.material; _lab(Game.WORLD_NAMES[w], Rect2(80, 90, 760, 110), 78, Ui.title(), Color(.55, .16, .14))
	var y := 96.0; var st := []
	if w == 0: st = _les_zaver()
	for i in range(1, 4) if w > 0 else []:
		var id := "u%d%d" % [w + 1, i]; var r := Control.new(); r.position = Vector2(935, y); r.size = Vector2(730, 190); r.pivot_offset = Vector2(150, 95); r.scale = Vector2.ZERO; _bk.add_child(r); r.add_child(_pic(id, Rect2(0, 0, 280, 186), true)); var l := Ui.label(NAMES[id], 40); l.position = Vector2(300, 0); l.size = Vector2(430, 100); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; r.add_child(l)
		var got: Array = Game.save.pismena.get(id, [])
		for q in 3: var t := Ui.icon(Zlata.model(id, q), 74); t.position = Vector2(300 + q * 80, 104); t.modulate = Color.WHITE if (q in got or float(q) in got) else Color(.25, .2, .3, .28); r.add_child(t)
		st.append(r); y += 206
	var b := Ui.button("Další kapitola", func(): Main.I.book(w + 1)); b.position = Vector2(1130, 950); b.visible = false; _bk.add_child(b)
	await get_tree().create_timer(.9).timeout; if tk != _tok: return
	Zvuk.play("rozliti"); create_tween().tween_method(func(x: float): ma.set_shader_parameter("barva", x), 0.0, 1.0, 2.6)
	for r: Control in st:
		await get_tree().create_timer(.45).timeout; if tk != _tok: return
		create_tween().tween_property(r, "scale", Vector2.ONE, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); Zvuk.play("kapka", 1.0 + st.find(r) * .25)
	await get_tree().create_timer(.9).timeout; if tk != _tok: return
	await _rekni(v, Rect2(935, 716, 730, 220), tk); if tk != _tok: return
	var ko := _lab("KONEC", Rect2(150, 400, 640, 220), 165, Ui.title(), Color(.72, .10, .12)); ko.add_theme_color_override("font_outline_color", Color(1, .97, .88)); ko.add_theme_constant_override("outline_size", 34); ko.autowrap_mode = TextServer.AUTOWRAP_OFF; ko.pivot_offset = Vector2(320, 110); ko.rotation = -.14; ko.scale = Vector2.ONE * 2.6; ko.modulate.a = 0.0
	var tw := create_tween(); tw.tween_property(ko, "modulate:a", 1.0, .08); tw.parallel().tween_property(ko, "scale", Vector2.ONE, .22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); await tw.finished; Zvuk.play("razitko")
	var o := _bk.position; var tr := create_tween(); for i in 6: tr.tween_property(_bk, "position", o + Vector2(randf_range(-9, 9), randf_range(-9, 9)) * (1.0 - i / 6.0), .035)
	tr.tween_property(_bk, "position", o, .03); await tr.finished; if tk != _tok: return
	if w == 3:
		await get_tree().create_timer(.7).timeout; if tk != _tok: return
		var li := Line2D.new(); li.width = 26.0; li.default_color = Color("2a1c66"); li.begin_cap_mode = Line2D.LINE_CAP_ROUND; li.end_cap_mode = Line2D.LINE_CAP_ROUND; li.joint_mode = Line2D.LINE_JOINT_ROUND; _bk.add_child(li); Zvuk.play("skrt")
		for q in [[140, 600], [800, 430], [210, 560], [790, 500], [300, 640]]: li.add_point(Vector2(q[0], q[1])); await get_tree().create_timer(.07).timeout; if tk != _tok: return
		var po := _lab("pokračování příště", Rect2(90, 850, 760, 100), 66, Ui.title(), Color("2a1c66")); po.rotation = -.03; await _rekni("kap_4b", Rect2(935, 716, 730, 220), tk); if tk != _tok: return
	b.visible = true; b.grab_focus()
var _veta: Label
## Věta se píše spolu s hlasem, tlačítko ji přeskočí.
func _rekni(id: String, r: Rect2, tk: int) -> void:
	if _veta: _veta.queue_free()
	_veta = _lab(Zvuk.text(id), r, 42, Ui.font("baloo-2", 600), Ui.INK if Zvuk.who(id) == "vypravec" else Color("2a1c66"), HORIZONTAL_ALIGNMENT_LEFT); _veta.visible_characters = 0; var dur := maxf(Zvuk.say(id), 1.6); var x := 0.0; var pis := clampf(_veta.text.length() / maxf(dur - .4, 1.0), 10.0, 34.0)
	while x < dur + .4:
		await get_tree().process_frame; if tk != _tok: return
		x += get_process_delta_time(); _veta.visible_characters = int(x * pis)
		if x > .5 and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("skok") or Input.is_action_just_pressed("pouzit")): break
	_veta.visible_characters = -1; Zvuk.hush()
## Šatna: hrdina a čepice za zlatá písmena.
func wardrobe() -> void:
	_clear(); _mode = "satna"; var st := Game.stars(); _lab("Šatna", Rect2(80, 80, 760, 100), 80, Ui.title(), Color(.55, .16, .14)); var vp := SubViewportContainer.new(); vp.stretch = true; vp.position = Vector2(150, 190); vp.size = Vector2(620, 640); vp.mouse_filter = Control.MOUSE_FILTER_IGNORE; _bk.add_child(vp)
	var sv := SubViewport.new(); sv.own_world_3d = true; sv.transparent_bg = true; sv.msaa_3d = Viewport.MSAA_4X; vp.add_child(sv); var env := WorldEnvironment.new(); env.environment = Styly.environment(Styly.S.les); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.99, .95, .86); sv.add_child(env); var sun := Styly.sun(Styly.S.les); sv.add_child(sun); RenderingServer.global_shader_parameter_set("g_malba_vse", 1.0)
	var cam := Camera3D.new(); cam.fov = 22; sv.add_child(cam); cam.look_at_from_position(Vector3(0, .95, 3.75), Vector3(0, .62, 0)); var hold := Node3D.new(); sv.add_child(hold); var rg := [null]; var kdo := [Game.save.hrdina]; var kar := {}
	var show := func():
		if rg[0]: rg[0].queue_free()
		rg[0] = Rig.new(kdo[0]); hold.add_child(rg[0]); rg[0].hat(Game.cepice(kdo[0])); for q in kar: kar[q].modulate = Color(1, .93, .72) if q == Game.cepice(kdo[0]) else Color.WHITE
		rg[0].play("mavnuti", .5); rg[0].rotation.y = .3
	show.call(); var hb := Ui.hbox(20); hb.position = Vector2(80, 836); hb.size = Vector2(760, 90); _bk.add_child(hb)
	for k in Game.DETI: hb.add_child(Ui.button(Game.JMENA[k], func(): kdo[0] = k; show.call(), 40))
	var g := GridContainer.new(); g.columns = 4; g.position = Vector2(925, 100); g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 10); _bk.add_child(g); var fb: Button = null
	for i in Game.HATS.size():
		var hname: String = Game.HATS[i]; var un: bool = st >= Game.HAT_COST[i] or Game.args.has("vse"); var b := Button.new(); b.custom_minimum_size = Vector2(178, 200); b.disabled = not un; for e in [["normal", "karta"], ["focus", "karta_f"], ["hover", "karta_f"], ["pressed", "karta_f"], ["disabled", "tlac_v"]]: b.add_theme_stylebox_override(e[0], Ui.box(e[1], 30, 10))
		var ic: Control = Ui.icon(hname, 130) if hname != "" else Ui.label("bez", 40); ic.position = Vector2(24, 18) if hname != "" else Vector2(56, 60); if not un: ic.modulate = Color(.2, .16, .26, .45)
		b.add_child(ic); if not un: var n := Ui.hbox(4); n.position = Vector2(40, 146); n.add_child(Ui.icon("pismeno_A", 40)); n.add_child(Ui.label(str(Game.HAT_COST[i]), 32)); b.add_child(n)
		b.focus_entered.connect(func(): Zvuk.play("menu_pohyb", 1, -6); Ui.wiggle(b)); b.pressed.connect(func(): Zvuk.play("menu_ok"); Game.dej_cepici(kdo[0], hname); show.call()); g.add_child(b); kar[hname] = b; if hname == Game.save.cepice: fb = b
	var z := Ui.button("Zpět do knihy", page, 38); z.position = Vector2(1180, 948); z.custom_minimum_size.y = 82; _bk.add_child(z); await get_tree().process_frame; if fb and is_instance_valid(fb): fb.grab_focus()
## Album: vytržené stránky. Skládají pohádku o kaňce; vybraná se zvětší a přečte. Za všech patnáct se otevře tajná stránka.
func album() -> void:
	_clear(); _mode = "album"; var vse: bool = Game.args.has("vse"); var n: int = 15 if vse else Game.save.stranky.size(); _lab("Vytržené stránky", Rect2(80, 66, 760, 90), 66, Ui.title(), Color(.55, .16, .14)); _lab("%d z 15" % n, Rect2(80, 946, 760, 60), 40)
	var vel := Control.new(); vel.position = Vector2(930, 120); _bk.add_child(vel); var tx := _lab("Každá vytržená stránka je kousek pohádky o jedné kaňce. Schovávají se v odbočkách a v tajných koutech." if n == 0 else "", Rect2(930, 590, 730, 190), 40, Ui.font("baloo-2", 600)); var prvni: Button = null
	for i in Game.ORDER.size():
		var id: String = Game.ORDER[i]; var mam: bool = vse or Game.save.stranky.has(id); var b := _karta(Rect2(86 + (i % 3) * 256, 164 + (i / 3) * 156, 240, 150)); b.disabled = not mam
		if not mam: var o := Ui.label("?", 60, Color(.45, .35, .3, .5), Ui.title()); o.size = b.size; o.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; o.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(o); continue
		var k := _pic(id, Rect2(10, 8, 220, 132)); b.add_child(k); if prvni == null: prvni = b
		b.focus_entered.connect(func():
			for c in vel.get_children(): c.queue_free()
			var v := _pic(id, Rect2(0, 0, 730, 460)); v.rotation = .012; vel.add_child(v); tx.text = Zvuk.text("ka_" + id); Zvuk.play("menu_pohyb", 1, -6))
		b.pressed.connect(func(): Zvuk.hush(); Zvuk.say("ka_" + id))
	var te := _karta(Rect2(930, 796, 730, 120)); te.disabled = n < 15; var ic := Ui.icon("jiskra", 88); ic.position = Vector2(20, 16); te.add_child(ic); ic.modulate = Color.WHITE if n >= 15 else Color(.3, .25, .35, .5)
	var l := Ui.label("Tři tečky", 38); l.position = Vector2(126, 12); te.add_child(l); var po := Ui.label("Tajná stránka, která v knize chyběla." if n >= 15 else "Otevře se, až bude pohádka celá.", 27, Ui.INK, Ui.font("baloo-2", 600)); po.position = Vector2(126, 62); te.add_child(po); te.pressed.connect(func(): Zvuk.play("menu_ok"); Main.I.play("u61"))
	var bar := Ui.hbox(18); bar.position = Vector2(910, 940); bar.size = Vector2(770, 90); _bk.add_child(bar)
	for q in [Ui.button("Střípky", stripky, 38), Ui.button("Slova", slova, 38), Ui.button("Zpět do knihy", page, 38)]: q.custom_minimum_size.y = 82; bar.add_child(q)
	await get_tree().process_frame; if is_instance_valid(prvni): prvni.grab_focus()
	elif is_instance_valid(bar): Ui.focus_first(bar)
func _karta(r: Rect2) -> Button:
	var b := Button.new(); b.position = r.position; b.size = r.size; for e in [["normal", "karta"], ["focus", "karta_f"], ["hover", "karta_f"], ["pressed", "karta_f"], ["disabled", "tlac_v"]]: b.add_theme_stylebox_override(e[0], Ui.box(e[1], 30, 6))
	_bk.add_child(b); b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus()); return b
## Krámek: zvířátka, stopy za štětcem a bonusy, všechno za kapky.
var _bon := ""
func kramek() -> void:
	_clear(); _mode = "album"; var kap := int(Game.save.kapky); _lab("Krámek", Rect2(80, 60, 760, 90), 72, Ui.title(), Color(.55, .16, .14)); _lab("Bonusy", Rect2(910, 60, 770, 90), 66, Ui.title(), Color(.55, .16, .14)); var prvni: Button = null
	_lab("Zvířátka", Rect2(86, 146, 750, 50), 36, Ui.font("baloo-2", 600)); _lab("Stopy za štětcem", Rect2(86, 632, 750, 50), 36, Ui.font("baloo-2", 600)); var tx := _lab("", Rect2(930, 770, 730, 130), 36, Ui.font("baloo-2", 600)); var iz := 0; var is_ := 0; var ip := 0
	for q in Game.KRAMEK:
		var mam := Game.bonus_mam(q); var zap := Game.bonus(q[0]); var sir: bool = q[4] in ["prep", "hra"]; var r: Rect2
		if q[4] == "zvire": r = Rect2(86 + (iz % 3) * 254, 198 + (iz / 3) * 216, 242, 208) if iz < 3 else Rect2(213 + (iz - 3) * 254, 414, 242, 208); iz += 1
		elif q[4] == "stopa": r = Rect2(86 + is_ * 190, 686, 180, 208); is_ += 1
		else: r = Rect2(930, 160 + ip * 148, 730, 138); ip += 1
		var b := _karta(r); b.set_meta("bonus", q[0]); var ic := Ui.icon(q[2], 104 if not sir else 100); ic.position = Vector2((r.size.x - 104) * .5, 10) if not sir else Vector2(22, 18); b.add_child(ic); if q[0] == "motyl": ic.self_modulate = Color(1, .66, .86)
		if not mam and kap < q[3]: ic.modulate = Color(1, 1, 1, .45)
		var l := Ui.label(q[1], 38 if sir else 28); b.add_child(l)
		if sir: l.position = Vector2(144, 40)
		else: l.position = Vector2(0, 112); l.size.x = r.size.x; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var h := Ui.hbox(4); h.position = Vector2(486, 38) if sir else Vector2(0, 150); h.size = Vector2(214, 60) if sir else Vector2(r.size.x, 46); if sir: h.alignment = BoxContainer.ALIGNMENT_END
		b.add_child(h)
		if mam: h.add_child(Ui.label("Hrát" if q[4] == "hra" else (("Jde s dětmi" if q[4] == "zvire" else "Zapnuto") if zap else ("Doma" if q[4] == "zvire" else "Vypnuto")), 34 if sir else 26, Color("2f7d3a") if zap or q[4] == "hra" else Ui.INK))
		else: h.add_child(Ui.label(str(q[3]), 36 if sir else 30, Color("2f7d3a") if kap >= q[3] else Ui.INK)); h.add_child(Ui.icon("kapka", 46 if sir else 40))
		var popis: String = q[5] if q[0] != "honicka" or Game.save.honicka == 0 else "Rekord: " + Ui.metru(int(Game.save.honicka)); if not mam and kap < q[3]: popis += "\nChybí %s." % Game.kapek(q[3] - kap)
		b.focus_entered.connect(func(): tx.text = popis; Zvuk.play("menu_pohyb", 1, -6)); b.pressed.connect(_kup.bind(q)); if prvni == null or q[0] == _bon: prvni = b
	var bar := Ui.hbox(18); bar.position = Vector2(910, 940); bar.size = Vector2(770, 90); _bk.add_child(bar); bar.add_child(Ui.icon("kapka", 62)); bar.add_child(Ui.label(str(kap), 46)); var zp := Ui.button("Zpět do knihy", page, 38); zp.custom_minimum_size.y = 82; bar.add_child(zp)
	if not Game.args.has("obrazovka") and _bon == "": Zvuk.say("kramek_1")
	await get_tree().process_frame; if is_instance_valid(prvni): prvni.grab_focus()
func _kup(q: Array) -> void:
	_bon = q[0]
	if not Game.bonus_mam(q):
		if Game.save.kapky < q[3]: Zvuk.play("spatna_barva"); return
		Game.save.kapky -= q[3]; Game.save.bonusy.append(q[0]); Zvuk.play("vyreseno"); if q[4] != "hra" and not Game.bonus(q[0]): Game.prepni(q)
		Game.store(); kramek(); return
	if q[4] == "hra": Zvuk.play("menu_ok"); Main.I.play("u62"); return
	if Game.prepni(q): Zvuk.play("kapka", 1.4)
	else: Zvuk.play("menu_zpet")
	kramek()
## Střípky: dětské kresby, které vyprávějí, co bylo v knize před Vypravěčem. Vybraná se zvětší a přečte.
func stripky() -> void:
	_clear(); _mode = "album"; Zvuk.play("stranka"); var n: int = Game.save.stripky.size(); _lab("Střípky příběhu", Rect2(80, 66, 760, 90), 66, Ui.title(), Color(.55, .16, .14)); _lab("%d z 15" % (15 if Game.args.has("vse") else n), Rect2(80, 946, 760, 60), 40)
	var vel := Control.new(); vel.position = Vector2(930, 150); _bk.add_child(vel); var tx := Ui.label("", 40, Ui.INK, Ui.font("baloo-2", 600)); tx.position = Vector2(930, 690); tx.size = Vector2(730, 230); tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _bk.add_child(tx); var prvni: Button = null
	for i in Game.ORDER.size():
		var id: String = Game.ORDER[i]; var mam: bool = Game.save.stripky.has(id) or Game.args.has("vse"); var b := Button.new(); b.position = Vector2(86 + (i % 3) * 256, 164 + (i / 3) * 156); b.size = Vector2(240, 150); b.disabled = not mam
		for e in [["normal", "karta"], ["focus", "karta_f"], ["hover", "karta_f"], ["pressed", "karta_f"], ["disabled", "tlac_v"]]: b.add_theme_stylebox_override(e[0], Ui.box(e[1], 30, 6))
		_bk.add_child(b)
		if not mam: var o := Ui.label("?", 60, Color(.45, .35, .3, .5), Ui.title()); o.size = b.size; o.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; o.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(o); continue
		var ob := "vlastni" if id == "u53" and Pribeh.vlastni() else id      # na poslední stránce je kresba dětí
		var k := Pribeh.kresba(ob, 172.0); k.position = Vector2(34, 10); b.add_child(k); if prvni == null: prvni = b
		b.focus_entered.connect(func():
			for c in vel.get_children(): c.queue_free()
			var v := Pribeh.kresba(ob, 700.0); v.rotation = -.02; vel.add_child(v); tx.text = Zvuk.text("st_" + id); Zvuk.play("menu_pohyb", 1, -6))
		b.mouse_entered.connect(func(): b.grab_focus()); b.pressed.connect(func(): Zvuk.hush(); Zvuk.say("st_" + id))
	if prvni == null: tx.position.y = 420; tx.text = "Zatím tu žádný není. Střípek řekne každý, kdo se zbaví nitek."
	var zp := Ui.button("Zpět do alba", album, 38); zp.position = Vector2(1130, 940); zp.custom_minimum_size.y = 82; _bk.add_child(zp); await get_tree().process_frame
	if is_instance_valid(prvni): prvni.grab_focus()
	elif is_instance_valid(zp): zp.grab_focus()
## Slova: vlevo dětský pokoj, kde přibývá všechno, co se složilo ze zlatých slabik, vpravo slova vyrobená překlepem.
func slova() -> void:
	_clear(); _mode = "album"; Zvuk.play("stranka"); var vse: bool = Game.args.has("vse"); _lab("Dětský pokoj", Rect2(80, 66, 760, 90), 66, Ui.title(), Color(.55, .16, .14)); _lab("Hravá slova", Rect2(910, 66, 770, 90), 66, Ui.title(), Color(.55, .16, .14))
	var pk := Zlata.pokoj(770.0, vse); pk.position = Vector2(76, 164); _bk.add_child(pk); var tx := _lab("Zlaté slabiky z každé úrovně složí jedno slovo. Co znamená, to se objeví tady.", Rect2(96, 762, 730, 170), 34, Ui.font("baloo-2", 600)); var prvni: Button = null; var by := {}
	for q in pk.get_children():
		var id: String = q.get_meta("slovo"); if by.has(id): continue
		var b := Button.new(); b.flat = true; for e in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
		var f := StyleBoxFlat.new(); f.bg_color = Color(1, .93, .5, .28); f.set_corner_radius_all(26); f.set_border_width_all(5); f.border_color = Color(1, .72, .2, .9); b.add_theme_stylebox_override("focus", f); b.position = q.position; b.size = q.size if id != "u52" else Vector2(q.size.x * 3.2, q.size.y); pk.add_child(b); by[id] = b; if prvni == null: prvni = b
		b.focus_entered.connect(func(): tx.text = Zvuk.text("zl_" + id); Zvuk.play("menu_pohyb", 1, -6); Ui.wiggle(q)); b.mouse_entered.connect(b.grab_focus); b.pressed.connect(func(): Zvuk.hush(); Zvuk.say("zl_" + id))
	var n := 0
	for i in Taj.SLOVA.size():
		var s: Array = Taj.SLOVA[i]; var mam: bool = vse or Taj.mam(s[2]); n += int(mam); var x := 930.0 + (i % 2) * 376.0; var y := 172.0 + (i / 2) * 66.0
		var l := _lab(s[1], Rect2(x, y, 150, 60), 36, Ui.title(), Ui.INK if mam else Color(.45, .35, .3, .55), HORIZONTAL_ALIGNMENT_RIGHT); l.autowrap_mode = TextServer.AUTOWRAP_OFF; _lab("→", Rect2(x + 152, y, 46, 60), 34, null, Color(.45, .35, .3, .7)); _lab(s[2] if mam else "?", Rect2(x + 200, y, 170, 60), 36, Ui.title(), Color("c2491d") if mam else Color(.45, .35, .3, .5), HORIZONTAL_ALIGNMENT_LEFT).autowrap_mode = TextServer.AUTOWRAP_OFF
	_lab("%d z %d" % [n, Taj.SLOVA.size()], Rect2(910, 900, 300, 60), 38)
	var zp := Ui.button("Zpět do alba", album, 38); zp.position = Vector2(1240, 940); zp.custom_minimum_size.y = 82; _bk.add_child(zp); await get_tree().process_frame
	if is_instance_valid(prvni): prvni.grab_focus()
	elif is_instance_valid(zp): zp.grab_focus()
