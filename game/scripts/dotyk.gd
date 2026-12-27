class_name Dotyk
extends CanvasLayer
## Dotykové ovládání pro mobil a tablet: páčka vznikne pod palcem v levé půlce, vpravo je pět tlačítek.
## Tlačítka spouštějí stejné akce jako ovladač. Palec smí přejet z dřepu na skok a dřep zůstane stisknutý: tak se skáče ze skluzu.
const SLOVA := {"skok": "Skok", "drep": "Dřep", "stetec": "Štětec", "pouzit": "Ruka", "paleta": "Barvy", "napoveda": "Rada", "pauza": "Pauza"}
const BARVY := {"skok": Color("6cc24a"), "drep": Color("4aa3df"), "stetec": Color("f29a2e"), "pouzit": Color("e2609a"), "paleta": Color("a374d5"), "napoveda": Color("ffd24a"), "pauza": Color("fff3d6")}
## Co se právě drží, pro hráče se zařízením "dotyk" (hraje spolu s někým na ovladači).
static var drzene := {}
static var smer := Vector2.ZERO
var L: Level
var _pl := Control.new()
var _t := {}               # tlačítko → [střed, poloměr]
var _prst := {}            # prst → {"a": tlačítka} nebo {"p": střed páčky}
var _pk := Vector2.ZERO    # výchylka páčky
var _k := 1.0
var _videt := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; layer = 6; Ui.full(_pl); _pl.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_pl); _pl.draw.connect(_kresli); _pl.resized.connect(_rozmisti); _rozmisti()
## Velikost podle skutečného displeje: hlavní tlačítko má v průměru asi 15 mm, na velkém tabletu i na malém telefonu.
func _rozmisti() -> void:
	var s := _pl.size; if s.x < 10.0: s = Vector2(1920, 1200)
	var mm := float(Game.args.get("dpi", str(DisplayServer.screen_get_dpi()))) / 25.4 * s.y / maxf(1.0, DisplayServer.window_get_size().y); var r := clampf(mm * 7.5, 82.0, 132.0); _k = r / 110.0
	var o := okraj(); var x := s.x - o.y - r * 1.55; var y := s.y - r * 1.45
	_t = {"skok": [Vector2(x, y), r], "drep": [Vector2(x - r * 2.15, y + r * .25), r * .86], "stetec": [Vector2(x + r * .25, y - r * 2.1), r * .86], "pouzit": [Vector2(x - r * 1.75, y - r * 1.72), r * .86], "paleta": [Vector2(x - r * .35, y - r * 3.85), r * .66],
		"pauza": [Vector2(s.x - o.y - 70 * _k, 76 * _k), 50 * _k], "napoveda": [Vector2(s.x - o.y - 200 * _k, 76 * _k), 50 * _k]}
## Výřez a zaoblené rohy displeje: kolik místa vynechat vlevo a vpravo (v jednotkách rozhraní).
func vlevo_od_pauzy() -> float: return okraj().y + 275.0 * _k
static func okraj() -> Vector2:
	if not OS.has_feature("mobile"): return Vector2.ONE * float(Game.args.get("okraj", "0"))
	var w := Vector2(DisplayServer.window_get_size()); var a := DisplayServer.get_display_safe_area(); var k := 1200.0 / maxf(1.0, w.y); return Vector2(clampf(a.position.x * k, 0, 160), clampf((w.x - a.end.x) * k, 0, 160))
func _hraje() -> bool: return is_instance_valid(L) and L.ready_ and not L.finished and not get_tree().paused
func _ma(a: String) -> bool: return a in ["pauza"] or not L.talking and (a != "paleta" or L.ma_paletu())
func _co(p: Vector2) -> String:
	var b := ""; var bd := 1e9
	for a in _t: if _ma(a): var d: float = p.distance_to(_t[a][0]) - _t[a][1] * 1.18; if d < 0.0 and d < bd: bd = d; b = a
	return b
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if not e.pressed: _pust(e.index); return
		if not _hraje(): return
		if not L.talking and L.hud.pa.dotyk(e.position): return
		var a := _co(e.position); _uklid()
		if a != "":
			_prst[e.index] = {"a": [a]}; _stisk(a, true)
			if a != "pauza": Game.rumble(.0, .3, .02)
		elif L.talking: Game.tuk("skok")
		elif e.position.x < _pl.size.x * .5: _prst[e.index] = {"p": e.position}; _pk = Vector2.ZERO
	elif e is InputEventScreenDrag and _prst.has(e.index):
		var q: Dictionary = _prst[e.index]
		if q.has("p"):
			var R := 105.0 * _k; var v: Vector2 = e.position - q.p; if v.length() > R * 1.5: q.p = e.position - v.limit_length(R * 1.5)      # páčka jde za palcem
			_pk = v.limit_length(R) / R
		else:
			var a := _co(e.position)
			if a != "" and not a in q.a and a in ["skok", "drep", "stetec", "pouzit"]:
				for b in q.a.duplicate(): if not (b == "drep" and a == "skok"): _stisk(b, false); q.a.erase(b)
				q.a.append(a); _stisk(a, true)
func _uklid() -> void: if not _hraje() or L.talking: _vse()
func _pust(i: int) -> void:
	var q: Dictionary = _prst.get(i, {}); _prst.erase(i)
	if q.has("p"): _pk = Vector2.ZERO
	for a in q.get("a", []): _stisk(a, false)
func _vse() -> void: for i in _prst.keys(): _pust(i)
func _stisk(a: String, je: bool) -> void:
	drzene[a] = je
	if je: Input.action_press(a)
	else: Input.action_release(a)
func _osa(a: String, v: float) -> void:
	if v > .01: Input.action_press(a, v)
	elif Input.is_action_pressed(a) and _byl: Input.action_release(a)
var _byl := false
func _process(dt: float) -> void:
	var h := _hraje(); if not h and not _prst.is_empty(): _vse()
	var v := _pk; if v.length() < .16: v = Vector2.ZERO
	smer = v; if v != Vector2.ZERO or _byl: _osa("vlevo", -v.x); _osa("vpravo", v.x); _osa("nahoru", -v.y); _osa("dolu", v.y)
	_byl = v != Vector2.ZERO; _videt = move_toward(_videt, 1.0 if h and not Game.pad else 0.0, dt * 6.0); _pl.visible = _videt > .01; _pl.modulate.a = _videt; if _pl.visible: _pl.queue_redraw()
func _exit_tree() -> void: _vse(); smer = Vector2.ZERO; for a in ["vlevo", "vpravo", "nahoru", "dolu"]: Input.action_release(a)
# --- kreslení
func _kresli() -> void:
	if not is_instance_valid(L) or L.player == null: return
	if not L.talking:
		var c := Vector2(okraj().x + 260.0 * _k, _pl.size.y - 230.0 * _k); var a := .45
		for q in _prst.values(): if q.has("p"): c = q.p; a = .9
		_pl.draw_circle(c, 118 * _k, Color(1, .97, .88, .22 * a + .06)); _pl.draw_arc(c, 118 * _k, 0, TAU, 56, Color(Ui.INK, .55 * a), 5.0 * _k, true); var p := c + _pk * 74.0 * _k; _pl.draw_circle(p, 58 * _k, Color(Ui.INK, .5 * a)); _pl.draw_circle(p, 52 * _k, Color(1, .97, .88, .92 * a))
	var ruka: bool = L.hud.nabidka()
	for a in _t:
		if not _ma(a): continue
		var q: Vector2 = _t[a][0]; var r: float = _t[a][1]; var d: bool = drzene.get(a, false); var c: Color = BARVY[a]; var j := 1.0
		if a == "pouzit" and not ruka: j = .45
		if a == "pouzit" and ruka and not d: r *= 1.04 + sin(L.time * 7.0) * .04
		if d: r *= .92; c = c.darkened(.18)
		_pl.draw_circle(q + Vector2(0, 7 * _k), r, Color(Ui.INK, .35 * j)); _pl.draw_circle(q, r, Color(Ui.INK, .9 * j)); _pl.draw_circle(q, r - 6 * _k, Color(c, .92 * j)); _znak(a, q - Vector2(0, r * .14 if r > 60 * _k else 0.0), r * .52, j)
		if r > 60 * _k: var f := Ui.font(); var s := int(r * .30); var w := f.get_string_size(SLOVA[a], HORIZONTAL_ALIGNMENT_LEFT, -1, s).x; _pl.draw_string(f, q + Vector2(-w * .5, r * .70), SLOVA[a], HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(Ui.INK, j))
func _znak(a: String, q: Vector2, s: float, j: float) -> void:
	var i := Color(Ui.INK, j); var b := Color(1, .98, .92, j); var w := maxf(4.0, s * .22)
	match a:
		"skok", "drep":
			var o := -1.0 if a == "skok" else 1.0; for k in [[w * 1.9, i], [w, b]]: _pl.draw_polyline(PackedVector2Array([q + Vector2(-s * .62, -o * s * .05), q + Vector2(0, o * s * .58), q + Vector2(s * .62, -o * s * .05)]), k[1], k[0], true); _pl.draw_line(q + Vector2(0, -o * s * .62), q + Vector2(0, o * s * .5), k[1], k[0], true)
		"stetec": _pl.draw_texture_rect(_ob("stetec"), Rect2(q - Vector2.ONE * s, Vector2.ONE * s * 2.0), false, Color(1, 1, 1, j))
		"pouzit": _pl.draw_texture_rect(_ob("rukavice"), Rect2(q - Vector2.ONE * s, Vector2.ONE * s * 2.0), false, Color(1, 1, 1, j))
		"paleta": for k in 3: var p := q + Vector2.from_angle(-PI / 2 + k * TAU / 3) * s * .5; _pl.draw_circle(p, s * .46, i); _pl.draw_circle(p, s * .36, Hra.c(["r", "y", "b"][k]))
		"napoveda": var f := Ui.font(); var z := int(s * 2.3); _pl.draw_string(f, q + Vector2(-f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, z).x * .5, z * .32), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, z, i)
		"pauza":
			if L.talking: for k in 2: var x := q.x + (k - 1) * s * .75; _pl.draw_colored_polygon(PackedVector2Array([Vector2(x, q.y - s * .7), Vector2(x + s * .8, q.y), Vector2(x, q.y + s * .7)]), i)      # přeskočit scénu
			else: for k in [-1, 1]: _pl.draw_line(q + Vector2(k * s * .38, -s * .6), q + Vector2(k * s * .38, s * .6), i, s * .36)
var _obr := {}
func _ob(n: String) -> Texture2D:
	if not _obr.has(n): _obr[n] = load("res://ui/ikony/%s.png" % n)
	return _obr[n]
