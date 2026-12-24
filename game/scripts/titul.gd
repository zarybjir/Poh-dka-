class_name Titul
extends Node3D
## Titulní obrazovka: živá scéna z lesa, v popředí hrdina u velké knihy.
var _t := 0.0
var _ui: CanvasLayer
var _root: Control
var cam := Kamera.new()
var _wait := 0.0
var _scr: ScrollContainer
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var l := Dekorace.new(); add_child(l); l.les(); add_child(cam); cam.pitch = 24; cam.dist = 30; cam.jump_to(Vector3(2.0, 1.2, -.6)); cam.current = true
	_ui = CanvasLayer.new(); add_child(_ui); var cr := ColorRect.new(); Ui.full(cr); var cm := ShaderMaterial.new(); cm.shader = preload("res://shaders/papir.gdshader"); cm.set_shader_parameter("papir", Mats.tex("papir")); cr.material = cm; cr.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.add_child(cr)
	_root = Control.new(); Ui.full(_root); _root.theme = Ui.theme(); _ui.add_child(_root); main(); Zvuk.music("menu"); Zvuk.ambient("les")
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
	h.add_child(Ui.button("Nastavení", func(): _swap(Ui.settings(main)))); h.add_child(Ui.button("Zdroje", _credits)); h.add_child(Ui.button("Konec", func(): Game.store(); get_tree().quit()))
	await get_tree().process_frame; Ui.focus_first(h)
func _go(has: bool) -> void:
	if not has: _difficulty()
	else: Main.I.book(_world())
func _world() -> int:
	for i in Game.ORDER.size(): if not Game.save.hotovo.has(Game.ORDER[i]): return i / 3
	return 0
func _difficulty() -> void:
	var p := PanelContainer.new(); var v := Ui.vbox(16); p.add_child(v); var h := Ui.label("Vyber hrdinu a obtížnost", 64, Ui.INK, Ui.title()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h)
	var row := Ui.hbox(30); v.add_child(row); var bs := []
	for k in [["matysek", "Matýsek"], ["anicka", "Anička"]]:
		var b := Button.new(); b.toggle_mode = true; b.custom_minimum_size = Vector2(300, 340); for e in [["normal", "karta"], ["focus", "karta_f"], ["hover", "karta_f"], ["pressed", "karta_f"]]: b.add_theme_stylebox_override(e[0], Ui.box(e[1], 40, 20))
		var iv := Ui.vbox(0); Ui.full(iv); iv.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(iv); iv.add_child(Ui.icon(k[0], 230)); var n := Ui.label(k[1], 44); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; iv.add_child(n); row.add_child(b); bs.append(b)
		b.focus_entered.connect(func(): Game.save.hrdina = k[0]; Zvuk.play("menu_pohyb"); Ui.wiggle(b); for q in bs: q.modulate = Color.WHITE if q == b else Color(.75, .72, .75)); b.pressed.connect(func(): Zvuk.play("menu_ok"); v.get_child(2).grab_focus())
	var o := [["Pohádka – pro nejmenší hráče", 0], ["Dobrodružství – pro zkušenější", 1], ["Hrdina – pro odvážné", 2]]
	for q in o: v.add_child(Ui.button(q[0], func(): Game.set_.obtiznost = q[1]; Game.store(); Main.I.book(0), 40))
	v.add_child(Ui.button("Zpět", main, 36)); _swap(p); bs[0].grab_focus()
func _ask_new() -> void:
	var p := PanelContainer.new(); var v := Ui.vbox(20); p.add_child(v); v.add_child(Ui.label("Uložený postup se smaže.", 48)); var n := Ui.button("Ponechat postup", main); v.add_child(n)
	v.add_child(Ui.button("Smazat a začít znovu", func(): Game.save.hotovo = {}; Game.save.pismena = {}; Game.save.kapky = 0; Game.save.uvod = false; Game.save.zaver = false; Game.save.cepice = ""; Game.store(); _difficulty())); _swap(p)
func _credits() -> void:
	var p := PanelContainer.new(); var v := Ui.vbox(16); p.add_child(v); var s := ScrollContainer.new(); s.set_meta("rolovat", true); _scr = s; s.custom_minimum_size = Vector2(1300, 800); v.add_child(s); var l := Ui.label(FileAccess.get_file_as_string("res://credits.txt"), 28, Ui.INK, Ui.font("baloo-2", 600)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size = Vector2(1260, 0); s.add_child(l)
	var b := Ui.button("Zpět", main); v.add_child(b); _swap(p); while is_instance_valid(s) and s.is_inside_tree(): s.scroll_vertical += int(Input.get_axis("nahoru", "dolu") * 24); await get_tree().process_frame
func _swap(c: Control) -> void:
	for q in _root.get_children(): q.queue_free()
	Ui.fade(_root, .25); Ui.center(_root, c); await get_tree().process_frame; if is_instance_valid(c) and not get_viewport().gui_get_focus_owner(): Ui.focus_first(c)
func _process(dt: float) -> void:
	if is_instance_valid(_scr): _scr.scroll_vertical += int(Input.get_axis("nahoru", "dolu") * 1100.0 * dt)
	_t += dt; var lg := _root.find_child("logo", true, false)
	if lg: for c in lg.get_children(): c.position.y = sin(_t * 1.6 + c.get_meta("i") * .5) * 9.0
	cam.target = Vector3(2.0 + sin(_t * .16) * 1.0, 1.2, -.6 + cos(_t * .13) * .6)
	if Input.is_action_just_pressed("ui_cancel") and lg == null: main()
