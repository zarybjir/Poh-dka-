extends "res://tests/pobyt.gd"
## Výroba, stanice, stavby, tajemství a události bez grafiky
func nic() -> void: Pobyt.st().veci.clear()

func _ready() -> void:
	Game.save.plane = "p9"
	Game.save.erase("pobyt")
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	var reg: String = Game.args.get("region", "hallstatt")
	app.start(Missions.free_flight(reg, "polojasno", 35.0, 200.0, 0, true))
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	app.sim.set_process(false)
	r = app.sim.rybar
	t = r.tabor
	c = r.chodec
	var P := Vector2(float(Game.args.get("x", "3440")), float(Game.args.get("z", "-2786")))
	r._do_clunu(app.sim.player.global_position, 0.0)
	postav(P)
	r._stav("breh")
	t.zapni(true)
	krok(30)
	print("== postupy")
	var s := Pobyt.st()
	for q: Dictionary in Pobyt.VYROBA: # každá surovina i nářadí v postupu existuje a dá se získat
		for k: String in q.z: if not Pobyt.VECI.has(k): ov(false, "%s: neznámá surovina %s" % [q.id, k])
		if q.get("nastroj", false) and not Pobyt.NASTROJE.has(q.id): ov(false, "neznámé nářadí %s" % q.id)
		if not Pobyt.OBORY.has(q.o): ov(false, "neznámý obor %s" % q.o)
		if q.get("stavba", false) != Pobyt.STAVBY.has(q.id): ov(false, "stavba %s" % q.id)
	ov(Pobyt.proc_ne("luk_s").begins_with("Neznámý"), "neznámý postup: %s" % Pobyt.proc_ne("luk_s"))
	Pobyt.st().plany = []
	while Pobyt.novy_plan() != "": pass
	ov(s.plany.size() == Pobyt.VYROBA.filter(func(q: Dictionary) -> bool: return q.get("plan", false)).size(), "postupů k nalezení %d" % s.plany.size())
	Pobyt.u_ceho = {}
	ov(Pobyt.proc_ne("nuz_z").begins_with("Vyrábí"), "bez stolu: %s" % Pobyt.proc_ne("nuz_z"))
	for q: Dictionary in Pobyt.VYROBA:
		if q.get("stavba", false): continue
		nic()
		Pobyt.u_ceho = {stul = true, pec = true, ohen = true}
		if q.has("n") and not Pobyt.nastroj(q.n): s.nastroje.append(q.n)
		for k: String in q.z: Pobyt.pridej(k, int(q.z[k]))
		var pred := Pobyt.mam(q.id) if Pobyt.VECI.has(q.id) else 0
		if q.id in s.nastroje: s.nastroje.erase(q.id)
		var ok := Pobyt.vyrob(q.id)
		if not ok or (Pobyt.VECI.has(q.id) and Pobyt.mam(q.id) <= pred): ov(false, "%s: %s" % [q.id, Pobyt.proc_ne(q.id)])
	ov(s.nastroje.size() == Pobyt.NASTROJE.size(), "vyrobeno všechno nářadí: %d z %d" % [s.nastroje.size(), Pobyt.NASTROJE.size()])
	ov(Pobyt.stupen("sekera") == 3 and Pobyt.stupen("luk") == 2 and Pobyt.stupen("odev") == 2, "stupně nářadí")
	for id: String in Tabor.V_RUCE: t._vyber(id)
	print("== stavby")
	nic()
	var i := 0
	for id: String in Pobyt.STAVBY:
		for k: String in Pobyt.recept(id).z: Pobyt.pridej(k, int(Pobyt.recept(id).z[k]))
		var n := Pobyt.stavby(reg).size()
		t.stav(id)
		var kde := Vector2.INF
		for q in 260:
			var u := P + Vector2.from_angle(q * 2.4) * (4.0 + q * 0.35)
			postav(u, q * 0.7)
			t._misto()
			if t._duch_ok:
				kde = u
				break
		if not kde.is_finite():
			ov(false, "%s: nenašlo se místo" % id)
			t.zrus()
			continue
		t.potvrd()
		await cekej(1.0)
		krok(20)
		ov(Pobyt.stavby(reg).size() == n + 1, "stojí %s" % id)
		i += 1
	var u := {}
	for q in t._st: u[q.d.t] = q
	var bez := func(id: String) -> void: postav(Vector2(u[id].d.x, u[id].d.z) + Vector2(0, 1.4 if id != "srub" else 3.2), 0.0)
	bez.call("stul")
	krok(20)
	ov(Pobyt.u_ceho.get("stul", false), "stůl je na dosah")
	bez.call("pec")
	krok(20)
	ov(Pobyt.u_ceho.get("pec", false), "pec je na dosah")
	nic()
	Pobyt.pridej("maso", 4)
	Pobyt.pridej("klacek", 1)
	t._akce_stavby(u.udirna, "naloz")
	ov(Pobyt.mam("maso") == 0 and int(u.udirna.d.nal.maso) == 4, "udírna naložená: %s" % t._co_se_stavbou(u.udirna).text)
	s.cas = float(s.cas) + 260.0
	ov(t._co_se_stavbou(u.udirna).akce == "vezmi_u", "po čase: %s" % t._co_se_stavbou(u.udirna).text)
	t._akce_stavby(u.udirna, "vezmi_u")
	ov(Pobyt.mam("uzene") == 4, "uzené %d" % Pobyt.mam("uzene"))
	s.cas = float(s.cas) + 700.0
	ov(t._co_se_stavbou(u.past).akce == "past", "oko: %s" % t._co_se_stavbou(u.past).text)
	t._akce_stavby(u.past, "past")
	ov(Pobyt.mam("maso") == 1, "z oka maso")
	u.sberac.d.l = 2.4
	s.voda = 20.0
	t._akce_stavby(u.sberac, "napij")
	ov(float(s.voda) >= 50.0 and float(u.sberac.d.l) < 1.5, "voda ze sběrače")
	bez.call("stul")
	t._vyber("sekera")
	for q in 4: t._rozeber(Vector2(c.p.x, c.p.z), Vector2(0, -1))
	ov(not t._st.any(func(q: Dictionary) -> bool: return q.d.t == "stul"), "sekera stůl rozebrala, zpět %s" % s.veci)
	print("== léky a šípy")
	nic()
	s.zdravi = 40.0
	Pobyt.pridej("obvaz", 1)
	Pobyt.pridej("mast", 1)
	ov(Pobyt.nejlepsi_lek() == "mast", "na 60 bodů: %s" % Pobyt.nejlepsi_lek())
	Pobyt.snez("mast")
	ov(int(s.zdravi) == 85 and Pobyt.nejlepsi_lek() == "obvaz", "zdraví %d" % int(s.zdravi))
	Pobyt.pridej("sip", 3)
	Pobyt.pridej("sip_o", 2)
	s.sipy = "sip_o"
	ov(Pobyt.sipy() == "sip_o", "vybrané šípy")
	print("== tajemství")
	var T := r.taj
	ov(T.L.size() == Jeskyne.mista(reg).tajemstvi.size(), "míst %d" % T.L.size())
	var hotovo := {}
	for k in T.L.size():
		var x: Dictionary = T.L[k]
		if hotovo.has(x.t) or x.t == "poklad": continue
		hotovo[x.t] = true
		nic()
		Pobyt.pridej("kamen", 2)
		var ok := false
		for z in 8: # přijít z některé strany, kam se dá stoupnout
			var a := z * TAU / 8.0
			postav(Vector2(x.x, x.z) + Vector2(sin(a), -cos(a)) * -1.7, a)
			for q in 6:
				T._t = 0.0
				T.krok(0.7)
			t._zamer()
			if t.cil.get("t", "") == "taj":
				ok = true
				break
		ov(ok, "%s: %s" % [x.t, t.cil.get("text", "nic")])
		if ok: t.akce()
		ov(T._hotovo(x), "   zapsáno, v batohu %s" % s.veci)
		if x.t == "lahev":
			var p: Dictionary = T.L[int(x.cil)]
			ov(not T.poklad().is_empty(), "   poklad na mapě, %.0f m" % T.poklad().d)
			postav(Vector2(p.x, p.z) + Vector2(0, 1.4), 0.0)
			for q in 6:
				T._t = 0.0
				T.krok(0.7)
			t._vyber("lopata")
			for q in 6: T.kopej(Vector2(c.p.x, c.p.z), Vector2(0, -1))
			ov(T._hotovo(p), "   truhla vykopaná: %s, starožitnosti %s" % [s.veci, s.artefakty])
	print("   nejbližší: ", T.nejblizsi())
	print("== události")
	postav(P)
	for d: String in Udalosti.NAZVY:
		var ok := false
		for q in 12:
			if r.uda.spust(d):
				ok = true
				break
		ov(ok, "%s začala" % d)
		if not ok: continue
		nic()
		for q in 60 * 40: r.uda.krok(1.0 / 60.0)
		if d in ["zasilka", "meteorit", "otres"]:
			ov(r.uda.ted.zem, "   je na zemi %.0f m odsud" % r.uda.ukazatel().d)
			var p: Vector3 = r.uda.ted.p
			postav(Vector2(p.x, p.z) + Vector2(0, 1.5), 0.0)
			if d == "otres":
				for q in 8: r.uda.kopni(Vector2(c.p.x, c.p.z), Vector2(0, -1), 1)
			else:
				for q in 4: if not r.uda.ted.is_empty(): r.uda.akce(r.uda.cil(Vector2(c.p.x, c.p.z), Vector2(0, -1)))
				r.uda.krok(0.1)
			ov(not s.veci.is_empty() and r.uda.ted.is_empty(), "   zisk %s" % s.veci)
			postav(P)
		elif d == "bludicka":
			var a := Vector2(r.uda.ted.p.x, r.uda.ted.p.z)
			var kam: Vector2 = r.uda.ted.kam
			for q in 60 * 20:
				if r.uda.ted.is_empty(): break
				postav(Vector2(r.uda.ted.p.x, r.uda.ted.p.z) - (kam - a).normalized() * 5.0)
				r.uda.krok(1.0 / 60.0)
			ov(r.uda.ted.is_empty() or Vector2(r.uda.ted.p.x, r.uda.ted.p.z).distance_to(kam) < a.distance_to(kam) - 40.0, "   vede k cíli")
			postav(P)
		print("      zvěř: ", r.zver.L.map(func(z: Dictionary) -> String: return z.d))
		r.zver.konec()
		r.uda.konec()
	print("== zápis")
	Game.store()
	var z: Dictionary = JSON.parse_string(JSON.stringify(Game.save.pobyt))
	ov(z.objevy.size() == s.objevy.size() and z.stavby[reg].size() == Pobyt.stavby(reg).size(), "uložená hra má %d kB" % (JSON.stringify(z).length() / 1024))
	print("CHYB: ", chyb)
	get_tree().quit(1 if chyb else 0)
