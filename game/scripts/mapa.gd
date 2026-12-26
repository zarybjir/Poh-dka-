class_name Mapa
extends Control
## Mapa oblasti s úseky, frontou a chystaným útokem. Úseky jsou tlačítka, takže se dají procházet gamepadem.

signal picked(i: int)
signal pressed(i: int)

const HALF := 12288.0
var d := {}
var buttons: Array[Button] = []
var sel := -1
var _bg: TextureRect
var _over: Control
var _t := 0.0

func show_state(state: Dictionary, live: bool) -> void:
	d = state
	for c in get_children():
		remove_child(c)
		c.queue_free()
	buttons.clear()
	_bg = TextureRect.new()
	_bg.texture = load("res://ui/mapa_%s.webp" % d.region)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.size = size
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fronta.gdshader")
	var ps := PackedVector3Array()
	for i in d.own.size():
		var p := at(i) / size
		ps.append(Vector3(p.x, p.y, float(d.own[i])))
	m.set_shader_parameter("mista", ps)
	_bg.material = m
	add_child(_bg)
	_over = Control.new()
	_over.size = size
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_paint)
	add_child(_over)
	if live:
		for i in d.own.size():
			var b := Button.new()
			b.flat = true
			b.size = Vector2(76, 76)
			b.position = at(i) - Vector2(38, 38)
			b.focus_mode = Control.FOCUS_ALL
			for s in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
			b.focus_entered.connect(func() -> void:
				sel = i
				Sfx.play("ui_move", -6.0)
				picked.emit(i))
			b.focus_exited.connect(func() -> void: if sel == i: sel = -1)
			b.mouse_entered.connect(func() -> void: b.grab_focus())
			b.pressed.connect(func() -> void:
				Sfx.play("ui_select")
				pressed.emit(i))
			add_child(b)
			buttons.append(b)

func at(i: int) -> Vector2:
	var a: Array = Tazeni.MAPS[d.region][i]
	return (Vector2(float(a[1]), float(a[2])) / HALF * 0.5 + Vector2(0.5, 0.5)) * size

func _process(dt: float) -> void:
	_t += dt
	if _over: _over.queue_redraw()

func _paint() -> void:
	var o := _over
	var k := size.x / 960.0
	o.draw_rect(Rect2(Vector2.ZERO, size), Color(0.9, 0.9, 0.85, 0.5), false, 2.0)
	var front := Tazeni.reach(d, 0) + Tazeni.reach(d, 1)
	for l: Array in Tazeni.LINKS[d.region]:
		var a := at(l[0])
		var b := at(l[1])
		var v := (b - a).normalized() * 30.0 * k
		var hot: bool = int(d.own[l[0]]) != int(d.own[l[1]])
		o.draw_dashed_line(a + v, b - v, Color(0, 0, 0, 0.45), 5.0 * k, 11.0 * k)
		o.draw_dashed_line(a + v, b - v, Color(1, 1, 1, 0.85 if hot else 0.34), 2.4 * k, 11.0 * k)
	if d.seen and d.plan.has("to") and int(d.over) == 0: _arrow(at(int(d.plan.from)), at(int(d.plan.to)), k)
	for i in d.own.size():
		var p := at(i)
		var c: Color = Battle.COL[int(d.own[i])]
		var r := (30.0 if Tazeni.MAPS[d.region][i][3] == "stab" else 24.0) * k
		if i == sel:
			var q := 0.5 + 0.5 * sin(_t * 4.5)
			o.draw_circle(p, r + (9.0 + 3.0 * q) * k, Color(1, 1, 1, 0.30))
			o.draw_arc(p, r + (9.0 + 3.0 * q) * k, 0, TAU, 48, Color.WHITE, 3.0 * k, true)
		o.draw_circle(p + Vector2(0, 2.0 * k), r + 3.0 * k, Color(0, 0, 0, 0.55))
		o.draw_circle(p, r, Color(c.r * 0.20, c.g * 0.20, c.b * 0.20, 0.95) if not i in front else Color(c.r * 0.38, c.g * 0.38, c.b * 0.38, 0.96))
		o.draw_arc(p, r, 0, TAU, 48, c, 3.4 * k, true)
		for f in int(d.fort[i]): o.draw_arc(p, r + (5.0 + f * 5.0) * k, PI * 1.15, PI * 1.85, 20, Style.INK, 2.6 * k, true)
		_sign(o, Tazeni.MAPS[d.region][i][3], p, r * 0.56, Color(0.97, 0.98, 0.98))
		var t: String = Tazeni.MAPS[d.region][i][0]
		var fs := int((25.0 if i != sel else 29.0) * k)
		var fo := Style.font(600)
		var w := fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := p + Vector2(-w * 0.5, r + 27.0 * k)
		if tp.y > size.y - 8.0: tp.y = p.y - r - 10.0 * k
		tp.x = clampf(tp.x, 8.0, size.x - w - 8.0)
		o.draw_string_outline(fo, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(7.0 * k), Color(0, 0, 0, 0.8))
		o.draw_string(fo, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Style.INK)

func _arrow(a: Vector2, b: Vector2, k: float) -> void:
	var v := (b - a).normalized()
	var s := v.orthogonal()
	a += v * 36.0 * k
	b -= v * (58.0 if sel == int(d.plan.to) else 48.0) * k
	var c := Color(1.0, 0.26, 0.16, 0.72 + 0.2 * sin(_t * 3.0))
	var m := (a + b) * 0.5 + s * a.distance_to(b) * 0.16
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		var p := a.lerp(m, t).lerp(m.lerp(b, t), t)
		var dir := (m - a).lerp(b - m, t).normalized().orthogonal()
		var w := lerpf(12.0, 6.0, t) * k
		l.append(p + dir * w)
		r.append(p - dir * w)
	var e := (b - m).normalized()
	for i in 20: _over.draw_colored_polygon(PackedVector2Array([l[i], l[i + 1], r[i + 1], r[i]]), c)
	_over.draw_colored_polygon(PackedVector2Array([b + e.orthogonal() * 20.0 * k, b + e * 20.0 * k, b - e.orthogonal() * 20.0 * k]), c)

## Značka druhu úseku
func _sign(o: Control, kind: String, p: Vector2, r: float, c: Color) -> void:
	var w := maxf(r * 0.17, 1.6)
	var pl := func(a: Array) -> void:
		var q := PackedVector2Array()
		for v: Array in a: q.append(p + Vector2(v[0], v[1]) * r)
		o.draw_polyline(q, c, w, true)
	match kind:
		"stab":
			var q := PackedVector2Array()
			for i in 10: q.append(p + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * r * (1.15 if i % 2 == 0 else 0.48))
			o.draw_colored_polygon(q, c)
		"letiste":
			pl.call([[0, -1.1], [0, 1.0]])
			pl.call([[-1.05, 0.2], [0, -0.35], [1.05, 0.2]])
			pl.call([[-0.45, 0.95], [0, 0.65], [0.45, 0.95]])
		"sklad":
			pl.call([[-0.9, -0.7], [0.9, -0.7], [0.9, 0.8], [-0.9, 0.8], [-0.9, -0.7]])
			pl.call([[-0.9, -0.1], [0.9, -0.1]])
			pl.call([[0, -0.7], [0, 0.8]])
		"obec":
			pl.call([[-0.75, 0.85], [-0.75, -0.1], [0, -0.85], [0.75, -0.1], [0.75, 0.85], [-0.75, 0.85]])
		"prusmyk":
			pl.call([[-1.15, 0.75], [-0.4, -0.6], [0.05, 0.2], [0.45, -0.35], [1.15, 0.75]])
		"stanice":
			pl.call([[0, -0.2], [0, 1.0]])
			pl.call([[-0.5, 1.0], [0.5, 1.0]])
			o.draw_circle(p + Vector2(0, -0.35) * r, r * 0.2, c)
			for a in 2:
				o.draw_arc(p + Vector2(0, -0.35) * r, r * (0.55 + 0.38 * a), -0.8, 0.8, 12, c, w, true)
				o.draw_arc(p + Vector2(0, -0.35) * r, r * (0.55 + 0.38 * a), PI - 0.8, PI + 0.8, 12, c, w, true)
