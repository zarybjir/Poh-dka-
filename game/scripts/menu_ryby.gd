class_name MenuRyby
extends RefCounted
## Obrazovky rybaření: revíry, výbava, atlas a úkoly. Staví je Menu.

const SKUP := [["Pruty", "prut", Vybava.PRUTY], ["Navijáky", "navijak", Vybava.NAVIJAKY], ["Vlasce a šňůry", "vlasec", Vybava.VLASCE], ["Nástrahy", "nastraha", Vybava.NASTRAHY]]
const DRUHY_VOD := {jezero = "jezero", prehrada = "přehrada", more = "moře", nadrz = "nádrž"}

static func _carka(x: float, m := 1) -> String: return (("%." + str(m) + "f") % x).replace(".", ",")

static func _panel(m: Menu, x: float, y: float, w: float) -> VBoxContainer:
	var pc := PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.02, 0.03, 0.04, 0.86)
	ps.set_content_margin_all(36)
	pc.add_theme_stylebox_override("panel", ps)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.position = Vector2(x, y)
	m.add_child(pc)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = w - 72
	v.add_theme_constant_override("separation", 12)
	pc.add_child(v)
	return v

static func _cisti(v: VBoxContainer) -> void:
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	(v.get_parent() as Control).reset_size.call_deferred()

static func _text(v: Control, t: String, size: int, col: Color, w := 500) -> Label:
	var l := Style.label(t, size, col, w)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = v.custom_minimum_size.x
	v.add_child(l)
	return l

static func _seznam(m: Menu, y: float, w: float, h: float) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.position = Vector2(88, y)
	sc.size = Vector2(w, h)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	m.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	sc.add_child(v)
	return v

static func _pruh(v: Container, f: float, col := Style.GRN, w := 360.0) -> void:
	var bg := ColorRect.new()
	bg.color = Color(1, 1, 1, 0.14)
	bg.custom_minimum_size = Vector2(w, 8)
	bg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var fg := ColorRect.new()
	fg.color = col
	fg.size = Vector2(w * clampf(f, 0.0, 1.0), 8)
	bg.add_child(fg)
	v.add_child(bg)

static func _uroven(v: Container) -> void:
	var u := Vybava.uroven()
	var a := Vybava.potreba(u)
	var b := Vybava.potreba(u + 1)
	v.add_child(Style.label("%s   ·   úroveň %d" % [Vybava.titul(), u], 32, Style.INK, 600))
	_pruh(v, float(int(Vybava.st().xp) - a) / maxf(b - a, 1.0))
	v.add_child(Style.label("Do další úrovně %d zkušeností" % (b - int(Vybava.st().xp)), 26, Style.DIM))

# ---------- revíry ----------
static func rybareni(m: Menu) -> void:
	m._shade(1050)
	m._title("Rybaření")
	m._credits_badge()
	var v := m._col(88, 200, 860, 4)
	var regs: Array = Missions.REGIONS.keys().filter(func(r: String) -> bool: return not Dno.seznam(r).is_empty())
	var wx: Array = Missions.WX.keys()
	var o: Dictionary = {r = 0, v = 0, t = 0, w = 1, s = 0}
	for k: String in o: if Game.save.ryby.has("volba") and (Game.save.ryby.volba as Dictionary).has(k): o[k] = int(Game.save.ryby.volba[k])
	Vybava.st().volba = o
	o.r = clampi(o.r, 0, regs.size() - 1)
	var info := _panel(m, 1010, 170, 820)
	var vody := func() -> Array: return Dno.seznam(regs[o.r])
	var ukaz := func() -> void: _revir(info, regs[o.r], vody.call()[clampi(o.v, 0, vody.call().size() - 1)])
	var obn: Array[Callable] = []
	m._opt(v, "Oblast", func() -> String: return Missions.REGIONS[regs[o.r]].name, func(d: int) -> void:
		o.r = posmod(o.r + d, regs.size())
		o.v = 0
		for f in obn: f.call()
		ukaz.call())
	var vb := m._opt(v, "Voda", func() -> String: return str(vody.call()[clampi(o.v, 0, vody.call().size() - 1)].name), func(d: int) -> void:
		o.v = posmod(o.v + d, vody.call().size())
		ukaz.call())
	obn.append(func() -> void: vb.focus_exited.emit())
	m._opt(v, "Denní doba", func() -> String: return Menu.TIMES[o.t][0], func(d: int) -> void: o.t = posmod(o.t + d, Menu.TIMES.size()))
	m._opt(v, "Počasí", func() -> String: return Missions.WX[wx[o.w]], func(d: int) -> void: o.w = posmod(o.w + d, wx.size()))
	m._opt(v, "Začátek", func() -> String: return ["V člunu vedle letounu", "V letounu ve vzduchu"][o.s], func(d: int) -> void: o.s = posmod(o.s + d, 2))
	v.add_child(m._gap(18))
	m._btn(v, "Vyplout", func() -> void:
		var r: String = regs[o.r]
		var t: Array = Menu.TIMES[o.t]
		var c := Missions.free_flight(r, wx[o.w], t[1], t[2], 0, o.t == 5)
		c.name = "Rybaření"
		c.desc = "%s. Lov z člunu, letoun Ledňáček kotví poblíž." % vody.call()[o.v].name
		c.letoun = "p9"
		if o.s == 0:
			c.start_voda = o.v
			c.start_clun = true
		Game.store()
		m.app.start(c), 42)
	m._btn(v, "Výbava", func() -> void: m.app.go("ryb_vybava"), 38)
	m._btn(v, "Dílna", func() -> void: m.app.go("ryb_dilna"), 38)
	m._btn(v, "Atlas ryb    %d / %d" % [(Vybava.st().atlas as Dictionary).size(), Ryby.DB.size()], func() -> void: m.app.go("ryb_atlas"), 38)
	m._btn(v, "Úkoly a výjimečné ryby    %d / %d" % [Vybava.UKOLY.filter(func(u: Dictionary) -> bool: return Vybava.hotovo(u)).size(), Vybava.UKOLY.size()], func() -> void: m.app.go("ryb_ukoly"), 38)
	v.add_child(m._gap(14))
	var uv := VBoxContainer.new()
	uv.add_theme_constant_override("separation", 8)
	_uroven(uv)
	v.add_child(m._ind(uv))
	ukaz.call()
	m._hint(["accept", "Potvrdit", "back", "Zpět"])

static func _revir(info: VBoxContainer, r: String, w: Dictionary) -> void:
	_cisti(info)
	var pic := "res://ui/%s.webp" % r
	if ResourceLoader.exists(pic):
		var t := TextureRect.new()
		t.texture = load(pic)
		t.custom_minimum_size = Vector2(748, 250)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		info.add_child(t)
	_text(info, w.name, 54, Style.INK, 600)
	var plocha: float = w.area
	_text(info, "%s   ·   %s   ·   hloubka až %d m" % [str(DRUHY_VOD.get(w.kind, "voda")).capitalize(), "%s km²" % _carka(plocha, 1) if plocha >= 0.95 else "%d ha" % maxi(int(plocha * 100.0), 1), int(w.depth)], 28, Style.ACC)
	var zn: Array[String] = []
	var ne := 0
	for id in Ryby.druhy(r, w):
		if Vybava.st().atlas.has(id): zn.append(Ryby.DB[id].n)
		else: ne += 1
	if not zn.is_empty(): _text(info, "Ulovené druhy: " + ", ".join(zn), 28, Style.INK, 400)
	if ne > 0: _text(info, "Druhů, které tu zbývá objevit: %d" % ne, 28, Style.GRN)
	for l: Dictionary in Ryby.LEGENDY:
		if l.r != r or (l.v != "" and l.v != w.name): continue
		var mam: bool = Vybava.st().legendy.has(l.id)
		_text(info, "Výjimečná ryba: %s%s" % [l.n, "   ·   ulovena" if mam else ""], 30, Style.GRN if mam else Style.ACC)
		if not mam: _text(info, l.t, 26, Color(Style.INK, 0.85), 400)

# ---------- výbava ----------
static func vybava(m: Menu, drz := "") -> void:
	for c in m.get_children(): c.queue_free()
	m.first = null
	if m.app.sim: m._dim(0.55)
	m._shade(1050)
	m._title("Výbava")
	m._credits_badge()
	var v := _seznam(m, 190, 860, 880)
	var info := _panel(m, 1010, 190, 820)
	var s := Vybava.st()
	var u := Vybava.uroven()
	for sk: Array in SKUP:
		v.add_child(m._ind(Style.label(sk[0], 30, Style.ACC, 600)))
		var d: Dictionary = sk[2]
		for id: String in d:
			var x: Dictionary = d[id]
			var mam := Vybava.ma(id)
			var nos: bool = s[sk[1]] == id
			var b := _polozka(m, v, x.n, "nasazeno" if nos else ("" if mam else ("úroveň %d" % x.ur if u < int(x.ur) else Style.num(x.cena))), Style.GRN if nos else (Style.INK if mam else (Style.DIM if u < int(x.ur) else Style.ACC)))
			b.focus_entered.connect(func() -> void: _vec(info, sk[1], id))
			b.pressed.connect(func() -> void:
				if mam:
					s[sk[1]] = id
					if not Vybava.srovnej() and sk[1] == "prut": Sfx.play("ui_error")
					elif sk[1] == "nastraha" and Vybava.techniky().is_empty(): pass
					Sfx.play("ui_select")
				elif u >= int(x.ur) and Vybava.koupit(id, x.cena):
					Sfx.play("unlock")
					if not sk[1] == "nastraha" or not Vybava.techniky(s.prut, id).is_empty(): s[sk[1]] = id
					Vybava.srovnej()
				else:
					Sfx.play("ui_error")
					return
				Game.store()
				_do_hry(m)
				vybava(m, id))
			if id == drz: m.first = b
	v.add_child(m._ind(Style.label("Člun", 30, Style.ACC, 600)))
	for id: String in Vybava.CLUN:
		var x: Dictionary = Vybava.CLUN[id]
		var l := int(s.clun[id])
		var mx: int = (x.ceny as Array).size()
		var cena: int = 0 if l >= mx else x.ceny[l]
		var ur: int = 0 if l >= mx else x.ur[l]
		var b := _polozka(m, v, "%s: %s" % [x.n, x.st[l]], "nejvyšší" if l >= mx else ("úroveň %d" % ur if u < ur else Style.num(cena)), Style.GRN if l >= mx else (Style.DIM if u < ur else Style.ACC))
		b.focus_entered.connect(func() -> void:
			_cisti(info)
			_text(info, x.n, 54, Style.INK, 600)
			if x.has("t"): _text(info, x.t, 30, Style.INK, 400)
			for i in (x.st as Array).size(): _text(info, ("●  " if i <= l else "○  ") + str(x.st[i]) + ("" if i <= l else "   ·   úroveň %d   ·   %s kreditů" % [x.ur[i - 1], Style.num(x.ceny[i - 1])]), 30, Style.INK if i <= l else Style.DIM))
		b.pressed.connect(func() -> void:
			if l >= mx or u < ur or Game.save.credits < cena:
				Sfx.play("ui_error")
				return
			Game.save.credits -= cena
			s.clun[id] = l + 1
			Sfx.play("unlock")
			Game.store()
			vybava(m, id))
		if id == drz: m.first = b
	m._hint(["accept", "Nasadit nebo koupit", "back", "Zpět"])
	m._rings()
	if m.first: m.first.grab_focus.call_deferred()

static func _polozka(m: Menu, v: Container, t: String, vpravo: String, col: Color) -> Button:
	var b := Style.button(t, 33)
	v.add_child(b)
	if m.first == null: m.first = b
	var l := Style.label(vpravo, 30, col)
	b.add_child(l)
	l.anchor_left = 1.0
	l.anchor_right = 1.0
	l.anchor_bottom = 1.0
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.offset_right = -24
	l.offset_left = -24
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_entered.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.05, 0.06, 0.07)))
	l.set_meta("col", col)
	b.set_meta("vpravo", l)
	b.focus_exited.connect(func() -> void: l.add_theme_color_override("font_color", l.get_meta("col")))
	return b

static func _do_hry(m: Menu) -> void:
	if m.app.sim and m.app.sim.rybar and m.app.sim.rybar.active:
		m.app.sim.rybar.udice.obnov()

static func _vec(info: VBoxContainer, k: String, id: String) -> void:
	_cisti(info)
	var s := Vybava.st()
	match k:
		"prut":
			var x: Dictionary = Vybava._s_dily("prut", id, Vybava.PRUTY)
			_text(info, x.n, 54, Style.INK, 600)
			_text(info, x.t, 30, Style.INK, 400)
			_text(info, "Nosnost %s kg   ·   dohoz %d m   ·   nástrahy %d až %d g" % [_carka(x.zat), x.hod, x.gr[0], x.gr[1]], 28, Style.DIM)
			_text(info, "Způsoby lovu: " + ", ".join((x.tech as Array).map(func(t: String) -> String: return Vybava.TECH[t][0].to_lower())), 28, Style.ACC)
		"navijak":
			var x: Dictionary = Vybava._s_dily("navijak", id, Vybava.NAVIJAKY)
			_text(info, x.n, 54, Style.INK, 600)
			_text(info, x.t, 30, Style.INK, 400)
			_text(info, "Brzda do %s kg   ·   navíjení %s m/s   ·   %d m na cívce" % [_carka(x.brzda), _carka(x.v, 2), x.m], 28, Style.DIM)
		"vlasec":
			var x: Dictionary = Vybava.VLASCE[id]
			_text(info, x.n, 54, Style.INK, 600)
			_text(info, "Nosnost %s kg" % _carka(x.kg), 30, Style.INK)
			_text(info, "Viditelnost pro ryby: %s" % ("nízká" if x.vid < 0.15 else ("střední" if x.vid < 0.45 else "vysoká")), 28, Style.DIM)
			_text(info, "Pružný, tlumí prudké výpady." if x.pr > 0.8 else ("Méně pružný." if x.pr > 0.4 else "Téměř nepruží, záběr je cítit i z hloubky."), 28, Style.DIM)
			if x.zub > 0.4: _text(info, "Odolá ostrým zubům.", 28, Style.DIM)
		"nastraha":
			var x: Dictionary = Vybava.NASTRAHY[id]
			_text(info, x.n, 54, Style.INK, 600)
			_text(info, x.t, 30, Style.INK, 400)
			_text(info, "Váha %d g   ·   %s" % [x.g, "plave" if x.kl <= 0.0 else "klesá %s m/s" % _carka(x.kl)] + ("   ·   vede se v hloubce %s m" % _carka(x.hl) if x.has("hl") else ""), 28, Style.DIM)
			_text(info, "Způsoby lovu: " + ", ".join((x.tech as Array).map(func(t: String) -> String: return Vybava.TECH[t][0].to_lower())), 28, Style.ACC)
			if Vybava.techniky(s.prut, id).is_empty(): _text(info, "S prutem „%s“ ji nejde použít." % Vybava.prut().n, 28, Style.RED)
	if k in ["prut", "navijak"] and Vybava.ma(id): _text(info, "Vylepšení v dílně: %d z %d   ·   ulovených ryb: %d" % [Vybava.stupne(k, id), (Vybava.DILY[k] as Dictionary).size() * 3, Vybava.uziti(id)], 28, Style.GRN)
	_text(info, "Sestava teď: %s, %s, %s" % [Vybava.prut().n, Vybava.navijak().n, Vybava.vlasec().n], 26, Color(Style.INK, 0.7), 400)
	_text(info, "Největší bezpečný tah %s kg" % _carka(minf(Vybava.nosnost(), 99.0)), 26, Color(Style.INK, 0.7), 400)

# ---------- dílna ----------
const VLASTNOST := {zat = ["Nosnost", " kg", 1], hod = ["Dohoz", " m", 0], brzda = ["Brzda do", " kg", 1], v = ["Navíjení", " m/s", 2], m = ["Vlasec na cívce", " m", 0]}
const PODIL := {cit = "Čas na zásek", paka = "Účinek klopení prutu", chod = "Namáhání vlasce", drzi = "Uvolňování háčku", vid = "Viditelnost vlasce", vab = "Četnost záběrů"}

static func dilna(m: Menu, drz := "") -> void:
	for c in m.get_children(): c.queue_free()
	m.first = null
	if m.app.sim: m._dim(0.55)
	m._shade(1050)
	m._title("Dílna")
	m._credits_badge()
	var v := _seznam(m, 190, 860, 880)
	var info := _panel(m, 1010, 190, 820)
	var s := Vybava.st()
	var obn: Array[Callable] = [] # po výměně prutu se řádky přepíšou na místě
	for sk: Array in [["prut", "Prut", Vybava.PRUTY], ["navijak", "Naviják", Vybava.NAVIJAKY]]:
		var k: String = sk[0]
		v.add_child(m._ind(Style.label(sk[1], 30, Style.ACC, 600)))
		var l: Array = (sk[2] as Dictionary).keys().filter(func(id: String) -> bool: return Vybava.ma(id))
		var b := m._opt(v, "Vybraný", func() -> String: return sk[2][s[k]].n, func(d: int) -> void:
			if l.size() < 2: return
			s[k] = l[posmod(l.find(s[k]) + d, l.size())]
			Vybava.srovnej()
			Game.store()
			_do_hry(m)
			for f in obn: f.call()
			_vec(info, k, s[k]))
		b.focus_entered.connect(func() -> void: _vec(info, k, s[k]))
		if m.first == null: m.first = b
		for d: String in Vybava.DILY[k]: obn.append(_dil(m, v, info, k, d, drz))
	v.add_child(m._ind(Style.label("Koncová výbava, společná pro všechny pruty", 30, Style.ACC, 600)))
	for d: String in Vybava.DILY.konec: _dil(m, v, info, "konec", d, drz)
	m._hint(["accept", "Vylepšit", "back", "Zpět"])
	m._rings()
	if m.first: m.first.grab_focus.call_deferred()

## Řádek jednoho dílu; vrací funkci, která ho přepíše podle právě vybraného prutu nebo navijáku
static func _dil(m: Menu, v: Container, info: VBoxContainer, sk: String, d: String, drz: String) -> Callable:
	var id := func() -> String: return "konec" if sk == "konec" else str(Vybava.st()[sk])
	var b := _polozka(m, v, "", "", Style.INK)
	var ref := func() -> void:
		var q: Dictionary = Vybava.DILY[sk][d]
		var n := Vybava.dalsi(sk, id.call(), d)
		var pr := Vybava.brani(sk, id.call(), d)
		var l: Label = b.get_meta("vpravo")
		b.text = "%s: %s" % [q.n, str(q.st[Vybava.stupen(sk, id.call(), d)]).to_lower()]
		l.text = "nejvyšší"
		match pr:
			"uroven": l.text = "úroveň %d" % n.ur
			"ryby": l.text = "ryby %d / %d" % [Vybava.uziti(id.call()), n.ryb]
			"", "kredity": l.text = Style.num(n.cena)
		l.set_meta("col", Style.GRN if pr == "nejvyssi" else (Style.ACC if pr == "" else Style.DIM))
		if not b.has_focus(): l.add_theme_color_override("font_color", l.get_meta("col"))
	ref.call()
	b.focus_entered.connect(func() -> void: _dil_info(info, sk, id.call(), d))
	b.pressed.connect(func() -> void:
		if not Vybava.vylepsit(sk, id.call(), d):
			Sfx.play("ui_error")
			return
		Sfx.play("unlock")
		_do_hry(m)
		dilna(m, sk + d))
	if drz == sk + d: m.first = b
	return ref

static func _hodnota(sk: String, id: String, q: Dictionary, l: int) -> String:
	var k: float = q.k[l]
	if VLASTNOST.has(q.v):
		var z: Array = VLASTNOST[q.v]
		return _carka(float((Vybava.PRUTY if sk == "prut" else Vybava.NAVIJAKY)[id][q.v]) * k, z[2]) + str(z[1])
	return "%d %%" % roundi(k * 100.0)

static func _dil_info(info: VBoxContainer, sk: String, id: String, d: String) -> void:
	_cisti(info)
	var q: Dictionary = Vybava.DILY[sk][d]
	var l := Vybava.stupen(sk, id, d)
	var n := Vybava.dalsi(sk, id, d)
	_text(info, q.n, 54, Style.INK, 600)
	_text(info, q.t, 30, Style.INK, 400)
	_text(info, VLASTNOST[q.v][0] if VLASTNOST.has(q.v) else PODIL[q.v], 30, Style.ACC)
	for i in 4: _text(info, "%s  %s   ·   %s" % ["●" if i <= l else "○", q.st[i], _hodnota(sk, id, q, i)], 30, Style.GRN if i == l else (Style.INK if i < l or i == l + 1 else Style.DIM))
	if n.is_empty():
		_text(info, "Nejvyšší stupeň", 28, Style.GRN)
		return
	var u := Vybava.uroven()
	_text(info, "Další stupeň: %s kreditů" % Style.num(n.cena), 28, Style.INK if Game.save.credits >= int(n.cena) else Style.RED)
	if u < int(n.ur): _text(info, "Potřebná úroveň rybáře: %d, teď %d" % [n.ur, u], 28, Style.RED)
	if int(n.ryb) > 0:
		var ma := Vybava.uziti(id)
		_text(info, "Ryby ulovené s %s: %d z %d" % ["tímto prutem" if sk == "prut" else "tímto navijákem", mini(ma, n.ryb), n.ryb], 28, Style.GRN if ma >= int(n.ryb) else Style.RED)
		_pruh(info, float(ma) / float(n.ryb))

# ---------- atlas ----------
static func atlas(m: Menu) -> void:
	if m.app.sim: m._dim(0.55)
	m._shade(900)
	m._title("Atlas ryb")
	var s := Vybava.st()
	var v := _seznam(m, 190, 700, 880)
	var info := _panel(m, 830, 170, 1000)
	var kde: String = m.app.world.region.id if m.app.world else ""
	var tady: Array[String] = []
	if kde != "": for l: Dictionary in Dno.seznam(kde): for id in Ryby.druhy(kde, l): if not id in tady: tady.append(id)
	var ids: Array = Ryby.DB.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var x := int(a in tady) * 2 + int(s.atlas.has(a))
		var y := int(b in tady) * 2 + int(s.atlas.has(b))
		return str(Ryby.DB[a].n).naturalnocasecmp_to(Ryby.DB[b].n) < 0 if x == y else x > y)
	for id: String in ids:
		var mam: bool = s.atlas.has(id)
		var b := _polozka(m, v, Ryby.DB[id].n if mam else "Neulovený druh", Ryby.kg_text(s.atlas[id].kg) if mam else ("v této oblasti" if id in tady else ""), Style.INK if mam else Style.DIM)
		if not mam: b.modulate.a = 0.75
		b.focus_entered.connect(func() -> void: _druh(info, id, mam))
	m._hint(["back", "Zpět"])

static func _druh(info: VBoxContainer, id: String, mam: bool) -> void:
	_cisti(info)
	var d: Dictionary = Ryby.DB[id]
	var f := "res://models/ryby/%s.webp" % id
	if ResourceLoader.exists(f):
		var t := TextureRect.new()
		t.texture = load(f)
		t.custom_minimum_size = Vector2(928, 380)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.material = null if mam else _silueta()
		info.add_child(t)
	_text(info, d.n if mam else "Neulovený druh", 54, Style.INK, 600)
	var kde: Array[String] = []
	for r: String in Missions.REGIONS:
		for w: Dictionary in Dno.seznam(r):
			if id in Ryby.druhy(r, w):
				kde.append(Missions.REGIONS[r].name)
				break
	_text(info, "Výskyt: " + ", ".join(kde), 28, Style.ACC)
	_text(info, "Hloubka %s až %d m   ·   %s" % [_carka(d.hl[0], 0 if float(d.hl[0]) >= 1.0 else 1), int(d.hl[1]), {dno = "u dna", sloupec = "ve sloupci", hladina = "u hladiny"}[d.vr]], 28, Style.INK)
	var ca: Array = d.cas
	var nej := ca.find(ca.max())
	_text(info, "Nejaktivnější: " + ["svítání a soumrak", "den", "noc"][nej], 28, Style.INK)
	if not mam: return
	var na: Dictionary = d.na
	var l: Array = na.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return float(na[a]) > float(na[b]))
	_text(info, "Nástrahy: " + ", ".join(l.slice(0, 4).map(func(n: String) -> String: return str(Vybava.NASTRAHY[n].n).to_lower())), 28, Style.INK)
	if str(d.get("o", "")) != "": _text(info, d.o, 28, Color(Style.INK, 0.85), 400)
	var z: Dictionary = Vybava.st().atlas[id]
	_text(info, "Největší: %s, %d cm   ·   %s   ·   %s" % [Ryby.kg_text(z.kg), int(z.cm), Ryby.TRIDY[Ryby.trida(id, z.kg)], z.voda], 28, Style.GRN)
	_text(info, "Uloveno celkem: %d" % int(z.n), 28, Style.DIM)

# ---------- úkoly ----------
static func ukoly(m: Menu) -> void:
	if m.app.sim: m._dim(0.55)
	m._shade(1050)
	m._title("Úkoly a výjimečné ryby")
	var v := _seznam(m, 190, 860, 880)
	var info := _panel(m, 1010, 190, 820)
	var l: Array = Vybava.UKOLY.duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(Vybava.hotovo(a)) * 100 + Vybava.UKOLY.find(a) < int(Vybava.hotovo(b)) * 100 + Vybava.UKOLY.find(b))
	v.add_child(m._ind(Style.label("Úkoly", 30, Style.ACC, 600)))
	for u: Dictionary in l:
		var ok := Vybava.hotovo(u)
		var b := _polozka(m, v, u.n, "splněno" if ok else "%d / %d" % [Vybava.postup(u), u.c], Style.GRN if ok else Style.INK)
		b.focus_entered.connect(func() -> void:
			_cisti(info)
			_text(info, u.n, 54, Style.INK, 600)
			_text(info, u.t, 32, Style.INK, 400)
			_pruh(info, 1.0 if ok else float(Vybava.postup(u)) / float(u.c))
			_text(info, "Odměna: %d zkušeností a %s kreditů" % [u.xp, Style.num(u.kr)], 28, Style.GRN if ok else Style.ACC))
	v.add_child(m._ind(Style.label("Výjimečné ryby", 30, Style.ACC, 600)))
	for q: Dictionary in Ryby.LEGENDY:
		var mam: bool = Vybava.st().legendy.has(q.id)
		var b := _polozka(m, v, q.n, "ulovena" if mam else Missions.REGIONS[q.r].name, Style.GRN if mam else Style.DIM)
		b.focus_entered.connect(func() -> void:
			_cisti(info)
			_text(info, q.n, 54, Style.INK, 600)
			_text(info, "%s   ·   %s" % [Ryby.DB[q.d].n, Missions.REGIONS[q.r].name], 30, Style.ACC)
			_text(info, q.t, 32, Style.INK, 400)
			if mam: _text(info, "Uloveno: %s" % Ryby.kg_text(Vybava.st().legendy[q.id].kg), 30, Style.GRN))
	m._hint(["back", "Zpět"])

static var _sil: ShaderMaterial
## Neulovený druh: jen obrys, světlejší než pozadí panelu
static func _silueta() -> ShaderMaterial:
	if _sil == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(0.20, 0.235, 0.27, texture(TEXTURE, UV).a); }"
		_sil = ShaderMaterial.new()
		_sil.shader = sh
	return _sil
