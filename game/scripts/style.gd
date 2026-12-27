class_name Style
## Písma, barvy a stavební prvky rozhraní.

const INK := Color(0.93, 0.95, 0.96)
const DIM := Color(0.93, 0.95, 0.96, 0.72)
const HUD2 := Color(0.95, 0.97, 0.98, 0.9)
const ACC := Color(1.0, 0.56, 0.16)
const RED := Color(1.0, 0.38, 0.29)
const GRN := Color(0.45, 0.9, 0.55)
const BLU := Color(0.55, 0.8, 1.0)
const BG := Color(0.035, 0.05, 0.065, 0.80)
const MEDAL := [Color(1, 1, 1, 0.14), Color(0.80, 0.50, 0.28), Color(0.80, 0.84, 0.88), Color(1.0, 0.80, 0.30)]
const MEDAL_N := ["Bez medaile", "Bronz", "Stříbro", "Zlato"]

static var _f := {}
static func font(w := 500) -> Font:
	if not _f.has(w):
		var a: FontFile = load("res://ui/barlow-condensed-latin-%d-normal.woff2" % w)
		var b: FontFile = load("res://ui/barlow-condensed-latin-ext-%d-normal.woff2" % w)
		var v := FontVariation.new()
		v.base_font = a
		v.fallbacks = [b]
		_f[w] = v
	return _f[w]

static func label(t: String, size := 30, col := INK, w := 500) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font(w))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

static func box(bg: Color, pad := 24, line := Color.TRANSPARENT, left := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_content_margin_all(pad)
	s.border_color = line
	s.border_width_left = left
	return s

static func button(t: String, size := 34) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", font(500))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color(INK, 0.82))
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_focus_color", Color(0.05, 0.06, 0.07))
	b.add_theme_color_override("font_pressed_color", Color(0.05, 0.06, 0.07))
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.28))
	var n := box(Color(1, 1, 1, 0.0), 14)
	n.content_margin_left = 22
	n.content_margin_right = 22
	var h := box(Color(1, 1, 1, 0.08), 14)
	h.content_margin_left = 22
	h.content_margin_right = 22
	var f := box(ACC, 14)
	f.content_margin_left = 22
	f.content_margin_right = 22
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", f)
	b.add_theme_stylebox_override("pressed", f)
	b.add_theme_stylebox_override("disabled", n)
	hover(b)
	b.focus_entered.connect(func() -> void:
		Sfx.play("ui_move", -6.0)
		b.add_theme_color_override("font_disabled_color", Color(0.05, 0.06, 0.07, 0.72)))
	b.focus_exited.connect(func() -> void: b.add_theme_color_override("font_disabled_color", Color(INK, 0.28)))
	return b

## Výběr myší jen při jejím skutečném pohybu. Když se seznam posune pod stojícím kurzorem, který při hraní s ovladačem není vidět,
## nesmí si položka pod ním vzít výběr zpátky.
static func hover(b: Button) -> void:
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative != Vector2.ZERO and not b.disabled and not b.has_focus(): b.grab_focus())

static func time(t: float) -> String:
	return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]

static func num(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0: o += " "
		o += s[i]
	return ("-" if n < 0 else "") + o
