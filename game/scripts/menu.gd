class_name Menu
extends Control
## Obrazovky nabídky. Všechny lze ovládat gamepadem.

var app: Node
var id := ""
var first: Control
var info: VBoxContainer
var _reglyph: Array[Callable] = [] # popisky tlačítek, které se mění s rozložením ovladače
var _reg := 0
var _wx := 1
var _tm := 1
var _tb := {}

static func build(s: String, a: Node) -> Control:
	var m := Menu.new()
	m.app = a
	m.id = s
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	call("_" + id)
	_rings()
	if first: first.grab_focus.call_deferred()
	elif get_viewport().gui_get_focus_owner(): get_viewport().gui_get_focus_owner().release_focus()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)

## Každý sloupec jezdí dokola: z první položky nahoru na poslední a z poslední dolů na první
func _rings() -> void:
	for v: Node in find_children("*", "VBoxContainer", true, false):
		var l: Array[Control] = []
		for c in v.get_children(): if c is Button and not c.is_queued_for_deletion() and (c as Button).focus_mode == Control.FOCUS_ALL: l.append(c)
		if l.size() < 2: continue
		l[0].focus_neighbor_top = l[0].get_path_to(l[-1])
		l[-1].focus_neighbor_bottom = l[-1].get_path_to(l[0])
		l[0].set_meta("kraj", SIDE_TOP)
		l[-1].set_meta("kraj", SIDE_BOTTOM)
		var sc := v.get_parent() as ScrollContainer
		if sc == null: continue
		for b in l: if not b.focus_entered.is_connected(_reveal): b.focus_entered.connect(_reveal.bind(sc, b), CONNECT_DEFERRED)

## Posune seznam tak, aby byl vidět i nadpis nad položkou, u krajních položek celý začátek nebo konec
func _reveal(sc: ScrollContainer, b: Control) -> void:
	if not b.has_focus(): return
	if b.get_meta("kraj", -1) == SIDE_TOP: sc.scroll_vertical = 0
	elif b.get_meta("kraj", -1) == SIDE_BOTTOM: sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	elif b.get_index() > 0:
		var h := b.get_parent().get_child(b.get_index() - 1) as Control
		if h and not h is Button: sc.ensure_control_visible(h)
		sc.ensure_control_visible(b)

## Podržená páčka nebo kříž opakuje krok, na konci seznamu se zastaví; dokola se jede až novým stiskem
var _hold := ""
var _hold_t := 0.0
func _repeat(dt: float) -> void:
	var now := ""
	if Game.using_pad: for a: String in ["ui_up", "ui_down", "ui_left", "ui_right"]: if Input.is_action_pressed(a): now = a
	if now != _hold or now == "":
		_hold = now
		_hold_t = 0.40
		return
	_hold_t -= dt
	if _hold_t > 0.0: return
	_hold_t = 0.085
	var f := get_viewport().gui_get_focus_owner()
	if f == null or not is_ancestor_of(f): return
	if now in ["ui_left", "ui_right"]:
		if f.has_meta("krok"): (f.get_meta("krok") as Callable).call(1 if now == "ui_right" else -1)
		return
	var side := SIDE_TOP if now == "ui_up" else SIDE_BOTTOM
	if int(f.get_meta("kraj", -1)) == side: return
	var n := f.find_valid_focus_neighbor(side)
	if n: n.grab_focus()

func _shade(w: float, right := false) -> void:
	var t := TextureRect.new()
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.02, 0.03, 0.04, 0.88), Color(0.02, 0.03, 0.04, 0.62), Color(0.02, 0.03, 0.04, 0.0)])
	gr.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g.gradient = gr
	t.texture = g
	t.flip_h = right
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	t.anchor_bottom = 1.0
	if right:
		t.anchor_left = 1.0
		t.anchor_right = 1.0
		t.offset_left = -w
	else: t.offset_right = w

func _dim(a: float) -> void:
	var r := ColorRect.new()
	r.color = Color(0.02, 0.03, 0.04, a)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)

func _panel(x: float, y: float, w: float, h: float, a := 0.72) -> void:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.02, 0.03, 0.04, a)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	add_child(p)

func _col(x: float, y: float, w: float, sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = Vector2(x, y)
	v.custom_minimum_size.x = w
	v.add_theme_constant_override("separation", sep)
	add_child(v)
	return v

func _btn(p: Container, t: String, f: Callable, size := 36) -> Button:
	var b := Style.button(t, size)
	b.pressed.connect(func() -> void:
		Sfx.play("ui_select")
		f.call())
	p.add_child(b)
	if first == null: first = b
	return b

func _hint(parts: Array) -> void:
	var bt := TextureRect.new()
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.02, 0.03, 0.04, 0.0), Color(0.02, 0.03, 0.04, 0.85)])
	g.gradient = gr
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(0, 1)
	bt.texture = g
	bt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bt)
	bt.anchor_top = 1.0
	bt.anchor_bottom = 1.0
	bt.anchor_right = 1.0
	bt.offset_top = -170
	var s := ""
	for i in range(0, parts.size(), 2): s += "[%s]  %s        " % [Game.glyph(parts[i]), parts[i + 1]]
	var l := Style.label(s, 26, Style.DIM)
	add_child(l)
	l.anchor_top = 1.0
	l.anchor_bottom = 1.0
	l.offset_left = 110
	l.offset_top = -66
	_reglyph.append(func() -> void:
		var q := ""
		for i in range(0, parts.size(), 2): q += "[%s]  %s        " % [Game.glyph(parts[i]), parts[i + 1]]
		l.text = q)

func _title(t: String) -> void:
	var l := Style.label(t, 76, Style.INK, 600)
	l.position = Vector2(110, 70)
	add_child(l)

func _credits_badge() -> void:
	var l := Style.label("%s kreditů" % Style.num(Game.save.credits), 36, Style.ACC, 600)
	l.name = "Kredity"
	add_child(l)
	l.anchor_left = 1.0
	l.anchor_right = 1.0
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.offset_right = -90
	l.offset_left = -90
	l.offset_top = 70

# ---------- hlavní ----------
func _main() -> void:
	_shade(980)
	var v := _col(104, 84, 560, 2)
	var t := Style.label("NAD HŘEBENY", 128, Style.INK, 600)
	v.add_child(t)
	v.add_child(Style.label("Letecká hra nad skutečnými horami a městy", 32, Style.DIM))
	var sp := Control.new()
	sp.custom_minimum_size.y = 14
	v.add_child(sp)
	var nxt := Missions.next_mission()
	if not Game.save.tutorial: _btn(v, "Výcvik", func() -> void: app.start(Missions.by_id("vycvik")), 34)
	else: _btn(v, "Pokračovat:  " + nxt.name, func() -> void: app.start(nxt), 34)
	_btn(v, "Kampaň", func() -> void: app.go("campaign"), 34)
	_btn(v, "Další mise a závody", func() -> void: app.go("more"), 34)
	_btn(v, "Tažení pro 1–2 hráče", func() -> void: app.go("mapa" if Game.save.get("tazeni", {}).has("own") else "tazeni"), 34)
	_btn(v, "Bitva pro 1–2 hráče", func() -> void: app.go("battle"), 34)
	_btn(v, "Volný let", func() -> void: app.go("free"), 34)
	_btn(v, "Rybaření", func() -> void: app.go("rybareni"), 34)
	_btn(v, "Hangár", func() -> void: app.go("hangar"), 34)
	_btn(v, "Nastavení", func() -> void: app.go("options"), 34)
	_btn(v, "Autoři a zdroje", func() -> void: app.go("credits"), 34)
	_btn(v, "Konec", func() -> void:
		Game.store()
		get_tree().quit(), 34)
	_credits_badge()
	_hint(["accept", "Potvrdit"])
	_version_label()

func _version_label() -> void:
	_ver = Style.label("", 24, Style.DIM)
	add_child(_ver)
	_ver.anchor_left = 1.0
	_ver.anchor_right = 1.0
	_ver.anchor_top = 1.0
	_ver.anchor_bottom = 1.0
	_ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_ver.offset_right = -90
	_ver.offset_left = -90
	_ver.offset_top = -64

# ---------- seznam misí ----------
func _campaign() -> void: _list("Kampaň", Missions.CAMPAIGN, true)
func _landings() -> void: _list("Vzlety a přistání", Missions.LANDINGS, false)
func _more() -> void:
	_shade(1250)
	_title("Další mise a závody")
	var v := _col(88, 210, 1000, 8)
	var dy := Missions.prep(Missions.daily())
	var bt: float = Game.save.best.get(dy.id, 0.0)
	_btn(v, "Denní výzva" + ("    " + Style.time(bt) if bt > 0.0 else ""), func() -> void: app.start(dy), 42)
	v.add_child(_ind(Style.label(dy.line, 28, Style.DIM)))
	for r: Array in [["cities", "Města", "Šest misí nad New Yorkem a Dubají", Missions.CITIES], ["granite", "Žulové stěny", "Pět misí v Yosemitu a v Patagonii", Missions.GRANITE], ["landings", "Vzlety a přistání", "Letiště v údolích a letadlová loď", Missions.LANDINGS],
			["race", "Časovka", "Osmnáct tratí s duchem nejlepší jízdy", Missions.RACES], ["endless", "Vlny protivníků", "Obrana proti sílícím vlnám", []]]:
		var n := 0
		for m: Dictionary in r[3]: n += int(int(Game.save.medals.get(m.id, 0)) > 0)
		_btn(v, r[1] + ("    %d / %d" % [n, (r[3] as Array).size()] if (r[3] as Array).size() > 0 else ""), func() -> void: app.go(r[0]), 42)
		v.add_child(_ind(Style.label(r[2], 28, Style.DIM)))
	_btn(v, "Výcvik", func() -> void: app.start(Missions.by_id("vycvik")), 42)
	v.add_child(_ind(Style.label("Základy řízení, střelby a akrobacie", 28, Style.DIM)))
	_hint(["accept", "Potvrdit", "back", "Zpět"])
func _cities() -> void: _list("Města", Missions.CITIES, false)
func _granite() -> void: _list("Žulové stěny", Missions.GRANITE, false)
func _race() -> void: _list("Časovka", Missions.RACES, false)

## Volba jednoho nebo dvou hráčů u misí, kde má druhý letoun co dělat
static var pair := false
var _pair_l: Label
func _pair_label(at: Vector2) -> void:
	_pair_l = Style.label("", 30, Style.INK)
	_pair_l.position = at
	add_child(_pair_l)
	_reglyph.append(_pair_text)
	_pair_text()
func _pair_text() -> void:
	_pair_l.text = "[%s]   Hráči: %s" % [Game.glyph("tabs"), "dva, druhý letí jako křídelník" if pair else "jeden"]
	_pair_l.add_theme_color_override("font_color", Style.GRN if pair else Style.DIM)
## Spustí misi, pro dva až po výběru ovladačů
func _fly(m: Dictionary) -> void:
	if pair and Mission.fits(m):
		app.pending = m
		app.go("lobby")
	else: app.start(m)

func _list(title: String, arr: Array, seq: bool) -> void:
	_shade(1250)
	_title(title)
	if arr.any(func(m: Dictionary) -> bool: return Mission.fits(m)): _pair_label(Vector2(900, 112))
	var sc := ScrollContainer.new()
	sc.position = Vector2(88, 190)
	sc.size = Vector2(760, 880)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	sc.add_child(v)
	# podklad sahá pod celý popis, aby text neležel přes letoun
	var pc := PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.02, 0.03, 0.04, 0.84)
	ps.set_content_margin_all(40)
	ps.content_margin_top = 34
	pc.add_theme_stylebox_override("panel", ps)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.position = Vector2(900, 180)
	add_child(pc)
	info = VBoxContainer.new()
	info.add_theme_constant_override("separation", 16)
	pc.add_child(info)
	var open := true
	var pick: Button = null
	for i in arr.size():
		var m: Dictionary = Missions.prep(arr[i])
		var md: int = int(Game.save.medals.get(m.id, 0))
		var av := open or md > 0 or Game.args.has("unlock")
		var b := _btn(v, ("%d.  " % (i + 1) if seq else "") + m.name, func() -> void: _fly(m), 36)
		b.disabled = not av
		b.focus_mode = Control.FOCUS_ALL
		b.focus_entered.connect(func() -> void: _mission_info(m, av))
		var dot := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Style.MEDAL[md]
		sb.set_corner_radius_all(14)
		dot.add_theme_stylebox_override("panel", sb)
		b.add_child(dot)
		dot.anchor_left = 1.0
		dot.anchor_right = 1.0
		dot.anchor_top = 0.5
		dot.anchor_bottom = 0.5
		dot.offset_left = -56
		dot.offset_right = -28
		dot.offset_top = -14
		dot.offset_bottom = 14
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if av and md == 0 and pick == null: pick = b
		if seq and md == 0: open = false
	if pick: first = pick
	_hint(["accept", "Vzlet", "back", "Zpět"])

func _mission_info(m: Dictionary, av: bool) -> void:
	for c in info.get_children():
		info.remove_child(c)
		c.queue_free()
	(info.get_parent() as Control).reset_size.call_deferred()
	var pic := "res://ui/%s.webp" % m.region
	if m.get("night", false) and ResourceLoader.exists(pic.replace(".webp", "_noc.webp")): pic = pic.replace(".webp", "_noc.webp")
	if ResourceLoader.exists(pic):
		var t := TextureRect.new()
		t.texture = load(pic)
		t.custom_minimum_size = Vector2(780, 380)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		info.add_child(t)
	info.add_child(Style.label(Missions.REGIONS[m.region].name + "   ·   " + Missions.WX.get(m.weather, m.weather) + ("   ·   Noc" if m.get("night", false) else ""), 28, Style.ACC))
	info.add_child(Style.label(m.name, 60, Style.INK, 600))
	var d := Style.label(m.desc, 32, Color(Style.INK, 0.86), 400)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 780
	info.add_child(d)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	info.add_child(h)
	for k in [1, 2, 3]:
		var tx: String = Style.MEDAL_N[k] + "\n"
		if m.get("medal_by", "") == "place": tx += "%d. místo" % (4 - k)
		elif m.get("medal_by", "score") == "time": tx += "dokončení" if k == 1 else Style.time(m.medals[k - 1])
		else: tx += "splnění" if k == 1 else Style.num(m.medals[k - 1])
		h.add_child(Style.label(tx, 28, Style.MEDAL[k]))
	var b: float = Game.save.best.get(m.id, 0.0)
	if b > 0.0: h.add_child(Style.label("Nejlepší výsledek\n" + (Style.time(b) if m.get("medal_by", "") == "time" else Style.num(int(b))), 28, Style.INK))
	if not av: info.add_child(Style.label("Mise se otevře po splnění předchozí.", 28, Style.RED))
	if pair and not Mission.fits(m): info.add_child(Style.label("Tuto trať letí jen jeden hráč.", 28, Style.DIM))

func _endless() -> void:
	_shade(1000)
	_title("Vlny protivníků")
	var d := Style.label("Počet i síla protivníků postupně roste. Každá pátá vlna obsahuje bombardéry. Mezi vlnami se doplní rakety a část stavu letounu.", 32, Color(Style.INK, 0.85), 400)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.position = Vector2(110, 190)
	d.size = Vector2(600, 200)
	add_child(d)
	_pair_label(Vector2(110, 372))
	var v := _col(88, 420, 620)
	for r: String in Missions.REGIONS:
		var k := "vlny_" + r
		var b: float = Game.save.best.get(k, 0.0)
		_btn(v, Missions.REGIONS[r].name + ("   –   rekord " + Style.num(int(b)) if b > 0 else ""), func() -> void: _fly(Missions.endless(r)), 38)
	_hint(["accept", "Vzlet", "back", "Zpět"])

# ---------- přepínač hodnot ----------
func _opt(p: Container, name_: String, get_: Callable, step_: Callable, w := 860) -> Button:
	var b := Style.button(name_, 33)
	b.custom_minimum_size.x = w
	p.add_child(b)
	var l := Style.label("", 33, Style.INK)
	b.add_child(l)
	l.anchor_left = 1.0
	l.anchor_right = 1.0
	l.anchor_bottom = 1.0
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.offset_right = -24
	l.offset_left = -24
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ref := func() -> void:
		l.text = ("‹   %s   ›" % get_.call()) if b.has_focus() else str(get_.call())
		l.add_theme_color_override("font_color", Color(0.05, 0.06, 0.07) if b.has_focus() else Style.INK)
	var ch := func(d: int) -> void:
		step_.call(d)
		for f in _reglyph: f.call()
		Sfx.play("ui_move")
		ref.call()
	var held := [0]
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventJoypadMotion:
			# jedno vychýlení páčky = jeden krok
			if e.axis != JOY_AXIS_LEFT_X: return
			var side := 0 if absf(e.axis_value) < (0.35 if held[0] != 0 else 0.55) else int(signf(e.axis_value))
			if side != held[0]:
				held[0] = side
				if side != 0: ch.call(side)
			b.accept_event()
		elif e.is_action_pressed("ui_left", true):
			ch.call(-1)
			b.accept_event()
		elif e.is_action_pressed("ui_right", true):
			ch.call(1)
			b.accept_event())
	b.pressed.connect(func() -> void: ch.call(1))
	b.set_meta("zmena", ch)
	b.focus_entered.connect(ref)
	b.focus_exited.connect(ref)
	ref.call()
	if first == null: first = b
	return b

func _free() -> void:
	_shade(1050)
	_title("Volný let")
	var v := _col(88, 230, 860)
	var regs: Array = Missions.REGIONS.keys()
	var starts: Array[Callable] = []
	var wx: Array = Missions.WX.keys()
	var tms := [["Ráno", 9.0, 95.0], ["Dopoledne", 32.0, 140.0], ["Poledne", 52.0, 185.0], ["Odpoledne", 30.0, 235.0], ["Západ slunce", 6.0, 278.0], ["Noc", 38.0, 205.0]]
	var st := {r = 0, w = 1, t = 3, e = 0, win = 0, s = 0}
	# s obojživelným letounem jde začít i na vodě
	var mista := func() -> Array:
		var l: Array = Missions.FIELDS[regs[st.r]].duplicate()
		if Planes.stats(Game.save.plane, {}).get("plovaky", false) and not pair:
			for w: Dictionary in Dno.seznam(regs[st.r]): l.append("Na vodě: " + str(w.name))
		return l
	_opt(v, "Oblast", func() -> String: return Missions.REGIONS[regs[st.r]].name, func(d: int) -> void:
		st.r = posmod(st.r + d, regs.size())
		st.s = 0
		for f in starts: f.call())
	var sb := _opt(v, "Začátek letu", func() -> String: return "Ve vzduchu" if st.s == 0 else mista.call()[st.s - 1], func(d: int) -> void: st.s = posmod(st.s + d, mista.call().size() + 1))
	starts.append(func() -> void: sb.focus_exited.emit())
	_opt(v, "Počasí", func() -> String: return Missions.WX[wx[st.w]], func(d: int) -> void: st.w = posmod(st.w + d, wx.size()))
	_opt(v, "Denní doba", func() -> String: return tms[st.t][0], func(d: int) -> void: st.t = posmod(st.t + d, tms.size()))
	_opt(v, "Roční období", func() -> String: return ["Podle oblasti", "Léto", "Podzim", "Zima"][st.win], func(d: int) -> void: st.win = posmod(st.win + d, 4))
	_opt(v, "Hráči", func() -> String: return "Dva, rozdělená obrazovka" if pair else "Jeden", func(_d: int) -> void: pair = not pair)
	_opt(v, "Protivníci", func() -> String: return ["Žádní", "Několik", "Mnoho"][st.e], func(d: int) -> void: st.e = posmod(st.e + d, 3))
	var sp := Control.new()
	sp.custom_minimum_size.y = 30
	v.add_child(sp)
	_btn(v, "Vzlet", func() -> void:
		var r: String = regs[st.r]
		var m := Missions.free_flight(r, wx[st.w], tms[st.t][1], tms[st.t][2], st.e, st.t == 5)
		if st.win > 0: m.winter = 1.0 if st.win == 3 else 0.0
		if st.win == 2: m.autumn = 1.0
		var nf: int = Missions.FIELDS[r].size()
		if st.s > nf and not pair: m.start_voda = st.s - nf - 1
		elif st.s > 0: m.start_field = mini(st.s, nf) - 1
		_fly(m), 42)
	_hint(["accept", "Potvrdit", "back", "Zpět"])

# ---------- bitva pro jednoho nebo dva hráče ----------
const TIMES := [["Ráno", 9.0, 95.0], ["Dopoledne", 32.0, 140.0], ["Poledne", 52.0, 185.0], ["Odpoledne", 30.0, 235.0], ["Západ slunce", 6.0, 278.0], ["Noc", 38.0, 205.0]]
func _battle_opts() -> Dictionary:
	var o := {n = 1, mode = 0, coop = 0, size = 2, ai = 1, goal = 1, r = 0, w = 1, t = 3}
	for k: String in o: if Game.opt.duo.has(k): o[k] = int(Game.opt.duo[k])
	Game.opt.duo = o
	return o

func _battle() -> void:
	_panel(52, 40, 976, 1070, 0.88)
	_panel(1060, 170, 780, 230)
	_title("Bitva")
	var o := _battle_opts()
	var regs: Array = Missions.REGIONS.keys()
	var wx: Array = Missions.WX.keys()
	var v := _col(88, 190, 900, 2)
	var d := Style.label("", 30, Color(Style.INK, 0.85), 400)
	var sync := func() -> void: d.text = Battle.INFO[Battle.MODES[o.mode]].desc
	_reglyph.append(sync)
	var add := func(t: String, k: String, n: int, f: Callable) -> void:
		_opt(v, t, f, func(x: int) -> void: o[k] = posmod(o[k] + x, n), 900)
	add.call("Hráči", "n", 2, func() -> String: return ["Jeden", "Dva, rozdělená obrazovka"][o.n])
	add.call("Režim", "mode", Battle.MODES.size(), func() -> String: return Battle.INFO[Battle.MODES[o.mode]].name)
	add.call("Uspořádání", "coop", 2, func() -> String: return "Společně proti počítači" if o.coop == 1 or Battle.MODES[o.mode] == "waves" or o.n == 0 else "Proti sobě")
	add.call("Velikost týmu", "size", 5, func() -> String:
		var m: String = Battle.MODES[o.mode]
		if m == "waves": return "Podle vlny"
		if m == "race": return "Soupeři počítače: %d" % mini(o.size, 3)
		var s := _team_size(o)
		return "%d proti %d" % [s, s])
	add.call("Úroveň počítače", "ai", 3, func() -> String: return ["Nízká", "Střední", "Vysoká"][o.ai])
	add.call("Cíl", "goal", 3, func() -> String:
		var m: String = Battle.MODES[o.mode]
		var g: int = Battle.GOALS[m][o.goal]
		return {"duel": "%d sestřelů", "zones": "%d bodů", "army": "Síla armády %d", "waves": "Návraty do boje: %d"}[m] % g if m != "race" else "První v cíli")
	add.call("Oblast", "r", regs.size(), func() -> String: return Missions.REGIONS[regs[o.r]].name)
	add.call("Počasí", "w", wx.size(), func() -> String: return Missions.WX[wx[o.w]])
	add.call("Denní doba", "t", TIMES.size(), func() -> String: return TIMES[o.t][0])
	_opt(v, "Rozdělení obrazovky", func() -> String: return ["Pod sebou", "Vedle sebe"][Game.opt.split_side], func(_x: int) -> void: Game.opt.split_side = 1 - Game.opt.split_side, 900)
	_opt(v, "Grafika ve dvou", func() -> String: return QUAL[Game.opt.split_quality], func(x: int) -> void: Game.opt.split_quality = posmod(Game.opt.split_quality + x, 4), 900)
	_btn(v, "Výběr ovladačů", func() -> void:
		Game.store()
		app.go("lobby"), 42)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.position = Vector2(1096, 196)
	d.size = Vector2(710, 200)
	add_child(d)
	sync.call()
	_hint(["accept", "Potvrdit", "back", "Zpět"])

const QUAL := ["Nízká", "Střední", "Vysoká", "Velmi vysoká"]
func _team_size(o: Dictionary) -> int:
	return maxi(o.size, 2 if o.n == 1 and o.coop == 1 else 1)

func _lobby() -> void:
	_dim(0.45)
	_title("Ovladače")
	var l := Lobby.new()
	var flying: bool = app.sim != null
	var o := _battle_opts()
	if flying:
		l.paused = true
		l.need = app.sim.seats.size()
		l.team = app.sim.seats.map(func(q: Seat) -> int: return q.team)
		for q: Seat in app.sim.seats:
			l.slots.append({dev = q.dev, plane = q.player.stats.id, paint = 0, invert = q.prefs.get("invert", false), nintendo = q.prefs.get("nintendo", false), ready = false, row = 0})
	elif not app.pending.is_empty():
		l.need = 2
		l.team = [0, 0]
	else:
		l.need = o.n + 1
		var mode: String = Battle.MODES[o.mode]
		l.team = [0, 0 if o.coop == 1 or mode == "waves" else 1]
	set_meta("lobby", l)
	add_child(l)
	l.closed.connect(func() -> void:
		app.pending = {}
		app.back())
	l.done.connect(func(sl: Array) -> void:
		if flying:
			for i in sl.size():
				var q: Seat = app.sim.seats[i]
				q.dev = sl[i].dev
				q.prefs = {invert = sl[i].invert, nintendo = sl[i].nintendo}
				app.cur.seats[i].dev = q.dev
				app.cur.seats[i].prefs = q.prefs
			app.back()
			return
		var seats := []
		for i in sl.size(): seats.append({dev = sl[i].dev, team = l.team[i], plane = sl[i].plane, paint = sl[i].paint, prefs = {invert = sl[i].invert, nintendo = sl[i].nintendo}})
		if not app.pending.is_empty():
			var m: Dictionary = app.pending
			app.pending = {}
			m.seats = seats
			app.start(m)
			return
		var mode: String = Battle.MODES[o.mode]
		var tm: Array = TIMES[o.t]
		app.start(Missions.battle({mode = mode, size = _team_size(o) if mode != "race" else o.size, ai = o.ai, goal = Battle.GOALS[mode][o.goal]}, Missions.REGIONS.keys()[o.r], Missions.WX.keys()[o.w], tm[1], tm[2], o.t == 5, seats)))
	var h := Style.label("Každý ovladač mění jen kartu svého hráče. Přiřazení se dá změnit i v pauze.", 28, Style.DIM)
	h.position = Vector2(110, 180)
	add_child(h)
	_hint(["accept", "Přidání hráče a potvrzení", "back", "Zpět nebo uvolnění místa"])

# ---------- tažení ----------
static var _tz := {r = 0, d = 1, n = 0}
func _tazeni() -> void:
	_panel(52, 40, 976, 1070, 0.88)
	_title("Tažení")
	var regs: Array = Tazeni.MAPS.keys()
	var v := _col(88, 200, 900, 4)
	var map := Mapa.new()
	map.position = Vector2(1080, 150)
	map.size = Vector2(760, 760)
	add_child(map)
	var show_ := func() -> void: map.show_state(Tazeni.fresh(regs[_tz.r], _tz.d, _tz.n + 1, 1), false)
	_reglyph.append(show_)
	_opt(v, "Oblast", func() -> String: return Missions.REGIONS[regs[_tz.r]].name, func(x: int) -> void: _tz.r = posmod(_tz.r + x, regs.size()), 900)
	_opt(v, "Obtížnost", func() -> String: return Tazeni.DIFF[_tz.d], func(x: int) -> void: _tz.d = posmod(_tz.d + x, 3), 900)
	_opt(v, "Hráči", func() -> String: return ["Jeden", "Dva, rozdělená obrazovka"][_tz.n], func(x: int) -> void: _tz.n = posmod(_tz.n + x, 2), 900)
	_btn(v, "Začít tažení", func() -> void:
		Game.save.tazeni = Tazeni.fresh(regs[_tz.r], _tz.d, _tz.n + 1)
		Game.store()
		app.stack = ["main", "mapa"]
		app._show(), 42)
	var t := Style.label("Oblast je rozdělená na jedenáct úseků a každý z nich přináší něco jiného: letouny, zásoby nebo zprávy o protivníkovi. Výsledek bitvy posune frontu. Protivník mezitím chystá vlastní útok, proto se před každým letem volí mezi útokem a obranou.\n\nTažení končí obsazením velitelství. Ubíhají při něm dny, mění se počasí i roční období. Postup se ukládá po každé bitvě.", 31, Color(Style.INK, 0.86), 400)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 880
	v.add_child(_ind(t))
	show_.call()
	_hint(["accept", "Potvrdit", "back", "Zpět"])

static var _at := -1 # naposledy zvolený úsek
func _mapa() -> void:
	var d: Dictionary = Game.save.tazeni
	_dim(0.35)
	_panel(52, 40, 780, 1070, 0.88)
	var v := _col(88, 64, 708, 6)
	v.add_child(Style.label(Missions.REGIONS[d.region].name, 60, Style.INK, 600))
	v.add_child(Style.label("Den %d  ·  %s  ·  %s  ·  %s" % [int(d.day), Tazeni.TIMES[int(d.phase)][0].to_lower(), Tazeni.season_name(d), Missions.WX[d.wx].to_lower()], 30, Style.DIM))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 34)
	for q: Array in [["Letouny", int(d.planes[0]), Battle.COL[0]], ["Protivník", int(d.planes[1]), Battle.COL[1]], ["Zásoby", int(d.sup), Style.INK]]:
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", -8)
		c.add_child(Style.label(str(q[1]), 54, q[2], 600))
		c.add_child(Style.label(q[0], 26, Style.DIM))
		h.add_child(c)
	v.add_child(h)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(708, 330)
	box.add_theme_constant_override("separation", 4)
	var map := Mapa.new()
	map.position = Vector2(878, 40)
	map.size = Vector2(960, 960)
	add_child(map)
	map.show_state(d, int(d.over) == 0)
	if int(d.over) != 0:
		v.add_child(Style.label("Vítězství" if int(d.over) == 1 else "Porážka", 84, Style.GRN if int(d.over) == 1 else Style.RED, 600))
		v.add_child(Style.label("Bitvy: %d vyhraných, %d prohraných\nZničené cíle: %d\nZtracené letouny: %d" % [int(d.won), int(d.lost), int(d.kills), int(d.down)], 34))
		v.add_child(_gap(18))
		_btn(v, "Nové tažení", func() -> void: app.go("tazeni"), 42)
	else:
		v.add_child(box)
		var fill := func(i: int) -> void:
			_at = i
			for c in box.get_children(): c.queue_free()
			_sector(box, d, i)
		map.picked.connect(fill)
		map.pressed.connect(func(i: int) -> void:
			_at = i
			app.go("usek"))
		_btn(v, "Průzkum  –  zásoby %d" % Tazeni.COST.pruzkum if not d.seen else "Cíl útoku protivníka je známý", func() -> void:
			if Tazeni.buy(d, "pruzkum"):
				Game.store()
				app._show(), 34).disabled = d.seen or int(d.sup) < Tazeni.COST.pruzkum
		_btn(v, "Ukončit a začít jiné tažení", func() -> void: app.go("tazeni"), 34)
		if _at < 0 or _at >= d.own.size():
			_at = Tazeni.threatened(d) if d.seen else Tazeni.reach(d, 0)[0]
		first = map.buttons[_at]
		fill.call(_at)
	var lg := _col(88, 850, 708, 0)
	for i in mini(d.log.size(), 5):
		var l := Style.label(d.log[i], 26, Color(Style.INK, 0.80 - i * 0.12))
		l.clip_text = true
		l.custom_minimum_size.x = 700
		lg.add_child(l)
	_hint(["accept", "Zvolit úsek" if int(d.over) == 0 else "Nové tažení", "back", "Zpět"])

func _sector(box: Container, d: Dictionary, i: int) -> void:
	var s := Tazeni.sec(d, i)
	var own := int(d.own[i])
	box.add_child(Style.label(s.name, 48, Battle.COL[own], 600))
	var k: Dictionary = Tazeni.KIND[s.kind]
	var st := "%s  ·  %s" % [k.name, "vlastní úsek" if own == 0 else "drží protivník"]
	if int(d.fort[i]) > 0: st += "  ·  opevnění %d" % int(d.fort[i])
	box.add_child(Style.label(st, 28, Style.DIM))
	var g := Style.label(k.gain, 30, Style.INK, 400)
	g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.custom_minimum_size.x = 700
	box.add_child(g)
	var f := Tazeni.fight(d, i)
	var t := ""
	var col := Style.INK
	if not f.is_empty():
		t = "%s:  %s" % ["Útok" if f.att else "Obrana", Battle.INFO[f.b.mode].name.to_lower()]
		if not f.att:
			if d.seen and Tazeni.threatened(d) == i:
				t += "\nNa tento úsek míří útok protivníka."
				col = Style.RED
			elif not d.seen: t += "\nMožný cíl útoku protivníka."
			else: t += "\nÚtok sem nesměřuje, let má povahu hlídky."
		elif d.seen and int(d.plan.get("from", -1)) == i: t += "\nOdtud se chystá útok. Obsazením úseku útok odpadne."
	elif own == 1 and i == d.own.size() - 1 and Tazeni.near(d, i).any(func(x: int) -> bool: return int(d.own[x]) == 0): t = "Útok na velitelství je možný, až bude obsazeno %d úseků." % Tazeni.HQ
	else: t = "Úsek neleží na frontě."
	var l := Style.label(t, 30, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 700
	box.add_child(l)

func _usek() -> void:
	var d: Dictionary = Game.save.tazeni
	var i := _at
	var f := Tazeni.fight(d, i)
	_dim(0.35)
	_panel(52, 40, 900, 1070, 0.88)
	var v := _col(88, 70, 820, 6)
	var map := Mapa.new()
	map.position = Vector2(1000, 40)
	map.size = Vector2(840, 840)
	add_child(map)
	map.show_state(d, false)
	map.sel = i
	_sector(v, d, i)
	if not f.is_empty():
		var m := Tazeni.mission(d, i, [])
		var ds := Style.label(m.desc + "\n", 29, Color(Style.INK, 0.82), 400)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.custom_minimum_size.x = 800
		v.add_child(ds)
		if f.b.mode in ["duel", "zones", "army"]: v.add_child(Style.label("Letouny v bitvě:  %d proti %d" % [f.b.size, f.b.foes], 32))
		_btn(v, "Vzlet" if int(d.n) == 1 else "Výběr ovladačů a vzlet", func() -> void: _sortie(d, i), 46)
	var buy := func(k: String) -> void:
		var pr: Array = Tazeni.PREP[k]
		var got := Tazeni.bought(d, k)
		var b := _btn(v, "%s  –  %s" % [pr[0], "připraveno" if got else "zásoby %d z %d" % [Tazeni.COST[k], int(d.sup)]], func() -> void:
			if Tazeni.buy(d, k, i):
				Game.store()
				app._show(), 36)
		b.disabled = got or int(d.sup) < Tazeni.COST[k] or (k == "opevneni" and int(d.fort[i]) >= 2)
		v.add_child(_ind(Style.label(pr[1], 27, Style.DIM)))
	if not f.is_empty():
		if f.b.mode in ["duel", "zones", "army"]: buy.call("posila")
		if f.b.mode != "race": buy.call("rakety")
	if int(d.own[i]) == 0: buy.call("opevneni")
	_btn(v, "Zpět na mapu", func() -> void: app.back(), 36)
	_hint(["accept", "Potvrdit", "back", "Zpět"])

func _sortie(d: Dictionary, i: int) -> void:
	if int(d.n) > 1:
		app.pending = Tazeni.mission(d, i, [])
		app.go("lobby")
	else: app.start(Tazeni.mission(d, i, [{plane = Game.save.plane, team = 0}]))

# ---------- hangár ----------
var _pi := 0
# ---------- rybaření ----------
func _rybareni() -> void: MenuRyby.rybareni(self)
func _ryb_vybava() -> void: MenuRyby.vybava(self)
func _ryb_dilna() -> void: MenuRyby.dilna(self)
func _ryb_atlas() -> void: MenuRyby.atlas(self)
func _ryb_ukoly() -> void: MenuRyby.ukoly(self)
func _pobyt() -> void: MenuPobyt.batoh(self)
func _pobyt_truhla() -> void: MenuPobyt.truhla(self)
func _pobyt_zapisnik() -> void: MenuPobyt.zapisnik(self)

func _hangar() -> void:
	_shade(820)
	_title("Hangár")
	_credits_badge()
	for i in Planes.PLAYER.size(): if Planes.PLAYER[i].id == Game.save.plane: _pi = i
	info = _col(88, 180, 660, 4)
	_hangar_fill()
	_hint(["accept", "Potvrdit", "tabs", "Další letoun", "look", "Otáčení", "back", "Zpět"])

func _unhandled_input(e: InputEvent) -> void:
	if _pair_l and (e.is_action_pressed("tab_l") or e.is_action_pressed("tab_r")):
		pair = not pair
		_pair_text()
		Sfx.play("ui_move")
		var f := get_viewport().gui_get_focus_owner()
		if f and id != "endless": f.focus_entered.emit()
		get_viewport().set_input_as_handled()
		return
	if id == "hangar" and (e.is_action_pressed("tab_l") or e.is_action_pressed("tab_r")):
		_pi = posmod(_pi + (1 if e.is_action_pressed("tab_r") else -1), Planes.PLAYER.size())
		Sfx.play("ui_move")
		_hangar_fill()
		get_viewport().set_input_as_handled()

func _ind(n: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_child(n)
	return m

func _hangar_fill(keep := -1) -> void:
	for c in info.get_children():
		info.remove_child(c)
		c.queue_free()
	first = null
	var p: Dictionary = Planes.PLAYER[_pi]
	var pid: String = p.id
	app.hangar.show_plane(pid)
	var own: bool = pid in Game.save.owned
	var up := Game.upgrades(pid) if own else {}
	var s := Planes.stats(pid, up)
	info.add_child(_ind(Style.label(s.name, 58, Style.INK, 600)))
	info.add_child(_ind(Style.label("%d / %d%s" % [_pi + 1, Planes.PLAYER.size(), "   ·   vybraný letoun" if pid == Game.save.plane else ""], 26, Style.DIM)))
	info.add_child(_ind(Style.label(s.about, 28, Style.INK)))
	var gap := Control.new()
	gap.custom_minimum_size.y = 12
	info.add_child(gap)
	for r: Array in [["Rychlost", sqrt(s.vmax / 560.0), "%d km/h" % int(s.vmax * 3.6)], ["Obratnost", (s.roll * 0.13 + s.pitch * 0.25) / 1.43, ""], ["Zrychlení", s.accel / 19.0, ""], ["Odolnost", s.hp / 310.0, ""], ["Palebná síla", s.dmg * s.rof / 330.0, ""], ["Rakety", s.missiles / 14.0, str(s.missiles)]] + ([["Pumy", s.bombs / 14.0, str(s.bombs)]] if s.has("bombs") else []):
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 18)
		var l := Style.label(r[0], 28, Style.DIM)
		l.custom_minimum_size.x = 170
		h.add_child(l)
		var bg := ColorRect.new()
		bg.color = Color(1, 1, 1, 0.13)
		bg.custom_minimum_size = Vector2(300, 8)
		bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fg := ColorRect.new()
		fg.color = Style.INK
		fg.size = Vector2(300.0 * clampf(r[1], 0.03, 1.0), 8)
		bg.add_child(fg)
		h.add_child(bg)
		h.add_child(Style.label(r[2], 26))
		info.add_child(_ind(h))
	var sp := Control.new()
	sp.custom_minimum_size.y = 14
	info.add_child(sp)
	var btns: Array[Button] = []
	if not own:
		var b := _btn(info, ("Koupit za %s" % Style.num(p.price)) + ("" if Game.save.credits >= p.price else "   ·   chybí %s" % Style.num(p.price - Game.save.credits)), func() -> void:
			if Game.save.credits >= p.price:
				Game.save.credits -= p.price
				Game.save.owned.append(pid)
				Game.save.plane = pid
				Game.store()
				Sfx.play("unlock")
				_hangar_fill()
			else: Sfx.play("ui_error"), 38)
		b.disabled = Game.save.credits < p.price
		b.focus_mode = Control.FOCUS_ALL
		btns.append(b)
	else:
		if pid != Game.save.plane:
			btns.append(_btn(info, "Vybrat letoun", func() -> void:
				Game.save.plane = pid
				Game.store()
				_hangar_fill(), 38))
		for k: String in Planes.UPG:
			var u: Array = Planes.UPG[k]
			var lv: int = int(up.get(k, 0))
			var cost: int = u[2][lv] if lv < 3 else 0
			var b := _btn(info, "%s  %s%s" % [u[0], "■".repeat(lv) + "□".repeat(3 - lv), "" if lv >= 3 else "      %s" % Style.num(cost)], func() -> void: pass, 34)
			var bi := btns.size()
			b.pressed.connect(func() -> void:
				if lv < 3 and Game.save.credits >= cost:
					Game.save.credits -= cost
					Game.upgrades(pid)[k] = lv + 1
					Game.store()
					Sfx.play("unlock")
					_hangar_fill(bi)
				else: Sfx.play("ui_error"))
			b.tooltip_text = u[1]
			btns.append(b)
		var pb := _opt(info, "Zbarvení", func() -> String: return Planes.PAINTS[int(Game.save.paint.get(pid, 0))][0], func(d: int) -> void:
			Game.save.paint[pid] = posmod(int(Game.save.paint.get(pid, 0)) + d, Planes.PAINTS.size())
			Planes.paint_mats(app.hangar.mats, Game.save.paint[pid])
			Game.store(), 640)
		btns.append(pb)
	var cl := find_child("Kredity", true, false) as Label
	if cl: cl.text = "%s kreditů" % Style.num(Game.save.credits)
	var f: Button = btns[clampi(keep, 0, btns.size() - 1)] if keep >= 0 else btns[0]
	first = f
	_rings()
	f.grab_focus.call_deferred()

# ---------- nastavení ----------
func _options() -> void:
	_dim(0.5)
	_shade(1300)
	_title("Nastavení")
	var o: Dictionary = Game.opt
	var sc := ScrollContainer.new()
	sc.position = Vector2(88, 180)
	sc.size = Vector2(900, 900)
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	sc.add_child(v)
	var head := func(t: String) -> void:
		var l := Style.label(t, 28, Style.ACC)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_top", 16)
		m.add_theme_constant_override("margin_left", 22)
		m.add_child(l)
		v.add_child(m)
	var pick := func(k: String, name_: String, vals: Array, names: Array) -> void:
		_opt(v, name_, func() -> String: return names[maxi(vals.find(o[k]), 0)], func(d: int) -> void:
			o[k] = vals[posmod(maxi(vals.find(o[k]), 0) + d, vals.size())]
			Game.apply_options(), 860)
	var rng := func(k: String, name_: String, lo: float, hi: float, st: float, fmt: Callable) -> void:
		var b := _opt(v, name_, func() -> String: return fmt.call(o[k]), func(d: int) -> void:
			o[k] = clampf(snappedf(o[k] + d * st, st), lo, hi)
			Game.apply_options(), 860)
		b.set_meta("krok", b.get_meta("zmena")) # hodnota jede i při podržení
	var pc := func(x: float) -> String: return "%d %%" % roundi(x * 100.0)
	head.call("Obraz")
	pick.call("quality", "Kvalita grafiky", [0, 1, 2, 3], ["Nízká", "Střední", "Vysoká", "Velmi vysoká"])
	pick.call("view", "Vzdálenost podrobností", [0, 1, 2, 3], VIEW)
	pick.call("auto_quality", "Automatické přizpůsobení výkonu", [true, false], ["Zapnuto", "Vypnuto"])
	pick.call("fps", "Omezení snímků", [40, 60, 90, 0], ["40", "60", "90", "Bez omezení"])
	rng.call("fov", "Zorný úhel", 50.0, 85.0, 1.0, func(x: float) -> String: return "%d°" % int(x))
	rng.call("shake", "Otřesy kamery", 0.0, 1.5, 0.1, pc)
	pick.call("blur", "Rozmazání při rychlosti", [false, true], ["Vypnuto", "Zapnuto"])
	pick.call("units", "Jednotky", [0, 1], ["km/h a metry", "uzly a stopy"])
	pick.call("perf", "Ukazatel výkonu", [false, true], ["Vypnuto", "Zapnuto"])
	pick.call("fullscreen", "Celá obrazovka", [true, false], ["Zapnuto", "Vypnuto"])
	head.call("Let")
	pick.call("assist", "Řízení", [2, 1, 0], ["Zjednodušené", "Standardní", "Bez asistence"])
	pick.call("difficulty", "Obtížnost protivníků", [0, 1, 2], ["Nízká", "Střední", "Vysoká"])
	pick.call("last_kill", "Zpomalený poslední sestřel", [true, false], ["Zapnuto", "Vypnuto"])
	pick.call("wingman", "Křídelník řízený počítačem", [true, false], ["Zapnuto", "Vypnuto"])
	pick.call("provoz", "Další letadla ve volném letu", [true, false], ["Zapnuto", "Vypnuto"])
	pick.call("aim", "Pomoc při míření", [0, 1, 2], ["Vypnuto", "Mírná", "Silná"])
	pick.call("gforce", "Účinky přetížení", [true, false], ["Zapnuto", "Vypnuto"])
	head.call("Ovládání")
	pick.call("nintendo", "Tlačítka ovladače", [false, true], ["Xbox", "Nintendo"])
	pick.call("invert", "Invertovat osu Y", [false, true], ["Vypnuto", "Zapnuto"])
	pick.call("rumble", "Vibrace", [true, false], ["Zapnuto", "Vypnuto"])
	head.call("Citlivost")
	rng.call("sens", "Celková citlivost řízení", 0.3, 2.0, 0.05, pc)
	rng.call("sens_pitch", "Klopení (nahoru a dolů)", 0.3, 2.0, 0.05, pc)
	rng.call("sens_roll", "Klonění (do stran)", 0.3, 2.0, 0.05, pc)
	rng.call("sens_yaw", "Směrovka", 0.3, 1.0, 0.05, pc)
	rng.call("sens_look", "Rozhlížení", 0.3, 2.0, 0.05, pc)
	rng.call("sens_fine", "Jemnost kolem středu páčky", 0.0, 1.0, 0.05, pc)
	rng.call("deadzone", "Mrtvá zóna páček", 0.02, 0.3, 0.01, pc)
	head.call("Zvuk")
	rng.call("vol_master", "Celková hlasitost", 0.0, 1.0, 0.05, pc)
	rng.call("vol_music", "Hudba", 0.0, 1.0, 0.05, pc)
	rng.call("vol_sfx", "Efekty", 0.0, 1.0, 0.05, pc)
	rng.call("vol_voice", "Rádio", 0.0, 1.0, 0.05, pc)
	pick.call("subtitles", "Titulky rádia", [true, false], ["Zapnuto", "Vypnuto"])
	head.call("Aktualizace")
	pick.call("update", "Automatické aktualizace", [true, false], ["Zapnuto", "Vypnuto"])
	_controls(Vector2(1110, 200))
	_hint(["accept", "Změnit", "back", "Zpět"])
	tree_exiting.connect(Game.store)

func _controls(at: Vector2) -> void:
	_panel(at.x - 36, at.y - 24, 690, 720)
	var v := _col(at.x, at.y, 640, 7)
	v.add_child(Style.label("Ovládání letu", 34, Style.ACC))
	for r: Array in [["stick", "Klopení a klonění"], ["yaw", "Směrovka"], ["throttle", "Tah motoru"], ["boost", "Posílení výkonu"], ["brake", "Vzdušné brzdy"], ["fire", "Palba"], ["missile", "Raketa, bez zaměřeného cíle puma"], ["flare", "Světlice"], ["target", "Další cíl"], ["smoke", "Kouřová stopa"], ["look", "Rozhlížení"], ["wing", "Křídelník: útok, podržení formace"], ["camera", "Změna pohledu"], ["photo", "Fotorežim"], ["pause", "Pauza"]]:
		var h := HBoxContainer.new()
		var a := Style.label(Game.glyph(r[0]), 29, Style.INK, 600)
		a.custom_minimum_size.x = 270
		_reglyph.append(func() -> void: a.text = Game.glyph(r[0]))
		h.add_child(a)
		h.add_child(Style.label(r[1], 29, Style.DIM))
		v.add_child(h)

func _credits() -> void:
	_dim(0.6)
	_shade(1700)
	_title("Autoři a zdroje")
	var sc := ScrollContainer.new()
	sc.position = Vector2(110, 190)
	sc.size = Vector2(1500, 890)
	sc.focus_mode = Control.FOCUS_ALL
	add_child(sc)
	var l := Style.label(FileAccess.get_file_as_string("res://credits.txt").replace("# ", ""), 26, Color(Style.INK, 0.88), 400)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1460
	sc.add_child(l)
	first = sc
	_scroll = sc
	_hint(["stick", "Posun", "back", "Zpět"])
var _ver: Label
var _scroll: ScrollContainer
func _process(dt: float) -> void:
	_repeat(dt)
	if _ver: _ver.text = app.updater.text()
	if _scroll: _scroll.scroll_vertical += int(Game._curve(Input.get_axis("pitch_down", "pitch_up")) * dt * 1200.0)

# ---------- rychlé volby před vzletem a v pauze ----------
const VIEW := ["Základní", "Větší", "Velká", "Největší"]
func _quick(v: Container, w: int) -> void:
	if app.cur.has("battle") or Game.duo:
		# osu Y a tlačítka má každý hráč vlastní, mění se u ovladačů
		var k := "split_view" if Game.duo else "view"
		_opt(v, "Vzdálenost podrobností", func() -> String: return VIEW[Game.opt[k]], func(d: int) -> void:
			Game.opt[k] = posmod(Game.opt[k] + d, 4)
			touched = Time.get_ticks_msec()
			Game.apply_options(), w)
		if Game.duo:
			_opt(v, "Rozdělení obrazovky", func() -> String: return ["Pod sebou", "Vedle sebe"][Game.opt.split_side], func(_d: int) -> void:
				Game.opt.split_side = 1 - Game.opt.split_side
				touched = Time.get_ticks_msec()
				if app.sim and app.sim.split: app.sim.split.layout(), w)
		tree_exiting.connect(Game.store)
		return
	for r: Array in [["view", "Vzdálenost podrobností", [0, 1, 2, 3], VIEW], ["invert", "Invertovat osu Y", [false, true], ["Vypnuto", "Zapnuto"]], ["nintendo", "Tlačítka ovladače", [false, true], ["Xbox", "Nintendo"]]]:
		_opt(v, r[1], func() -> String: return r[3][maxi((r[2] as Array).find(Game.opt[r[0]]), 0)], func(d: int) -> void:
			Game.opt[r[0]] = r[2][posmod(maxi((r[2] as Array).find(Game.opt[r[0]]), 0) + d, r[2].size())]
			touched = Time.get_ticks_msec()
			Game.apply_options(), w)
	var b := _opt(v, "Citlivost řízení", func() -> String: return "%d %%" % roundi(Game.opt.sens * 100.0), func(d: int) -> void:
		Game.opt.sens = clampf(snappedf(Game.opt.sens + d * 0.05, 0.05), 0.3, 2.0)
		touched = Time.get_ticks_msec(), w)
	b.set_meta("krok", b.get_meta("zmena"))
	tree_exiting.connect(Game.store)

signal takeoff
var touched := 0
var fly_btn: Button
func _takeoff() -> void:
	_panel(1090, 664, 740, 412)
	var v := _col(1110, 682, 700)
	fly_btn = _btn(v, "Vzlet", func() -> void: takeoff.emit(), 40)
	fly_btn.disabled = true
	_quick(v, 700)

# ---------- pauza a výsledek ----------
func _pause() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.04, 0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_title("Pauza")
	var v := _col(88, 220, 760)
	_btn(v, "Pokračovat", func() -> void: app.resume(), 42)
	_btn(v, "Začít znovu", func() -> void: app.restart(), 42)
	if app.sim.cfg.has("battle") or Game.duo: _btn(v, "Ovladače hráčů", func() -> void: app.go("lobby"), 42)
	if app.sim.rybar and app.sim.rybar.active:
		_btn(v, "Rybářská výbava", func() -> void: app.go("ryb_vybava"), 42)
		_btn(v, "Dílna", func() -> void: app.go("ryb_dilna"), 42)
		_btn(v, "Atlas ryb", func() -> void: app.go("ryb_atlas"), 42)
		_btn(v, "Úkoly a výjimečné ryby", func() -> void: app.go("ryb_ukoly"), 42)
	else: _btn(v, "Záznam letu", func() -> void: app.open_replay("pause"), 42)
	_btn(v, "Nastavení", func() -> void: app.go("options"), 42)
	_btn(v, "Ukončit let", func() -> void: app.quit_flight(), 42)
	var sp := Control.new()
	sp.custom_minimum_size.y = 34
	v.add_child(sp)
	_quick(v, 760)
	_controls(Vector2(1110, 200))
	_hint(["accept", "Potvrdit", "back", "Zpět do letu"])

func _battle_result(r: Dictionary) -> void:
	_dim(0.62)
	var g: Dictionary = r.battle
	var race: bool = g.mode == "race"
	var v := _col(110, 110, 1500, 6)
	v.add_child(Style.label(app.cur.name, 34, Style.ACC))
	var t := "Remíza"
	var col := Style.INK
	if r.has("front"):
		t = "Bitva vyhraná" if g.winner == 0 else "Bitva prohraná"
		col = Style.GRN if g.winner == 0 else Style.RED
	elif g.mode == "waves": t = "Dosažená vlna: %d" % g.wave
	elif race: t = "Vítěz: %s" % _race_winner(g) if g.winner != -1 else "Bez vítěze"
	elif g.winner >= 0:
		t = "Vítězí " + Battle.TEAM[g.winner].to_lower()
		col = Battle.COL[g.winner]
	v.add_child(Style.label(t, 92, col, 600))
	if not race and g.mode != "waves": v.add_child(Style.label("%s  %d : %d  %s" % [Battle.TEAM[0], int(g.pts[0]), int(g.pts[1]), Battle.TEAM[1]], 40, Style.INK))
	for i in g.rows.size():
		var q: Dictionary = g.rows[i]
		var x: float = 110.0 + i * 850.0
		var rows := [["Body", Style.num(q.score)]]
		if race: rows += [["Čas", Style.time(q.time) if q.time > 0.0 else "Nedokončeno"], ["Kruhy", str(q.rings)], ["Vynechané kruhy", str(q.miss)]]
		else: rows += [["Zničené cíle", str(q.kills)], ["Ztracené letouny", str(q.lost)], ["Přesnost", "%d %%" % int(q.acc) if q.acc >= 0.0 else "–"]]
		_panel(x, 400, 800, 100.0 + rows.size() * 62.0)
		var c := _col(x + 36, 420, 728, 0)
		c.add_child(Style.label(q.name, 44, Battle.COL[q.team], 600))
		for e: Array in rows:
			var h := HBoxContainer.new()
			h.custom_minimum_size.y = 62
			var a := Style.label(e[0], 32, Style.DIM)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(a)
			h.add_child(Style.label(e[1], 38, Style.INK, 600))
			c.add_child(h)
	var b := _col(88, 760, 700)
	if r.has("front"):
		# výsledek na frontě
		var fr := _col(960, 760, 880, 4)
		for t2: String in r.front: fr.add_child(Style.label(t2, 34, Style.INK))
		_btn(b, "Mapa tažení", func() -> void: app.quit_flight("mapa"), 40)
	else: _btn(b, "Odveta", func() -> void: app.restart(), 40)
	_btn(b, "Záznam letu", func() -> void: app.open_replay("result"), 40)
	if not r.has("front"): _btn(b, "Jiná bitva", func() -> void: app.quit_flight("battle"), 40)
	_btn(b, "Do nabídky", func() -> void: app.quit_flight(), 40)
	_hint(["accept", "Potvrdit", "back", "Mapa tažení" if r.has("front") else "Do nabídky"])

func _race_winner(g: Dictionary) -> String:
	var n := "počítač"
	var bt := 1e9
	if g.winner == -3: return n
	for q: Dictionary in g.rows:
		if q.time > 0.0 and q.time < bt:
			bt = q.time
			n = q.name
	return n

func _result() -> void:
	var r: Dictionary = app.cur.result
	if r.has("battle"):
		_battle_result(r)
		return
	var m: Dictionary = app.cur
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.04, 0.62)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var end: bool = m.get("mode", "") == "endless"
	var v := _col(110, 130, 800, 8)
	v.add_child(Style.label(m.name, 34, Style.ACC))
	v.add_child(Style.label("Splněno" if r.win else ("Dosažená vlna: %d" % r.wave if end else "Nesplněno"), 104, Style.INK, 600))
	if not r.win and not end: v.add_child(Style.label(r.get("reason", ""), 34, Style.RED))
	if r.win:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 20)
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(64, 64)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Style.MEDAL[r.medal]
		sb.set_corner_radius_all(32)
		dot.add_theme_stylebox_override("panel", sb)
		h.add_child(dot)
		h.add_child(Style.label(Style.MEDAL_N[r.medal], 54, Style.MEDAL[r.medal], 600))
		v.add_child(h)
	if r.get("record", false): v.add_child(Style.label("Nový nejlepší výsledek", 32, Style.GRN))
	var rows := [["Body", Style.num(r.score)], ["Čas", Style.time(r.time)]]
	if r.has("place"): rows.append(["Umístění", "%d. místo" % r.place])
	if r.has("rings"): rows.append(["Kruhy", "%d / %d" % [r.rings, r.rings_total]])
	if r.kills > 0: rows.append(["Zničené cíle", str(r.kills)])
	if r.shots > 0: rows.append(["Přesnost", "%d %%" % int(100.0 * r.hits / r.shots)])
	for q: Dictionary in r.get("rows", []): rows.append([q.name, "%s bodů, %d cílů" % [Style.num(q.score), q.kills]])
	if r.get("wing", 0) > 0: rows.append(["Cíle křídelníka", str(r.wing)])
	if r.tricks > 0: rows.append(["Akrobacie", Style.num(r.tricks)])
	if r.get("streak", 0) > 0: rows.append(["Denní výzva v řadě", "%d. den" % r.streak])
	rows.append(["Získané kredity", "+" + Style.num(r.credits)])
	_panel(1040, 150, 740, 60.0 + rows.size() * 66.0)
	var t := _col(1080, 180, 660, 0)
	for q: Array in rows:
		var h := HBoxContainer.new()
		var a := Style.label(q[0], 34, Style.DIM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.custom_minimum_size = Vector2(660, 66)
		h.add_child(a)
		h.add_child(Style.label(q[1], 40, Style.INK, 600))
		t.add_child(h)
	var b := _col(88, 640, 700)
	var nx := Missions.after(m.get("id", ""))
	if r.win and not nx.is_empty(): _btn(b, "Další mise:  " + nx.name, func() -> void:
		if m.has("seats") and Mission.fits(nx): nx.seats = m.seats
		app.start(nx), 40)
	_btn(b, "Opakovat", func() -> void: app.restart(), 40)
	_btn(b, "Záznam letu", func() -> void: app.open_replay("result"), 40)
	_btn(b, "Do nabídky", func() -> void: app.quit_flight(), 40)
	_hint(["accept", "Potvrdit", "back", "Do nabídky"])

func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c
