class_name Hud
extends CanvasLayer
## Palubní údaje kreslené přes obraz.

var sim: Seat
var c: Control
var hit_mark := 0.0
var hurt := 0.0
var ring_flash := 0.0
var score_pop := 0.0
var border := 0.0
var _msgs: Array[Dictionary] = []
var _obj := ""
var _obj_t := 0.0
var _obj_hold := 9.0
var _trick := ""
var _trick_pts := 0
var _trick_m := 0
var _trick_t := 0.0
var _hits: Array[Dictionary] = []
var _split := NAN
var _split_t := 0.0
var _shown_score := 0.0
var t := 0.0
var post: ColorRect
var count := -1
var post_mat: ShaderMaterial
var hidden_ := false
var clun := false # místo letových údajů jsou vidět údaje rybáře
var _spd := 0.0
var _glare := 0.0

func setup(s: Seat) -> void:
	sim = s
	layer = 5
	var pl := CanvasLayer.new()
	pl.layer = 4
	add_child(pl)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/post.gdshader")
	for k: String in ["rain_drops_normal", "ice_frost", "lens_dirt"]:
		if ResourceLoader.exists("res://textures/%s.png" % k): post_mat.set_shader_parameter("t_" + k, load("res://textures/%s.png" % k))
	post.material = post_mat
	pl.add_child(post)
	c = Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.draw.connect(_draw)

func message(m: String, col := Style.INK, hold := 2.6) -> void:
	for x in _msgs:
		if x.m == m:
			x.t = hold
			return
	_msgs.append({m = m, t = hold, c = col})
	if _msgs.size() > 4: _msgs.pop_front()

## Oslnění: slunce v záběru, které nezakrývá hora ani mrak
func sun_glare(cam: Camera3D, dt := 0.0) -> void:
	var far := cam.global_position + sim.world.sun_dir * 1000.0
	var g := 0.0
	var at := Vector2(0.5, 0.5)
	if not cam.is_position_behind(far):
		at = cam.unproject_position(far) / cam.get_viewport().get_visible_rect().size
		g = sim.world.eyes[sim.idx].glare * (1.0 - smoothstep(0.45, 0.85, maxf(absf(at.x - 0.5), absf(at.y - 0.5))))
	_glare = lerpf(_glare, g, 1.0 - exp(-dt * 6.0)) if dt > 0.0 else g
	var s := sim.world.sun_col
	post_mat.set_shader_parameter("sun_g", Vector4(at.x, at.y, _glare, 0.0))
	post_mat.set_shader_parameter("sun_c", s / maxf(s.x, 0.01))

func kill(n: String, pts: int) -> void: message("%s   +%s" % [n, Style.num(pts)], Style.ACC)
func objective(o: String, hold := 9.0) -> void:
	_obj = o
	_obj_t = 0.0
	_obj_hold = hold
func trick(n: String, pts: int, m: int) -> void:
	_trick = n
	_trick_pts = pts
	_trick_m = m
	_trick_t = 2.6
func trick_end(total: int) -> void:
	if total > 1500: message("Série celkem %s" % Style.num(total), Style.BLU)
func hit_from(p: Vector3) -> void: _hits.append({p = p, t = 1.2})
func split(d: float) -> void:
	_split = d
	_split_t = 2.2

func _process(dt: float) -> void:
	t += dt
	hit_mark = maxf(hit_mark - dt * 5.0, 0.0)
	hurt = maxf(hurt - dt * 1.1, 0.0)
	ring_flash = maxf(ring_flash - dt * 2.4, 0.0)
	score_pop = maxf(score_pop - dt * 3.0, 0.0)
	_trick_t -= dt
	_split_t -= dt
	_obj_t += dt
	_shown_score = move_toward(_shown_score, sim.score, maxf(absf(sim.score - _shown_score) * dt * 6.0, dt * 200.0))
	for i in range(_msgs.size() - 1, -1, -1):
		_msgs[i].t -= dt
		if _msgs[i].t <= 0.0: _msgs.remove_at(i)
	for i in range(_hits.size() - 1, -1, -1):
		_hits[i].t -= dt
		if _hits[i].t <= 0.0: _hits.remove_at(i)
	var p := sim.player
	var sp := p.speed / float(p.stats.get("vmax", 100.0))
	_spd = lerpf(_spd, clampf(clampf((sp - 0.95) * 1.2, 0.0, 1.0) + (0.35 if p.boosting else 0.0) + 0.45 * sim.rush + 0.55 * smoothstep(230.0, 680.0, p.speed), 0.0, 1.5), 1.0 - exp(-dt * 4.0))
	sun_glare(sim.cam, dt)
	post_mat.set_shader_parameter("black", sim.black)
	post_mat.set_shader_parameter("red", sim.red)
	post_mat.set_shader_parameter("hurt", hurt)
	post_mat.set_shader_parameter("rush", _spd if Game.opt.blur else 0.0)
	var pr := sim.world.weather
	var wet: float = pr.get("rain", 0.0)
	var cloud := sim.world.in_cloud(sim.cam.global_position) if sim.cam else 0.0
	# kapky a námraza jen na skle kabiny, vnější pohled zůstává čistý
	var glass := 1.0 if sim.cam_mode == 1 else 0.0
	post_mat.set_shader_parameter("rain", maxf(wet * 0.7 * (1.0 - sim.world.winter), cloud * 0.6 * float(sim.world.mrak.temp(sim.cam.global_position.y) > 0.0)) * glass)
	post_mat.set_shader_parameter("frost", clampf(maxf(wet * sim.world.winter * 0.6, sim.player.ice * 1.3) * glass, 0.0, 1.0))
	c.visible = not hidden_ and not clun and (sim.state in ["play", "end"] or count > 0)
	c.queue_redraw()

## Vysázené řádky zůstávají v paměti, přesazují se jen při změně textu. Plynulé zvětšení (sc) nemění velikost písma,
## protože nová velikost by znamenala nové kreslení všech znaků.
var _lines := {}
func _line(s: String, size: int, w: int) -> TextLine:
	var k := size * 1000 + w
	if not _lines.has(k): _lines[k] = {}
	var d: Dictionary = _lines[k]
	var l: TextLine = d.get(s)
	if l == null:
		if d.size() > 160: d.clear()
		l = TextLine.new()
		l.add_string(s, Style.font(w), size)
		d[s] = l
	return l

func _tx(p: Vector2, s: String, size: int, col: Color, al := 0, w := 500, sc := 1.0) -> void:
	if s == "": return
	var l := _line(s, size, w)
	var wd := l.get_line_width()
	var o := Vector2(0.0 if al == 0 else (-wd * 0.5 if al == 1 else -wd), -l.get_line_ascent())
	if sc != 1.0: c.draw_set_transform(p, 0.0, Vector2.ONE * sc)
	else: o += p
	var ci := c.get_canvas_item()
	l.draw_outline(ci, o + Vector2(0, 1), 8, Color(0.02, 0.04, 0.06, col.a * 0.62))
	l.draw(ci, o, col)
	if sc != 1.0: c.draw_set_transform(Vector2.ZERO)

## Připraví znaky všech velikostí ještě za načítací obrazovkou
var warm := false
func _warm() -> void:
	var al := "AÁBCČDĎEÉĚFGHIÍJKLMNŇOÓPQRŘSŠTŤUÚŮVWXYÝZŽaábcčdďeéěfghiíjklmnňoópqrřsštťuúůvwxyýzž0123456789 .,:;!?%+-–×°/()"
	for q: Array in [[21, 500], [22, 500], [24, 500], [26, 500], [30, 500], [32, 500], [34, 500], [44, 500], [26, 600], [40, 600], [44, 600], [46, 600], [48, 600], [56, 600], [58, 600], [62, 600]]:
		_tx(Vector2(20, 300), al, q[0], Style.INK, 0, q[1])
	_tx(Vector2(20, 300), "321", 190, Style.INK, 0, 600)
	_lines.clear()

func _ln(a: Vector2, b: Vector2, col: Color, w := 2.0) -> void:
	c.draw_line(a + Vector2(1, 1), b + Vector2(1, 1), Color(0, 0, 0, col.a * 0.4), w, true)
	c.draw_line(a, b, col, w, true)

func _proj(p: Vector3) -> Variant:
	if sim.cam.is_position_behind(p): return null
	return sim.cam.unproject_position(p)

## Názvy míst ve volném letu
func _marks(S: Vector2, p: Aircraft) -> void:
	var f: Dictionary = Game.save.get("found", {}).get(sim.world.region.id, {})
	var l: Array = []
	for m in sim.mission.marks:
		var q: Vector3 = m.p + Vector3(0, 40, 0)
		var d := q.distance_to(p.global_position)
		var mx := 14000.0 if m.kind in ["peak", "stavba"] else 5000.0
		if d > mx or d < 250.0: continue
		var s: Variant = _proj(q)
		if s == null or s.x < 80 or s.x > S.x - 80 or s.y < 150 or s.y > S.y - 200: continue
		l.append([d, s, m, mx])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var used: Array[Rect2] = []
	for e: Array in l:
		if used.size() >= 9: break
		var r := Rect2(e[1].x - 95, e[1].y - 74, 190, 52)
		if used.any(func(u: Rect2) -> bool: return u.intersects(r)): continue
		if not _seen(e[2], p): continue
		used.append(r)
		var a := clampf((e[3] - e[0]) / (e[3] * 0.25), 0.0, 1.0) * 0.9
		var c1 := Color(Style.INK if f.has(e[2].name) else Style.ACC, a)
		_ln(e[1] + Vector2(0, -20), e[1], Color(c1, a * 0.7), 1.5)
		_tx(e[1] + Vector2(0, -48), e[2].name, 26, c1, 1)
		_tx(e[1] + Vector2(0, -26), ("%s m" % Style.num(e[2].elev)) if e[2].elev > 0 else "%.1f km" % (e[0] / 1000.0), 21, Color(c1, a * 0.75), 1)

var _vis := {}
func _seen(m: Dictionary, p: Aircraft) -> bool:
	var v: Array = _vis.get(m.name, [-9.0, false])
	if t - v[0] > 0.5 + randf() * 0.3:
		var d: Vector3 = m.p + Vector3(0, 60, 0) - p.global_position
		v = [t, sim.world.region.raycast(p.global_position, d.normalized(), d.length() - 120.0) < 0.0]
		_vis[m.name] = v
	return v[1]

func _bar(p: Vector2, sz: Vector2, f: float, col: Color) -> void:
	c.draw_rect(Rect2(p, sz), Color(0, 0, 0, 0.38))
	c.draw_rect(Rect2(p, Vector2(sz.x * clampf(f, 0.0, 1.0), sz.y)), col)

func _draw() -> void:
	if warm:
		_warm()
		return
	var S := c.size
	var C := S * 0.5
	var p := sim.player
	if sim.state == "end": return
	if sim.state == "intro":
		if count > 0: _tx(C + Vector2(0, -160), str(count), 190, Style.INK, 1, 600)
		return
	var K := 1.0 if Game.opt.units == 0 else 0.54
	if not p.gone:
		_flight(S, C, p, K)
		_targets(S, C, p)
		_puma(S)
		_ring(S, C, p)
		if not sim.mission.marks.is_empty(): _marks(S, p)
	if sim.mission is Battle: _battle(S, C, p)
	else: _top(S, C)
	# --- pravý dolní roh: zbraně ---
	var x := S.x - 60.0
	var y := S.y - 56.0
	if sim.weapons:
		_tx(Vector2(x, y), "RAKETY  %d" % sim.missiles_left, 30, Style.INK if sim.missiles_left > 0 else Style.HUD2, 2)
		var pu := sim.bombs_max > 0
		if pu:
			_tx(Vector2(x, y - 38), "PUMY  %d" % sim.bombs_left, 30, Style.ACC if sim.bomb_ok else (Style.INK if sim.bombs_left > 0 else Style.HUD2), 2)
			y -= 38
		_tx(Vector2(x, y - 38), "SVĚTLICE  %d" % sim.flares_left, 30, Style.INK if sim.flares_left > 0 else Style.HUD2, 2)
		_tx(Vector2(x, y - 76), "LASERY" if p.stats.get("laser", false) else ("KANÓN" if p.stats.get("cannon", false) else "KULOMETY"), 24, Style.RED if sim.overheat else Style.HUD2, 2)
		_bar(Vector2(x - 230, y - 90), Vector2(110, 8), sim.heat, Style.RED if sim.heat > 0.75 or sim.overheat else Style.INK)
	# --- levý dolní roh: stav ---
	var hp := p.hp / p.max_hp
	_tx(Vector2(60, S.y - 118), "STAV", 24, Style.HUD2)
	_bar(Vector2(150, S.y - 133), Vector2(240, 12), hp, Style.RED if hp < 0.3 else (Style.ACC if hp < 0.6 else Style.INK))
	_tx(Vector2(60, S.y - 86), "TAH", 24, Style.HUD2)
	_bar(Vector2(150, S.y - 101), Vector2(240, 12), p.throttle, Style.INK)
	_tx(Vector2(60, S.y - 54), "POSÍLENÍ", 24, Style.HUD2)
	_bar(Vector2(150, S.y - 69), Vector2(240, 12), p.boost, Style.BLU)
	if p.extra:
		var yr := S.y - (194.0 if sim.wing else 156.0)
		_tx(Vector2(60, yr), "ROBOT", 24, Style.HUD2)
		_tx(Vector2(150, yr), p.extra.robot.text(), 26, Style.ACC if p.extra.robot.busy() else Style.INK)
	if sim.wing:
		var w := sim.wing
		_tx(Vector2(60, S.y - 156), "KŘÍDELNÍK", 24, Style.HUD2)
		_tx(Vector2(214, S.y - 156), w.state_text(), 26, Style.GRN if w.alive() else Style.HUD2)
		if w.alive(): _bar(Vector2(60, S.y - 148), Vector2(330, 4), w.a.hp / w.a.max_hp, Style.GRN)
	_radar(Vector2(S.x - 170, 190), 118.0, p)
	# --- akrobacie ---
	if _trick_t > 0.0:
		var a := clampf(_trick_t * 2.0, 0.0, 1.0)
		var pop := 1.0 + 0.3 * clampf((_trick_t - 2.35) * 4.0, 0.0, 1.0)
		_tx(Vector2(C.x, S.y * 0.745), _trick, 58, Color(Style.INK, a), 1, 600, pop)
		_tx(Vector2(C.x, S.y * 0.745 + 44), "+%s%s" % [Style.num(_trick_pts), "   násobek ×%d" % _trick_m if _trick_m > 1 else ""], 34, Color(Style.ACC, a), 1)
	if sim.tricks.combo > 1:
		var w := 220.0
		_bar(Vector2(C.x - w * 0.5, S.y * 0.745 + 62), Vector2(w, 5), sim.tricks.combo_t / 7.0, Style.ACC)
	# --- hlášení ---
	var yy := S.y * 0.245
	for m in _msgs:
		_tx(Vector2(C.x, yy), m.m, 32, Color(m.c, clampf(m.t * 2.0, 0.0, 1.0)), 1)
		yy += 40.0
	# --- titulky rádia ---
	if Game.opt.subtitles and Sfx.subtitle != "":
		var line: String = (Sfx.speaker + ":  " if Sfx.speaker != "" else "") + Sfx.subtitle
		var f := Style.font(500)
		var sz := f.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, 1100, 32)
		var r := Rect2(C.x - minf(sz.x, 1100) * 0.5 - 20, S.y - 90 - sz.y, minf(sz.x, 1100) + 40, sz.y + 16)
		c.draw_rect(r, Color(0, 0, 0, 0.45))
		c.draw_multiline_string(f, Vector2(C.x - 550, r.position.y + 34), line, HORIZONTAL_ALIGNMENT_CENTER, 1100, 32, -1, Style.INK)
	if not p.gone and sim.state == "play": _field(S, C, p, K)
	if border > 0.0 and fmod(t, 1.0) < 0.7: _tx(Vector2(C.x, S.y * 0.36), "OKRAJ OBLASTI  –  OBRAT", 44, Style.RED, 1, 600)
	if sim.combat.threat_to(p) < 2500.0 and fmod(t, 0.4) < 0.26: _tx(Vector2(C.x, S.y * 0.655), "RAKETA", 46, Style.RED, 1, 600)

func _flight(S: Vector2, C: Vector2, p: Aircraft, K: float) -> void:
	var col := Style.INK
	# záměrný kříž ve směru přídě
	var aim: Variant = _proj(p.global_position + p.fwd() * 900.0)
	if aim != null:
		var a: Vector2 = aim
		var hc := Color(1.0, 0.5, 0.3) if hit_mark > 0.0 else Color(col, 0.9)
		c.draw_arc(a, 15, 0, TAU, 32, Color(0, 0, 0, 0.35), 4.0, true)
		c.draw_arc(a, 15, 0, TAU, 32, hc, 2.0, true)
		c.draw_circle(a, 2.2, hc)
		for k in 4:
			var d := Vector2.from_angle(k * PI / 2)
			_ln(a + d * 20, a + d * 30, hc)
		if hit_mark > 0.0:
			for k in 4:
				var d := Vector2.from_angle(k * PI / 2 + PI / 4)
				_ln(a + d * 12, a + d * (22 + 8 * hit_mark), Color(1, 1, 1, hit_mark), 3.0)
		# umělý horizont kolem kříže
		var b := p.global_transform.basis
		var bank := atan2(-b.x.y, b.y.y)
		var dir := Vector2.from_angle(-bank)
		for s: float in [-1.0, 1.0]: _ln(a + dir * 150 * s, a + dir * 210 * s, Color(col, 0.55), 2.0)
	# značka skutečného směru letu
	if p.speed > 20.0:
		var vv: Variant = _proj(p.global_position + p.vel.normalized() * 900.0)
		if vv != null:
			var v: Vector2 = vv
			c.draw_arc(v, 6, 0, TAU, 20, Color(Style.GRN, 0.8), 2.0, true)
			_ln(v + Vector2(-16, 0), v + Vector2(-6, 0), Color(Style.GRN, 0.8))
			_ln(v + Vector2(6, 0), v + Vector2(16, 0), Color(Style.GRN, 0.8))
			_ln(v + Vector2(0, -6), v + Vector2(0, -13), Color(Style.GRN, 0.8))
	# rychlost a výška
	var yl := C.y + 20
	var ox := minf(520.0, S.x * 0.5 - 190.0) # užší výřez při hře dvou
	var xl := C.x - ox
	var kmh := p.speed * 3.6 * K
	_tx(Vector2(xl, yl), "%d" % int(kmh), 62, Style.RED if p.stalled else col, 2, 600)
	_tx(Vector2(xl, yl + 30), "km/h" if K == 1.0 else "kt", 24, Style.HUD2, 2)
	_tx(Vector2(xl, yl + 62), "%.1f g" % p.g_load, 26, Style.RED if absf(p.g_load) > float(p.stats.gmax) * 0.92 else Style.HUD2, 2)
	var reg := sim.world.region
	var agl := p.global_position.y - reg.surface(p.global_position.x, p.global_position.z)
	var xr := C.x + ox
	var FT := 1.0 if K == 1.0 else 3.281
	_tx(Vector2(xr, yl), "%d" % int(reg.real(p.global_position.y) * FT), 62, col, 0, 600)
	_tx(Vector2(xr, yl + 30), "m n. m." if FT == 1.0 else "ft", 24, Style.HUD2)
	# nízko skutečný odstup, vysoko rozdíl nadmořských výšek, aby údaje seděly k sobě
	var shown := lerpf(agl, agl / reg.vscale, smoothstep(150.0, 900.0, agl))
	_tx(Vector2(xr, yl + 62), "nad zemí %d" % int(maxf(shown, 0.0) * FT), 26, Style.RED if agl < 60 else Style.HUD2)
	var vs := p.vel.y
	_tx(Vector2(xr, yl + 92), "%+.0f m/s%s" % [vs, "  stoupavý proud" if p.updraft > 2.5 else ""], 24, Style.GRN if p.updraft > 2.5 else Style.HUD2)
	if p.stalled: _tx(Vector2(C.x, C.y + 130), "ZTRÁTA VZTLAKU", 40, Style.RED, 1, 600)
	elif sim.pull_up and fmod(t, 0.5) < 0.32: _tx(Vector2(C.x, C.y + 130), "TERÉN", 48, Style.RED, 1, 600)
	# kompas
	var f := p.fwd()
	var hd := fposmod(rad_to_deg(atan2(f.x, -f.z)), 360.0)
	var y := 66.0
	var W := 420.0 if S.x > 1500.0 else 150.0
	for d in range(int(hd / 15.0) * 15 - 60, int(hd / 15.0) * 15 + 75, 15):
		var dx := (d - hd) * W / 60.0
		if absf(dx) > W: continue
		var al := 1.0 - absf(dx) / W
		var dd := posmod(d, 360)
		_ln(Vector2(C.x + dx, y), Vector2(C.x + dx, y + (12 if dd % 45 == 0 else 7)), Color(col, al))
		if dd % 45 == 0: _tx(Vector2(C.x + dx, y - 8), ["S", "SV", "V", "JV", "J", "JZ", "Z", "SZ"][dd / 45], 26, Color(col, al), 1)
	c.draw_colored_polygon(PackedVector2Array([Vector2(C.x, y + 16), Vector2(C.x - 7, y + 28), Vector2(C.x + 7, y + 28)]), Style.ACC)
	# směr zásahů
	for h in _hits:
		var l: Vector3 = p.global_transform.basis.inverse() * (h.p - p.global_position)
		var ang := atan2(l.x, -l.z)
		var v := Vector2(sin(ang), -cos(ang))
		c.draw_arc(C, 250, v.angle() - 0.22, v.angle() + 0.22, 16, Color(Style.RED, h.t * 0.8), 9.0, true)

## Podvozek, vedení na přistání a značka letiště
func _field(S: Vector2, C: Vector2, p: Aircraft, K: float) -> void:
	var g := p.gear
	if g.near == null: return
	var f := g.near
	var goal: bool = sim.mission.ph.get("t", "") == "land"
	if goal and sim.mission._land_field(): f = sim.mission._land_field()
	if g.field:
		if g is Plovaky and sim.sim.rybar and sim.sim.rybar.proc_ne() == "": _tx(Vector2(C.x, S.y * 0.70 - 44), "[%s]  Přestup do člunu" % Game.glyph("missile"), 34, Style.INK, 1)
		if g.on_cat: _tx(Vector2(C.x, S.y * 0.70), "Katapult připraven, start plným tahem", 32, Style.ACC, 1)
		elif g.served: _tx(Vector2(C.x, S.y * 0.70), "Vzlet: plný tah, přitažení od %d %s" % [int(float(p.stats.vstall) * 1.1 * 3.6 * K), "km/h" if K == 1.0 else "kt"], 28, Style.HUD2, 1)
		return
	var need := p.hp < p.max_hp * 0.5 or (sim.weapons and sim.missiles_left == 0) or goal
	var d := f.pos.distance_to(p.global_position)
	if need or d < 3500.0 and g.ext > 0.5 or sim.mission.ph.get("t", "") == "free" and d < 7000.0:
		var q: Variant = _proj(f.pos + Vector3(0, 12, 0))
		if q != null and d > 700.0 and Rect2(Vector2.ZERO, S).grow(-30).has_point(q):
			var v: Vector2 = q
			var up := v - Vector2(0, 46)
			_ln(up, v, Color(Style.BLU, 0.6), 1.5)
			_tx(up - Vector2(0, 10), "%s   %.1f km" % [f.name, d / 1000.0], 24, Style.BLU, 1)
		elif q == null or d > 700.0: if goal or need: _edge(S, C, f.pos, Style.BLU, "%.1f" % (d / 1000.0))
	if g.ext > 0.02 and not g.k.get("fixed", false): _tx(Vector2(C.x, S.y * 0.70), "PODVOZEK" + ("" if g.ext >= 1.0 else "  …"), 24, Style.GRN if g.ext >= 1.0 else Style.ACC, 1)
	var l := f.local(p.global_position)
	var ahead := f.aim() - l.x
	if goal and ahead > 1500.0 and absf(l.z) > 160.0:
		# začátek přímého úseku před dráhou
		var gp := f.path(Field.FINAL)
		var q: Variant = _proj(gp)
		if q != null and Rect2(Vector2.ZERO, S).grow(-30).has_point(q):
			c.draw_arc(q, 20.0, 0, TAU, 40, Style.ACC, 2.5, true)
			_tx(q - Vector2(0, 30), "začátek sestupu", 22, Style.ACC, 1)
	if d > 6500.0 or ahead < 30.0 or absf(l.z) > ahead * 0.6 or p.vel.dot(f.dir) < 0.0 or not (goal or g.ext > 0.5 or g.k.get("fixed", false) and p.speed < minf(float(p.stats.vmax) * 0.65, 180.0)): return
	# odchylka od sestupové osy: svislice osa dráhy, vodorovná úhel sestupu
	var o := Vector2(C.x, S.y * 0.80)
	var R := 62.0
	c.draw_circle(o, R + 10.0, Color(0.02, 0.04, 0.05, 0.42))
	c.draw_arc(o, R + 10.0, 0, TAU, 64, Color(Style.INK, 0.4), 2.0, true)
	for i: float in [-1.0, -0.5, 0.5, 1.0]:
		c.draw_circle(o + Vector2(i * R * 0.8, 0), 2.2, Color(Style.INK, 0.5))
		c.draw_circle(o + Vector2(0, i * R * 0.8), 2.2, Color(Style.INK, 0.5))
	var dx := clampf(rad_to_deg(atan2(-l.z, ahead)) / 4.0, -1.0, 1.0) * R * 0.8
	var dy := clampf((f.glide(p.global_position) - f.slope) / 1.6, -1.0, 1.0) * R * 0.8
	var ok := absf(dx) < R * 0.2 and absf(dy) < R * 0.3
	_ln(o + Vector2(dx, -R * 0.8), o + Vector2(dx, R * 0.8), Style.GRN if absf(dx) < R * 0.2 else Style.ACC, 3.0)
	_ln(o + Vector2(-R * 0.8, dy), o + Vector2(R * 0.8, dy), Style.GRN if absf(dy) < R * 0.3 else Style.ACC, 3.0)
	c.draw_circle(o, 3.5, Style.GRN if ok else Style.INK)
	var vr := float(p.stats.vstall) * 1.25
	var fast := p.speed > vr * 1.35
	_tx(o + Vector2(R + 26, 8), "%d %s" % [int(vr * 3.6 * K), "km/h" if K == 1.0 else "kt"], 28, Style.RED if fast or p.speed < vr * 0.85 else Style.GRN)
	_tx(o + Vector2(R + 26, 32), "rychlost sestupu", 21, Style.HUD2)
	_tx(o + Vector2(-R - 26, 8), "%.1f km" % (ahead / 1000.0), 28, Style.INK, 2)

func _targets(S: Vector2, C: Vector2, p: Aircraft) -> void:
	var tl := sim.all_targets()
	for e in tl:
		var d := e.global_position.distance_to(p.global_position)
		if d > 9000.0: continue
		var q: Variant = _proj(e.global_position)
		var main: bool = e == sim.lock_target
		var col: Color = Style.RED if main else Color(1.0, 0.56, 0.45, 0.92)
		if q != null and Rect2(Vector2.ZERO, S).grow(-20).has_point(q):
			var v: Vector2 = q
			var r := clampf(e.radius / d * 1500.0, 13.0, 110.0)
			var L := r * 0.45
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					var k := v + Vector2(sx, sy) * r
					_ln(k, k - Vector2(sx * L, 0), col)
					_ln(k, k - Vector2(0, sy * L), col)
			if main or (d < 1200.0 and not e is Capital.Part): _tx(v + Vector2(0, r + 26), "%s  %.1f km" % [e.label, d / 1000.0] if main else "%.1f km" % (d / 1000.0), 24, col, 1)
			if main:
				_bar(v + Vector2(-34, -r - 14), Vector2(68, 5), e.hp / e.max_hp, Style.RED)
				if sim.lock_t > 0.02 and sim.weapons:
					c.draw_arc(v, r + 14 + (1.0 - sim.lock_t) * 40.0, -PI / 2, -PI / 2 + TAU * sim.lock_t, 48, Style.RED if sim.locked else Style.ACC, 3.0, true)
					if sim.locked: _tx(v + Vector2(0, -r - 26), "ZAMĚŘENO", 26, Style.RED, 1, 600)
			if sim.wing and sim.wing.target == e:
				# cíl přidělený křídelníkovi
				var k := v + Vector2(r + 14, -r + 2)
				c.draw_colored_polygon(PackedVector2Array([k + Vector2(0, 8), k + Vector2(-9, -8), k + Vector2(9, -8)]), Style.GRN)
			if d < 1500.0 and sim.weapons:
				var lp: Variant = _proj(sim.lead_point(e))
				if lp != null:
					c.draw_arc(lp, 10, 0, TAU, 24, Color(0, 0, 0, 0.4), 4.5, true)
					c.draw_arc(lp, 10, 0, TAU, 24, Style.ACC, 2.5, true)
					if main: c.draw_dashed_line(v, lp, Color(Style.ACC, 0.5), 1.5, 8.0)
		elif main or d < 1500.0: _edge(S, C, e.global_position, col, "%.1f" % (d / 1000.0) if main else "")
	for a in sim.allies:
		if a == p or a.dead: continue
		var q: Variant = _proj(a.global_position)
		if q != null:
			var v: Vector2 = q
			c.draw_arc(v, 16 if not a is Target else 8, 0, TAU, 24, Style.GRN, 2.0, true)
			if not a is Target: _tx(v + Vector2(0, 42), a.label, 24, Style.GRN, 1)
		elif not a is Target: _edge(S, C, a.global_position, Style.GRN, "")
	for m in sim.combat.missiles:
		if m.target == p:
			var q: Variant = _proj(m.pos)
			if q != null: c.draw_arc(q, 14, 0, TAU, 4, Style.RED, 3.0, true)
			else: _edge(S, C, m.pos, Style.RED, "!")

func _edge(S: Vector2, C: Vector2, w: Vector3, col: Color, tx: String) -> void:
	var l := sim.cam.global_transform.basis.inverse() * (w - sim.cam.global_position)
	var v := Vector2(l.x, -l.y)
	if v.length() < 0.01: v = Vector2.DOWN
	v = v.normalized()
	var r := Vector2(S.x * 0.36, S.y * 0.36)
	var q := C + v * r
	var n := Vector2(-v.y, v.x)
	c.draw_colored_polygon(PackedVector2Array([q + v * 22, q - v * 6 + n * 13, q - v * 6 - n * 13]), col)
	if tx != "": _tx(q - v * 30 + Vector2(0, 8), tx, 24, col, 1)

## Zaměřovač dopadu pumy; plný je, když ji tlačítko raket shodí
func _puma(S: Vector2) -> void:
	if sim.bomb_at.is_empty(): return
	var q: Variant = _proj(sim.bomb_at[0])
	if q == null or not Rect2(Vector2.ZERO, S).has_point(q): return
	var col := Style.ACC if sim.bomb_ok else Color(Style.INK, 0.45)
	c.draw_arc(q, 20, 0, TAU, 40, Color(0, 0, 0, 0.35), 4.5, true)
	c.draw_arc(q, 20, 0, TAU, 40, col, 2.5, true)
	c.draw_circle(q, 3.0, col)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]: c.draw_line(q + d * 20.0, q + d * 29.0, col, 2.5, true)
	if sim.bomb_ok: _tx(q + Vector2(38, 8), "%.0f s" % sim.bomb_at[1], 22, col)

func _ring(S: Vector2, C: Vector2, p: Aircraft) -> void:
	var r := sim.rings
	if r == null or not r.active: return
	var d := r.current()
	if d.is_empty(): return
	var dist: float = (d.pos as Vector3).distance_to(p.global_position)
	var q: Variant = _proj(d.pos)
	var col := Color(1.0, 0.8, 0.25) if d.gold else Style.ACC
	if q != null and Rect2(Vector2.ZERO, S).grow(-40).has_point(q):
		var v: Vector2 = q
		var rr := clampf(d.r / dist * 1000.0, 10.0, 400.0)
		if dist > 260.0:
			var up := v - Vector2(0, rr + 22)
			c.draw_colored_polygon(PackedVector2Array([up + Vector2(0, 10), up + Vector2(-10, -6), up + Vector2(10, -6)]), col)
			_tx(up - Vector2(0, 14), "%.1f km" % (dist / 1000.0) if dist > 950 else "%d m" % int(dist), 26, col, 1)
	else: _edge(S, C, d.pos, col, "")
	if ring_flash > 0.0: c.draw_arc(C, 330.0 + (1.0 - ring_flash) * 260.0, 0, TAU, 96, Color(0.5, 1.0, 0.6, ring_flash * 0.5), 10.0 * ring_flash, true)

## Stav bitvy: skóre týmů, čas, oblasti, vlastní bilance
func _battle(S: Vector2, C: Vector2, p: Aircraft) -> void:
	var m := sim.mission as Battle
	var st: Dictionary = m.stat[sim.idx]
	var y := 166.0
	match m.mode:
		"waves":
			_tx(Vector2(60, 84), "Vlna %d" % m.wave, 52, Style.INK, 0, 600)
			_tx(Vector2(60, 118), "Zbývá: %d     Návraty: %d" % [m._alive(), m.lives], 26, Style.ACC)
		"race":
			var pl := m.race_place(sim)
			_tx(Vector2(60, 84), "%d. místo" % pl, 52, Style.GRN if pl == 1 else Style.INK, 0, 600)
			_tx(Vector2(330, 84), Style.time(st.fin if st.fin > 0.0 else m.pt), 40, Style.INK)
			_tx(Vector2(60, 118), "Kruhy %d / %d%s" % [sim.rings.next, sim.rings.data.size(), "     Přirážka %d s" % (st.miss * 5) if st.miss > 0 else ""], 26, Style.ACC)
		_:
			_tx(Vector2(60, 84), str(int(m.pts[0])), 56, Style.BLU, 0, 600)
			_tx(Vector2(180, 84), ":", 44, Style.HUD2, 1)
			_tx(Vector2(210, 84), str(int(m.pts[1])), 56, Style.ACC, 0, 600)
			_tx(Vector2(330, 84), Style.time(m.left()), 40, Style.INK)
			_tx(Vector2(60, 114), Battle.TEAM[sim.team], 24, Battle.COL[sim.team])
			_tx(Vector2(330, 114), "ZBÝVÁ" if m.mode == "army" else "CÍL %d" % int(m.goal), 22, Style.HUD2)
	if m.mode != "race":
		_tx(Vector2(60, 150), "Zničeno %d     Ztráty %d" % [st.kills, st.lost], 26, Style.HUD2)
		y = 200.0
	for i in m.zones.size():
		var z := m.zones[i]
		var o := Vector2(82 + i * 66, y + 8)
		var col: Color = Battle.COL[z.own] if z.own >= 0 else Style.INK
		c.draw_circle(o, 24, Color(0.02, 0.04, 0.05, 0.5))
		if z.own >= 0: c.draw_circle(o, 19, Color(col, 0.35))
		c.draw_arc(o, 24, -PI / 2, -PI / 2 + TAU * absf(z.c), 40, Battle.COL[0 if z.c > 0.0 else 1], 5.0, true)
		_tx(o + Vector2(0, 10), z.name, 30, col, 1, 600)
		var w: Vector3 = z.pos + Vector3(0, 420, 0)
		var here: bool = m.in_zone(z, p.global_position)
		var q: Variant = _proj(w)
		if here:
			_tx(Vector2(C.x, S.y - 62), "Oblast %s" % z.name, 30, col, 1)
			_bar(Vector2(C.x - 110, S.y - 48), Vector2(220, 7), absf(z.c), Battle.COL[0 if z.c > 0.0 else 1])
		elif q != null and Rect2(Vector2.ZERO, S).grow(-30).has_point(q):
			c.draw_circle(q, 21, Color(0.02, 0.04, 0.05, 0.45))
			c.draw_arc(q, 21, 0, TAU, 36, Color(col, 0.9), 2.5, true)
			_tx(q + Vector2(0, 9), z.name, 26, col, 1, 600)
			_tx(q + Vector2(0, 46), "%.1f km" % (w.distance_to(p.global_position) / 1000.0), 21, Color(col, 0.85), 1)
		else: _edge(S, C, w, col, z.name)
	if m.mode == "army":
		for t in 2:
			var w: Vector3 = m.base[t] + Vector3(0, 120, 0)
			var q: Variant = _proj(w)
			if q != null and w.distance_to(p.global_position) > 900.0: _tx(q, "Základna  %.1f km" % (w.distance_to(p.global_position) / 1000.0), 24, Battle.COL[t], 1)
	if _obj_t < _obj_hold and m.objective != "" and m.mode != "waves": _tx(Vector2(C.x, S.y * 0.18), m.objective, 32, Color(Style.INK, clampf((_obj_hold - _obj_t) * 1.5, 0.0, 1.0)), 1)
	if p.dead:
		_tx(Vector2(C.x, S.y * 0.44), "Letoun ztracen", 56, Style.INK, 1, 600)
		_tx(Vector2(C.x, S.y * 0.44 + 46), "Návrat za %d s" % ceili(st.back) if st.back > 0.0 else "Návrat s další vlnou", 34, Style.ACC, 1)

func _top(S: Vector2, C: Vector2) -> void:
	_tx(Vector2(60, 84), Style.num(int(_shown_score)), 56, Style.INK.lerp(Style.ACC, score_pop * 0.7), 0, 600, 1.0 + score_pop / 7.0)
	_tx(Vector2(60, 114), "BODY", 22, Style.HUD2)
	var m := sim.mission
	var ti := m.pt if m.ph.get("t", "") == "rings" else sim.time
	var lim: float = m.limit if m.ph.get("t", "") in ["rings", "tricks"] else 0.0
	if lim > 0.0:
		var left := maxf(lim - m.pt, 0.0)
		_tx(Vector2(300, 84), Style.time(left), 44, Style.RED if left < 20.0 else Style.INK, 0, 500)
		_tx(Vector2(300, 114), "ZBÝVÁ", 22, Style.HUD2)
	else:
		_tx(Vector2(300, 84), Style.time(ti), 44, Style.INK, 0, 500)
		_tx(Vector2(300, 114), "ČAS", 22, Style.HUD2)
	if _split_t > 0.0 and not is_nan(_split): _tx(Vector2(300, 152), "%+.2f s" % _split, 34, Style.GRN if _split <= 0.0 else Style.RED)
	var a := clampf((_obj_hold - _obj_t) * 1.5, 0.45, 1.0)
	var y := 172.0
	if _split_t > 0.0: y = 196.0
	var f := Style.font(500)
	c.draw_rect(Rect2(60, y - 26, 4, 32), Style.ACC)
	var h := f.get_multiline_string_size(_obj, HORIZONTAL_ALIGNMENT_LEFT, 560, 32).y
	c.draw_multiline_string(f, Vector2(79.5, y + 1.5), _obj, HORIZONTAL_ALIGNMENT_LEFT, 560, 32, -1, Color(0, 0, 0, a * 0.6))
	c.draw_multiline_string(f, Vector2(78, y), _obj, HORIZONTAL_ALIGNMENT_LEFT, 560, 32, -1, Color(Style.INK, a))
	if m.progress != "":
		c.draw_multiline_string(f, Vector2(79.5, y + h + 5.5), m.progress, HORIZONTAL_ALIGNMENT_LEFT, 560, 30, -1, Color(0, 0, 0, 0.6))
		c.draw_multiline_string(f, Vector2(78, y + h + 4), m.progress, HORIZONTAL_ALIGNMENT_LEFT, 560, 30, -1, Style.ACC)

func _radar(o: Vector2, R: float, p: Aircraft) -> void:
	c.draw_circle(o, R, Color(0.02, 0.04, 0.05, 0.42))
	c.draw_arc(o, R, 0, TAU, 72, Color(Style.INK, 0.4), 2.0, true)
	c.draw_arc(o, R * 0.5, 0, TAU, 48, Color(Style.INK, 0.15), 1.5, true)
	var f := p.fwd()
	var yaw := atan2(f.x, -f.z)
	var sc := R / 4000.0
	var put := func(w: Vector3) -> Vector2:
		var d := w - p.global_position
		var v := Vector2(d.x, d.z).rotated(-yaw) * sc
		return o + v.limit_length(R - 6.0)
	if sim.rings and sim.rings.active:
		for i in range(sim.rings.next, mini(sim.rings.next + 4, sim.rings.data.size())):
			c.draw_arc(put.call(sim.rings.data[i].pos), 5.0, 0, TAU, 16, Color(Style.ACC, 1.0 if i == sim.rings.next else 0.45), 2.0, true)
	for e in sim.all_targets():
		var dh := e.global_position.y - p.global_position.y
		var q: Vector2 = put.call(e.global_position)
		var col := Style.RED if e == sim.lock_target else Color(1, 0.5, 0.4)
		if absf(dh) < 150.0: c.draw_circle(q, 4.5, col)
		else:
			var s := -1.0 if dh > 0 else 1.0
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, 6 * s), q + Vector2(-5, -4 * s), q + Vector2(5, -4 * s)]), col)
	for a in sim.allies:
		if a != p and not a.dead: c.draw_circle(put.call(a.global_position), 4.5, Style.GRN)
	if sim.sim.provoz:
		for a in sim.sim.provoz.stroje:
			if not a.gone and a.global_position.distance_to(p.global_position) < 4000.0: c.draw_circle(put.call(a.global_position), 3.5, Color(Style.INK, 0.8))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -9), o + Vector2(-6, 7), o + Vector2(6, 7)]), Style.INK)
