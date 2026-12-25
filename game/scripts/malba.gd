class_name Malba
extends Node
## Mapa vybarvení světa. Vlny barvy jsou kruhy, které rostou do cílového poloměru.
var _vp: SubViewport
var _c: Control
var _rect := Rect2()
var _k := 4.0
var waves: Array = []   # [střed Vector2, r, cíl, rychlost]
var _tex: GradientTexture2D
var _last := Vector2(1e9, 0)

func setup(b: Rect2) -> void:
	_rect = b; _k = minf(4.0, 2000.0 / maxf(b.size.x, b.size.y))
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(0, 0, 0, 0)); g.add_point(.72, Color(1, 1, 1, .8)); g.set_color(1, Color(1, 1, 1, .8)); g.set_color(2, Color(1, 1, 1, 0))
	_tex = GradientTexture2D.new(); _tex.gradient = g; _tex.fill = GradientTexture2D.FILL_RADIAL; _tex.fill_from = Vector2(.5, .5); _tex.fill_to = Vector2(1, .5); _tex.width = 256; _tex.height = 256
	_vp = SubViewport.new(); _vp.size = Vector2i(b.size * _k); _vp.disable_3d = true; _vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS; _vp.render_target_update_mode = SubViewport.UPDATE_ONCE; _vp.transparent_bg = false; add_child(_vp)
	var bg := ColorRect.new(); bg.color = Color.BLACK; bg.size = b.size * _k; _vp.add_child(bg)
	_c = Control.new(); _c.size = b.size * _k; _vp.add_child(_c); _c.draw.connect(_draw)
	RenderingServer.global_shader_parameter_set("g_malba", _vp.get_texture())
	RenderingServer.global_shader_parameter_set("g_malba_rect", Vector4(b.position.x, b.position.y, 1.0 / b.size.x, 1.0 / b.size.y))
	RenderingServer.global_shader_parameter_set("g_malba_vse", 0.0)
func _draw() -> void:
	for w in waves:
		var r: float = w[1] * 1.25 * _k; var p: Vector2 = (w[0] - _rect.position) * _k
		_c.draw_texture_rect(_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false)
	for m in _maz: var r: float = m[1] * 1.25 * _k; _c.draw_texture_rect(_tex, Rect2((m[0] - _rect.position) * _k - Vector2(r, r), Vector2(r, r) * 2), false, Color.BLACK)
func splash(p: Vector3, r: float, speed := 9.0, from := .5) -> void:
	waves.append([Vector2(p.x, p.z), from, r, speed]); _upd()
var _maz := []                    # vygumovaná místa
## Vygumuje barvu, svět je tam zase jen náčrt.
func smaz(p: Vector3, r: float) -> void: _maz.append([Vector2(p.x, p.z), r]); _upd()
func obnov(p: Vector3, r: float) -> void: _maz = _maz.filter(func(m): return m[0].distance_to(Vector2(p.x, p.z)) > r); _upd()
func walk(p: Vector3) -> void:
	var q := Vector2(p.x, p.z)
	if q.distance_to(_last) > 1.5:
		_last = q
		for w in waves:
			if w[0].distance_to(q) + 3.0 < w[1]: return
		waves.append([q, 3.2, 3.2, 1.0]); _upd()
func _upd() -> void:
	_c.queue_redraw(); _vp.render_target_update_mode = SubViewport.UPDATE_ONCE
func _process(dt: float) -> void:
	var ch := false
	for w in waves:
		if w[1] < w[2]: w[1] = minf(w[2], w[1] + w[3] * dt * (1.15 - .8 * w[1] / w[2])); ch = true
	if ch: _upd()
func painted(p: Vector3) -> bool:
	for w in waves:
		if w[0].distance_to(Vector2(p.x, p.z)) < w[1]: return true
	return false
