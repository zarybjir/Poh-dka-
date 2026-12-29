extends Node
## Pobyt na břehu bez grafiky: sběr, výroba, oheň, vaření, kácení, srub, spánek a vyčerpání. --region= --x= --z= (louka nebo les u vody)
var chyb := 0
var r: Rybar
var t: Tabor
var c: Chodec
func ov(ok: bool, co: String) -> void:
	print("  ", "ok   " if ok else "CHYBA ", co, "   (hra stojí)" if get_tree().paused else "")
	if not ok: chyb += 1

func krok(n: int, vst := {}) -> void:
	for i in n:
		r._in = {x = 0.0, y = 0.0, rt = 0.0, lt = 0.0}
		r._in.merge(vst, true)
		r.step(1.0 / 60.0)

func cekej(s: float) -> void: await get_tree().create_timer(s, false).timeout
func plny() -> void: for k: String in ["klacek", "kamen", "vlakno", "poleno", "kapradi"]: Pobyt.st().veci[k] = int(Pobyt.VECI[k].max)
func postav(at: Vector2, kam := 0.0) -> void:
	c.postav(Vector3(at.x, 0, at.y), kam)
	r.yaw = kam

func _ready() -> void:
	var a := Game.args
	Game.save.plane = "p9"
	Game.save.erase("pobyt")
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	app.start(Missions.free_flight(a.get("region", "hallstatt"), "polojasno", 35.0, 200.0, 0))
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	app.sim.set_process(false)
	r = app.sim.rybar
	t = r.tabor
	c = r.chodec
	var P := Vector2(float(a.get("x", "3440")), float(a.get("z", "-2786")))
	r._do_clunu(app.sim.player.global_position, 0.0)
	postav(P)
	r._stav("breh")
	t.zapni(true)
	krok(30)
	# --- sběr: obejít okolí a sebrat všechno na dosah
	var druhy := {}
	for x: Dictionary in t._zive.values(): if not x.is_empty(): druhy[x.id] = int(druhy.get(x.id, 0)) + 1
	print("v dohledu leží: ", druhy)
	ov(druhy.size() >= 3, "v okolí jsou aspoň tři druhy věcí")
	var seb := 0
	for x: Dictionary in t._zive.values().duplicate():
		if x.is_empty(): continue
		postav(Vector2(x.p.x, x.p.z + 0.9), 0.0)
		t._zamer()
		if t.cil.get("t", "") != "nalez": continue
		var pred := Pobyt.mam(t.cil.x.id)
		t.akce()
		if Pobyt.mam(t.cil.x.id if t.cil.has("x") else x.id) >= pred: seb += 1
		if seb > 25: break
	ov(seb > 8, "sebráno %d věcí, batoh %s" % [seb, Pobyt.st().veci])
	postav(P + Vector2(200, 0))
	krok(80)
	postav(P)
	krok(80)
	var zpet := 0
	for x: Dictionary in t._zive.values(): if not x.is_empty(): zpet += 1
	var puv := 0
	for k: String in druhy: puv += druhy[k]
	ov(zpet < puv, "sebrané věci se hned nevrátí (%d z %d)" % [zpet, puv])
	# --- výroba
	plny()
	for id: String in ["nuz", "sekera", "luk", "sip", "pochoden"]: ov(Pobyt.vyrob(id), "výroba: %s" % Pobyt.nazev(id))
	ov(not Pobyt.vyrob("nuz"), "druhý nůž nejde")
	ov(not Pobyt.vyrob("odev"), "oděv bez kůží nejde")
	# --- kácení
	t._vyber("sekera")
	ov(t.ruka == "sekera", "sekera v ruce")
	var st := {}
	for i in range(int((P.x + 12288) / app.world.forest.CELL) - 14, int((P.x + 12288) / app.world.forest.CELL) + 14):
		for j in range(int((P.y + 12288) / app.world.forest.CELL) - 14, int((P.y + 12288) / app.world.forest.CELL) + 14):
			var s := c.strom(i, j)
			if not s.is_empty() and (st.is_empty() or Vector2(s.p.x, s.p.z).distance_to(P) < Vector2(st.p.x, st.p.z).distance_to(P)): st = s
	ov(not st.is_empty(), "v okolí roste strom")
	if not st.is_empty():
		var k: float = Chodec.KMEN[st.sp] * st.s
		postav(Vector2(st.p.x, st.p.z + k + 0.75))
		var uder := 0
		while not t._seky.is_empty() or uder == 0:
			t.ovladej(1.0 / 60.0, {a = false, b = false, xb = false, lb = false, rb = false, up = false, rt = 1.0, lt = 0.0, rt_ = true})
			krok(45)
			uder += 1
			if uder > 20: break
		ov(uder <= 12 and Pobyt.st().pokaceno.get(app.world.region.id, []).size() == 1, "strom padl po %d ranách" % uder)
		ov(app.sim.rybar.trava._zmena, "seznam kmenů se po pádu obnoví")
		krok(60 * 6)
		ov(t._volne.size() >= 4, "po stromu zůstalo %d kusů dřeva" % t._volne.size())
		ov(c.kmen(st.p.x, st.p.z, 0.1).is_empty(), "místem poraženého stromu se dá projít")
	# --- luk
	t._vyber("luk")
	var sipu := Pobyt.mam("sip")
	r.sklon = 0.1
	app.sim.cam.global_transform = Transform3D(Basis(Vector3.RIGHT, 0.1), c.p + Vector3(0, 1.7, 0))
	for i in 60: t.ovladej(1.0 / 60.0, {a = false, b = false, xb = false, lb = false, rb = false, up = false, rt = 1.0, lt = 0.0, rt_ = false})
	ov(t.tetiva > 0.95, "luk je napnutý za vteřinu")
	t.ovladej(1.0 / 60.0, {a = false, b = false, xb = false, lb = false, rb = false, up = false, rt = 0.0, lt = 0.0, rt_ = false})
	ov(Pobyt.mam("sip") == sipu - 1 and t._sipy.size() == 1, "šíp letí")
	krok(60 * 8)
	ov(t._sipy.is_empty(), "šíp dopadl")
	# --- oheň a vaření: najde rovné místo
	plny()
	var kde := func(id: String) -> bool:
		t.stavim = id
		for q in 400:
			var u := Vector2.from_angle(q * 2.4) * (4.0 + q * 0.35)
			postav(P + u, fposmod(q * 1.7, TAU) - PI)
			if app.world.region.is_water(P.x + u.x, P.y + u.y): continue
			t._misto()
			if t._duch_ok: return true
		return false
	ov(kde.call("ohen"), "místo pro ohniště")
	t.potvrd()
	await cekej(0.8)
	var oh: Dictionary = Pobyt.stavby(app.world.region.id)[0]
	ov(oh.t == "ohen" and oh.hori > 200.0, "ohniště hoří")
	Pobyt.pridej("ryba", 2)
	c.p = Vector3(oh.x, 0, oh.z) + Vector3(0, 0, 1.5)
	c.p.y = c.zem(c.p.x, c.p.z)
	r.yaw = 0.0
	t._zamer()
	ov(t.cil.get("akce", "") == "pec", "u ohně se nabízí pečení: %s" % t.cil.get("text", "-"))
	t.akce()
	krok(60 * 26)
	t._zamer()
	ov(t.cil.get("akce", "") == "vezmi", "ryba je upečená: %s" % t.cil.get("text", "-"))
	t.akce()
	ov(Pobyt.mam("ryba_p") == 1, "pečená ryba v batohu")
	var syt := float(Pobyt.st().sytost)
	Pobyt.st().sytost = 40.0
	Pobyt.snez(Pobyt.nejlepsi_jidlo())
	ov(float(Pobyt.st().sytost) > 60.0, "jídlo zasytí (bylo %.0f)" % syt)
	ov(t.u_ohne > 0.5, "u ohně je teplo %.2f" % t.u_ohne)
	# chůze skrz ohniště nejde
	postav(Vector2(oh.x, oh.z + 2.0), 0.0)
	krok(60 * 3, {y = -1.0})
	ov(Vector2(c.p.x - oh.x, c.p.z - oh.z).length() > 0.6, "ohništěm se neprochází")
	# --- srub
	plny()
	ov(kde.call("srub"), "místo pro srub")
	t.potvrd()
	await cekej(1.2)
	var sr: Dictionary = Pobyt.stavby(app.world.region.id)[-1]
	ov(sr.t == "srub" and int(sr.cast) == 1, "základ srubu stojí")
	for i in 5:
		plny()
		var zs := t._st[-1]
		t._akce_stavby(zs, "stavba")
		await cekej(1.3)
	ov(int(sr.cast) == 6, "srub má všech šest částí")
	var osa := Vector2(sin(sr.yaw), cos(sr.yaw)) # osa +Z srubu, tam jsou dveře
	var ce := Vector2(sr.x, sr.z)
	var ukaz := func(od: Vector2, kam: Vector2, n: int) -> Vector2:
		var d := kam - od
		postav(od, atan2(d.x, -d.y))
		krok(n, {y = -1.0})
		return Vector2(c.p.x, c.p.z)
	var uv: Vector2 = ukaz.call(ce + osa * 4.5, ce, 60 * 4)
	ov(uv.distance_to(ce) < 1.7, "dveřmi se dá vejít (%.1f m od středu)" % uv.distance_to(ce))
	ov(absf(c.p.y - (sr.y + Stavby.POD)) < 0.05, "uvnitř stojí hráč na podlaze")
	krok(5)
	ov(t.kryt == 1.0, "srub chrání před deštěm")
	var bok := osa.orthogonal()
	var uz: Vector2 = ukaz.call(ce + bok * 5.0, ce, 60 * 4)
	ov(uz.distance_to(ce) > 2.0, "zdí se neprochází (%.1f m)" % uz.distance_to(ce))
	Pobyt.st().sila = 20.0
	t._akce_stavby(t._st[-1], "spi")
	await cekej(2.2)
	ov(float(Pobyt.st().sila) > 99.0, "spánek vrátí síly")
	# --- uložení: stavby se po novém načtení vrátí
	Game.store()
	ov(Pobyt.stavby(app.world.region.id).size() == 2, "uložené stavby: 2")
	# --- potřeby v čase
	Pobyt.st().merge({sytost = 100.0, voda = 100.0, teplo = 100.0, sila = 100.0, zdravi = 100.0}, true)
	postav(P)
	var cas := 0.0
	while float(Pobyt.st().voda) > 0.0 and cas < 7200.0:
		Pobyt.krok(1.0, {teplota = 16.0, mokro = 0.0, u_ohne = 0.0, kryt = 0.0, namaha = 0.3})
		cas += 1.0
	print("voda dojde za %.0f min, sytost tehdy %.0f, odpočinek %.0f, teplo %.0f" % [cas / 60.0, Pobyt.st().sytost, Pobyt.st().sila, Pobyt.st().teplo])
	ov(cas > 900.0 and cas < 2400.0, "voda vydrží 15 až 40 minut")
	Pobyt.st().teplo = 100.0
	cas = 0.0
	while float(Pobyt.st().teplo) > 0.0 and cas < 7200.0:
		Pobyt.krok(1.0, {teplota = 6.0, mokro = 0.6, u_ohne = 0.0, kryt = 0.0, namaha = 0.0})
		cas += 1.0
	print("promočený v 6 °C prochladne za %.0f min" % (cas / 60.0))
	Pobyt.st().zdravi = 0.01
	Pobyt.st().voda = 0.0
	krok(10)
	await cekej(3.0)
	ov(r.stav == "jizda" and float(Pobyt.st().zdravi) >= 60.0, "po vyčerpání se hráč probere v člunu")
	# rychlost
	r._stav("breh")
	t.zapni(true)
	var t0 := Time.get_ticks_usec()
	krok(600, {y = -1.0})
	print("krok pobytu %.0f µs" % ((Time.get_ticks_usec() - t0) / 600.0))
	print("VÝSLEDEK chyb ", chyb)
	get_tree().quit(1 if chyb else 0)
