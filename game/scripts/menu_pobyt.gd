class_name MenuPobyt
extends RefCounted
## Batoh a výroba při pobytu na břehu. Staví ji Menu, pravidla má Pobyt.

static func _tabor(m: Menu) -> Tabor:
	return m.app.sim.rybar.tabor if m.app.sim and m.app.sim.rybar and m.app.sim.rybar.stav == "breh" else null

static func batoh(m: Menu, drz := "") -> void:
	for c in m.get_children(): c.queue_free()
	m.first = null
	if m.app.sim: m._dim(0.55)
	m._shade(1050)
	m._title("Batoh a výroba")
	var t := _tabor(m)
	var v := MenuRyby._seznam(m, 190, 860, 880)
	var info := MenuRyby._panel(m, 1010, 190, 820)
	v.add_child(m._ind(Style.label("Výroba", 30, Style.ACC, 600)))
	for r: Dictionary in Pobyt.VYROBA:
		var id: String = r.id
		var ne := Pobyt.proc_ne(id)
		var vp := "hotovo" if ne == "Hotovo" else ("batoh je plný" if ne.begins_with("Batoh") else ("" if ne == "" else "chybí suroviny"))
		if ne == "" and r.has("k"): vp = "%d ks" % int(r.k)
		var b := MenuRyby._polozka(m, v, Pobyt.nazev(id), vp, Style.GRN if ne == "Hotovo" else (Style.INK if ne == "" else Style.DIM))
		b.focus_entered.connect(func() -> void: _recept(info, r))
		b.pressed.connect(func() -> void:
			if ne != "" or t == null:
				Sfx.play("ui_error")
				return
			if r.get("stavba", false):
				Sfx.play("ui_select")
				t.stav(id)
				m.app.resume()
				return
			Pobyt.vyrob(id)
			Sfx.play("unlock" if r.get("nastroj", false) else "sber_drevo")
			if id in Tabor.V_RUCE and t: t._vyber(id)
			Game.store()
			batoh(m, id))
		if id == drz: m.first = b
	v.add_child(m._ind(Style.label("Zásoby", 30, Style.ACC, 600)))
	var ma := false
	for id: String in Pobyt.VECI:
		var n := Pobyt.mam(id)
		if n == 0: continue
		ma = true
		var q: Dictionary = Pobyt.VECI[id]
		var b := MenuRyby._polozka(m, v, q.n, "%d / %d" % [n, int(q.max)], Style.INK)
		b.focus_entered.connect(func() -> void:
			MenuRyby._cisti(info)
			MenuRyby._text(info, q.n, 54, Style.INK, 600)
			MenuRyby._text(info, q.t, 30, Style.INK, 400)
			if q.has("jidlo"): MenuRyby._text(info, "Sytost +%d%s" % [int(q.jidlo), "   ·   voda +%d" % int(q.voda) if q.has("voda") else ""], 30, Style.GRN))
		b.pressed.connect(func() -> void:
			if not Pobyt.snez(id):
				Sfx.play("ui_error")
				return
			Sfx.play("jidlo")
			batoh(m, id))
		if id == drz: m.first = b
	if not ma: v.add_child(m._ind(Style.label("Batoh je prázdný. Klacky, kameny a rostliny leží v lese a u vody.", 26, Style.DIM)))
	m._hint(["accept", "Vyrobit, postavit nebo sníst", "back", "Zpět"])
	m._rings()
	if m.first: m.first.grab_focus.call_deferred()

static func _recept(info: VBoxContainer, r: Dictionary) -> void:
	MenuRyby._cisti(info)
	MenuRyby._text(info, Pobyt.nazev(r.id), 54, Style.INK, 600)
	for d: Dictionary in [Pobyt.VECI, Pobyt.NASTROJE, Pobyt.STAVBY]: if d.has(r.id): MenuRyby._text(info, d[r.id].t, 30, Style.INK, 400)
	for k: String in r.z:
		var n := Pobyt.mam(k)
		MenuRyby._text(info, "%s   %d / %d" % [Pobyt.nazev(k), n, int(r.z[k])], 30, Style.GRN if n >= int(r.z[k]) else Style.DIM)
	if r.id == "srub":
		MenuRyby._text(info, "Další části", 30, Style.ACC, 600)
		for i in range(1, Pobyt.SRUB.size()):
			var l := PackedStringArray()
			for k: String in Pobyt.SRUB[i].z: l.append("%s %d" % [Pobyt.nazev(k).to_lower(), int(Pobyt.SRUB[i].z[k])])
			MenuRyby._text(info, "%s:  %s" % [Pobyt.SRUB[i].n, ", ".join(l)], 26, Style.INK, 400)
