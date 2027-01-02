class_name KartaUkolu
extends PanelContainer
## Štítek nahoře uprostřed: co se má právě teď udělat a proč. Obrázky vedou od věci k tomu, co se díky ní stane.
## Když je další úkol daleko, je na štítku jen to, kam se jde. Splněný úkol na chvíli zazáří.
const BLIZ := 9.0             # na kolik metrů se úkol objeví: věc už je v obraze, dřív by předbíhal to, co děti dělají
const BLIZ_BOSS := 15.0
const HNED := 4.5             # kdo už u věci stojí, nečeká ani na oddech, ani na konec věty
const DAL := 27.0             # a na kolik zase zmizí
var L: Level
var k := "-"                  # úkol, který je na štítku ("" = kam se jde)
var _u := []                  # co na štítku právě stojí
var _ob := Ui.hbox(8)
var _co := Ui.label("", 36)
var _proc := Ui.label("", 28, Color(.42, .30, .36))
var _tk := 0.0
var _hot := 0.0               # jak dlouho ještě svítí splněný úkol
var _odd := 0.0               # oddech po splněném úkolu, než se ukáže další
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE; var b := Ui.hbox(20); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(b); b.add_child(_ob); var v := Ui.vbox(-6); b.add_child(v); v.add_child(_co); v.add_child(_proc)
	var s := (get_theme_stylebox("panel") as StyleBox).duplicate() as StyleBox; for q in [SIDE_TOP, SIDE_BOTTOM]: s.set_content_margin(q, 12)
	for q in [SIDE_LEFT, SIDE_RIGHT]: s.set_content_margin(q, 30)
	add_theme_stylebox_override("panel", s); modulate.a = 0.0
	set_anchors_preset(Control.PRESET_CENTER_TOP); grow_horizontal = Control.GROW_DIRECTION_BOTH; offset_top = 18; L.priznak.connect(_splneno)
func _splneno(f: String) -> void:
	if f.trim_suffix("_pres") != k or k == "" or not visible: return
	if f == k and L.vod.nedosel(k): return      # namočený štětec ještě není druhý břeh
	if L.vod.jen_stoji(f): return      # kdo jen stojí na desce, nemá ještě hotovo
	_u = []
	_hot = 1.9; _odd = _hot + Level.ODDECH; for c in _ob.get_children(): c.queue_free()
	_ob.add_child(Ui.icon("tvar_hvezda", 66)); _co.text = "Hotovo"; _proc.visible = false; _znovu(); Ui.wiggle(_ob); var t := create_tween(); t.tween_property(self, "self_modulate", Color(1.0, .90, .45), .15); t.tween_interval(1.2); t.tween_property(self, "self_modulate", Color.WHITE, .4)
## Štítek mlčí, když se mluví, hraje se minihra s vlastním štítkem nebo se někam jede.
func _pryc() -> bool:
	return L.talking or L.finished or L._sc > 0 or L.hud._vp.visible or is_instance_valid(L.hud._lk) or L.hud._pause != null or L.things.any(func(q): return is_instance_valid(q) and (q is Vlak or q is Hon or q is Konec or q is Hricka) and q.get("bezi") == true) or L.enemies.any(func(e): return is_instance_valid(e) and e is Boss and e.active and not e.dead)
func _daleko(f: String) -> float:
	var d := 1e9; var h := L.player.global_position; var c: Dictionary = L.vod.cil
	if c.has("v") and is_instance_valid(c.v): d = h.distance_to(L.vod.misto())
	for q in L.things: if is_instance_valid(q) and q.id == f: d = minf(d, h.distance_to(q.global_position))
	return d
func _process(dt: float) -> void:
	if not L.ready_ or L.player == null: return
	var o := not _pryc() and _co.text != ""; modulate.a = move_toward(modulate.a, 1.0 if o else 0.0, dt * 4.0); visible = modulate.a > .01; _hot -= dt; _tk -= dt; _odd -= dt
	if _hot > 0.0 or _tk > 0.0 or L.vod == null: return
	_tk = .3; var f: String = L.vod._id; var ma := not Ukoly.ted(L, f).is_empty() and f != ""; var d := _daleko(f) if ma else 1e9
	if L.player.is_on_floor(): var q := L.kus(L.player.global_position, 1); if q > 0: _kde = q
	var novy := d < HNED or _odd <= 0.0 and L.ticho()
	_ukaz(f if ma and (f == k and d < DAL or novy and d < (BLIZ_BOSS if f == "boss" else BLIZ) and (d < U_CILE or _dojde(f))) else "")
## Úkol za vodou nebo o patro výš se ukáže, až když k němu vede cesta. Do té doby je na štítku, kam se jde.
const U_CILE := 6.5
const PRES := {"u21": ["k2", "k3"], "u12": ["mel"]}      # úkoly, ke kterým se jde přes lekníny nebo po houbách a jiný krok je neohlásí
var _kde := 0
func _dojde(f: String) -> bool:
	if f == "boss" or f in PRES.get(L.id, []): return true
	var q := L.kus(L.vod.misto(), 3); return q > 0 and q == _kde
func _ukaz(f: String) -> void:
	var u := Ukoly.ted(L, f); if f == k and u == _u: return
	k = f; _u = u; for c in _ob.get_children(): c.free()
	if u.is_empty(): _co.text = ""; return
	var i := 0; for n: String in u[0].split(" "):
		var t := Ukoly.obr(n); if t == null: continue
		if i > 0: _ob.add_child(Sip.new())
		var r := Ui.icon("kapka", 66 if f != "" else 50); r.texture = t; _ob.add_child(r); i += 1
	_co.text = u[1]; _proc.text = u[2]; _proc.visible = u[2] != ""; _co.add_theme_font_size_override("font_size", 36 if f != "" else 30); _znovu()
	if f != "" and not _pryc(): Ui.wiggle(_ob); Zvuk.play("stranka", 1.3, -9)
func _znovu() -> void: reset_size(); set_anchors_preset(Control.PRESET_CENTER_TOP); offset_left = -size.x * .5; offset_right = size.x * .5; offset_top = 18
## Šipka mezi obrázky.
class Sip extends Control:
	func _ready() -> void: custom_minimum_size = Vector2(26, 66); mouse_filter = Control.MOUSE_FILTER_IGNORE; resized.connect(queue_redraw)
	func _draw() -> void: var y := size.y * .5; draw_polyline(PackedVector2Array([Vector2(5, y - 13), Vector2(20, y), Vector2(5, y + 13)]), Color(.84, .45, .22), 7.0, true)
