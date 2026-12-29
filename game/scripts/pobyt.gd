class_name Pobyt
## Pobyt na břehu: potřeby, zásoby, výroba a stavby. Uložený stav je v Game.save.pobyt.

const VECI := {
	klacek = {n = "Klacek", max = 30, t = "Suchá větev z lesa. Topivo, násady, šípy."},
	kamen = {n = "Kámen", max = 24, t = "Ohniště, čepele a hroty."},
	vlakno = {n = "Rostlinné vlákno", max = 40, t = "Z kopřiv a trávy. Provazy, tětiva, vázání."},
	poleno = {n = "Kláda", max = 16, t = "Z poraženého stromu. Stavba srubu a dlouhé topení."},
	kapradi = {n = "Kapradí", max = 40, t = "Lůžko a střecha přístřešku."},
	bobule = {n = "Lesní plody", max = 30, t = "Trochu jídla i vody.", jidlo = 5.0, voda = 4.0},
	houba = {n = "Jedlé houby", max = 20, t = "Po opečení zasytí.", pec = "houba_p"},
	houba_p = {n = "Opečené houby", max = 20, t = "Zasytí.", jidlo = 13.0},
	ryba = {n = "Syrová ryba", max = 20, t = "Porce z ponechaného úlovku. Nad ohněm se upeče.", pec = "ryba_p"},
	ryba_p = {n = "Pečená ryba", max = 20, t = "Vydatné jídlo.", jidlo = 30.0},
	maso = {n = "Syrové maso", max = 20, t = "Zvěřina. Nad ohněm se upeče.", pec = "maso_p"},
	maso_p = {n = "Pečené maso", max = 20, t = "Nejvydatnější jídlo.", jidlo = 42.0},
	kuze = {n = "Kůže", max = 10, t = "Teplý oděv a pokrývka."},
	sip = {n = "Šípy", max = 24, t = "Do luku. Zasažený šíp jde většinou sebrat."},
	pochoden = {n = "Pochodeň", max = 4, t = "Svítí, hřeje a odhání zvěř. Vydrží 6 minut."},
}
const NASTROJE := {
	nuz = {n = "Nůž", t = "Porcování zvěře, kopřivy a kapradí po hrstech."},
	sekera = {n = "Sekera", t = "Kácení stromů na klády."},
	luk = {n = "Luk", t = "Lov na dálku, šíp letí obloukem."},
	odev = {n = "Kožený oděv", t = "Tělo chladne o polovinu pomaleji."},
}
## z = suroviny, k = kolik kusů, m = kde (ohen = u hořícího ohně), stavba = postaví se před hráčem
const VYROBA := [
	{id = "nuz", z = {kamen = 1, klacek = 1, vlakno = 1}, nastroj = true},
	{id = "sekera", z = {kamen = 2, klacek = 2, vlakno = 3}, nastroj = true},
	{id = "luk", z = {klacek = 3, vlakno = 6}, nastroj = true},
	{id = "sip", z = {klacek = 1, kamen = 1, vlakno = 1}, k = 3},
	{id = "pochoden", z = {klacek = 1, vlakno = 2}},
	{id = "odev", z = {kuze = 3, vlakno = 6}, nastroj = true},
	{id = "ohen", z = {kamen = 6, klacek = 4}, stavba = true},
	{id = "pristresek", z = {klacek = 10, kapradi = 12, vlakno = 4}, stavba = true},
	{id = "srub", z = {poleno = 6, kamen = 6}, stavba = true},
]
const STAVBY := {
	ohen = {n = "Ohniště", t = "Hřeje, peče jídlo, převaří vodu a drží vlky dál. Klacek hoří 3 minuty, kláda 15 minut."},
	pristresek = {n = "Přístřešek", t = "Lůžko z kapradí: odpočinek a ochrana před deštěm."},
	srub = {n = "Srub", t = "Staví se po částech: základ, stěny, střecha a vybavení. Hotový chrání před zimou i zvěří."},
}
## Části srubu: co která potřebuje
const SRUB := [
	{n = "Základ", z = {poleno = 6, kamen = 6}},
	{n = "Stěny do pasu", z = {poleno = 10}},
	{n = "Stěny po strop", z = {poleno = 10, vlakno = 6}},
	{n = "Krov", z = {poleno = 6, klacek = 8}},
	{n = "Střecha", z = {klacek = 12, kapradi = 20, vlakno = 6}},
	{n = "Dveře a lůžko", z = {poleno = 3, kapradi = 8, vlakno = 6}},
]
const POTREBY := {zdravi = "Zdraví", sytost = "Sytost", voda = "Voda", teplo = "Teplo", sila = "Odpočinek"}

static func st() -> Dictionary:
	var s: Dictionary = Game.save.get("pobyt", {})
	var z := {veci = {}, nastroje = [], stavby = {}, zdravi = 100.0, sytost = 85.0, voda = 80.0, teplo = 100.0, sila = 90.0, sebrano = {}, cas = 0.0, dny = 0, ulovky = {}, pokaceno = {}, v_ruce = ""}
	for k: String in z: if not s.has(k): s[k] = z[k]
	Game.save.pobyt = s
	return s

static func mam(id: String) -> int: return int(st().veci.get(id, 0))
static func nastroj(id: String) -> bool: return id in st().nastroje

## Přidá věc do batohu a vrátí, kolik se vešlo
static func pridej(id: String, n := 1) -> int:
	var v: Dictionary = st().veci
	var m := int(v.get(id, 0))
	var k := clampi(n, 0, int(VECI[id].max) - m)
	if k > 0: v[id] = m + k
	return k

static func uber(id: String, n := 1) -> bool:
	var v: Dictionary = st().veci
	var m := int(v.get(id, 0))
	if m < n: return false
	if m == n: v.erase(id)
	else: v[id] = m - n
	return true

static func staci(z: Dictionary) -> bool:
	for k: String in z: if mam(k) < int(z[k]): return false
	return true

static func zaplat(z: Dictionary) -> bool:
	if not staci(z): return false
	for k: String in z: uber(k, int(z[k]))
	return true

static func recept(id: String) -> Dictionary:
	for r: Dictionary in VYROBA: if r.id == id: return r
	return {}

static func nazev(id: String) -> String:
	for d: Dictionary in [VECI, NASTROJE, STAVBY]: if d.has(id): return d[id].n
	return id

## Důvod, proč výroba nejde; prázdný text = jde
static func proc_ne(id: String) -> String:
	var r := recept(id)
	if r.get("nastroj", false) and nastroj(id): return "Hotovo"
	if VECI.has(id) and mam(id) >= int(VECI[id].max): return "Batoh je plný"
	if not staci(r.z): return "Chybí suroviny"
	return ""

static func vyrob(id: String) -> bool:
	if proc_ne(id) != "": return false
	var r := recept(id)
	zaplat(r.z)
	if r.get("nastroj", false): st().nastroje.append(id)
	else: pridej(id, int(r.get("k", 1)))
	return true

static func snez(id: String) -> bool:
	var q: Dictionary = VECI[id]
	if not q.has("jidlo") or not uber(id): return false
	var s := st()
	s.sytost = minf(float(s.sytost) + float(q.jidlo), 100.0)
	s.voda = minf(float(s.voda) + float(q.get("voda", 0.0)), 100.0)
	return true

## Nejlepší jídlo z batohu, které nepřijde nazmar
static func nejlepsi_jidlo() -> String:
	var chybi := 100.0 - float(st().sytost)
	var best := ""
	for id: String in ["maso_p", "ryba_p", "houba_p", "bobule"]:
		if mam(id) > 0 and (best == "" or float(VECI[id].jidlo) <= chybi + 8.0 and float(VECI[id].jidlo) > float(VECI[best].jidlo)): best = id
	return best

## okoli: {teplota °C, mokro 0–1, u_ohne 0–1, kryt 0–1, namaha 0–1}. Vrací text varování, nebo prázdný.
static func krok(dt: float, okoli: Dictionary) -> String:
	var s := st()
	var pred := {}
	for k: String in ["sytost", "voda", "teplo", "sila"]: pred[k] = float(s[k])
	var nam := float(okoli.namaha)
	s.cas = float(s.cas) + dt
	s.sytost = maxf(float(s.sytost) - dt * 100.0 / 2700.0 * (1.0 + 0.7 * nam), 0.0)
	s.voda = maxf(float(s.voda) - dt * 100.0 / 1700.0 * (1.0 + 1.0 * nam + clampf((float(okoli.teplota) - 22.0) / 14.0, 0.0, 1.0)), 0.0)
	s.sila = maxf(float(s.sila) - dt * 100.0 / 3600.0 * (1.0 + 0.8 * nam), 0.0)
	# pocitová teplota rozhoduje, kterým směrem jde teplo a jak rychle
	var t := float(okoli.teplota) + 7.0 * nam + 5.0 * float(okoli.kryt) + 26.0 * float(okoli.u_ohne) - 12.0 * float(okoli.mokro)
	var v := clampf((t - 9.0) / 12.0, -1.6, 1.8)
	if v < 0.0 and nastroj("odev"): v *= 0.5
	s.teplo = clampf(float(s.teplo) + dt * v * 100.0 / (420.0 if v < 0.0 else 120.0), 0.0, 100.0)
	var ztrata := 0.0
	for k: String in ["sytost", "voda", "teplo"]: if float(s[k]) <= 0.0: ztrata += 1.0
	if ztrata > 0.0: s.zdravi = maxf(float(s.zdravi) - dt * ztrata / 4.0, 0.0)
	elif float(s.sytost) > 30.0 and float(s.voda) > 30.0 and float(s.teplo) > 30.0: s.zdravi = minf(float(s.zdravi) + dt / (6.0 if float(s.sila) > 25.0 else 14.0), 100.0)
	for k: String in pred:
		var ted := float(s[k])
		if pred[k] >= 25.0 and ted < 25.0: return {sytost = "Sytost klesá", voda = "Tělu dochází voda", teplo = "Tělo prochládá", sila = "Únava, je čas na odpočinek"}[k]
		if pred[k] > 0.0 and ted <= 0.0 and k != "sila": return {sytost = "Hlad ubírá zdraví", voda = "Žízeň ubírá zdraví", teplo = "Podchlazení ubírá zdraví"}[k]
	return ""

## Odpočinek na lůžku: h = kvalita 0–1
static func spanek(h: float) -> void:
	var s := st()
	s.sila = minf(float(s.sila) + 100.0 * h, 100.0)
	s.sytost = maxf(float(s.sytost) - 14.0, 5.0)
	s.voda = maxf(float(s.voda) - 16.0, 5.0)
	s.zdravi = minf(float(s.zdravi) + 40.0 * h, 100.0)
	s.dny = int(s.dny) + 1

## Po vyčerpání se hráč probere v člunu: část nasbíraných věcí je pryč, nářadí a stavby zůstanou
static func probuzeni() -> void:
	var s := st()
	for k: String in (s.veci as Dictionary).keys(): uber(k, int(ceil(mam(k) * 0.5)))
	s.zdravi = 60.0
	s.sytost = maxf(float(s.sytost), 45.0)
	s.voda = maxf(float(s.voda), 45.0)
	s.teplo = 70.0
	s.sila = maxf(float(s.sila), 40.0)

## Porce z ponechané ryby
static func porce(kg: float) -> int: return clampi(int(round(kg / 0.5)), 1, 8)

# ---------- stavby v krajině ----------
static func stavby(reg: String) -> Array:
	var d: Dictionary = st().stavby
	if not d.has(reg): d[reg] = []
	return d[reg]

## Sebrané věci: místo se za čas znovu zaplní
static func sebrano(k: String) -> bool:
	var d: Dictionary = st().sebrano
	return d.has(k) and float(d[k]) > float(st().cas)

static func seber(k: String, za := 1500.0) -> void:
	var s := st()
	var d: Dictionary = s.sebrano
	if d.size() > 600:
		for x: String in d.keys(): if float(d[x]) <= float(s.cas): d.erase(x)
	d[k] = float(s.cas) + za
