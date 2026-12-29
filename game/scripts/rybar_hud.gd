class_name RybarHud
extends Control
## Ukazatele rybaření: echolot, vlasec, hloubka nástrahy, souboj a karta úlovku.

const SX := 168 # sloupců a řádků echolotu
const SY := 104

var r: Rybar
var warm := false
var son: ImageTexture
var _im: Image
var _hist: Array = []
var _dosah := 10.0
var _hl := 0.0
var _pov := ""
var _msgs: Array[Dictionary] = []
var _nap := ""
var _nap_t := 0.0
var _zab := 0.0
var _tma: ColorRect
var _tma_c := 0.0
var _t := 0.0
var rana := 0.0          # zásah od zvířete: rudý okraj obrazu
var _lines := {}
var _karta: Array = []     # řádky karty úlovku
var _T := 0.0
var _ur := 0.0

func setup(x: Rybar) -> void:
	r = x
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_im = Image.create(SX, SY, false, Image.FORMAT_RGB8)
	_im.fill(Color(0.01, 0.03, 0.05))
	son = ImageTexture.create_from_image(_im)
	_tma = ColorRect.new()
	_tma.color = Color(0.02, 0.03, 0.04, 0.0)
	_tma.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tma)
	_tma.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if r.clun.displej:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = son
		var e := clampf(0.55 / r.w.base_exposure, 0.2, 3.0)
		m.albedo_color = Color(e, e, e)
		r.clun.displej.material_override = m

func _process(dt: float) -> void:
	_t += dt
	_tma.color.a = move_toward(_tma.color.a, _tma_c, dt * 2.6)
	if not visible: return
	for i in range(_msgs.size() - 1, -1, -1):
		_msgs[i].t -= dt
		if _msgs[i].t <= 0.0: _msgs.remove_at(i)
	_nap_t -= dt
	_zab = maxf(_zab - dt, 0.0)
	queue_redraw()

func tma(on: bool) -> void:
	visible = true
	_tma_c = 1.0 if on else 0.0
## Nalezený text: karta dole na obrazovce, sama zmizí
var _dopis := []
var _dopis_t := 0.0
func dopis(nadpis: String, t: String) -> void:
	_dopis = [nadpis]
	var radek := ""
	for s: String in t.split(" "):
		if radek.length() + s.length() > 62:
			_dopis.append(radek)
			radek = s
		else: radek += (" " if radek != "" else "") + s
	_dopis.append(radek)
	_dopis_t = 5.0 + t.length() * 0.055
func _karta_dopisu(S: Vector2, C: Vector2) -> void:
	var a := clampf(_dopis_t * 1.5, 0.0, 1.0)
	var H := 84.0 + (_dopis.size() - 1) * 40.0
	var y := S.y * 0.40 - H * 0.5
	draw_rect(Rect2(C.x - 500, y, 1000, H), Color(0.02, 0.03, 0.04, 0.74 * a))
	draw_rect(Rect2(C.x - 500, y, 5, H), Color(Style.ACC, a))
	_tx(Vector2(C.x - 460, y + 46), _dopis[0], 32, Color(Style.ACC, a), 0, 600)
	for i in range(1, _dopis.size()): _tx(Vector2(C.x - 460, y + 50 + i * 40), _dopis[i], 30, Color(Style.INK, a))

func konec() -> void:
	_dopis_t = 0.0
	_msgs.clear()
	_hist.clear()
	_im.fill(Color(0.01, 0.03, 0.05))
	son.update(_im)
func zmena() -> void:
	queue_redraw()
	if r.stav == "ulovek": _priprav()
	if r.stav != "zaber": _zab = 0.0
func zab() -> void: _zab = 9.0
func obnov(dt: float) -> void:
	rana = maxf(rana - dt * 0.9, 0.0)
	_dopis_t = maxf(_dopis_t - dt, 0.0)
	var T := 0.0
	if r.boj: T = r.boj.T
	_T = lerpf(_T, T, 1.0 - exp(-dt * 12.0))
func zprava(m: String, col := Style.INK, hold := 2.6) -> void:
	for x in _msgs:
		if x.m == m:
			x.t = hold
			return
	_msgs.append({m = m, t = hold, c = col})
	if _msgs.size() > 3: _msgs.pop_front()
## Jediná zpráva místo všech předchozích
func jen(m: String, col: Color, hold: float) -> void:
	_msgs.clear()
	zprava(m, col, hold)
func napoveda(m: String, hold: float) -> void:
	_nap = m
	_nap_t = maxf(hold, 0.05)

# ---------- echolot ----------
func sonar(hl: float, pov: String, ryby: Array, nastraha: float) -> void:
	_hl = hl
	_pov = pov
	var u := int(Vybava.st().clun.sonar)
	var d := 5.0
	for k: float in [5.0, 10.0, 20.0, 40.0, 80.0, 160.0, 320.0]:
		d = k
		if hl < k * 0.88: break
	if d != _dosah:
		# při změně měřítka se dosavadní záznam přepočítá
		var z := _im.duplicate() as Image
		var q := d / _dosah
		for y in SY:
			var s := int(y * q)
			if s < SY: _im.blit_rect(z, Rect2i(0, s, SX, 1), Vector2i(0, y))
			else: _im.fill_rect(Rect2i(0, y, SX, 1), Color(0.05, 0.035, 0.01))
		_dosah = d
	_im.blit_rect(_im.duplicate(), Rect2i(2, 0, SX - 2, SY), Vector2i.ZERO)
	var yb := hl / d * SY
	var tvrd: float = {skala = 1.0, kameny = 0.85, pisek = 0.6, rostliny = 0.35, bahno = 0.25}.get(pov, 0.5)
	for x in 2:
		for y in SY:
			var c := Color(0.008, 0.025, 0.055) + Color(0.01, 0.03, 0.05) * randf() * 0.35
			if y < 3: c = Color(0.55, 0.30, 0.05) * randf_range(0.6, 1.0)
			var g := (y - yb) / SY
			if g >= 0.0:
				var s := exp(-g * lerpf(34.0, 7.0, tvrd))
				c = Color(0.95, 0.50 + 0.35 * s, 0.10).lerp(Color(0.10, 0.035, 0.01), 1.0 - s) * randf_range(0.85, 1.0)
			elif pov == "rostliny" and g > -minf(1.3 / d, 0.4) * randf(): c = Color(0.10, 0.45, 0.14) * randf_range(0.6, 1.0)
			_im.set_pixel(SX - 2 + x, y, c)
	# obloučky ryb: střed hejna přímo pod člunem je nejvýš
	for f: Dictionary in ryby:
		var sila: float = clampf(pow(float(f.kg), 0.33) * 0.5, 0.25, 1.3)
		for i in mini(int(f.n), 5):
			if randf() > 0.30 + 0.45 * float(f.s): continue
			var hh: float = float(f.h) + (1.0 - float(f.s)) * d * 0.035 + randfn(0, 1) * minf(float(f.h) * 0.12, 2.0) * float(int(f.n) > 1)
			var y := int(clampf(hh, 0.6, hl - 0.2) / d * SY)
			for k in 1 + int(sila * 1.6):
				if y + k < SY: _im.fill_rect(Rect2i(SX - 2, clampi(y + k, 0, SY - 1), 2, 1), Color(1.0, 0.75, 0.15).lerp(Color(1.0, 0.25, 0.08), sila * 0.6))
	if nastraha >= 0.0: _im.fill_rect(Rect2i(SX - 2, clampi(int(nastraha / d * SY), 0, SY - 1), 2, 1), Color(0.95, 0.98, 1.0))
	son.update(_im)
	_hist = ryby
	if u < 2: return

# ---------- kreslení ----------
func _tx(p: Vector2, s: String, size: int, col: Color, al := 0, w := 500) -> float:
	if s == "": return 0.0
	var k := size * 1000 + w
	if not _lines.has(k): _lines[k] = {}
	var d: Dictionary = _lines[k]
	var l: TextLine = d.get(s)
	if l == null:
		if d.size() > 120: d.clear()
		l = TextLine.new()
		l.add_string(s, Style.font(w), size)
		d[s] = l
	var wd := l.get_line_width()
	var o := p + Vector2(0.0 if al == 0 else (-wd * 0.5 if al == 1 else -wd), -l.get_line_ascent())
	l.draw_outline(get_canvas_item(), o + Vector2(0, 1), 8, Color(0.02, 0.04, 0.06, col.a * 0.62))
	l.draw(get_canvas_item(), o, col)
	return wd

func _bar(p: Vector2, sz: Vector2, f: float, col: Color) -> void:
	draw_rect(Rect2(p, sz), Color(0, 0, 0, 0.42))
	draw_rect(Rect2(p, Vector2(sz.x * clampf(f, 0.0, 1.0), sz.y)), col)

static func m1(x: float) -> String: return ("%.1f" % x).replace(".", ",")

func _draw() -> void:
	if warm:
		var al := "AÁBCČDĎEÉĚFGHIÍJKLMNŇOÓPQRŘSŠTŤUÚŮVWXYÝZŽaábcčdďeéěfghiíjklmnňoópqrřsštťuúůvwxyýzž0123456789 .,:;!?%+-–×°/()·‹›[]"
		for q: Array in [[24, 500], [26, 500], [28, 500], [30, 500], [32, 500], [36, 500], [36, 600], [44, 600], [48, 600], [60, 600], [72, 600]]: _tx(Vector2(20, 300), al, q[0], Style.INK, 0, q[1])
		draw_texture_rect(son, Rect2(0, 0, 80, 60), false)
		_lines.clear()
		return
	if not r.active or r.seat.hud.hidden_: return
	var S := size
	var C := S * 0.5
	_vlevo(S)
	if r.stav not in ["ulovek", "breh"]: _echolot(S)
	match r.stav:
		"jizda": _jizda(S, C)
		"breh": _breh(S, C)
		"prut": _sestava(S)
		"naprah": _naprah(S, C)
		"voda", "zaber", "let": _voda(S, C)
		"boj": _boj(S, C)
		"ulovek": if r._od == "" and r._t > 0.55: _ulovek(S, C)
	if _zab > 0.0 and r.stav == "zaber":
		var a := 0.75 + 0.25 * sin(_t * 26.0)
		_tx(Vector2(C.x, S.y * 0.36), "ZÁBĚR", 72, Color(Style.ACC, a), 1, 600)
		_tx(Vector2(C.x, S.y * 0.36 + 44), "%s  nebo páka k sobě: zásek" % Game.glyph("missile"), 30, Style.INK, 1)
	var y := S.y * 0.20
	for m in _msgs:
		_tx(Vector2(C.x, y), m.m, 34, Color(m.c, clampf(m.t * 2.0, 0.0, 1.0)), 1)
		y += 42.0
	if _nap_t > 0.0: _tx(Vector2(C.x, S.y * 0.30), _nap, 36, Color(Style.ACC, clampf(_nap_t * 4.0, 0.0, 1.0)), 1, 600)
	if _dopis_t > 0.0 and r.stav == "breh": _karta_dopisu(S, C)
	_pomoc(S, C)

func _vlevo(S: Vector2) -> void:
	var s := Vybava.st()
	var u := Vybava.uroven()
	_tx(Vector2(60, 84), str(r.jesk.tady.get("jm", "")) if r.jesk.uvnitr else str(r.pod.get("voda", "")), 44, Style.INK, 0, 600)
	_tx(Vector2(60, 122), "%s   ·   %s" % [["Šero, ryby jsou nejaktivnější", "Den", "Noc"][r.lov.doba], "%d °C" % int(r.w.weather.get("teplota", 14)) if r.w.weather.has("teplota") else str(Missions.WX.get(r.sim.cfg.get("weather", ""), ""))], 26, Style.HUD2)
	var a := Vybava.potreba(u)
	var b := Vybava.potreba(u + 1)
	_tx(Vector2(60, 168), "%s   ·   úroveň %d" % [Vybava.titul(u), u], 26, Style.INK)
	_ur = lerpf(_ur, float(int(s.xp) - a) / maxf(b - a, 1.0), 0.08)
	_bar(Vector2(60, 180), Vector2(300, 7), _ur, Style.GRN)

func _echolot(S: Vector2) -> void:
	var k := 2.2
	var R := Rect2(S.x - 60 - SX * k, 60, SX * k, SY * k)
	draw_rect(R.grow(6), Color(0.02, 0.03, 0.04, 0.8))
	draw_texture_rect(son, R, false)
	for i in range(1, 4):
		var y := R.position.y + R.size.y * i / 4.0
		draw_line(Vector2(R.position.x, y), Vector2(R.end.x, y), Color(1, 1, 1, 0.10), 1.0)
		_tx(Vector2(R.position.x + 6, y - 4), m1(_dosah * i / 4.0) if _dosah < 10.0 else "%d" % int(_dosah * i / 4.0), 21, Color(Style.INK, 0.65))
	_tx(Vector2(R.end.x - 12, R.position.y + 46), "%s m" % m1(_hl), 44, Style.INK, 2, 600)
	var u := int(Vybava.st().clun.sonar)
	var t := "Echolot"
	if u >= 1: t = "Dno: " + str(Dno.DRUHY.get(_pov, _pov))
	_tx(Vector2(R.position.x, R.end.y + 34), t, 26, Style.HUD2)
	if u >= 2 and not _hist.is_empty():
		var jm: Array[String] = []
		for f: Dictionary in _hist:
			var n: String = Ryby.DB[f.d].n
			if not n in jm: jm.append(n)
			if jm.size() >= 2: break
		_tx(Vector2(R.end.x, R.end.y + 34), ", ".join(jm), 24, Style.INK, 2)
	# směr a vzdálenost k letounu
	var d := r.a.global_position - r.clun.global_position
	d.y = 0.0
	if d.length() > 9.5:
		var q := wrapf(atan2(d.x, -d.z) - r.yaw, -PI, PI)
		var c := Vector2(R.position.x + 16, R.end.y + 66)
		var f := Vector2(sin(q), -cos(q))
		var n := Vector2(-f.y, f.x)
		draw_colored_polygon(PackedVector2Array([c + f * 14, c - f * 10 + n * 9, c - f * 5, c - f * 10 - n * 9]), Style.ACC)
		_tx(Vector2(R.position.x + 42, R.end.y + 74), "Letoun  %s" % r._m(d.length()), 26, Style.INK)

func _sestava(S: Vector2) -> void:
	var s := Vybava.st()
	var na := Vybava.nastraha()
	var y := S.y - 212.0
	draw_rect(Rect2(40, y - 50, 560, 162), Color(0.02, 0.03, 0.04, 0.55))
	_tx(Vector2(60, y - 8), "%s" % na.n, 44, Style.INK, 0, 600)
	var t := Vybava.techniky()
	_tx(Vector2(60, y + 30), Vybava.TECH[s.technika][0] + ("   (%s: změna)" % ("LB" if Game.using_pad else "Q") if t.size() > 1 else ""), 28, Style.ACC)
	if s.technika == "plavana": _tx(Vector2(60, y + 64), "Hloubka pod splávkem  %s m" % ("%.2f" % float(s.hloubka)).replace(".", ","), 26, Style.INK)
	else: _tx(Vector2(60, y + 64), "Brzda  %d %%   ·   %s kg" % [int(round(float(s.brzda) * 100.0)), m1(float(s.brzda) * float(s.brzda) * float(Vybava.navijak().brzda))], 26, Style.INK)
	_tx(Vector2(60, y + 96), "%s   ·   %s" % [Vybava.prut().n, Vybava.vlasec().n], 24, Style.HUD2)

func _naprah(S: Vector2, C: Vector2) -> void:
	_sestava(S)
	var c := Vector2(C.x, S.y * 0.70)
	var R := 120.0
	var a0 := PI * 0.80
	var a1 := PI * 2.20
	draw_arc(c, R, a0, a1, 64, Color(0, 0, 0, 0.5), 20.0, true)
	draw_arc(c, R, lerpf(a0, a1, 0.85), a1, 20, Color(Style.GRN, 0.75), 20.0, true)
	draw_arc(c, R, a0, lerpf(a0, a1, maxf(r.naprah, 0.01)), 64, Style.ACC if r.naprah < 0.85 else Style.INK, 12.0, true)
	_tx(c + Vector2(0, 14), "%d %%" % int(r.naprah * 100.0), 48, Style.INK, 1, 600)
	_tx(c + Vector2(0, 50), "Švih", 26, Style.HUD2, 1)

## Sloupec hloubky: hladina nahoře, dno dole, značka je nástraha
func _hloubka(p: Vector2, H: float) -> void:
	draw_rect(Rect2(p, Vector2(14, H)), Color(0.02, 0.05, 0.08, 0.7))
	var y := clampf(r.h / maxf(r.hd, 0.3), 0.0, 1.0) * H
	draw_rect(Rect2(p, Vector2(14, y)), Color(0.35, 0.62, 0.80, 0.55))
	draw_rect(Rect2(p + Vector2(-3, H - 5), Vector2(20, 5)), Color(0.72, 0.52, 0.28))
	draw_colored_polygon(PackedVector2Array([p + Vector2(16, y), p + Vector2(32, y - 9), p + Vector2(32, y + 9)]), Style.ACC)
	_tx(p + Vector2(40, y + 9), "%s m" % m1(r.h), 30, Style.INK, 0, 600)
	if y < H - 40.0: _tx(p + Vector2(26, H + 2), "dno %s m" % m1(r.hd), 24, Style.HUD2)

func _voda(S: Vector2, C: Vector2) -> void:
	var s := Vybava.st()
	if r.stav != "let":
		_hloubka(Vector2(S.x - 220, S.y * 0.40), S.y * 0.30)
	var y := S.y - 150.0
	_tx(Vector2(60, y - 38), "%s   ·   %s" % [Vybava.nastraha().n, Vybava.TECH[s.technika][0]], 30, Style.INK)
	_tx(Vector2(60, y), "Vlasec  %s m" % m1(r.L), 28, Style.INK)
	if s.technika in ["privlac", "muska", "vertikal"] and r.stav != "let":
		# rychlost vedení a rozsah, který rybám v téhle vodě vyhovuje
		var p := Vector2(60, y + 26)
		var W := 300.0
		draw_rect(Rect2(p, Vector2(W, 10)), Color(0, 0, 0, 0.42))
		var x := clampf(r.vedeni / 2.0, 0.0, 1.0) * W
		draw_rect(Rect2(p + Vector2(W * 0.2, 0), Vector2(W * 0.42, 10)), Color(Style.GRN, 0.35))
		draw_rect(Rect2(p + Vector2(x - 3, -5), Vector2(6, 20)), Style.INK)
		_tx(p + Vector2(W + 16, 13), "Vedení", 24, Style.HUD2)

func _boj(S: Vector2, C: Vector2) -> void:
	var b := r.boj
	if b == null: return
	var mx := Vybava.nosnost()
	var c := Vector2(C.x, S.y * 0.80)
	var R := 150.0
	var a0 := PI * 1.10
	var a1 := PI * 1.90
	var f := clampf(_T / mx, 0.0, 1.05)
	draw_arc(c, R, a0, a1, 64, Color(0, 0, 0, 0.5), 24.0, true)
	draw_arc(c, R, lerpf(a0, a1, 0.80), a1, 20, Color(Style.RED, 0.40), 24.0, true)
	var col := Style.GRN if f < 0.55 else (Style.ACC if f < 0.80 else Style.RED)
	draw_arc(c, R, a0, lerpf(a0, a1, clampf(f, 0.01, 1.0)), 64, col, 16.0, true)
	# ryska brzdy
	var bz := clampf(b.konec_brzdy() / mx, 0.0, 1.0)
	var q := Vector2.from_angle(lerpf(a0, a1, bz))
	draw_line(c + q * (R - 18), c + q * (R + 20), Style.INK, 4.0, true)
	_tx(c + q * (R + 44) + Vector2(0, 8), "brzda", 22, Style.HUD2, 1)
	_tx(c + Vector2(0, -62), "%s kg" % m1(_T), 48, Style.INK, 1, 600)
	_tx(c + Vector2(0, -28), "tah na vlasci", 24, Style.HUD2, 1)
	if b.protaceni > 0.15: _tx(c + Vector2(0, 6), "Vlasec se odvíjí", 26, Style.ACC, 1)
	elif b.poskoz > 0.35: _tx(c + Vector2(0, 6), "Vlasec je namáhaný", 26, Style.RED, 1)
	# vlevo: délka vlasce a síla ryby
	var y := S.y - 176.0
	_tx(Vector2(60, y), "%s m" % m1(b.L), 48, Style.INK, 0, 600)
	_tx(Vector2(60, y + 30), "vlasec, na cívce %d m" % int(maxf(float(Vybava.navijak().m) - b.L, 0.0)), 24, Style.HUD2)
	_tx(Vector2(60, y + 72), "SÍLA RYBY", 24, Style.HUD2)
	_bar(Vector2(200, y + 57), Vector2(240, 12), b.stam, Style.INK if b.stam > 0.3 else Style.GRN)
	_tx(Vector2(60, y + 104), "HÁČEK", 24, Style.HUD2)
	_bar(Vector2(200, y + 89), Vector2(240, 12), b.hak, Style.RED if b.hak < 0.35 else Style.INK)
	_hloubka(Vector2(S.x - 220, S.y * 0.40), S.y * 0.30)
	# kterým směrem ryba táhne a kam klopit prut
	if b.skok <= 0.0 and not b.uvizla:
		var pravo := Vector3(cos(r.yaw), 0, sin(r.yaw))
		var s := pravo.dot(b.v)
		if absf(s) > 0.35:
			var k := signf(s)
			var o := Vector2(C.x + k * 250.0, S.y * 0.80 - 90.0)
			for i in 3:
				var z := o + Vector2(k * (i * 18.0 + fmod(_t * 26.0, 18.0)), 0)
				draw_polyline(PackedVector2Array([z + Vector2(-k * 9, -13), z, z + Vector2(-k * 9, 13)]), Color(Style.INK, 0.75 - i * 0.2), 4.0, true)
			_tx(o + Vector2(k * 24.0, 44), "ryba táhne", 24, Style.HUD2, 1)

func _jizda(S: Vector2, _C: Vector2) -> void:
	var v := absf(r.clun.rychlost())
	_tx(Vector2(60, S.y - 118), "%d" % int(round(v * 3.6)), 60, Style.INK, 0, 600)
	_tx(Vector2(60 + 74, S.y - 118), "km/h", 26, Style.HUD2)
	_tx(Vector2(60, S.y - 82), "Kotva spuštěná" if r.clun.kotva else Clun.MOTORY[clampi(int(Vybava.st().clun.motor), 0, 2)].n, 26, Style.HUD2)
	if r.vlaci:
		_tx(Vector2(60, S.y - 222), "Vláčení: %s" % Vybava.nastraha().n, 30, Style.ACC)
		var k := v * 3.6
		_tx(Vector2(60, S.y - 186), "Za člunem %d m   ·   %s" % [int(r.L), "rychlost vyhovuje" if k > 3.5 and k < 14.0 else ("příliš pomalu" if k <= 3.5 else "příliš rychle")], 26, Style.INK)
		_hloubka(Vector2(S.x - 220, S.y * 0.40), S.y * 0.30)
	elif not r.u_brehu and r.pristav.is_finite():
		var d := r.pristav - r.clun.global_position
		_smer(S, d, "Přístupný břeh  %s" % r._m(Vector2(d.x, d.z).length()))

## Šipka vpravo nahoře ukazuje, na kterou stranu cíl leží
func _smer(S: Vector2, d: Vector3, t: String, i := 0) -> void:
	var u := wrapf(atan2(d.x, -d.z) - r.yaw, -PI, PI)
	var o := Vector2(S.x - 130 - 215 * i, 120)
	var f := Vector2(sin(u), -cos(u))
	draw_colored_polygon(PackedVector2Array([o + f * 26.0, o - f * 14.0 + f.orthogonal() * 15.0, o - f * 6.0, o - f * 14.0 - f.orthogonal() * 15.0]), Color(Style.INK, 0.92))
	_tx(o + Vector2(0, 62), t, 28, Style.INK, 1)

## Pobyt na břehu: dech a cesta zpět ke člunu
func _breh(S: Vector2, C: Vector2) -> void:
	var c := r.chodec
	_potreby(S, C)
	_lov(S, C)
	if c.unava > 0.03: _bar(Vector2(C.x - 130, S.y - 92), Vector2(260, 7), 1.0 - c.unava, Style.ACC if c.unava > 0.8 else Style.INK)
	var z := r.zver.sef()
	if not z.is_empty():
		_tx(Vector2(C.x, 62), z.q.n, 32, Style.INK, 1, 600)
		_bar(Vector2(C.x - 260, 78), Vector2(520, 12), z.hp / z.q.hp, Style.ACC)
	if r.jesk.uvnitr:
		_smer(S, r.jesk.smer_ven(c.p), "Východ  %s" % r._m(r.jesk.k_vychodu(c.p)))
		return
	var i := 0
	if r.od_clunu() >= 6.0:
		_smer(S, r.clun.global_position - c.p, "Člun  %s" % r._m(r.od_clunu()))
		i += 1
	if r.jesk.blizko_m < 900.0 and r.jesk.blizko_m > 4.0:
		_smer(S, Vector3(float(r.jesk.blizko.x) - c.p.x, 0, float(r.jesk.blizko.z) - c.p.z), "Jeskyně  %s" % r._m(r.jesk.blizko_m), i)
		i += 1
	var u := r.uda.ukazatel()
	if u.is_empty():
		u = r.taj.poklad()
		if not u.is_empty(): u.n = "Poklad"
	if not u.is_empty():
		_smer(S, Vector3(u.v.x, 0, u.v.y), "%s  %s" % [u.n, r._m(u.d)], i)
		i += 1
	if Pobyt.nastroj("kompas"):
		var k := r.taj.nejblizsi()
		if not k.is_empty() and k.n != "jeskyně": _smer(S, Vector3(k.v.x, 0, k.v.y), "Kompas  %s" % r._m(k.d), i)

## Lov: pozornost zvěře, směr větru a zranění
func _lov(S: Vector2, C: Vector2) -> void:
	if rana > 0.0:
		for i in 6: draw_rect(Rect2(Vector2.ZERO, S).grow(-i * 22.0), Color(0.62, 0.05, 0.03, 0.34 * rana * (1.0 - i / 6.0)), false, 24.0)
	var q := r.zver.pozornost()
	if q >= 0.0:
		_tx(Vector2(C.x, 62), "Zvěř je v klidu" if q < 0.35 else ("Zvěř zpozorněla" if q < 1.0 else "Zvěř prchá"), 26, Color(Style.INK, 0.85), 1)
		_bar(Vector2(C.x - 90, 74), Vector2(180, 6), q, Style.INK if q < 0.35 else Style.ACC)
	if (r.tabor.ruka != "luk" and q < 0.0) or r.jesk.uvnitr: return
	var v := r.zver.vitr()
	var u := wrapf(atan2(v.x, -v.y) - r.yaw, -PI, PI)
	var o := Vector2(S.x - 110, 262)
	var f := Vector2(sin(u), -cos(u))
	draw_line(o - f * 22.0, o + f * 14.0, Color(Style.INK, 0.85), 4.0, true)
	draw_colored_polygon(PackedVector2Array([o + f * 26.0, o + f * 8.0 + f.orthogonal() * 10.0, o + f * 8.0 - f.orthogonal() * 10.0]), Color(Style.INK, 0.85))
	_tx(o + Vector2(0, 56), "Vítr", 26, Color(Style.INK, 0.85), 1)

const BARVY := {zdravi = Color(0.86, 0.34, 0.28), sytost = Color(0.90, 0.66, 0.26), voda = Color(0.36, 0.68, 0.94), teplo = Color(0.95, 0.48, 0.18), sila = Color(0.62, 0.80, 0.46)}
func _potreby(S: Vector2, C: Vector2) -> void:
	var s := Pobyt.st()
	var t := r.tabor
	var y := S.y - 96.0 - 5 * 34.0
	for k: String in Pobyt.POTREBY:
		var f := float(s[k]) / 100.0
		var a := 0.95 if f > 0.25 else 0.55 + 0.45 * sin(_t * 5.0)
		_tx(Vector2(60, y + 8), Pobyt.POTREBY[k], 24, Color(Style.INK, 0.92))
		_bar(Vector2(170, y - 3), Vector2(190, 8), f, Color(BARVY[k], a))
		y += 34.0
	var stav: Array[String] = ["%d °C" % int(round(t.teplota()))]
	if t.mokro > 0.15: stav.append("promočený oděv" if t.mokro > 0.6 else "vlhký oděv")
	if t.u_ohne > 0.3: stav.append("u ohně")
	elif t.kryt > 0.5: stav.append("pod střechou")
	_tx(Vector2(60, S.y - 96.0 - 5 * 34.0 - 30.0), "   ·   ".join(stav), 24, Color(Style.INK, 0.85))
	# nářadí v ruce
	if t.ruka != "":
		var q := Pobyt.jmeno_nastroje(t.ruka)
		if t.ruka == "luk":
			var si := Pobyt.sipy()
			q += "   ·   %s %d" % [Pobyt.nazev(si).to_lower(), Pobyt.mam(si)] if si != "" else "   ·   bez šípů"
		elif t.ruka == "pochoden": q += "   ·   %d s" % int(t._pochoden)
		_tx(Vector2(S.x - 60, S.y - 90), q, 30, Style.INK, 2)
	# zaměřovač a věc před rukama
	if t.ruka == "luk" and t.tetiva > 0.0:
		var g := lerpf(26.0, 9.0, t.tetiva)
		for u in 4: draw_line(C + Vector2.from_angle(u * PI * 0.5) * g, C + Vector2.from_angle(u * PI * 0.5) * (g + 9.0), Color(Style.INK, 0.9), 2.0)
	else: draw_circle(C, 2.6, Color(Style.INK, 0.55))
	if t.stavim != "":
		_tx(Vector2(C.x, S.y * 0.62), "%s: vybrat místo" % Pobyt.nazev(t.stavim), 34, Style.INK, 1, 600)
		_tx(Vector2(C.x, S.y * 0.62 + 40), "%s  Postavit        %s  Zrušit" % [Game.glyph("missile"), Game.glyph("flare")] if t._duch_ok else "Je potřeba rovné místo bez stromů a vody", 28, Style.INK if t._duch_ok else Style.ACC, 1)
	elif not t.cil.is_empty():
		var kl: String = "" if t.cil.get("akce", "x") == "" else Game.glyph("target") + "   "
		_tx(Vector2(C.x, S.y * 0.60), kl + t.cil.text, 32, Style.INK if t.cil.get("ok", true) else Style.DIM, 1)

func _priprav() -> void:
	var u := r.ulovek
	var z: Dictionary = u.zapis
	_karta = []
	if u.legenda != "": _karta.append(["Výjimečná ryba: %s" % Ryby.legenda(u.legenda).get("n", ""), Style.ACC])
	if z.novy: _karta.append(["Nový druh v atlasu", Style.GRN])
	elif z.rekord: _karta.append(["Osobní rekord", Style.GRN])
	_karta.append(["+%d zkušeností" % z.xp, Style.INK])
	for q: Dictionary in z.ukoly: _karta.append(["Úkol splněn: %s   +%s kreditů" % [q.n, Style.num(q.kr)], Style.GRN])
	if int(z.uroven) > int(z.uroven0): _karta.append(["Úroveň %d:  %s" % [z.uroven, Vybava.titul(z.uroven)], Style.ACC])

func _ulovek(S: Vector2, _C: Vector2) -> void:
	var u := r.ulovek
	var d: Dictionary = Ryby.DB[u.druh]
	var x := S.x - 700.0
	var y := 90.0
	var H := 330.0 + _karta.size() * 38.0
	draw_rect(Rect2(x - 40, y - 30, 680, H), Color(0.02, 0.03, 0.04, 0.72))
	draw_rect(Rect2(x - 40, y - 30, 5, H), Style.ACC)
	_tx(Vector2(x, y + 40), d.n, 60, Style.INK, 0, 600)
	_tx(Vector2(x, y + 122), Ryby.kg_text(u.kg), 72, Style.ACC, 0, 600)
	_tx(Vector2(x + 330, y + 122), "%d cm" % int(round(u.cm)), 48, Style.INK, 0, 600)
	_tx(Vector2(x, y + 166), "Velikost: %s   ·   souboj %s" % [Ryby.TRIDY[Ryby.trida(u.druh, u.kg)], Style.time(u.cas).split(".")[0]], 28, Style.INK)
	_tx(Vector2(x, y + 202), "%s   ·   %s, hloubka %s m" % [u.voda, Vybava.NASTRAHY[u.nastraha].n, m1(u.hloubka)], 26, Style.HUD2)
	var k := y + 252.0
	for l: Array in _karta:
		_tx(Vector2(x, k), l[0], 30, l[1])
		k += 38.0

func _pomoc(S: Vector2, C: Vector2) -> void:
	var g := func(a: String) -> String: return Game.glyph(a)
	var pad: bool = Game.using_pad
	var lb := "LB" if pad else "Q"
	var rb := "RB" if pad else "E"
	var kr := "kříž nahoru / dolů" if pad else "R / V"
	var l: Array = []
	var s := Vybava.st()
	match r.stav:
		"jizda":
			l = [[g.call("fire"), "Plyn"], [g.call("boost"), "Zpět"]]
			if r.vlaci: l += [[g.call("missile"), "Stáhnout nástrahu"], [rb, "Nástraha"], [kr, "Délka vlasce"]]
			elif r.u_brehu: l += [[g.call("missile"), "Vystoupit na břeh"], [g.call("flare"), "Vzít prut"], [g.call("target"), "Výbava"]]
			else: l += [[g.call("missile"), "Vzít prut"], [rb, "Vláčení"], [g.call("target"), "Výbava"]]
			if r.u_letadla(): l.append([g.call("smoke"), "Do letounu"])
		"breh":
			if r.tabor.stavim != "": l = []
			else: l = [["stisk levé páčky" if pad else "X", "Běh"], [g.call("missile"), "Skok"], [g.call("flare"), "Vstát" if r.chodec.drep else "Podřep"], [g.call("smoke"), "Batoh a výroba"], [lb + " " + rb, "Nářadí"], ["kříž nahoru" if pad else "R", "Jíst"], ["kříž dolů" if pad else "V", "Ošetřit"]]
			if r.tabor.ruka in ["sekera", "nuz", "ostep", "krumpac", "lopata"]: l.append([g.call("fire"), {sekera = "Seknout", krumpac = "Kopnout", lopata = "Kopat"}.get(r.tabor.ruka, "Bodnout")])
			elif r.tabor.ruka == "luk": l.append([g.call("fire"), "Držet: napnout, pustit: výstřel"])
		"prut":
			l = [[g.call("fire"), "Spustit nástrahu" if s.technika == "vertikal" else "Nápřah, pustit = hod"], [rb, "Nástraha"], [g.call("target"), "Výbava"], [kr, "Hloubka" if s.technika == "plavana" else "Brzda"], [g.call("flare"), "Ke kormidlu"]]
			if r.u_letadla(): l.append([g.call("smoke"), "Do letounu"])
		"naprah": l = [["Pustit " + g.call("fire"), "Hod"], [g.call("flare"), "Zrušit"]]
		"let": l = [[g.call("fire"), "Přibrzdit let"]]
		"voda", "zaber":
			l = [[g.call("fire"), "Navíjet"]]
			l.append([g.call("boost"), "Spouštět" if s.technika == "vertikal" else "Povolit vlasec"])
			l.append(["levá páčka" if pad else "šipky", "Zdvih prutu"])
			l.append([g.call("missile"), "Zásek"])
			if s.technika != "plavana": l.append([kr, "Brzda"])
			l.append([g.call("flare"), "Vytáhnout"])
		"boj": l = [[g.call("fire"), "Navíjet"], [g.call("boost"), "Povolit"], ["levá páčka" if pad else "šipky", "Prut proti rybě"], [kr, "Brzda"]]
		"ulovek" when r._od == "" and r._t > 0.55:
			l = [[g.call("missile"), "Pustit   +%d zkušeností" % int(Ryby.zkus(r.ulovek.druh, r.ulovek.kg) * 0.6)]]
			if int(Ryby.DB[r.ulovek.druh].c) > 0: l += [[g.call("target"), "Prodat   +%s kreditů" % Style.num(Vybava.cena(r.ulovek.druh, r.ulovek.kg))], [g.call("smoke"), "Do batohu   %d× syrová ryba" % Pobyt.porce(r.ulovek.kg)]]
	var t := ""
	for q: Array in l: t += ("" if t == "" else "        ") + "[%s]  %s" % q
	var vel := 26 if t.length() < 150 else 24
	draw_rect(Rect2(0, S.y - 56, S.x, 56), Color(0.02, 0.03, 0.04, 0.5))
	_tx(Vector2(C.x, S.y - 19), t, vel, Color(Style.INK, 0.9), 1)
