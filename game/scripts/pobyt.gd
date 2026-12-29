class_name Pobyt
## Pobyt na břehu: potřeby, zásoby, výroba a stavby. Uložený stav je v Game.save.pobyt.

const VECI := {
	klacek = {n = "Klacek", max = 30, t = "Suchá větev z lesa. Topivo, násady, šípy."},
	kamen = {n = "Kámen", max = 24, t = "Ohniště, čepele a hroty."},
	vlakno = {n = "Rostlinné vlákno", max = 40, t = "Z kopřiv a trávy. Provazy, tětiva, vázání."},
	poleno = {n = "Kláda", max = 16, t = "Z poraženého stromu. Stavba srubu a dlouhé topení."},
	kapradi = {n = "Kapradí", max = 40, t = "Lůžko a střecha přístřešku."},
	provaz = {n = "Provaz", max = 12, t = "Pevný spoj pro lepší nářadí a stavby."},
	pryskyrice = {n = "Pryskyřice", max = 20, t = "Vytéká z poraženého smrku a borovice. Lepidlo, ohnivé šípy, dlouhé hoření."},
	jil = {n = "Jíl", max = 24, t = "U břehu a v jeskyních. Na tavicí pec."},
	uhli = {n = "Uhlí", max = 24, t = "Žíly ve štolách, nebo z klády v peci. Palivo pro tavení."},
	med_ruda = {n = "Měděná ruda", max = 20, t = "Rudá žíla v jeskyni. Taví se v peci."},
	zel_ruda = {n = "Železná ruda", max = 20, t = "Rezavá žíla v jeskyni. Taví se v peci."},
	med = {n = "Měď", max = 12, t = "Ingot z tavicí pece. Kotlík, lucerna, kompas."},
	zelezo = {n = "Železo", max = 12, t = "Ingot z tavicí pece. Nářadí, které vydrží a víc zmůže."},
	zlato = {n = "Zlato", max = 12, t = "Vzácná žíla. Dá se prodat za kredity, nebo použít na meteoritový oštěp."},
	krystal = {n = "Krystal", max = 12, t = "Z jeskynních trsů. Láme světlo v lucerně a kompasu."},
	meteorit = {n = "Meteoritické železo", max = 8, t = "Z čerstvého kráteru. Nejtvrdší čepele."},
	kuze = {n = "Kůže", max = 14, t = "Oděv, zbroj, řemínky a pokrývka."},
	reminky = {n = "Kožené řemínky", max = 20, t = "Vázání, které neklouže."},
	paroh = {n = "Paroh", max = 6, t = "Z jelena. Pružný střed složeného luku."},
	drap = {n = "Drápy a zuby", max = 12, t = "Z vlků a medvědů. Hroty a ozdoby."},
	kost = {n = "Kosti", max = 16, t = "Ze zvěře a jeskyní. Jehly, háčky, vývar."},
	pavucina = {n = "Pavoučí hedvábí", max = 16, t = "Lehké a pevné. Tětiva, obvazy."},
	latka = {n = "Látka", max = 12, t = "Z padáků, táborů a beden. Obvazy, plášť, batoh."},
	plech = {n = "Plech", max = 10, t = "Z vraků a beden. Pasti, sběrač vody, zbroj."},
	bobule = {n = "Lesní plody", max = 30, t = "Trochu jídla i vody.", jidlo = 5.0, voda = 4.0},
	bylina = {n = "Léčivá bylina", max = 20, t = "Řebříček z luk. Čaj, mast a odvar."},
	houba = {n = "Jedlé houby", max = 20, t = "Po opečení zasytí.", pec = "houba_p"},
	houba_p = {n = "Opečené houby", max = 20, t = "Zasytí.", jidlo = 13.0},
	ryba = {n = "Syrová ryba", max = 20, t = "Porce z ponechaného úlovku. Nad ohněm se upeče.", pec = "ryba_p"},
	ryba_p = {n = "Pečená ryba", max = 20, t = "Vydatné jídlo.", jidlo = 30.0},
	maso = {n = "Syrové maso", max = 20, t = "Zvěřina. Nad ohněm se upeče.", pec = "maso_p"},
	maso_p = {n = "Pečené maso", max = 20, t = "Nejvydatnější jídlo z ohně.", jidlo = 42.0},
	uzene = {n = "Uzené", max = 20, t = "Z udírny. Zasytí a dodá sílu na cestu.", jidlo = 46.0, sila = 12.0},
	polevka = {n = "Hustá polévka", max = 6, t = "Z kotlíku. Zasytí, zahřeje a doplní vodu.", jidlo = 55.0, voda = 35.0, teplo = 30.0},
	caj = {n = "Bylinný čaj", max = 6, t = "Zahřeje, doplní vodu a vrátí část sil.", jidlo = 2.0, voda = 40.0, teplo = 25.0, sila = 15.0},
	pemikan = {n = "Pemikan", max = 10, t = "Sušené maso s plody. Zásoba na dlouhou cestu.", jidlo = 65.0, sila = 20.0},
	obvaz = {n = "Obvaz", max = 8, t = "Zastaví ztrátu zdraví a vrátí 30 bodů.", zdravi = 30.0},
	mast = {n = "Hojivá mast", max = 8, t = "Vrátí 45 bodů zdraví.", zdravi = 45.0},
	odvar = {n = "Silný odvar", max = 4, t = "Vrátí 80 bodů zdraví a část sil.", zdravi = 80.0, sila = 30.0},
	sip = {n = "Šípy", max = 24, t = "Do luku. Zasažený šíp jde většinou sebrat.", munice = 1.0},
	sip_z = {n = "Železné šípy", max = 24, t = "Pronikají hlouběji, zranění o 60 % větší.", munice = 1.6},
	sip_o = {n = "Ohnivé šípy", max = 16, t = "Zapálí ohniště na dálku a šelmy zaženou na útěk.", munice = 1.2},
	pochoden = {n = "Pochodeň", max = 4, t = "Svítí, hřeje a odhání zvěř. Vydrží 6 minut."},
	klic_j = {n = "Klíč od mříže", max = 1, t = "Patří k mříži v téže jeskyni."},
	bedna = {n = "Bedna", max = 1, t = ""},
}
const NASTROJE := {
	nuz = {n = "Nůž", t = "Porcování zvěře, kopřivy a kapradí po hrstech."},
	nuz_z = {n = "Železný nůž", t = "Dvojnásobné zranění proti kamennému a víc masa z úlovku.", za = "nuz"},
	sekera = {n = "Sekera", t = "Kácení stromů na klády."},
	sekera_z = {n = "Železná sekera", t = "Kácí o polovinu rychleji a víc zraní.", za = "sekera"},
	sekera_m = {n = "Meteoritová sekera", t = "Strom padne po pár ranách, šelma také.", za = "sekera"},
	krumpac = {n = "Krumpáč", t = "Rozbíjí rudné žíly a zazděné chodby v jeskyních."},
	krumpac_z = {n = "Železný krumpáč", t = "Žíla povolí dvakrát rychleji a dá víc rudy.", za = "krumpac"},
	lopata = {n = "Lopata", t = "Vykope truhlu podle vzkazu z lahve."},
	ostep = {n = "Oštěp", t = "Bodá na tři metry, šelma se k tělu nedostane."},
	ostep_m = {n = "Meteoritový oštěp", t = "Nejsilnější zbraň zblízka.", za = "ostep"},
	luk = {n = "Luk", t = "Lov na dálku, šíp letí obloukem."},
	luk_s = {n = "Složený luk", t = "Šíp letí o třetinu rychleji a natažení trvá kratší dobu.", za = "luk"},
	lucerna = {n = "Lucerna", t = "Stálé světlo do jeskyní. Olej z pryskyřice nedojde."},
	kompas = {n = "Kompas", t = "Ukazuje k nejbližšímu neobjevenému místu."},
	kotlik = {n = "Kotlík", t = "Nad ohněm uvaří polévku, čaj i odvar."},
	odev = {n = "Kožený oděv", t = "Tělo chladne o polovinu pomaleji a zásahy bolí o čtvrtinu méně."},
	zbroj = {n = "Kožená zbroj", t = "Zásahy bolí o polovinu méně.", za = "odev"},
	plast = {n = "Plášť do deště", t = "Déšť oděv nepromočí."},
	boty = {n = "Měkké boty", t = "Kroky jsou o polovinu tišší."},
	batoh = {n = "Velký batoh", t = "Každé věci se vejde o polovinu víc."},
}
## z = suroviny, k = kolik kusů, o = obor, u = kde (ohen, stul, pec), n = potřebné nářadí, plan = postup se musí najít, stavba = postaví se před hráčem
const VYROBA := [
	{id = "nuz", o = "naradi", z = {kamen = 1, klacek = 1, vlakno = 1}, nastroj = true},
	{id = "sekera", o = "naradi", z = {kamen = 2, klacek = 2, vlakno = 3}, nastroj = true},
	{id = "krumpac", o = "naradi", z = {kamen = 4, klacek = 2, provaz = 1}, nastroj = true},
	{id = "lopata", o = "naradi", z = {klacek = 2, kamen = 2, provaz = 1}, nastroj = true},
	{id = "pochoden", o = "naradi", z = {klacek = 1, vlakno = 2}},
	{id = "provaz", o = "naradi", z = {vlakno = 5}},
	{id = "reminky", o = "naradi", z = {kuze = 1}, k = 4, n = "nuz"},
	{id = "nuz_z", o = "naradi", z = {zelezo = 1, klacek = 1, reminky = 1}, nastroj = true, u = "stul"},
	{id = "sekera_z", o = "naradi", z = {zelezo = 2, klacek = 2, reminky = 2}, nastroj = true, u = "stul"},
	{id = "krumpac_z", o = "naradi", z = {zelezo = 3, klacek = 2, reminky = 2}, nastroj = true, u = "stul"},
	{id = "lucerna", o = "naradi", z = {med = 2, krystal = 1, pryskyrice = 4}, nastroj = true, u = "stul"},
	{id = "kompas", o = "naradi", z = {med = 1, zelezo = 1, krystal = 1}, nastroj = true, u = "stul", plan = true},
	{id = "sekera_m", o = "naradi", z = {meteorit = 3, klacek = 2, reminky = 3, drap = 2}, nastroj = true, u = "stul", plan = true},
	{id = "luk", o = "zbrane", z = {klacek = 3, vlakno = 6}, nastroj = true},
	{id = "sip", o = "zbrane", z = {klacek = 1, kamen = 1, vlakno = 1}, k = 3},
	{id = "ostep", o = "zbrane", z = {klacek = 3, kamen = 1, provaz = 1}, nastroj = true},
	{id = "sip_z", o = "zbrane", z = {klacek = 2, zelezo = 1, vlakno = 2}, k = 6, u = "stul"},
	{id = "sip_o", o = "zbrane", z = {sip = 3, pryskyrice = 2, latka = 1}, k = 3},
	{id = "luk_s", o = "zbrane", z = {paroh = 2, klacek = 2, pavucina = 3, pryskyrice = 3}, nastroj = true, u = "stul", plan = true},
	{id = "ostep_m", o = "zbrane", z = {meteorit = 2, klacek = 3, reminky = 3, zlato = 1}, nastroj = true, u = "stul", plan = true},
	{id = "odev", o = "odev", z = {kuze = 3, vlakno = 6}, nastroj = true},
	{id = "boty", o = "odev", z = {kuze = 2, reminky = 2, kapradi = 6}, nastroj = true, n = "nuz"},
	{id = "batoh", o = "odev", z = {kuze = 4, reminky = 4, latka = 2}, nastroj = true, u = "stul"},
	{id = "plast", o = "odev", z = {latka = 4, pryskyrice = 5, provaz = 1}, nastroj = true, u = "stul"},
	{id = "zbroj", o = "odev", z = {kuze = 5, reminky = 6, plech = 2, drap = 4}, nastroj = true, u = "stul", plan = true},
	{id = "kotlik", o = "kuchyne", z = {med = 3}, nastroj = true, u = "stul"},
	{id = "caj", o = "kuchyne", z = {bylina = 2, bobule = 1}, u = "ohen", n = "kotlik"},
	{id = "polevka", o = "kuchyne", z = {maso = 1, houba = 2, kost = 1}, u = "ohen", n = "kotlik"},
	{id = "pemikan", o = "kuchyne", z = {uzene = 1, bobule = 4}, k = 1},
	{id = "obvaz", o = "lekarna", z = {vlakno = 6, bylina = 1}},
	{id = "mast", o = "lekarna", z = {bylina = 3, pryskyrice = 1}, k = 2, u = "ohen"},
	{id = "odvar", o = "lekarna", z = {bylina = 4, houba = 2, krystal = 1}, u = "ohen", n = "kotlik", plan = true},
	{id = "uhli", o = "tavba", z = {poleno = 1}, k = 3, u = "pec"},
	{id = "med", o = "tavba", z = {med_ruda = 2, uhli = 1}, u = "pec"},
	{id = "zelezo", o = "tavba", z = {zel_ruda = 2, uhli = 2}, u = "pec"},
	{id = "ohen", o = "stavby", z = {kamen = 6, klacek = 4}, stavba = true},
	{id = "pristresek", o = "stavby", z = {klacek = 10, kapradi = 12, vlakno = 4}, stavba = true},
	{id = "stul", o = "stavby", z = {poleno = 3, klacek = 4, provaz = 1}, stavba = true},
	{id = "pec", o = "stavby", z = {kamen = 14, jil = 10}, stavba = true},
	{id = "udirna", o = "stavby", z = {poleno = 2, klacek = 10, provaz = 2}, stavba = true},
	{id = "truhla", o = "stavby", z = {poleno = 2, provaz = 1}, stavba = true},
	{id = "past", o = "stavby", z = {klacek = 5, provaz = 1}, stavba = true},
	{id = "sberac", o = "stavby", z = {klacek = 8, kuze = 1, provaz = 2}, stavba = true},
	{id = "lampa", o = "stavby", z = {klacek = 3, med = 1, pryskyrice = 3}, stavba = true},
	{id = "palisada", o = "stavby", z = {poleno = 4, provaz = 1}, stavba = true},
	{id = "srub", o = "stavby", z = {poleno = 6, kamen = 6}, stavba = true},
]
const CENA_ZLATA := 250
const OBORY := {naradi = "Nářadí", zbrane = "Zbraně", odev = "Oděv a výstroj", kuchyne = "Kuchyně", lekarna = "Lékárna", tavba = "Tavicí pec", stavby = "Stavby"}
const STANICE := {ohen = "u hořícího ohně", stul = "u pracovního stolu", pec = "u tavicí pece"}
const STAVBY := {
	ohen = {n = "Ohniště", t = "Hřeje, peče jídlo, převaří vodu a drží vlky dál. Klacek hoří 3 minuty, kláda 15 minut."},
	pristresek = {n = "Přístřešek", t = "Lůžko z kapradí: odpočinek a ochrana před deštěm."},
	srub = {n = "Srub", t = "Staví se po částech: základ, stěny, střecha, vybavení a krb. Hotový chrání před zimou i zvěří."},
	stul = {n = "Pracovní stůl", t = "Místo pro lepší nářadí, zbraně a výstroj."},
	pec = {n = "Tavicí pec", t = "Z rudy a uhlí taví měď a železo, z klády pálí uhlí."},
	udirna = {n = "Udírna", t = "Naloží se až 6 porcí masa a ryb, za 4 minuty je z nich uzené."},
	truhla = {n = "Truhla na zásoby", t = "Uschová zásoby, o které hráč při vyčerpání nepřijde."},
	past = {n = "Oko na drobnou zvěř", t = "Za několik minut v něm může být zajíc: maso, kůže a kosti."},
	sberac = {n = "Sběrač dešťové vody", t = "V dešti se plní rychle, jinak pomalu z rosy."},
	lampa = {n = "Svítilna na sloupu", t = "Osvětlí tábor. Vlci se světlu vyhýbají."},
	palisada = {n = "Palisáda", t = "Díl hradby dlouhý 3 metry. Zvěř přes ni neprojde."},
}
## Části srubu: co která potřebuje
const SRUB := [
	{n = "Základ", z = {poleno = 6, kamen = 6}},
	{n = "Stěny do pasu", z = {poleno = 10}},
	{n = "Stěny po strop", z = {poleno = 10, vlakno = 6}},
	{n = "Krov", z = {poleno = 6, klacek = 8}},
	{n = "Střecha", z = {klacek = 12, kapradi = 20, vlakno = 6}},
	{n = "Dveře a lůžko", z = {poleno = 3, kapradi = 8, vlakno = 6}},
	{n = "Krb", z = {kamen = 20, jil = 6}},
]
## Starožitnosti z jeskyní a zakopaných truhel; všechny jsou vidět v zápisníku
const ARTEFAKTY := {
	a_dyka = {n = "Zdobená dýka", t = "Jílec z drahého kovu, čepel zčernalá věkem."},
	a_mec = {n = "Dlouhý bodec", t = "Meč na prorážení zbroje, téměř metr a půl dlouhý."},
	a_palcat = {n = "Palcát", t = "Odznak velitele spíš než zbraň."},
	a_kladivo = {n = "Válečné kladivo", t = "Na zobáku je ještě vidět úder o ocel."},
	a_stit = {n = "Jezdecký štít", t = "Kování drží, barva se ztratila."},
	a_pohar = {n = "Mosazný pohár", t = "Pro slavnostní přípitek na šťastný návrat."},
	a_vaza = {n = "Mosazná váza", t = "Drobná práce kovotepce."},
	a_lampa = {n = "Olejová lampa", t = "Svítila horníkům i poutníkům."},
	a_lev = {n = "Lví hlava", t = "Kamenný chrlič z dávno zmizelé stavby."},
	a_kun = {n = "Soška koně", t = "Obětní dar horám za bezpečnou cestu."},
	a_slon = {n = "Dřevěný slon", t = "Přišel sem s obchodníkem zdaleka."},
	a_busta = {n = "Mramorová busta", t = "Kdo to byl, už nikdo neví."},
	a_byk = {n = "Hlava býka", t = "Znamení síly a úrody."},
	kompas = {n = "Lodní kompas", t = "Střelka stále najde sever."},
}
## Náplně nálezů: věc, od, do, šance
const BEDNA := [["provaz", 1, 2, 0.6], ["latka", 1, 2, 0.5], ["uhli", 2, 4, 0.5], ["sip", 2, 5, 0.35], ["plech", 1, 2, 0.35], ["obvaz", 1, 1, 0.3], ["pemikan", 1, 1, 0.25]]
const TRUHLA := [["zlato", 2, 4, 1.0], ["krystal", 1, 3, 0.8], ["zelezo", 1, 3, 0.8], ["sip_z", 4, 8, 0.6], ["odvar", 1, 1, 0.5], ["reminky", 2, 4, 0.5]]
const ZASILKA := [["latka", 3, 5, 1.0], ["provaz", 1, 3, 1.0], ["obvaz", 1, 2, 0.9], ["pemikan", 1, 3, 0.9], ["plech", 1, 3, 0.7], ["sip_z", 3, 6, 0.6], ["med", 1, 2, 0.5], ["zelezo", 1, 2, 0.5]]
const TABOR := [["latka", 1, 2, 0.9], ["provaz", 1, 2, 0.7], ["obvaz", 1, 1, 0.5], ["uzene", 1, 2, 0.5], ["pochoden", 1, 1, 0.5]]
const VRAK := [["plech", 3, 5, 1.0], ["latka", 2, 4, 1.0], ["med", 1, 2, 0.8], ["provaz", 1, 2, 0.5]]
const POTREBY := {zdravi = "Zdraví", sytost = "Sytost", voda = "Voda", teplo = "Teplo", sila = "Odpočinek"}

static func st() -> Dictionary:
	var s: Dictionary = Game.save.get("pobyt", {})
	var z := {veci = {}, nastroje = [], stavby = {}, zdravi = 100.0, sytost = 85.0, voda = 80.0, teplo = 100.0, sila = 90.0, sebrano = {}, cas = 0.0, dny = 0, ulovky = {}, pokaceno = {}, v_ruce = "", plany = [], artefakty = [], objevy = {}, jeskyne = {}, udalosti = {}}
	for k: String in z: if not s.has(k): s[k] = z[k]
	Game.save.pobyt = s
	return s

static func mam(id: String) -> int: return int(st().veci.get(id, 0))
## Má hráč nářadí, nebo jeho lepší nástupce?
static func nastroj(id: String) -> bool:
	if id in st().nastroje: return true
	for k: String in NASTROJE: if NASTROJE[k].get("za", "") == id and k in st().nastroje: return true
	return false
## Stupeň nářadí: 0 nemá, 1 základní, 2 železné nebo složené, 3 meteoritové
static func stupen(id: String) -> int:
	var L: Array = st().nastroje
	if id + "_m" in L: return 3
	if id + "_z" in L or id + "_s" in L or (id == "odev" and "zbroj" in L): return 2
	return 1 if id in L else 0
static func jmeno_nastroje(id: String) -> String:
	for k: String in ["_m", "_z", "_s"]: if id + k in st().nastroje: return NASTROJE[id + k].n
	return nazev(id)
static func max_(id: String) -> int: return int(VECI[id].max) * (3 if "batoh" in st().nastroje else 2) / 2
static func zna(r: Dictionary) -> bool: return not r.get("plan", false) or r.id in st().plany

## Přidá věc do batohu a vrátí, kolik se vešlo
static func pridej(id: String, n := 1) -> int:
	var v: Dictionary = st().veci
	var m := int(v.get(id, 0))
	var k := clampi(n, 0, max_(id) - m)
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

## Kde hráč právě stojí: stanice v dosahu (doplňuje Tabor)
static var u_ceho := {}

## Důvod, proč výroba nejde; prázdný text = jde
static func proc_ne(id: String) -> String:
	var r := recept(id)
	if r.get("nastroj", false) and id in st().nastroje: return "Hotovo"
	if not zna(r): return "Neznámý postup"
	if VECI.has(id) and mam(id) >= max_(id): return "Batoh je plný"
	if r.has("n") and not nastroj(r.n): return "Chybí nářadí: %s" % nazev(r.n)
	if r.has("u") and not u_ceho.get(r.u, false): return "Vyrábí se %s" % STANICE[r.u]
	if not staci(r.z): return "Chybí suroviny"
	return ""

static func vyrob(id: String) -> bool:
	if proc_ne(id) != "": return false
	var r := recept(id)
	zaplat(r.z)
	if r.get("nastroj", false):
		st().nastroje.append(id)
		var za: String = NASTROJE[id].get("za", "")
		if za != "" and not za in st().nastroje: st().nastroje.append(za)
	else: pridej(id, int(r.get("k", 1)))
	return true

static func snez(id: String) -> bool:
	var q: Dictionary = VECI[id]
	if not (q.has("jidlo") or q.has("zdravi")) or not uber(id): return false
	var s := st()
	for k: Array in [["sytost", "jidlo"], ["voda", "voda"], ["teplo", "teplo"], ["sila", "sila"], ["zdravi", "zdravi"]]: s[k[0]] = minf(float(s[k[0]]) + float(q.get(k[1], 0.0)), 100.0)
	return true

## Nejlepší jídlo z batohu, které nepřijde nazmar
static func nejlepsi_jidlo() -> String:
	var chybi := 100.0 - float(st().sytost)
	var best := ""
	for id: String in ["pemikan", "polevka", "uzene", "maso_p", "ryba_p", "houba_p", "bobule"]:
		if mam(id) > 0 and (best == "" or float(VECI[id].jidlo) <= chybi + 8.0 and float(VECI[id].jidlo) > float(VECI[best].jidlo)): best = id
	# když je volba příliš vydatná, vyhraje menší porce
	if best != "" and float(VECI[best].jidlo) > chybi + 8.0:
		for id: String in ["bobule", "houba_p", "ryba_p", "maso_p", "uzene"]:
			if mam(id) > 0: return id
	return best

## Nejslabší lék, který chybějící zdraví doplní; jinak nejsilnější v batohu
static func nejlepsi_lek() -> String:
	var chybi := 100.0 - float(st().zdravi)
	var best := ""
	for id: String in ["obvaz", "mast", "odvar"]:
		if mam(id) == 0: continue
		best = id
		if float(VECI[id].zdravi) >= chybi: break
	return best

## Šípy do luku: vybrané v batohu, jinak nejlepší z běžných
static func sipy() -> String:
	var v: String = st().get("sipy", "")
	if v != "" and mam(v) > 0: return v
	for id: String in ["sip_z", "sip", "sip_o"]: if mam(id) > 0: return id
	return ""

# ---------- nálezy a objevy ----------
static func nadel(L: Array) -> String:
	var o := PackedStringArray()
	for q: Array in L:
		if randf() > float(q[3]): continue
		var k := pridej(q[0], randi_range(int(q[1]), int(q[2])))
		if k > 0: o.append("%s +%d" % [nazev(q[0]).to_lower(), k])
	if o.is_empty(): o.append("provaz +%d" % pridej("provaz", 1))
	return ", ".join(o)

static func novy_plan() -> String:
	var L: Array[String] = []
	for r: Dictionary in VYROBA: if not zna(r): L.append(r.id)
	if L.is_empty(): return ""
	var id: String = L[randi() % L.size()]
	st().plany.append(id)
	return id

## Starožitnost, kterou hráč ještě nemá; kde určuje, že každé místo vydá stále totéž
static func novy_artefakt(kde: String) -> String:
	var L: Array[String] = []
	for id: String in ARTEFAKTY: if not id in st().artefakty: L.append(id)
	if L.is_empty(): return ""
	var id: String = L[absi(kde.hash()) % L.size()]
	st().artefakty.append(id)
	return id

static func jeskyne(id: String) -> Dictionary:
	var d: Dictionary = st().jeskyne
	if not d.has(id): d[id] = {}
	return d[id]

## Zapíše objev; true = byl nový
static func objev(druh: String, id: String) -> bool:
	var d: Dictionary = st().objevy
	var k := druh + "|" + id
	if d.has(k): return false
	d[k] = int(st().cas)
	return true
static func objeveno(druh: String, id: String) -> bool: return st().objevy.has(druh + "|" + id)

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
	elif float(s.zdravi) > 0.0 and float(s.sytost) > 30.0 and float(s.voda) > 30.0 and float(s.teplo) > 30.0: s.zdravi = minf(float(s.zdravi) + dt / (6.0 if float(s.sila) > 25.0 else 14.0), 100.0)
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
