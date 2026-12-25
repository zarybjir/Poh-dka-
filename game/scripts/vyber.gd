class_name Vyber
extends Control
## Kdo bude hrát: každý hráč se přidá tlačítkem na svém ovladači (nebo na půlce klávesnice) a vybere si postavu.
signal hotovo(ok: bool)
var hr := []                 # [{h, d}]
var _pred := {}
var _kar := {}
var _dole: HBoxContainer
var _cas := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Ui.full(self); theme = Ui.theme(); mouse_filter = Control.MOUSE_FILTER_STOP; var fo := get_viewport().gui_get_focus_owner(); if fo: fo.release_focus()
	Ui.fade(self, .35); var p := PanelContainer.new(); Ui.center(self, p); var v := Ui.vbox(18); p.add_child(v); var t := Ui.label("Kdo bude hrát?", 72, Ui.INK, Ui.title()); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	var row := Ui.hbox(30); v.add_child(row)
	for k in Game.DETI:
		var b := PanelContainer.new(); b.custom_minimum_size = Vector2(340, 470); b.add_theme_stylebox_override("panel", Ui.box("karta", 40, 18)); row.add_child(b); var iv := Ui.vbox(4); b.add_child(iv); var ic := Ui.icon(k, 270); iv.add_child(ic); var n := Ui.label(Game.JMENA[k], 50); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; iv.add_child(n)
		var z := Ui.outlined(Ui.label(" ", 36, Color.WHITE), 14, Ui.INK); z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; iv.add_child(z); _kar[k] = [b, ic, z]
		b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and not _ma(k): hr[0].h = k; _obnov(k))
	_dole = Ui.hbox(14); v.add_child(_dole); var j := Ui.label("Další hráč: A na druhém ovladači. Na klávesnici mezerník (WASD) nebo Enter (šipky).", 34, Color(.4, .28, .36)); j.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(j)
	for h in Game.hraci: if h.d != "vse" and h.d != "sim" and hr.size() < 3 and (h.d.begins_with("kb") or int(h.d.trim_prefix("joy")) in Input.get_connected_joypads()): hr.append(h.duplicate())
	if hr.is_empty(): hr.append({"h": Game.save.hrdina, "d": Game.posledni})
	for d in Vstup.zarizeni(): for a in ["skok", "drep", "vlevo", "vpravo"]: _pred[d + a] = true
	_obnov("")
func _ma(k: String) -> bool: return hr.any(func(q): return q.h == k)
func _obnov(k: String) -> void:
	for q in Game.DETI:
		var i := -1; for n in hr.size(): if hr[n].h == q: i = n
		var c: Array = _kar[q]; (c[0] as Control).add_theme_stylebox_override("panel", Ui.box("karta_f" if i >= 0 else "karta", 40, 18)); c[1].modulate = Color.WHITE if i >= 0 else Color(.62, .58, .64, .75); c[2].text = " " if i < 0 else "%d. hráč, %s" % [i + 1, {"kb1": "WASD", "kb2": "šipky"}.get(hr[i].d, "ovladač")]; if i >= 0: c[2].add_theme_color_override("font_color", Game.HRAC_C[i].lightened(.45))
	if k != "": Ui.wiggle(_kar[k][0]); Zvuk.play("menu_pohyb")
	for c in _dole.get_children(): c.queue_free()
	var vs := Vstup.new(hr[0].d); _dole.add_child(Ui.key(vs.popisek("skok"), 58)); var b := Ui.button("Hrát", func(): _konec(true), 44); b.focus_mode = Control.FOCUS_NONE; _dole.add_child(b); _dole.add_child(Ui.key("◀ ▶", 58)); _dole.add_child(Ui.label("jiná postava   ", 38)); _dole.add_child(Ui.key(vs.popisek("drep"), 58)); var z := Ui.button("Zpět", func(): _konec(false), 36); z.focus_mode = Control.FOCUS_NONE; _dole.add_child(z)
func _hrana(d: String, a: String, n: bool) -> bool: var o: bool = _pred.get(d + a, false); _pred[d + a] = n; return n and not o
func _process(dt: float) -> void:
	_cas += dt
	for d in Vstup.zarizeni():
		var s := Vstup.smer(d); var a := _hrana(d, "skok", Vstup.stisk(d, "skok")); var b := _hrana(d, "drep", Vstup.stisk(d, "drep")); var l := _hrana(d, "vlevo", s.x < -.5); var r := _hrana(d, "vpravo", s.x > .5); var i := -1
		for n in hr.size(): if hr[n].d == d: i = n
		if _cas < .3: continue
		if i < 0:
			if a and hr.size() < 3: var vol: Array = Game.DETI.filter(func(q): return not _ma(q)); hr.append({"h": vol[0], "d": d}); Zvuk.play("spravne", 1.2, -4); _obnov(vol[0])
		elif a and i == 0: _konec(true); return
		elif b:
			if i == 0: _konec(false); return
			hr.remove_at(i); Zvuk.play("menu_zpet"); _obnov("")
		elif l or r:
			var k: int = Game.DETI.find(hr[i].h)
			for x in 2:
				k = posmod(k + (1 if r else -1), 3)
				if not _ma(Game.DETI[k]): hr[i].h = Game.DETI[k]; _obnov(hr[i].h); break
func _input(e: InputEvent) -> void:
	if e is InputEventMouse: return
	Game._input(e); get_viewport().set_input_as_handled()
	if e.is_action_pressed("ui_cancel") and e is InputEventKey and _cas > .3: _konec(false)
func _konec(ok: bool) -> void:
	set_process(false); set_process_input(false); Zvuk.play("menu_ok" if ok else "menu_zpet")
	if ok: Game.nastav_hrace(hr)
	await get_tree().process_frame; hotovo.emit(ok); queue_free()
## Otevře výběr nad uzlem n a počká na výsledek.
static func otevri(n: Node) -> bool: var v := Vyber.new(); n.add_child(v); var ok: bool = await v.hotovo; return ok
