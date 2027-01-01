class_name Vyber
extends Control
## Kdo bude hrát: každý hráč se přidá tlačítkem na svém ovladači (nebo na půlce klávesnice), vybere si postavu a svůj stupeň obtížnosti.
signal hotovo(ok: bool)
var hr := []                 # [{h, d, u}], u = stupeň obtížnosti
var _pred := {}
var _kar := {}
var _dole: HBoxContainer
var _cas := 0.0
var _odesel := {}            # kdo se odhlásil: jeho další B už rozložení nepřepne
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Ui.full(self); theme = Ui.theme(); mouse_filter = Control.MOUSE_FILTER_STOP; var fo := get_viewport().gui_get_focus_owner(); if fo: fo.release_focus()
	Ui.fade(self, .35); var p := PanelContainer.new(); Ui.center(self, p); var v := Ui.vbox(18); p.add_child(v); var t := Ui.label("Kdo bude hrát?", 72, Ui.INK, Ui.title()); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	var row := Ui.hbox(30); v.add_child(row)
	for k in Game.DETI:
		var b := PanelContainer.new(); b.custom_minimum_size = Vector2(370, 612); b.add_theme_stylebox_override("panel", Ui.box("karta", 40, 18)); row.add_child(b); var iv := Ui.vbox(4); b.add_child(iv); var ic := Ui.icon(k, 230); iv.add_child(ic); var n := Ui.label(Game.JMENA[k], 50); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; iv.add_child(n)
		var z := Ui.outlined(Ui.label(" ", 36, Color.WHITE), 14, Ui.INK); z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; iv.add_child(z)
		var st := Ui.outlined(Ui.label("", 34, Color("ffd24a")), 14, Ui.INK); st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; iv.add_child(st); var co := Ui.label("", 26, Color(.4, .28, .36)); co.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; co.add_theme_constant_override("line_spacing", -10); iv.add_child(co); _kar[k] = [b, ic, z, st, co]
		b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var u := hr.filter(func(q): return q.h == k)
			if not u.is_empty(): _stupen(u[0], 1, true)
			else: hr[0].h = k; hr[0].u = Game.stupen(k); _obnov(k))
	_dole = Ui.hbox(14); v.add_child(_dole); var j := Ui.label("Klepnutí vybere postavu. Další klepnutí na ni změní obtížnost.\nDalší hráč se přidá tlačítkem A na připojeném ovladači." if Game.mobil else "Každý má svou obtížnost, hádanky se řídí nejstarším.\nDalší hráč: A na druhém ovladači. Na klávesnici mezerník (WASD) nebo Enter (šipky).\nX nebo Y přepne rozložení ovladače: Xbox (A dole), Nintendo (A vpravo).", 29, Color(.4, .28, .36)); j.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; j.add_theme_constant_override("line_spacing", -8); v.add_child(j)
	for h in Game.hraci: if h.d != "vse" and h.d != "sim" and hr.size() < 3 and (h.d.begins_with("kb") or h.d == "dotyk" or int(h.d.trim_prefix("joy")) in Input.get_connected_joypads()): hr.append({"h": h.h, "d": h.d, "u": Game.stupen(h.h)})
	if hr.is_empty(): hr.append({"h": Game.save.hrdina, "d": Game.posledni, "u": Game.stupen(Game.save.hrdina)})
	for d in Vstup.zarizeni(): for a in ["skok", "drep", "vlevo", "vpravo", "nahoru", "dolu", "stetec", "pouzit"]: _pred[d + a] = true
	Input.joy_connection_changed.connect(_zmena); _obnov("")
## Odpojený ovladač: jeho hráč zůstane vybraný a převezme ho, kdo první stiskne A na volném zařízení.
func _zmena(j: int, je: bool) -> void:
	if je: return
	for q in hr: if q.d == "joy%d" % j: q.d = "pryc"
	_obnov("")
func _ma(k: String) -> bool: return hr.any(func(q): return q.h == k)
func _stupen(q: Dictionary, o: int, dokola := false) -> void: q.u = posmod(q.u + 1 + o, 4) - 1 if dokola else clampi(q.u + o, -1, 2); _obnov(q.h)
func _obnov(k: String) -> void:
	for q in Game.DETI:
		var i := -1; for n in hr.size(): if hr[n].h == q: i = n
		var c: Array = _kar[q]; (c[0] as Control).add_theme_stylebox_override("panel", Ui.box("karta_f" if i >= 0 else "karta", 40, 18)); c[1].modulate = Color.WHITE if i >= 0 else Color(.62, .58, .64, .75); c[2].text = " " if i < 0 else "%d. hráč, %s" % [i + 1, {"kb1": "WASD", "kb2": "šipky", "dotyk": "dotyk", "pryc": "odpojeno, stiskni A"}.get(hr[i].d, "ovladač " + str(int(hr[i].d.trim_prefix("joy")) + 1))]; if i >= 0: c[2].add_theme_color_override("font_color", Game.HRAC_C[i].lightened(.45))
		var u: int = (hr[i].u if i >= 0 else Game.stupen(q)) + 1; c[3].text = ("▲ %s ▼" if i >= 0 else "%s") % Game.STUPNE[u]; c[4].text = "%s\n%s\n%s" % [Game.STUPNE_OD[u], Game.STUPNE_CO[u], ("Rozložení: " + Game.ROZL[Game.rozlozeni(int(hr[i].d.trim_prefix("joy")))]) if i >= 0 and hr[i].d.begins_with("joy") else " "]; for w in [c[3], c[4]]: w.modulate.a = 1.0 if i >= 0 else .45
	if k != "": Ui.wiggle(_kar[k][0]); Zvuk.play("menu_pohyb")
	for c in _dole.get_children(): c.queue_free()
	if Game.mobil and hr[0].d == "dotyk": _dole.add_child(Ui.button("Zpět", func(): _konec(false), 48)); _dole.add_child(Ui.button("     Hrát     ", func(): _konec(true), 60)); return
	var vs := Vstup.new(hr[0].d); _dole.add_child(Ui.key(vs.popisek("skok"), 58)); var b := Ui.button("Hrát", func(): _konec(true), 44); b.focus_mode = Control.FOCUS_NONE; _dole.add_child(b); _dole.add_child(Ui.key("◀ ▶", 58)); _dole.add_child(Ui.label("postava   ", 38)); _dole.add_child(Ui.key("▲ ▼", 58)); _dole.add_child(Ui.label("obtížnost   ", 38)); _dole.add_child(Ui.key(vs.popisek("drep"), 58)); var z := Ui.button("Zpět", func(): _konec(false), 36); z.focus_mode = Control.FOCUS_NONE; _dole.add_child(z)
## Co je právě stisknuté, se počítá až po puštění.
func _drzi(d: String) -> void: for a in ["skok", "drep", "stetec", "pouzit"]: _pred[d + a] = true
func _hrana(d: String, a: String, n: bool) -> bool: var o: bool = _pred.get(d + a, false); _pred[d + a] = n; return n and not o
func _process(dt: float) -> void:
	_cas += dt
	for d in Vstup.zarizeni():
		var s := Vstup.smer(d); var a := _hrana(d, "skok", Vstup.stisk(d, "skok")); var b := _hrana(d, "drep", Vstup.stisk(d, "drep", false)); var l := _hrana(d, "vlevo", s.x < -.5); var r := _hrana(d, "vpravo", s.x > .5); var up := _hrana(d, "nahoru", s.y < -.5); var dn := _hrana(d, "dolu", s.y > .5); var rz := _hrana(d, "stetec", Vstup.stisk(d, "stetec", false) or Vstup.stisk(d, "pouzit")); var i := -1
		for n in hr.size(): if hr[n].d == d: i = n
		if _cas < .3: continue
		if i < 0:
			var vo := -1; for n in hr.size(): if hr[n].d == "pryc" and vo < 0: vo = n
			if b and d.begins_with("joy") and (hr.size() < 3 or vo >= 0) and not _odesel.has(d): a = true; Game.dej_rozlozeni(int(d.trim_prefix("joy")), "x" if Game.rozlozeni(int(d.trim_prefix("joy"))) == "n" else "n")      # stiskl své A, leží ale na druhém místě
			if a: _odesel.erase(d)
			if a and vo >= 0: _drzi(d); hr[vo].d = d; Zvuk.play("spravne", 1.2, -4); _obnov(hr[vo].h)
			elif a and hr.size() < 3: _drzi(d); var vol: Array = Game.DETI.filter(func(q): return not _ma(q)); hr.append({"h": vol[0], "d": d, "u": Game.stupen(vol[0])}); Zvuk.play("spravne", 1.2, -4); _obnov(vol[0])
		elif rz and d.begins_with("joy"): var j := int(d.trim_prefix("joy")); Game.dej_rozlozeni(j, "x" if Game.rozlozeni(j) == "n" else "n"); _drzi(d); _obnov(hr[i].h)
		elif a and i == 0: _konec(true); return
		elif b:
			if i == 0: _konec(false); return
			_odesel[d] = true; hr.remove_at(i); Zvuk.play("menu_zpet"); _obnov("")
		elif up or dn: _stupen(hr[i], 1 if up else -1)
		elif l or r:
			var k: int = Game.DETI.find(hr[i].h)
			for x in 2:
				k = posmod(k + (1 if r else -1), 3)
				if not _ma(Game.DETI[k]): hr[i].h = Game.DETI[k]; hr[i].u = Game.stupen(hr[i].h); _obnov(hr[i].h); break
func _input(e: InputEvent) -> void:
	if e is InputEventMouse: return
	Game._input(e); get_viewport().set_input_as_handled()
	if _cas > .3 and (e is InputEventKey and e.is_action_pressed("ui_cancel") or e is InputEventAction and (e.is_action_pressed("ui_cancel") or e.is_action_pressed("pauza"))): _konec(false)
func _konec(ok: bool) -> void:
	set_process(false); set_process_input(false); Zvuk.play("menu_ok" if ok else "menu_zpet")
	if ok and hr[0].d == "pryc": hr[0].d = Game.posledni
	if ok: Game.nastav_hrace(hr.filter(func(q): return q.d != "pryc"))
	await get_tree().process_frame; hotovo.emit(ok); queue_free()
## Otevře výběr nad uzlem n a počká na výsledek.
static func otevri(n: Node) -> bool: var v := Vyber.new(); n.add_child(v); var ok: bool = await v.hotovo; return ok
