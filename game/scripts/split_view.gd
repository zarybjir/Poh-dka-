class_name SplitView
extends CanvasLayer
## Rozdělená obrazovka pro dva hráče. Každý má vlastní výřez ve skutečném rozlišení displeje, svět mají společný.

const LINE := 4.0 # dělicí čára v bodech plátna

var sim: Sim
var views: Array[SubViewport] = []
var rects: Array[TextureRect] = []

func setup(s: Sim) -> void:
	sim = s
	layer = 0
	s.add_child(self)
	var bg := ColorRect.new()
	bg.color = Color(0.015, 0.02, 0.025)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	for q in s.seats:
		var v := SubViewport.new()
		v.audio_listener_enable_3d = true
		v.gui_disable_input = true
		v.handle_input_locally = false
		v.size_2d_override_stretch = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		views.append(v)
		q.view = v
		RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
		var r := TextureRect.new()
		r.texture = v.get_texture()
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		rects.append(r)
	Game.views.assign(views)
	get_tree().root.disable_3d = true
	get_tree().root.size_changed.connect(layout)
	layout()
	Game.apply_viewport()

## Pod sebou, nebo vedle sebe
func layout() -> void:
	var px := Vector2(get_tree().root.size)
	var cs := get_viewport().get_visible_rect().size
	if DisplayServer.get_name() == "headless": px = cs
	var side: bool = Game.opt.split_side == 1
	for i in views.size():
		var sz := cs if _solo and i == 0 else Vector2((cs.x - LINE) * 0.5, cs.y) if side else Vector2(cs.x, (cs.y - LINE) * 0.5)
		rects[i].position = (Vector2(sz.x + LINE, 0) if side else Vector2(0, sz.y + LINE)) * i
		rects[i].size = sz
		views[i].size = Vector2i((sz * px / cs).round())
		# ukazatele se kreslí na větší plátno, aby se do užšího výřezu vešly
		views[i].size_2d_override = Vector2i((sz * (640.0 / sz.y if not side else 1200.0 / sz.x)).round())

## Přehrávání záznamu: celý obraz patří prvnímu výřezu
var _solo := false
func solo(on: bool) -> void:
	_solo = on
	rects[1].visible = not on
	views[1].render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS
	layout()

func _exit_tree() -> void:
	get_tree().root.size_changed.disconnect(layout)
	get_tree().root.disable_3d = false
	Game.views.clear()
