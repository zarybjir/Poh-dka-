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
var _ll := Vector2(1e9, 0)

func setup(b: Rect2) -> void:
	_rect = b; _k = minf(4.0, 2000.0 / maxf(b.size.x, b.size.y))
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(0, 0, 0, 0)); g.add_point(.72, Color(1, 1, 1, .8)); g.set_color(1, Color(1, 1, 1, .8)); g.set_color(2, Color(1, 1, 1, 0))
	_tex = GradientTexture2D.new(); _tex.gradient = g; _tex.fill = GradientTexture2D.FILL_RADIAL; _tex.fill_from = Vector2(.5, .5); _tex.fill_to = Vector2(1, .5); _tex.width = 256; _tex.height = 256
	_vp = SubViewport.new(); _vp.size = Vector2i(b.size * _k); _vp.disable_3d = true; _vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS; _vp.render_target_update_mode = SubViewport.UPDATE_ONCE; _vp.transparent_bg = false; add_child(_vp)
	var bg := ColorRect.new(); bg.color = Color.BLACK; bg.size = b.size * _k; _vp.add_child(bg)
	_c = Control.new(); _c.size = b.size * _k; _vp.add_child(_c); _c.draw.connect(_draw)
	RenderingServer.global_shader_parameter_set("g_malba", _vp.get_texture())
	RenderingServer.global_shader_parameter_set("g_malba_rect", Vector4(b.position.x, b.position.y, 1.0 / b.size.x, 1.0 / b.size.y))
	RenderingServer.global_shader_parameter_set("g_malba_vse", 0.0); for k in ["g_hrac2", "g_hrac3"]: RenderingServer.global_shader_parameter_set(k, Vector4.ZERO)
## Zelená = obtažená linka (běží napřed), červená = barva.
func _draw() -> void:
	for w in linky: _kruh(w[0], w[1], Color(0, 1, 0))
	for w in waves: _kruh(w[0], w[1] + 3.0, Color(0, 1, 0))
	for w in waves: _kruh(w[0], w[1], Color(1, 1, 0))
	for m in _maz: _kruh(m[0], m[1] + 1.4, Color(0, 1, 0)) if m[2] else _kruh(m[0], m[1], Color.BLACK)
func _kruh(s: Vector2, r: float, c: Color) -> void: r *= 1.25 * _k; _c.draw_texture_rect(_tex, Rect2((s - _rect.position) * _k - Vector2(r, r), Vector2(r, r) * 2), false, c)
var linky: Array = []             # rozbíhající se linky: [střed, r, cíl, rychlost]
const NAPRED := 10.5              # jak daleko před hráčem se svět dokresluje
func linka(p: Vector3, r: float, speed := 9.0, from := .5) -> void: linky.append([Vector2(p.x, p.z), from, r, speed]); _upd()
func splash(p: Vector3, r: float, speed := 9.0, from := .5) -> void:
	waves.append([Vector2(p.x, p.z), from, r, speed]); _upd()
var _maz := []                    # vygumovaná místa
## Vygumuje barvu, svět je tam zase jen náčrt.
func smaz(p: Vector3, r: float, nacrt := false) -> void: _maz.append([Vector2(p.x, p.z), r, nacrt]); _upd()
func obnov(p: Vector3, r: float) -> void: _maz = _maz.filter(func(m): return m[0].distance_to(Vector2(p.x, p.z)) > r); _upd()
## Svět se dokresluje a vybarvuje před hráčem. v = jeho rychlost: čím rychleji letí nebo klouže, tím dál napřed a tím rychleji linka běží, aby ji nepředběhl.
func walk(p: Vector3, v := Vector3.ZERO) -> void:
	var q := Vector2(p.x, p.z); var h := Vector2(v.x, v.z).limit_length(16.0); var ry := h.length(); var na := q + h * .55
	if na.distance_to(_ll) > 2.2:
		_ll = na
		if not linky.any(func(w): return w[0].distance_to(na) + NAPRED - 1.5 < w[2]): linka(Vector3(na.x, p.y, na.y), NAPRED, 7.5 + ry * 2.0, 5.0 + ry * .35); if not Game.test: Zvuk.play("kresleni", randf_range(.8, 1.0), -15)
	var nb := q + h * .22
	if nb.distance_to(_last) > 1.5:
		_last = nb
		for w in waves:
			if w[0].distance_to(nb) + 3.0 < w[1]: return
		waves.append([nb, 3.2 + ry * .12, 3.2 + ry * .12, 1.0]); _upd()
func _upd() -> void:
	_c.queue_redraw(); _vp.render_target_update_mode = SubViewport.UPDATE_ONCE
func _process(dt: float) -> void:
	var ch := false
	for w in waves + linky:
		if w[1] < w[2]: w[1] = minf(w[2], w[1] + w[3] * dt * (1.15 - .8 * w[1] / w[2])); ch = true
	if ch: _upd()
func painted(p: Vector3) -> bool:
	for w in waves:
		if w[0].distance_to(Vector2(p.x, p.z)) < w[1]: return true
	return false
