class_name MenuPobyt
extends RefCounted
## Batoh, výroba, truhla a zápisník při pobytu na břehu. Staví je Menu, pravidla má Pobyt.

static var obor := "naradi"
static var bedna := {}   # záznam truhly, kterou má hráč otevřenou

static func _tabor(m: Menu) -> Tabor:
	return m.app.sim.rybar.tabor if m.app.sim and m.app.sim.rybar and m.app.sim.rybar.stav == "breh" else null

static func _zaklad(m: Menu, nadpis: String) -> void:
	for c in m.get_children(): c.queue_free()
	m.first = null
	if m.app.sim: m._dim(0.55)
	m._shade(1050)
	m._title(nadpis)

static func batoh(m: Menu, drz := "") -> void:
	_zaklad(m, "Batoh a výroba")
	var t := _tabor(m)
	var v := MenuRyby._seznam(m, 190, 860, 880)
	var info := MenuRyby._panel(m, 1010, 190, 820)
	var ob: Array = Pobyt.OBORY.keys()
	var vyb := m._opt(v, "Obor", func() -> String: return Pobyt.OBORY[obor], func(d: int) -> void:
		obor = ob[posmod(ob.find(obor) + d, ob.size())]
		batoh.call_deferred(m, "obor"))
	vyb.focus_entered.connect(func() -> void: _obor(info))
	if drz in ["", "obor"]: m.first = vyb
	for r: Dictionary in Pobyt.VYROBA:
		if r.o != obor: continue
		var id: String = r.id
		var ne := Pobyt.proc_ne(id)
		var vp := ""
		if ne == "Hotovo": vp = "hotovo"
		elif ne.begins_with("Batoh"): vp = "batoh je plný"
		elif ne.begins_with("Neznámý"): vp = "postup se musí najít"
		elif ne.begins_with("Vyrábí"): vp = Pobyt.STANICE[r.u]
		elif ne.begins_with("Chybí nářadí"): vp = "chybí %s" % Pobyt.nazev(r.n).to_lower()
		elif ne != "": vp = "chybí suroviny"
		elif r.has("k"): vp = "%d ks" % int(r.k)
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
			if r.get("u", "") == "pec":
				for s in t._st: if s.d.t == "pec" and Vector2(s.d.x - t.c.p.x, s.d.z - t.c.p.z).length() < 4.5: s.d.zar = 90.0
				Sfx.play("zapaleni")
			else: Sfx.play("unlock" if r.get("nastroj", false) else ("piti" if id in ["caj", "polevka", "odvar"] else "sber_drevo"))
			var zakl: String = Pobyt.NASTROJE[id].get("za", id) if Pobyt.NASTROJE.has(id) else id
			if zakl in Tabor.V_RUCE and zakl != "pochoden": t._vyber(zakl)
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
		var vp := "%d / %d" % [n, Pobyt.max_(id)]
		if q.has("munice") and Pobyt.sipy() == id: vp += "   ·   v toulci"
		var b := MenuRyby._polozka(m, v, q.n, vp, Style.INK)
		b.focus_entered.connect(func() -> void: _vec(info, id))
		b.pressed.connect(func() -> void:
			if q.has("munice"):
				Pobyt.st().sipy = id
				Sfx.play("ui_select")
			elif id == "zlato":
				Pobyt.uber("zlato")
				Game.save.credits += Pobyt.CENA_ZLATA
				Game.store()
				Sfx.play("unlock")
			elif Pobyt.snez(id): Sfx.play("jidlo" if q.has("jidlo") else "sber_list")
			else:
				Sfx.play("ui_error")
				return
			batoh(m, id))
		if id == drz: m.first = b
	if not ma: v.add_child(m._ind(Style.label("Batoh je prázdný. Klacky, kameny a rostliny leží v lese a u vody.", 26, Style.DIM)))
	v.add_child(m._gap(14))
	if m.app.sim: m._btn(v, "Zápisník", func() -> void: m.app.go("pobyt_zapisnik"), 38)
	m._hint(["accept", "Vyrobit, postavit nebo použít", "back", "Zpět"])
	m._rings()
	if m.first: m.first.grab_focus.call_deferred()

static func _obor(info: VBoxContainer) -> void:
	MenuRyby._cisti(info)
	MenuRyby._text(info, Pobyt.OBORY[obor], 54, Style.INK, 600)
	var n := 0
	var c := 0
	for r: Dictionary in Pobyt.VYROBA:
		if r.o != obor: continue
		c += 1
		if Pobyt.proc_ne(r.id) == "": n += 1
	MenuRyby._text(info, "Postupů: %d   ·   teď se dá vyrobit: %d" % [c, n], 30, Style.INK, 400)
	MenuRyby._text(info, {tavba = "Tavicí pec se staví z kamene a jílu. Rudu a uhlí dávají žíly v jeskyních.", kuchyne = "Vaří se nad hořícím ohněm. Kotlík se vyrábí z mědi.", stavby = "Vlastní stavbu jde rozebrat čtyřmi údery sekerou, polovina surovin se vrátí."}.get(obor, "Lepší kusy vznikají u pracovního stolu. Některé postupy jsou ukryté v jeskyních, táborech a pod runovými kameny."), 28, Style.DIM, 400)

static func _vec(info: VBoxContainer, id: String) -> void:
	var q: Dictionary = Pobyt.VECI[id]
	MenuRyby._cisti(info)
	MenuRyby._text(info, q.n, 54, Style.INK, 600)
	MenuRyby._text(info, q.t, 30, Style.INK, 400)
	var l := PackedStringArray()
	for k: Array in [["jidlo", "Sytost"], ["voda", "voda"], ["teplo", "teplo"], ["sila", "síla"], ["zdravi", "zdraví"]]: if q.has(k[0]): l.append("%s +%d" % [k[1], int(q[k[0]])])
	if not l.is_empty(): MenuRyby._text(info, "   ·   ".join(l), 30, Style.GRN)
	if q.has("munice"): MenuRyby._text(info, "Potvrzením se tyto šípy vloží do toulce.", 28, Style.DIM)
	if id == "zlato": MenuRyby._text(info, "Potvrzením se prodá 1 kus za %d kreditů." % Pobyt.CENA_ZLATA, 28, Style.DIM)
	var k := PackedStringArray()
	for r: Dictionary in Pobyt.VYROBA: if (r.z as Dictionary).has(id) and Pobyt.zna(r): k.append(Pobyt.nazev(r.id).to_lower())
	if not k.is_empty(): MenuRyby._text(info, "Použití: %s" % ", ".join(k), 26, Style.DIM)

static func _recept(info: VBoxContainer, r: Dictionary) -> void:
	MenuRyby._cisti(info)
	MenuRyby._text(info, Pobyt.nazev(r.id), 54, Style.INK, 600)
	for d: Dictionary in [Pobyt.VECI, Pobyt.NASTROJE, Pobyt.STAVBY]:
		if d.has(r.id):
			MenuRyby._text(info, d[r.id].t, 30, Style.INK, 400)
			break
	if not Pobyt.zna(r):
		MenuRyby._text(info, "Postup je ukrytý v jeskyni, opuštěném táboře nebo pod runovým kamenem.", 28, Style.ACC)
		return
	if r.has("u"): MenuRyby._text(info, "Vyrábí se %s" % Pobyt.STANICE[r.u], 28, Style.GRN if Pobyt.u_ceho.get(r.u, false) else Style.DIM)
	if r.has("n"): MenuRyby._text(info, "Nářadí: %s" % Pobyt.nazev(r.n), 28, Style.GRN if Pobyt.nastroj(r.n) else Style.DIM)
	for k: String in r.z:
		var n := Pobyt.mam(k)
		MenuRyby._text(info, "%s   %d / %d" % [Pobyt.nazev(k), n, int(r.z[k])], 30, Style.GRN if n >= int(r.z[k]) else Style.DIM)
	if r.id == "srub":
		MenuRyby._text(info, "Další části", 30, Style.ACC, 600)
		for i in range(1, Pobyt.SRUB.size()):
			var l := PackedStringArray()
			for k: String in Pobyt.SRUB[i].z: l.append("%s %d" % [Pobyt.nazev(k).to_lower(), int(Pobyt.SRUB[i].z[k])])
			MenuRyby._text(info, "%s:  %s" % [Pobyt.SRUB[i].n, ", ".join(l)], 26, Style.INK, 400)

# ---------- truhla na zásoby ----------
static func truhla(m: Menu, drz := "") -> void:
	_zaklad(m, "Truhla na zásoby")
	var v := MenuRyby._seznam(m, 190, 860, 880)
	var info := MenuRyby._panel(m, 1010, 190, 820)
	if not bedna.has("veci"): bedna.veci = {}
	var d: Dictionary = bedna.veci
	for cast: String in ["Truhla", "Batoh"]:
		v.add_child(m._ind(Style.label(cast, 30, Style.ACC, 600)))
		var ma := false
		for id: String in Pobyt.VECI:
			var n := int(d.get(id, 0)) if cast == "Truhla" else Pobyt.mam(id)
			if n == 0: continue
			ma = true
			var b := MenuRyby._polozka(m, v, Pobyt.nazev(id), str(n), Style.INK)
			b.focus_entered.connect(func() -> void: _vec(info, id))
			b.pressed.connect(func() -> void:
				if cast == "Truhla":
					var k := Pobyt.pridej(id, n)
					if k == 0:
						Sfx.play("ui_error")
						return
					d[id] = n - k
					if int(d[id]) <= 0: d.erase(id)
				else:
					Pobyt.uber(id, n)
					d[id] = int(d.get(id, 0)) + n
				Sfx.play("sber_drevo", -6.0)
				Game.store()
				truhla(m, cast + id))
			if cast + id == drz: m.first = b
		if not ma: v.add_child(m._ind(Style.label("Prázdno", 26, Style.DIM)))
	m._hint(["accept", "Přesunout", "back", "Zpět"])
	m._rings()
	if m.first == null:
		MenuRyby._text(info, "Není co přesunout", 30, Style.DIM)
		m._btn(v, "Zavřít", func() -> void: m.app.resume(), 38)
	if m.first: m.first.grab_focus.call_deferred()

# ---------- zápisník ----------
static func zapisnik(m: Menu) -> void:
	_zaklad(m, "Zápisník")
	var v := MenuRyby._seznam(m, 190, 860, 880)
	var info := MenuRyby._panel(m, 1010, 190, 820)
	var reg: String = m.app.sim.world.region.id
	var j: Array = Jeskyne.mista(reg).jeskyne
	var nj := j.filter(func(x: Dictionary) -> bool: return Pobyt.objeveno("jeskyne", str(x.id))).size()
	var pol := func(t: String, vp: String, col: Color, f: Callable) -> void:
		var b := MenuRyby._polozka(m, v, t, vp, col)
		b.focus_entered.connect(func() -> void:
			MenuRyby._cisti(info)
			f.call())
	v.add_child(m._ind(Style.label("Oblast %s" % Missions.REGIONS[reg].name, 30, Style.ACC, 600)))
	pol.call("Jeskyně", "%d / %d" % [nj, j.size()], Style.INK, func() -> void:
		MenuRyby._text(info, "Jeskyně", 54, Style.INK, 600)
		for x: Dictionary in j:
			var s: Dictionary = Pobyt.st().jeskyne.get(str(x.id), {})
			if Pobyt.objeveno("jeskyne", str(x.id)): MenuRyby._text(info, "%s%s" % [x.jm, "   ·   poklad nalezen" if s.get("truhla", false) else ""], 28, Style.GRN if s.get("truhla", false) else Style.INK)
		MenuRyby._text(info, "Vchod se na břehu ohlásí šipkou ze vzdálenosti 900 metrů. Uvnitř je klíč, zamčená mříž, vládce doupěte a truhla. Skrytou komoru prozradí stěna, která zní dutě.", 28, Style.DIM))
	for t: String in Tajemstvi.NAZVY:
		var L: Array = Jeskyne.mista(reg).tajemstvi.filter(func(x: Dictionary) -> bool: return x.t == t)
		if L.is_empty(): continue
		var n := L.filter(func(x: Dictionary) -> bool: return Pobyt.objeveno("tajemstvi", str(x.id))).size()
		pol.call(Tajemstvi.NAZVY[t], "%d / %d" % [n, L.size()], Style.INK if n > 0 else Style.DIM, func() -> void:
			MenuRyby._text(info, Tajemstvi.NAZVY[t], 54, Style.INK, 600)
			MenuRyby._text(info, {lahev = "Leží u vody. Vzkaz uvnitř označí místo zakopané truhly.", poklad = "Místo prozradí jen vzkaz z lahve. Ke kopání je potřeba lopata.", muzik = "Věž z kamenů na vyhlídce. Za přiložený kámen ukáže další tajemství.", runa = "Znaky na kameni někdy skrývají výrobní postup.", tabor = "Deník, zásoby a výrobní postup po někom, kdo tu byl dřív.", vrak = "Plech, látka a palubní deník."}[t], 30, Style.INK, 400))
	v.add_child(m._ind(Style.label("Starožitnosti   %d / %d" % [Pobyt.st().artefakty.size(), Pobyt.ARTEFAKTY.size()], 30, Style.ACC, 600)))
	for id: String in Pobyt.ARTEFAKTY:
		var ma: bool = id in Pobyt.st().artefakty
		pol.call(Pobyt.ARTEFAKTY[id].n if ma else "Neobjevená starožitnost", "", Style.INK, func() -> void:
			MenuRyby._text(info, Pobyt.ARTEFAKTY[id].n if ma else "Neobjevená starožitnost", 54, Style.INK, 600)
			MenuRyby._text(info, Pobyt.ARTEFAKTY[id].t if ma else "Čeká v truhle v jeskyni nebo pod zemí.", 30, Style.INK if ma else Style.DIM, 400))
	var tx: Array = Pobyt.st().get("texty", [])
	if not tx.is_empty(): v.add_child(m._ind(Style.label("Nalezené texty", 30, Style.ACC, 600)))
	for q: Array in tx: pol.call(str(q[0]), "", Style.INK, func() -> void:
		MenuRyby._text(info, str(q[0]), 54, Style.INK, 600)
		MenuRyby._text(info, str(q[1]), 32, Style.INK, 400))
	m._hint(["back", "Zpět"])
	m._rings()
	if m.first: m.first.grab_focus.call_deferred()
