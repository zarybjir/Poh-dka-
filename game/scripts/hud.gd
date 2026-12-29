class_name Hud
extends CanvasLayer
## Srdíčka, štětec, písmena, nápovědy, rozhovory, hádanky, pauza, výsledky.
signal advance
var L: Level
var pa: Paleta
var root := Control.new()
var _hearts := Ui.hbox(4)
var _brush: TextureRect
var _bshape: TextureRect
var _lets := Ui.hbox(2)
var _drops: Label
var _keys := Ui.hbox(2)
var _vyzvy := []               # nápověda tlačítka u věci, pro každého hráče jedna
var _spol := Ui.vbox(6)        # řádky více hráčů
var _wh: PanelContainer
var _whl: Label
var _whk: Control
var _wt := 0.0
var _sp: PanelContainer
var _spl: Label
var _spn: Label
var _spi: TextureRect
var _spn2 := 0.0
var _top: Control
var _boss: ProgressBar
var _pause: Control
var _vp: PanelContainer        # pás papíru, na který píše vypravěč
var _vl: Label
var _pr := []                  # filmové pruhy
var _psi: Label                # právě psaný text
static func font() -> Font: return Ui.font()
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; layer = 5
	var cr := ColorRect.new(); Ui.full(cr); var cm := ShaderMaterial.new(); cm.shader = preload("res://shaders/papir.gdshader"); cm.set_shader_parameter("papir", Mats.tex("papir")); cr.material = cm; cr.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(cr)
	Ui.full(root); root.theme = Ui.theme(); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	_top = Control.new(); Ui.full(_top); _top.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(_top)
	var si := Sipky.new(); si.L = L; _top.add_child(si); pa = Paleta.new(); pa.L = L; root.add_child(pa)
	_hearts.position = Vector2(34, 26); _hearts.alignment = BoxContainer.ALIGNMENT_BEGIN; _top.add_child(_hearts)
	_brush = Ui.icon("stetec", 130); _brush.position = Vector2(30, 112); _top.add_child(_brush); _bshape = Ui.icon("tvar_jablko", 74); _bshape.position = Vector2(120, 168); _top.add_child(_bshape); _keys.position = Vector2(34, 366); _top.add_child(_keys)
	var r := Ui.hbox(14); r.set_anchors_preset(Control.PRESET_TOP_RIGHT); r.grow_horizontal = Control.GROW_DIRECTION_BEGIN; r.position = Vector2(-34, 24); r.offset_right = -34; _top.add_child(r); r.add_child(_lets); r.add_child(Ui.icon("kapka", 70)); _drops = Ui.outlined(Ui.label("0", 52)); r.add_child(_drops)
	if Game.mobil: var dt := Dotyk.new(); dt.L = L; add_child(dt); var ok := Dotyk.okraj(); r.offset_right = -dt.vlevo_od_pauzy(); r.offset_left = r.offset_right; _hearts.position.x += ok.x; _brush.position.x += ok.x; _bshape.position.x += ok.x; _keys.position.x += ok.x
	for i in Game.hraci.size(): var b := Ui.hbox(8); var kt := Ui.key("Y"); var kl := Ui.outlined(Ui.label("", 34), 12); b.add_child(kt); b.add_child(kl); b.visible = false; _top.add_child(b); _vyzvy.append([b, kt, kl])
	_spol.position = Vector2(26, 20); _top.add_child(_spol)
	_wh = PanelContainer.new(); _wh.add_theme_stylebox_override("panel", Ui.box("rec", 50, 26)); var h := Ui.hbox(18); _wh.add_child(h); h.add_child(Ui.icon("jiskra", 104)); _whl = Ui.label("", 38); _whl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _whl.custom_minimum_size = Vector2(700, 0); h.add_child(_whl); _whk = Ui.key("A", 74); _whk.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(_whk); _wh.visible = false; _wh.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); _wh.grow_vertical = Control.GROW_DIRECTION_BEGIN; _wh.position = Vector2(36, -36); _top.add_child(_wh); _wh.offset_bottom = -36
	if Game.mobil: _whl.custom_minimum_size.x = 590; _wh.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); _wh.grow_horizontal = Control.GROW_DIRECTION_BOTH; _wh.grow_vertical = Control.GROW_DIRECTION_BEGIN; _wh.offset_left = 0; _wh.offset_right = 0; _wh.offset_bottom = -30
	_sp = PanelContainer.new(); _sp.add_theme_stylebox_override("panel", Ui.box("rec", 50, 34)); var q := Ui.hbox(28); _sp.add_child(q); _spi = Ui.icon("sova", 190); q.add_child(_spi); var v := Ui.vbox(2); q.add_child(v); _spn = Ui.label("", 40, Color(.72, .25, .16), Ui.title()); v.add_child(_spn); _spl = Ui.label("", 44); _spl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _spl.custom_minimum_size = Vector2(1120, 130); v.add_child(_spl)
	_vp = PanelContainer.new(); _vp.add_theme_stylebox_override("panel", Ui.box("rec", 50, 30)); _vl = Ui.label("", 46, Color(.36, .17, .22), Ui.title()); _vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _vl.custom_minimum_size = Vector2(1240, 0); _vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _vp.add_child(_vl); _vp.set_anchors_preset(Control.PRESET_CENTER_TOP); _vp.grow_horizontal = Control.GROW_DIRECTION_BOTH; _vp.offset_top = 96; _vp.visible = false; root.add_child(_vp)
	for i in 2: var b := ColorRect.new(); b.color = Color(.10, .06, .13); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE); root.add_child(b); root.move_child(b, 0); _pr.append(b)
	var nx := Ui.key(Game.key("skok")); nx.size_flags_vertical = Control.SIZE_SHRINK_END; q.add_child(nx); nx.name = "dal"
	_sp.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); _sp.grow_horizontal = Control.GROW_DIRECTION_BOTH; _sp.grow_vertical = Control.GROW_DIRECTION_BEGIN; _sp.offset_bottom = -44; _sp.visible = false; root.add_child(_sp)
func refresh() -> void:
	if not is_inside_tree() or L.player == null: return
	if L.hraci.size() > 1: _obnov_spol()
	for c in _hearts.get_children(): c.free()
	for i in L.player.max_hearts:
		var h := Ui.icon("srdicko", 76)
		if i >= L.player.hearts: h.modulate = Color(.25, .2, .3, .35)
		_hearts.add_child(h)
	if L.player.hearts == 1 and _hearts.get_child_count() > 0: Ui.wiggle(_hearts.get_child(0))
	var c := L.player.color; _bshape.visible = c != ""; if c != "": _bshape.texture = Ui.icon(Game.SHAPE[c]).texture; Ui.wiggle(_bshape)
	for q in _lets.get_children(): q.free()
	if L.id == "u10": for k: String in Barvicka.BARVY: _lets.add_child(Ui.pastelka(Barvicka.barva(k), Barvicka.mam(k)))
	for i in 3 if L.id != "u10" else 0:
		var t := Ui.icon(Zlata.model(L.id, i), 78)
		if not (float(i) in Game.save.pismena.get(L.id, []) or i in Game.save.pismena.get(L.id, [])): t.modulate = Color(.25, .2, .3, .4)
		_lets.add_child(t); t.visible = Game.ORDER.has(L.id)
	_drops.text = str(int(Game.save.kapky))
	for q in _keys.get_children(): q.free()
	for i in L.player.keys: _keys.add_child(Ui.icon("klic", 84))
func _process(dt: float) -> void:
	if L == null or L.player == null: return
	if Input.is_action_just_pressed("pauza") and not L.finished and _pause == null and not L.talking and Engine.get_process_frames() > _zavr + 1: pause()
	if _wt > 0: _wt -= dt; if _wt <= 0: _wh.visible = false
	if _psi and (_sp.visible or _vp.visible): _spn2 += dt * 46.0; _psi.visible_characters = int(_spn2)
	for i in L.hraci.size(): _vyzva(L.hraci[i], _vyzvy[i])
	_ukazka()
## Velký štítek dole: tlačítko a co se s ním dělá. Drží, dokud si dítě lekci nezkusí, potom se na chvilku rozzáří.
var _lk: PanelContainer
func lekce(l: Lekce, splneno := false) -> void:
	if is_instance_valid(_lk):
		var s := _lk; _lk = null; var t := s.create_tween(); s.pivot_offset = s.size * .5
		if splneno: t.tween_property(s, "scale", Vector2.ONE * 1.18, .14).set_trans(Tween.TRANS_BACK); t.tween_property(s, "scale", Vector2.ONE, .14)
		t.tween_property(s, "modulate:a", 0.0, .25); t.tween_callback(s.queue_free)
	if l == null: return
	_lk = PanelContainer.new(); _lk.mouse_filter = Control.MOUSE_FILTER_IGNORE; var b := Ui.hbox(18); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; _lk.add_child(b); var byl := {}
	for a: String in l.akce():
		for h in L.hraci:
			var k: String = _chuze(h) if a == "chuze" else h.vst.popisek(a); if not byl.has(k): byl[k] = true; b.add_child(Ui.key(k, 84))
	b.add_child(Ui.label(l.p.tx, 54)); _top.add_child(_lk); _lk.reset_size(); _lk.position = Vector2((root.size.x - _lk.size.x) * .5, 26); _lk.modulate.a = 0.0; _lk.create_tween().tween_property(_lk, "modulate:a", 1.0, .25)
static func _chuze(h: Hrac) -> String:
	var d: String = h.vst.d
	if d == "dotyk" or d == "vse" and Game.mobil and not Game.pad: return "levá půlka"
	return "šipky" if d == "kb2" else ("WASD" if d == "kb1" or d == "vse" and not Game.pad else "páčka")
## Je u někoho věc, na kterou platí tlačítko Použít?
func nabidka() -> bool: return _vyzvy.any(func(v): return v[0].visible)
## Štítek vodítka: barva, tlačítko a slovo nad věcí, která je na řadě. Když je mimo obraz, drží se u Jiskry.
var _uk: HBoxContainer
func _ukazka() -> void:
	var o: bool = L.vod != null and L.vod.kde != null and _pause == null and not nabidka()
	if _uk == null:
		if not o: return
		_uk = Ui.hbox(8); _uk.add_child(Ui.key("Y")); _uk.add_child(Ui.icon("kapka", 72)); _uk.add_child(Ui.outlined(Ui.label("", 34), 12)); _top.add_child(_uk)
	_uk.visible = o; if not o: return
	var c: Dictionary = L.vod.cil; var bl: bool = L.vod.blizko(); var u: String = c.get("u", ""); var b: String = c.get("b", ""); if u == "tlac": u = ""
	(_uk.get_child(0) as Control).visible = bl and u != ""; if u != "": Ui.znacka(_uk.get_child(0), L.player.vst.popisek(u))
	(_uk.get_child(1) as Control).visible = b != "" and bl; if b != "" and _uk.get_meta("b", "") != b: _uk.set_meta("b", b); (_uk.get_child(1) as TextureRect).texture = Ui.icon(Game.SHAPE[b], 72).texture
	(_uk.get_child(2) as Label).text = c.get("tx", "") if bl else "tudy"; _uk.reset_size()
	var q := _to_ui(L.cam.unproject_position(L.vod.kde + Vector3.UP * .5)); _uk.position = (q - Vector2(_uk.size.x * .5, 78 + sin(L.time * 5.0) * 5.0)).clamp(Vector2(60, 60), root.size - _uk.size - Vector2(60, 60))
func _vyzva(h: Hrac, v: Array) -> void:
	var t := h._nearest(func(q): return q.accepts(h.held) if h.held else q.can_use(h), 1.6 if not h.held else 1.7) if not h.frozen and not h.dead and L.ready_ else null
	if h._grab and _pause == null:
		v[0].visible = true; v[2].text = "táhnout páčkou, pustit" if h._grab_kl else "držet a táhnout páčkou"; Ui.znacka(v[1], h.vst.popisek("pouzit")); v[0].reset_size(); v[0].position = _to_ui(L.cam.unproject_position(h._grab.global_position + Vector3.UP * 1.75)) - Vector2(140, 70); return
	var vz: Array = h.vezeni() if t == null and L.ready_ and _pause == null else []
	if not vz.is_empty():
		v[0].visible = true; v[2].text = vz[1]; Ui.znacka(v[1], h.vst.popisek(vz[0])); v[0].reset_size(); v[0].position = _to_ui(L.cam.unproject_position(h.global_position + Vector3.UP * 1.9)) - Vector2(80, 70)
		if vz[0] == "pouzit" and not _vez_rek: _vez_rek = true; L.jiskra_say("vez_1")
		return
	if t == null and h.held is Kamarad and not h.frozen and _pause == null:
		v[0].visible = true; v[2].text = "postavit"; Ui.znacka(v[1], h.vst.popisek("pouzit")); v[0].reset_size(); v[0].position = _to_ui(L.cam.unproject_position(h.global_position + Vector3.UP * 2.1)) - Vector2(80, 70); return
	v[0].visible = t != null and _pause == null
	if t:
		v[0].reset_size(); v[2].text = "dát" if h.held else ("chytit" if t is Bedna else ("vzít" if t is Nosit or t is Kamarad else ("mluvit" if t is Npc else "")))
		Ui.znacka(v[1], h.vst.popisek("pouzit")); v[0].position = _to_ui(L.cam.unproject_position(t.global_position + Vector3.UP * (1.0 if t is Nosit else 1.75))) - Vector2(36, 70) + Vector2(h.por * 34, sin(L.time * 5.0) * 4.0)
static var _vez_rek := false
func _obnov_spol() -> void:
	_hearts.visible = false; _brush.visible = false; _bshape.modulate.a = 0.0; _keys.position = Vector2(34, 20 + L.hraci.size() * 82); for c in _spol.get_children(): c.free()
	for h in L.hraci:
		var b := Ui.hbox(2); b.alignment = BoxContainer.ALIGNMENT_BEGIN; b.add_child(Ui.icon(h.kdo, 76)); _spol.add_child(b)
		for i in h.max_hearts: var q := Ui.icon("srdicko", 50); b.add_child(q); if i >= h.hearts: q.modulate = Color(.25, .2, .3, .35)
		for c in Game.SHAPE: for i in int(h.zas.get(c, 0)): var q := Ui.icon(Game.SHAPE[c], 46 if c == h.color else 34); b.add_child(q)
func _to_ui(s: Vector2) -> Vector2: return s / get_viewport().get_visible_rect().size * root.size
## Nalezené tajné místo: na chvíli se objeví hvězda a počet.
func tajne(n: int, z: int) -> void:
	var b := Ui.hbox(14); root.add_child(b); b.add_child(Ui.icon("tvar_hvezda", 84)); var l := Ui.label("Tajné místo %d z %d" % [n, z], 60, Color(1, .93, .70)); l.add_theme_color_override("font_outline_color", Color(.27, .16, .27)); l.add_theme_constant_override("outline_size", 16); b.add_child(l); b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); b.grow_horizontal = Control.GROW_DIRECTION_BOTH; b.offset_top = 130
	b.modulate.a = 0.0; var t := b.create_tween(); t.tween_property(b, "modulate:a", 1.0, .3); t.tween_interval(3.0); t.tween_property(b, "modulate:a", 0.0, .5); t.tween_callback(b.queue_free)
func whisper(k: String, dur: float, tx := "") -> void:
	var tl: String = {"u11_skok": "skok", "u11_drep": "drep", "u11_kanka": "stetec", "u12_kalisek": "stetec", "u11_zajic": "pouzit", "u12_hadanka": "pouzit", "vez_1": "pouzit", "zele_1": "skok", "talir_2": "drep", "skrab_1": "stetec", "kalamar": "pouzit", "skluz_1": "drep", "skluz_2": "skok", "skluz_3": "drep", "list_1": "skok", "list_3": "skok", "guma_2": "drep", "vlak_skok": "skok"}.get(k, ""); _whk.visible = tl != ""; if tl != "": Ui.znacka(_whk, Game.key(tl))
	if not L.talking: _vp.visible = false
	var kdo := Zvuk.who(k); (_wh.get_child(0).get_child(0) as TextureRect).texture = Ui.icon(PIC.get(kdo, kdo)).texture; _whl.text = tx if tx != "" else Zvuk.text(k); _wh.visible = Game.set_.titulky or Game.set_.hlas < .01; _wt = maxf(dur, 2.5) + .8; _wh.reset_size(); _wh.offset_bottom = -30 if Game.mobil else -36; _wh.modulate.a = 0; create_tween().tween_property(_wh, "modulate:a", 1.0, .2)
const WHO := {"vypravec": "", "jiskra": "Jiskra", "sova": "Sova", "vodnik": "Vodník Brčál", "drak": "Drak Škvárek", "kankal": "Kaňkal", "jezibaba": "Ježibaba", "kral": "Král", "princezna": "Princezna", "zajic": "Zajíc", "pernicek": "Perníček", "jezek": "Ježek", "zaba": "Žabka", "permonik": "Permoník", "snehulak": "Sněhulák", "mysak": "Myšák", "rampouch": "Král Rampouch", "kral_led": "Král Rampouch", "rak": "Rak Škvárek", "medved": "Medvěd", "anicka": "Anička", "kubik": "Kubík", "lucinka": "Lucinka"}
const PIC := {"vodnik": "brcal", "drak": "skvarek", "vypravec": "knizka", "kral_led": "rampouch"}
func speak(k: String, dur: float, _x: bool) -> void:
	var w := Zvuk.who(k); _uklid_skrt()
	if L.rychle(): await get_tree().process_frame; return
	if w == "vypravec": _sp.visible = false; _vl.text = Zvuk.text(k); _psi = _vl; _vp.modulate.a = 1.0; _vp.visible = true; _vp.reset_size(); _vp.offset_top = 96
	else:
		_vp.visible = false; _spn.text = WHO.get(w, w); _spn.visible = _spn.text != ""; _spi.texture = Ui.icon(PIC.get(w, w)).texture; _spl.text = Zvuk.text(k); _psi = _spl; _sp.visible = true; Ui.znacka(_sp.find_child("dal", true, false), "Dál" if Game.mobil and not Game.pad else Game.key("skok")); _sp.reset_size()
	_wh.visible = false; _spn2 = 0; _psi.visible_characters = 0; var t := 0.0
	while true:
		await get_tree().process_frame; t += get_process_delta_time()
		if L.rychle(): break
		if t > .25 and (Input.is_action_just_pressed("skok") or Input.is_action_just_pressed("pouzit") or Input.is_action_just_pressed("stetec")):
			if _psi.visible_characters < _psi.text.length() and t < .9: _spn2 = 999; continue
			break
		if t > maxf(dur, _psi.text.length() / 46.0) + (1.1 if w != "vypravec" else .5): break
## Kaňkal přeškrtne vypravěčův text.
func skrtni() -> void:
	if L.rychle() or _vl.text == "": return
	_sp.visible = false; _vp.visible = true; _vl.visible_characters = -1; var n := _vl.get_line_count(); var lh := _vl.size.y / maxi(1, n); Zvuk.play("skrt")
	for i in n:
		var c := Line2D.new(); c.width = 15; c.default_color = Color("3a2d6b"); c.joint_mode = Line2D.LINE_JOINT_ROUND; c.begin_cap_mode = Line2D.LINE_CAP_ROUND; c.end_cap_mode = Line2D.LINE_CAP_ROUND; _vl.add_child(c); c.set_meta("skrt", true); var w := _vl.size.x
		var tw := create_tween(); tw.tween_interval(i * .16); tw.tween_method(func(k: float):
			c.clear_points(); for q in 25: var x := q / 24.0; if x <= k: c.add_point(Vector2(w * (.04 + .92 * x), lh * (i + .5) + sin(x * 19.0 + i) * 7.0)), 0.0, 1.0, .26)
	await L.cekej(.45 + n * .16); var o := create_tween(); o.tween_property(_vp, "offset_top", 116.0, .08); o.tween_property(_vp, "offset_top", 96.0, .2)
func _uklid_skrt() -> void: for c in _vl.get_children(): c.queue_free()
func pruhy(o: bool) -> void:
	if Game.test and not Game.args.has("sceny"): return
	for i in 2: create_tween().tween_property(_pr[i], "offset_bottom" if i == 0 else "offset_top", (62.0 if i == 0 else -62.0) if o else 0.0, .3).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_top, "modulate:a", 0.0 if o else 1.0, .25)
## Vypravěčova poznámka během hry: pás nahoře, hra běží dál.
func pas(k: String, dur: float) -> void:
	if L.rychle(): return
	_wt = 0.0; _wh.visible = false; _uklid_skrt(); _vl.text = Zvuk.text(k); _psi = null; _vl.visible_characters = -1; _vp.visible = true; _vp.reset_size(); _vp.offset_top = 40; _vp.modulate.a = 0.0; var id := Time.get_ticks_msec(); _vp.set_meta("pas", id); create_tween().tween_property(_vp, "modulate:a", 1.0, .2); await get_tree().create_timer(maxf(dur, 2.4) + .5, false).timeout
	if _vp.get_meta("pas") == id and not L.talking: _vp.visible = false
## Věta Vypravěče už neplatí (hráč je jinde): hlas i proužek skončí.
func pas_konec(k: String) -> void:
	if L.talking or not _vp.visible or _vl.text != Zvuk.text(k): return
	_vp.visible = false; Zvuk.hush()
func nalez_stranky(n: int) -> void:
	if Game.test: return
	var q := PanelContainer.new(); q.add_theme_stylebox_override("panel", Ui.box("rec", 50, 24)); var h := Ui.hbox(18); q.add_child(h); h.add_child(Ui.icon("knizka", 110)); h.add_child(Ui.label("Vytržená stránka  %d / 15" % n, 46, Ui.INK, Ui.title())); q.set_anchors_preset(Control.PRESET_CENTER_TOP); q.grow_horizontal = Control.GROW_DIRECTION_BOTH; q.offset_top = -160; _top.add_child(q); var t := create_tween(); t.tween_property(q, "offset_top", 60.0, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(2.8); t.tween_property(q, "offset_top", -180.0, .4); t.tween_callback(q.queue_free)
## Dětská kresba ke střípku příběhu.
var _ka: Control
## Dětský výkres, který hráči nesou postavě. "" = už ho dostala: vyletí doprostřed a zmizí v kresbě.
var _vyk: Control
func vykres(k: String) -> void:
	if _vyk:
		var o := _vyk; _vyk = null; var t := o.create_tween().set_parallel(); t.tween_property(o, "position", root.size * .5 - o.size * .5, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(o, "scale", Vector2.ONE * 3.4, .5); t.tween_property(o, "modulate:a", 0.0, .2).set_delay(.45); t.chain().tween_callback(o.queue_free)
	if k == "": return
	_vyk = Pribeh.kresba(k, 132.0); _top.add_child(_vyk); _vyk.pivot_offset = _vyk.size * .5; _vyk.position = Vector2(40, 462) + Vector2(_brush.position.x - 30, 0); _vyk.rotation = -.08; _vyk.scale = Vector2.ONE * .1; _vyk.create_tween().tween_property(_vyk, "scale", Vector2.ONE, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func karta(k: String) -> void:
	if _ka: var o := _ka; _ka = null; var t := o.create_tween(); t.tween_property(o, "modulate:a", 0.0, .25); t.tween_callback(o.queue_free)
	if k == "" or L.rychle(): return
	_ka = Pribeh.kresba(k, 620.0); root.add_child(_ka); _ka.position = Vector2(root.size.x * .5 - 310.0, 110.0); _ka.pivot_offset = _ka.size * .5; _ka.rotation = -.03; _ka.scale = Vector2.ONE * .2
	_ka.create_tween().tween_property(_ka, "scale", Vector2.ONE, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func close_speech() -> void: _sp.visible = false; _vp.visible = false; _uklid_skrt()
## Dokreslení chybějící věci (Dokreslovani). Vrací false, když děti odešly hledat předlohu.
func dokresli(k: String, nutne := false) -> bool:
	if Game.test and not Game.args.has("kresli"): await get_tree().process_frame; return true
	close_speech(); _wt = 0.0; _wh.visible = false; L._preskoc = false; var q := Dokreslovani.new(); q.L = L; q.k = k; q.nutne = nutne; q.ma_predlohu = nutne or L.get_flag("pr_" + k); root.add_child(q); return await q.hotovo
## Poslední stránka: děti nakreslí, co chtějí. Vrací true, když na ní něco je.
func volna_stranka() -> bool:
	if Game.test and not Game.args.has("kresli"): await get_tree().process_frame; return false
	close_speech(); _wt = 0.0; _wh.visible = false; L._preskoc = false; var q := Dokreslovani.new(); q.L = L; q.volne = true; root.add_child(q); var ok: bool = await q.hotovo; L._preskoc = false; return ok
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
	p.set_anchors_preset(Control.PRESET_CENTER_TOP); p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.offset_top = 104 if _boss and _boss.visible else 40; _top.add_child(p); var t := create_tween(); t.tween_interval(3.2); t.tween_property(p, "modulate:a", 0.0, .4); t.tween_callback(p.queue_free)
## Nalezená pastelka letí nahoru na své místo v řadě.
func pastelka(k: String, from: Vector2) -> void:
	if Game.test: return
	var i := Ui.pastelka(Barvicka.barva(k), true, 160); i.position = _to_ui(from) - Vector2(40, 80); _top.add_child(i); var t := create_tween(); t.tween_property(i, "scale", Vector2.ONE * 1.5, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(.25); t.tween_property(i, "position", Vector2(root.size.x - 420, 20), .6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); t.parallel().tween_property(i, "scale", Vector2.ONE * .5, .6); t.tween_callback(i.queue_free)
func fly(from: Vector2, what: String, cislo := 0) -> void:
	if Game.test: return
	var i := Ui.icon(what if what != "pismeno" else Zlata.model(L.id, cislo), 120); i.position = _to_ui(from) - Vector2(60, 60); _top.add_child(i); var to := Vector2(40, 366) if what == "klic" else Vector2(root.size.x - 420, 20); var t := create_tween(); t.tween_property(i, "scale", Vector2.ONE * 1.5, .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(i, "position", to, .55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); t.parallel().tween_property(i, "scale", Vector2.ONE * .6, .55); t.tween_callback(i.queue_free)
## Velké jméno bosse na začátku souboje.
func titul(tx: String) -> void:
	if tx == "" or Game.test: return
	var l := Ui.label(tx, 150, Color("ffd24a"), Ui.title()); l.add_theme_color_override("font_outline_color", Color("2a1430")); l.add_theme_constant_override("outline_size", 44); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(l); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER); l.grow_horizontal = Control.GROW_DIRECTION_BOTH; l.position.y -= 210; await get_tree().process_frame
	l.pivot_offset = l.size * .5; l.scale = Vector2.ONE * 1.8; l.modulate.a = 0.0; var t := create_tween(); t.tween_property(l, "modulate:a", 1.0, .15); t.parallel().tween_property(l, "scale", Vector2.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(1.5); t.tween_property(l, "modulate:a", 0.0, .4); t.tween_callback(l.queue_free); Zvuk.play("razitko", .8)
func boss(v: float) -> void:
	if _boss == null:
		_boss = ProgressBar.new(); _boss.show_percentage = false; _boss.custom_minimum_size = Vector2(760, 54); _boss.max_value = 1.0; var bg := Ui.box("tlac_v", 30, 0); var fg := Ui.box("tlac_f", 30, 0); _boss.add_theme_stylebox_override("background", bg); _boss.add_theme_stylebox_override("fill", fg); _boss.set_anchors_preset(Control.PRESET_CENTER_TOP); _boss.grow_horizontal = Control.GROW_DIRECTION_BOTH; _boss.offset_top = 30; _boss.offset_bottom = 84; _top.add_child(_boss)
	_boss.visible = v > 0.0; create_tween().tween_property(_boss, "value", v, .4)
func pause() -> void:
	if Time.get_ticks_msec() - _od < 250: return
	_fok = get_viewport().gui_get_focus_owner(); _od = Time.get_ticks_msec(); get_tree().paused = true; Zvuk.play("stranka"); _pause = Control.new(); Ui.full(_pause); _pause.theme = Ui.theme(); add_child(_pause); _pause_menu()
## Start nebo B pauzu zavře, v podnabídce vrátí o krok zpět.
var _od := 0
var _zavr := -9             # snímek, kdy se pauza zavřela: stejný stisk ji na pomalém telefonu nesmí hned otevřít
var _fok: Control             # co bylo vybrané před pauzou (hádanka, kartičky k dokreslení)
func _input(e: InputEvent) -> void:
	if _pause == null or e.is_echo() or Time.get_ticks_msec() - _od < 250 or _pause.get_children().any(func(q): return q is Vyber): return
	if e.is_action_pressed("pauza") or e.is_action_pressed("ui_cancel"):
		_od = Time.get_ticks_msec(); get_viewport().set_input_as_handled()
		if _pod: Zvuk.play("menu_zpet"); _pause_menu()
		else: resume()
var _pod := false
func _pause_menu() -> void:
	_pod = false
	for c in _pause.get_children(): c.queue_free()
	Ui.fade(_pause); var p := PanelContainer.new(); Ui.center(_pause, p); var v := Ui.vbox(9); p.add_child(v); var h := Ui.label("Přestávka", 68, Ui.INK, Ui.title()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h); var n := Ui.label(L.title, 40, Color(.72, .25, .16)); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(n)
	var f := Ui.button("Pokračovat", resume); v.add_child(f); v.add_child(Ui.button("Vrátit bedny a jít ke kašně", func(): resume(); L.to_checkpoint(); L.do_kasny()))
	if L.id == "u01": v.add_child(Ui.button("Přeskočit První kroky", func(): resume(); Game.save.skola = true; Game.store(); Main.I.play("u10")))
	else: v.add_child(Ui.button("Mapa", func(): _swap(Mapa.new(L, _pause_menu))))
	v.add_child(Ui.button("Hráči", _hraci)); v.add_child(Ui.button("Jak se hraje", func(): _swap(Navod.new(_pause_menu)))); v.add_child(Ui.button("Ovládání", _controls)); v.add_child(Ui.button("Nastavení", func(): _swap(Ui.settings(_pause_menu)))); v.add_child(Ui.button("Zpět do knihy", func(): resume(); Main.I.book(L.world))); f.grab_focus()
	if Game.mobil and Game.tempo != "": var tm := Ui.label(Game.tempo, 28, Color(.4, .28, .36)); tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(tm)
func _swap(c: Control) -> void:
	_pod = true
	for q in _pause.get_children(): q.queue_free()
	Ui.fade(_pause); Ui.center(_pause, c); Ui.focus_first(c)
## Změna hráčů začne stránku znovu.
func _hraci() -> void:
	var a := str(Game.hraci, Game.hraci.map(func(q): return Game.stupen(q.h))); if await Vyber.otevri(_pause) and str(Game.hraci, Game.hraci.map(func(q): return Game.stupen(q.h))) != a: resume(); Main.I.play(L.id)
	else: _pause_menu()
func _controls() -> void: _swap(controls(_pause_menu))
static func controls(done: Callable) -> Control: return Ovladani.new(done)
func resume() -> void:
	get_tree().paused = false; _zavr = Engine.get_process_frames(); Game.store()
	if _pause: _pause.queue_free(); _pause = null
	if is_instance_valid(_fok) and _fok.is_inside_tree(): _fok.grab_focus()
	if L: for h in L.hraci: h._buf = 0
## Konec Velké honičky: kolik metrů a rekord.
func honicka(m: int, rekord: int, novy: bool) -> void:
	_top.visible = false; var r := Control.new(); Ui.full(r); root.add_child(r); Ui.fade(r, .30); var p := PanelContainer.new(); Ui.center(r, p); var v := Ui.vbox(20); p.add_child(v)
	for q in [["Velká honička", 70], [Ui.metru(m), 110], ["Nový rekord" if novy else "Rekord: " + Ui.metru(rekord), 48]]: var h := Ui.label(q[0], q[1], Ui.INK, Ui.title() if q[1] != 48 else null); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h)
	var b := Ui.hbox(24); v.add_child(b); var z := Ui.button("Znovu", func(): Main.I.play(L.id)); b.add_child(z); b.add_child(Ui.button("Zpět do knihy", func(): Main.I.album())); if novy: Zvuk.play("potlesk")
	await get_tree().create_timer(.8).timeout; if is_instance_valid(z): z.grab_focus()
func results() -> void:
	if L.id == "u61": Main.I.album(); return
	_top.visible = false; var r := Control.new(); Ui.full(r); root.add_child(r); Ui.fade(r, .30); var p := PanelContainer.new(); Ui.center(r, p); var v := Ui.vbox(20); p.add_child(v)
	var h := Ui.label("Stránka je znovu barevná" if L.id != "u10" else "Les je znovu barevný", 70, Ui.INK, Ui.title()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h); var ls := Ui.hbox(20); v.add_child(ls); var got: Array = Game.save.pismena.get(L.id, [])
	if L.id == "u10": for k: String in Barvicka.BARVY: ls.add_child(Ui.pastelka(Barvicka.barva(k), Barvicka.mam(k), 190))
	for i in 3 if L.id != "u10" else 0:
		var t := Ui.icon(Zlata.model(L.id, i), 200)
		if not (float(i) in got or i in got): t.modulate = Color(.25, .2, .3, .3)
		ls.add_child(t); t.scale = Vector2.ZERO; t.pivot_offset = Vector2(100, 100); var tw := create_tween(); tw.tween_interval(.3 + i * .3); tw.tween_property(t, "scale", Vector2.ONE, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); if i in got or float(i) in got: tw.tween_callback(Zvuk.play.bind("kapka", 1.0 + i * .25))
	var dr := Ui.hbox(12); dr.add_child(Ui.icon("kapka", 84)); dr.add_child(Ui.label("%d" % L.drops_n, 56)); v.add_child(dr)
	var b := Ui.hbox(24); v.add_child(b); var i := Game.ORDER.find(L.id)
	var nx := Ui.button("Závěr příběhu", func(): Main.I.ending()) if L.id == "u53" else Ui.button("Další stránka", func(): Main.I.play(Game.ORDER[i + 1])) if i >= 0 and i + 1 < Game.ORDER.size() and (i % 3) < 2 else Ui.button("Závěr kapitoly", func(): Main.I.kapitola(L.world)) if (i % 3 == 2 or L.id == "u10") and L.world < 4 else Ui.button("Zpět do knihy", func(): Main.I.book(L.world))
	b.add_child(nx); if i % 3 < 2 or L.id == "u10": b.add_child(Ui.button("Kniha", func(): Main.I.book(L.world)))
	b.add_child(Ui.button("Krámek", func(): Main.I.kramek())); b.add_child(Ui.button("Znovu" if L.id != "u10" or Barvicka.kolik() >= 8 else "Zpět do lesa", func(): Main.I.play(L.id))); await get_tree().create_timer(.8).timeout; if is_instance_valid(nx): nx.grab_focus()
