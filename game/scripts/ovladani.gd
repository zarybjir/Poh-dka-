class_name Ovladani
extends PanelContainer
## Obrazovka ovládání: každý hráč si vybere ovladač a jeho rozložení. Pod tím je přehled tlačítek.
var done: Callable
var _r := []               # [tečka, zařízení] pro každého hráče
var _v: VBoxContainer
var _fok := 0
func _init(d: Callable) -> void: done = d
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; _v = Ui.vbox(10); add_child(_v); _postav(); Input.joy_connection_changed.connect(_zmena)
func _exit_tree() -> void: Input.joy_connection_changed.disconnect(_zmena); Game.store()
func _zmena(_j: int, _je: bool) -> void: _postav.call_deferred()
func _zar(i: int) -> String: return Game.hraci[i].d
func _postav() -> void:
	for c in _v.get_children(): _v.remove_child(c); c.queue_free()
	_r = []; var h := Ui.label("Ovládání", 58, Ui.INK, Ui.title()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _v.add_child(h); var tl := []
	for i in Game.hraci.size():
		var d := _zar(i); var b := Ui.hbox(14); _v.add_child(b); b.add_child(Ui.icon(Game.hraci[i].h, 78)); var t := Ui.label("●", 40, Color(.75, .68, .62)); b.add_child(t); _r.append([t, d])
		var o := Ui.button("Ovladač:  " + Vstup.nazev(d), _dalsi.bind(i), 30); o.custom_minimum_size = Vector2(760, 70); b.add_child(o); tl.append(o)
		var j := _joy(d); var r := Ui.button("Rozložení:  " + (Game.ROZL[Game.rozlozeni(j)] if j >= 0 else "–"), _rozl.bind(i), 30); r.custom_minimum_size = Vector2(420, 70); r.disabled = j < 0; b.add_child(r); tl.append(r)
	if Game.mobil and Game.posledni == "dotyk": for c in _v.get_children().slice(1): _v.remove_child(c); c.queue_free()
	if Game.mobil and Game.posledni == "dotyk": _r = []; tl = []; _dotyk(); var zd := Ui.button("Zpět", done); _v.add_child(zd); return
	var po := Ui.label("Tečka se rozsvítí tomu, kdo drží tlačítko nebo páčku.  Xbox: A je dole.  Nintendo: A je vpravo.", 28, Color(.4, .28, .36)); po.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _v.add_child(po)
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 24); g.add_theme_constant_override("v_separation", 8); _v.add_child(g)
	for e in [["páčka" if Game.pad else "WASD", "chůze, tlačení beden"], ["L / R" if Game.key("paleta") == "R" else ("LB / RB" if Game.pad else Game.key("paleta")), "paleta barev"], [Game.key("skok"), "skok, podržet: výš"], [Game.key("drep"), "dřep a plazení"], [Game.key("stetec"), "mávnutí štětcem"], [Game.key("napoveda"), "nápověda od Jiskry"], [Game.key("pouzit"), "použít, vzít, chytit bednu"], [Game.key("pauza"), "přestávka"]]: g.add_child(Ui.key(e[0], 52)); g.add_child(Ui.label(e[1], 33))
	if Game.hraci.size() > 1: var k := Ui.label("U kamaráda: krátce %s = plácnutí a míchání barev, podržet = na záda." % Game.key("pouzit"), 30, Color(.4, .28, .36)); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _v.add_child(k)
	if Game.hraci.any(func(q): return q.d == "kb2"): var s2 := Vstup.new("kb2"); var k2 := Ui.label("Klávesnice, šipky:  %s skok,  %s dřep,  %s štětec,  %s použít,  %s paleta" % ["skok", "drep", "stetec", "pouzit", "paleta"].map(func(a): return s2.popisek(a)), 30, Color(.4, .28, .36)); k2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _v.add_child(k2)
	var z := Ui.button("Zpět", done); _v.add_child(z); tl.append(z); await get_tree().process_frame
	if is_inside_tree() and is_instance_valid(z): var f: Button = tl[mini(_fok, tl.size() - 1)]; (f if not f.disabled else z).grab_focus()
## Přehled dotykových tlačítek.
func _dotyk() -> void:
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 34); g.add_theme_constant_override("v_separation", 14); _v.add_child(g)
	for e in [["Levá půlka", "položit prst a táhnout: chůze"], ["Skok", "skok, podržet: výš"], ["Dřep", "dřep, plazení a skluz"], ["Štětec", "mávnutí štětcem"], ["Ruka", "použít, vzít, chytit bednu"], ["Barvy", "paleta, pak ťuknout na barvu"], ["?", "nápověda od Jiskry"]]: g.add_child(Ui.key(e[0], 54)); g.add_child(Ui.label(e[1], 40))
	var t := Ui.label("Ovladač stačí připojit přes Bluetooth nebo USB.", 32, Color(.4, .28, .36)); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _v.add_child(t)
func _joy(d: String) -> int:
	if d.begins_with("joy"): return int(d.trim_prefix("joy"))
	if d != "vse": return -1
	if Game.posledni.begins_with("joy"): return int(Game.posledni.trim_prefix("joy"))
	var a := Input.get_connected_joypads(); return a[0] if not a.is_empty() else -1
## Další ovladač v pořadí. Ve více hráčích si ho hráč vymění s tím, kdo ho má.
func _dalsi(i: int) -> void:
	var z: Array = Vstup.zarizeni(); _fok = i * 2; var d := _zar(i)
	if Game.hraci.size() == 1:
		z = ["vse"] + z.filter(func(q): return q.begins_with("joy")); var n: String = z[(z.find(d) + 1) % z.size()]
		Game.set_.ovladac = "" if n == "vse" else Game._klic_ovl(int(n.trim_prefix("joy"))); Game.hraci[0].d = n
	else:
		var n: String = z[(z.find(d) + 1) % z.size()]
		for q in Game.hraci: if q.d == n: q.d = d
		Game.hraci[i].d = n
	Game.settings_changed.emit(); _postav()
func _rozl(i: int) -> void:
	var j := _joy(_zar(i)); _fok = i * 2 + 1
	if j >= 0: Game.dej_rozlozeni(j, "x" if Game.rozlozeni(j) == "n" else "n")
	_postav()
func _process(_dt: float) -> void:
	for q in _r:
		if not is_instance_valid(q[0]): continue
		var z: bool = Vstup.zarizeni().any(func(d): return Vstup.zije(d)) if q[1] == "vse" else Vstup.zije(q[1]); q[0].add_theme_color_override("font_color", Color("4fae3f") if z else Color(.75, .68, .62))
