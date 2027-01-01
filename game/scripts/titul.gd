class_name Titul
extends Node3D
## Titulní obrazovka: živá scéna z lesa, v popředí hrdina u velké knihy.
var _t := 0.0
var _ui: CanvasLayer
var _root: Control
var cam := Kamera.new()
var _wait := 0.0
var _vt := 2.0
var _scr: ScrollContainer
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var l := Dekorace.new(); add_child(l); l.les(true); add_child(cam); cam.pitch = SKLON; cam.dist = 31; cam.odst = 31; cam.jump_to(Vector3(2.4, 2.7, .4)); cam.current = true; _obraz(l)
	_ui = CanvasLayer.new(); add_child(_ui); var cr := ColorRect.new(); Ui.full(cr); var cm := ShaderMaterial.new(); cm.shader = preload("res://shaders/papir.gdshader"); cm.set_shader_parameter("papir", Mats.tex("papir")); cr.material = cm; cr.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.add_child(cr)
	_root = Control.new(); Ui.full(_root); _root.theme = Ui.theme(); _ui.add_child(_root); _nova(); Steam.dopln(); Zvuk.music("menu"); Zvuk.ambient("les")
## Při prvním titulu se počká na novou verzi, potom se ukáže nabídka. Později stažená verze se převezme, jakmile je titul v klidu.
func _nova() -> void:
	var prvni: bool = Aktualizace._prvni and Aktualizace.umi_znovu() and Game.set_.aktualizace; Aktualizace.start()
	if prvni: await _okno().hotovo
	if is_inside_tree(): main()
func _okno() -> NovaVerze: var c := CanvasLayer.new(); c.layer = 60; add_child(c); var n := NovaVerze.new(); n.theme = Ui.theme(); c.add_child(n); return n      # nad papírem, který zakrývá načítání
var _klid := 0.0
const SKLON := 9.0
var malba := Malba.new()
## Obří brk s kalamářem na obzoru. Svět se po spuštění sám nakreslí: běží linky a za nimi barva.
func _obraz(l: Dekorace) -> void:
	l.L.cam = cam; add_child(Obzor.new(l.L, {"x": 2.4, "y": 0.0, "z": .4, "luna": Vector4(-.19, .13, .034, 1.0)}))
	var b := Mats.model("brk_velky", true); add_child(b); b.position = Vector3(2.4, -3.4, .4) + Kamera.right() * 9.6 + Kamera.up_dir() * 27.0; b.rotation.y = deg_to_rad(-20); b.scale = Vector3.ONE * 4.6
	add_child(malba); malba.setup(Rect2(-45, -45, 90, 90)); var s := Vector3(3.4, 0, .9)
	if Game.has_meta("titul_videt"): malba.splash(s, 60, 400, 50); return
	Game.set_meta("titul_videt", true); malba.linka(s, 60, 9, .5); await get_tree().create_timer(1.3).timeout; malba.splash(s, 60, 8, .5)
func _logo(v: Control) -> void:
	var w := Ui.hbox(0); v.add_child(w); var i := 0
	for ch in "Ztracené barvy":
		var l := Ui.outlined(Ui.label(ch, 176, Color.from_hsv(fmod(.98 + i * .072, 1.0), .72, .88 if i != 3 else .8), Ui.title()), 34, Color(1, .98, .90)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 9); l.add_theme_constant_override("shadow_outline_size", 34); l.add_theme_color_override("font_shadow_color", Color(.23, .13, .22, .9)); w.add_child(l); l.set_meta("i", i); i += 1
	w.name = "logo"
func main() -> void:
	for c in _root.get_children(): c.queue_free()
	var v := Ui.vbox(18); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_top = 40; v.offset_bottom = -50; v.alignment = BoxContainer.ALIGNMENT_BEGIN; _root.add_child(v); _logo(v); var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp)
	var h := Ui.hbox(26); v.add_child(h); var has: bool = Game.save.hotovo.size() > 0 or Game.save.uvod
	h.add_child(Ui.button("Pokračovat" if has else "Hrát", func(): _go(has), 54)); if has: h.add_child(Ui.button("Od začátku", _ask_new))
	h.add_child(Ui.button("Ovládání", func(): _swap(Hud.controls(main)))); h.add_child(Ui.button("Nastavení", func(): _swap(Ui.settings(main)))); h.add_child(Ui.button("Zdroje", _credits)); h.add_child(Ui.button("Konec", func(): Game.konec()))
	var ve := Ui.label("", 24, Color(1, 1, 1, .85), Ui.font("baloo-2", 600)); ve.name = "verze"; ve.add_theme_color_override("font_outline_color", Ui.INK); ve.add_theme_constant_override("outline_size", 8); ve.add_theme_constant_override("line_spacing", -8); _root.add_child(ve); ve.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); ve.grow_vertical = Control.GROW_DIRECTION_BEGIN; ve.offset_left = 30; ve.offset_bottom = -20; ve.text = Aktualizace.radek()
	await get_tree().process_frame; Ui.focus_first(h)
func _go(has: bool) -> void:
	if not await Vyber.otevri(_ui): main(); return
	while Main.I._bezi: await get_tree().process_frame      # papír po startu ještě odjíždí
	Main.I.book(_world() if has else 0)
func _world() -> int:
	for i in Game.ORDER.size(): if not Game.save.hotovo.has(Game.ORDER[i]): return i / 3
	return 0
func _ask_new() -> void:
	var p := PanelContainer.new(); var v := Ui.vbox(20); p.add_child(v); v.add_child(Ui.label("Uložený postup se smaže.", 48)); var n := Ui.button("Ponechat postup", main); v.add_child(n)
	v.add_child(Ui.button("Smazat a začít znovu", func(): Game.save.hotovo = {}; Game.save.pismena = {}; Game.save.kapky = 0; Game.save.uvod = false; Game.save.zaver = false; Game.save.cepice = ""; Game.save.cepice2 = {}; Game.save.stranky = []; Game.save.stripky = []; Game.save.preklepy = []; Game.save.volni = []; Game.save.bonusy = []; Game.save.zapnuto = []; Game.save.honicka = 0; Game.save.studny = []; Game.save.lito = {}; if FileAccess.file_exists(Dokreslovani.soubor()): DirAccess.remove_absolute(ProjectSettings.globalize_path(Dokreslovani.soubor())); Game.save.unos = []; Game.save.tajna = {}; Game.save.mapa = {}; Game.store(); _go(false))); _swap(p)
func _credits() -> void:
	var p := PanelContainer.new(); var v := Ui.vbox(16); p.add_child(v); var s := ScrollContainer.new(); s.set_meta("rolovat", true); _scr = s; s.custom_minimum_size = Vector2(1300, 800); v.add_child(s); var l := Ui.label(FileAccess.get_file_as_string("res://credits.txt"), 28, Ui.INK, Ui.font("baloo-2", 600)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size = Vector2(1260, 0); s.add_child(l)
	var b := Ui.button("Zpět", main); v.add_child(b); _swap(p); while is_instance_valid(s) and s.is_inside_tree(): s.scroll_vertical += int(Input.get_axis("nahoru", "dolu") * 24); await get_tree().process_frame
func _swap(c: Control) -> void:
	for q in _root.get_children(): q.queue_free()
	Ui.fade(_root, .25); Ui.center(_root, c); await get_tree().process_frame; if is_instance_valid(c): Ui.focus_first(c)
func _process(dt: float) -> void:
	if is_instance_valid(_scr): _scr.scroll_vertical += int(Input.get_axis("nahoru", "dolu") * 1100.0 * dt)
	_vt -= dt
	if _vt < 0: _vt = 2.0; var ve := _root.find_child("verze", false, false) as Label; if ve: ve.text = Aktualizace.radek()
	_t += dt; var lg := _root.find_child("logo", true, false); var volno: bool = lg != null and not _ui.get_children().any(func(q): return q is Vyber)
	_klid = _klid + dt if volno and not Input.is_anything_pressed() else 0.0
	if _klid > 2.0 and Aktualizace.pripravena(): _klid = -99.0; _okno()
	if lg: for c in lg.get_children(): c.position.y = sin(_t * 1.6 + c.get_meta("i") * .5) * 9.0
	cam.target = Vector3(2.4 + sin(_t * .16) * .8, 2.7, .1 + cos(_t * .13) * .5)
	if Input.is_action_just_pressed("ui_cancel") and lg == null and _ui.get_children().all(func(q): return not q is Vyber) and not get_children().any(func(q): return q is CanvasLayer and q != _ui): main()
