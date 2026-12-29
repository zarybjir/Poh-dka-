class_name Vybava
## Rybářské vybavení, postup rybáře a úkoly. Uložený stav je v Game.save.ryby.

const TECH := {
	plavana = ["Plavaná", "Splávek drží nástrahu v nastavené hloubce. Záběr ukáže potopení splávku."],
	polozena = ["Položená", "Olovo drží nástrahu na dně. Záběr ukáže špička prutu."],
	privlac = ["Přívlač", "Nástraha se po nahození navíjí. Rozhoduje rychlost a hloubka vedení."],
	muska = ["Muškaření", "Lehká muška na hladině nebo těsně pod ní, nejlépe poblíž kroužků na vodě."],
	vertikal = ["Vertikální lov", "Nástraha se spouští přímo pod člun a pohybuje se zdviháním prutu."],
	vlaceni = ["Vláčení", "Nástraha se veze za jedoucím člunem, hloubku určuje rychlost a délka vlasce."],
}
## zat = nosnost v kg, hod = dohoz v metrech, cit = citlivost (delší čas na zásek), d = délka v metrech, gr = váha nástrah v g
const PRUTY := {
	cestovni = {n = "Cestovní prut 2,4 m", tech = ["plavana", "polozena", "privlac", "vlaceni"], zat = 5.0, hod = 42.0, cit = 1.0, d = 2.4, gr = [2, 40], cena = 0, ur = 1, t = "Univerzální prut pro začátek."},
	splavkovy = {n = "Splávkový prut 4,2 m", tech = ["plavana", "polozena"], zat = 4.0, hod = 38.0, cit = 1.6, d = 4.2, gr = [1, 25], cena = 900, ur = 2, t = "Dlouhý a citlivý, delší čas na zásek."},
	muskarsky = {n = "Muškařský prut 2,7 m", tech = ["muska"], zat = 4.0, hod = 24.0, cit = 1.25, d = 2.7, gr = [0, 5], cena = 1400, ur = 2, t = "Umělé mušky, nymfy a streamery."},
	spin_tezky = {n = "Přívlačový prut 2,5 m", tech = ["privlac", "vlaceni", "vertikal"], zat = 11.0, hod = 58.0, cit = 1.0, d = 2.5, gr = [10, 120], cena = 2600, ur = 4, t = "Pro štiky, lososy a velké sivény."},
	kaprovy = {n = "Kaprový prut 3,6 m", tech = ["polozena", "plavana"], zat = 11.0, hod = 85.0, cit = 1.3, d = 3.6, gr = [20, 150], cena = 3000, ur = 5, t = "Daleký hod a síla na dlouhé tahy."},
	jig = {n = "Mořský prut 2,1 m", tech = ["vertikal", "privlac", "polozena", "vlaceni"], zat = 24.0, hod = 48.0, cit = 1.1, d = 2.1, gr = [40, 600], cena = 5200, ur = 6, t = "Lov z člunu nad velkou hloubkou."},
	troling = {n = "Těžký prut 1,8 m", tech = ["vlaceni", "vertikal", "polozena"], zat = 60.0, hod = 28.0, cit = 1.0, d = 1.8, gr = [60, 1200], cena = 11500, ur = 10, t = "Na halibuty, plachetníky a jiné obry."},
}
const NAVIJAKY := {
	n2500 = {n = "Naviják 2500", brzda = 5.0, v = 0.9, m = 180.0, cena = 0, ur = 1, model = "navijak", t = "Lehký, brzda do 5 kg."},
	n4000 = {n = "Naviják 4000", brzda = 10.0, v = 1.15, m = 280.0, cena = 1800, ur = 3, model = "navijak", t = "Rychlejší převod, brzda do 10 kg."},
	n8000 = {n = "Mořský naviják 8000", brzda = 22.0, v = 1.35, m = 450.0, cena = 4800, ur = 6, model = "navijak_mor", t = "Velká zásoba vlasce, brzda do 22 kg."},
	multi = {n = "Multiplikátor 50", brzda = 48.0, v = 1.7, m = 900.0, cena = 9800, ur = 10, model = "navijak_mor", t = "Brzda do 48 kg a téměř kilometr šňůry."},
}
## vid = viditelnost, pr = průtažnost (vyšší tlumí výpady)
const VLASCE := {
	v020 = {n = "Vlasec 0,20 mm", kg = 3.8, vid = 0.18, pr = 1.0, cena = 0, ur = 1, zub = 0.0},
	v028 = {n = "Vlasec 0,28 mm", kg = 6.8, vid = 0.30, pr = 1.0, cena = 250, ur = 2, zub = 0.1},
	fluo = {n = "Fluorokarbon 0,26 mm", kg = 5.4, vid = 0.06, pr = 0.7, cena = 700, ur = 3, zub = 0.2},
	v040 = {n = "Vlasec 0,40 mm", kg = 13.0, vid = 0.50, pr = 1.0, cena = 600, ur = 4, zub = 0.3},
	p014 = {n = "Šňůra 0,14 mm", kg = 10.5, vid = 0.42, pr = 0.15, cena = 1100, ur = 4, zub = 0.1},
	p025 = {n = "Šňůra 0,25 mm", kg = 24.0, vid = 0.58, pr = 0.15, cena = 2400, ur = 6, zub = 0.6},
	p045 = {n = "Šňůra 0,45 mm", kg = 58.0, vid = 0.75, pr = 0.15, cena = 5200, ur = 10, zub = 1.0},
}
## g = váha, kl = klesání m/s (0 = plave), hl = hloubka vedení woblerů, vel = velikost (větší láká větší ryby), m = model a měřítko
const NASTRAHY := {
	zizala = {n = "Žížala", tech = ["plavana", "polozena"], g = 4, kl = 0.5, vel = 0.35, m = "zizala", cena = 0, ur = 1, t = "Přirozená nástraha skoro na všechno."},
	kukurice = {n = "Kukuřice", tech = ["plavana", "polozena"], g = 4, kl = 0.5, vel = 0.3, m = "kukurice", cena = 0, ur = 1, t = "Plotice, líni a kapři."},
	trpytka = {n = "Rotační třpytka", tech = ["privlac"], g = 9, kl = 0.55, vel = 0.3, m = "trpytka", cena = 0, ur = 1, t = "Okouni, pstruzi a siveni, střední rychlost."},
	guma = {n = "Gumová rybka", tech = ["privlac", "vertikal"], g = 14, kl = 0.9, vel = 0.55, m = "guma", cena = 300, ur = 2, t = "Vedení u dna po krátkých skocích."},
	nymfa = {n = "Nymfa", tech = ["muska", "plavana"], g = 1, kl = 0.35, vel = 0.15, m = "nymfa", cena = 150, ur = 2, t = "Napodobuje larvu, klesá pod hladinu."},
	muska = {n = "Suchá muška", tech = ["muska"], g = 0, kl = 0.0, vel = 0.12, m = "muska", cena = 150, ur = 2, t = "Plave na hladině."},
	wobler = {n = "Wobler", tech = ["privlac", "vlaceni"], g = 18, kl = 0.0, hl = 3.5, vel = 0.6, m = "wobler", cena = 550, ur = 3, t = "Při vedení se noří, bez pohybu vyplave."},
	streamer = {n = "Streamer", tech = ["muska"], g = 2, kl = 0.3, vel = 0.35, m = "streamer", cena = 250, ur = 3, t = "Velká muška, napodobuje rybku."},
	plandavka = {n = "Plandavka", tech = ["privlac", "vlaceni", "vertikal"], g = 24, kl = 1.1, vel = 0.5, m = "plandavka", cena = 450, ur = 3, t = "Těžší, daleko letí a rychle klesá."},
	boilie = {n = "Boilie", tech = ["polozena"], g = 60, kl = 1.6, vel = 0.6, m = "boilie", cena = 350, ur = 4, t = "Kulička z těsta na velké kapry."},
	rybicka = {n = "Nástražní rybička", tech = ["plavana", "polozena", "vertikal", "vlaceni"], g = 40, kl = 1.2, vel = 0.8, m = "rybicka", cena = 500, ur = 3, t = "Na dravce, větší kusy."},
	wobler_hl = {n = "Hlubinný wobler", druh = "wobler", tech = ["vlaceni", "privlac"], g = 45, kl = 0.0, hl = 11.0, vel = 0.8, m = "wobler", cena = 1300, ur = 6, t = "Při vláčení jde až do 11 m."},
	guma_vel = {n = "Velká guma", druh = "guma", tech = ["vertikal", "privlac"], g = 180, kl = 2.0, vel = 1.0, m = "guma", cena = 1400, ur = 6, t = "Těžká hlava do velké hloubky."},
	pilker = {n = "Pilker", tech = ["vertikal"], g = 250, kl = 2.6, vel = 0.7, m = "pilker", cena = 900, ur = 5, t = "Kovová nástraha na mořské ryby."},
	chobotnice = {n = "Umělá chobotnice", tech = ["vertikal", "vlaceni", "polozena"], g = 120, kl = 1.8, vel = 0.75, m = "chobotnice", cena = 1100, ur = 6, t = "Mořské ryby u dna, za člunem i dravci u hladiny."},
}
## Vybavení člunu: úrovně a ceny
const CLUN := {
	sonar = {n = "Echolot", st = ["Hloubka a ryby", "Navíc povaha dna", "Navíc druhy ryb"], ceny = [2200, 6500], ur = [3, 7]},
	motor = {n = "Přívěsný motor", st = ["15 koní", "30 koní"], ceny = [3500], ur = [5]},
	podberak = {n = "Podběrák", st = ["Malý", "Velký"], ceny = [1600], ur = [4]},
	vezirek = {n = "Vezírek", st = ["Bez vezírku", "Síťový", "S okysličováním"], ceny = [900, 3800], ur = [2, 6], t = "Ryba zůstane čerstvá, za ponechanou je víc kreditů: o 15 % a o 35 %."},
}
## Vylepšení dílů. Pruty a navijáky je mají každý zvlášť, koncová výbava je společná. k = násobek vlastnosti ve stupních 0 až 3
const DILY := {
	prut = {
		blank = {n = "Blank", v = "zat", k = [1.0, 1.12, 1.25, 1.40], st = ["Sklolaminát", "Kompozit", "Uhlíkové vlákno", "Vysokomodulový uhlík"], cena = 1.25, t = "Tělo prutu. Snese větší tah, než se zlomí."},
		ocka = {n = "Očka", v = "hod", k = [1.0, 1.10, 1.20, 1.32], st = ["Ocelová", "S keramickou vložkou", "Karbid křemíku", "Titanová"], cena = 0.8, t = "Vlasec po nich klouže s menším třením, nához letí dál."},
		spicka = {n = "Špička", v = "cit", k = [1.0, 1.12, 1.25, 1.40], st = ["Plná", "Citlivá", "Uhlíková", "Nanovlákno"], cena = 0.9, t = "Ukáže záběr dřív a na zásek zbývá víc času."},
		rukojet = {n = "Rukojeť", v = "paka", k = [1.0, 1.12, 1.25, 1.40], st = ["Pěnová", "Korková", "Prodloužená", "S opěrkou"], cena = 0.7, t = "Lepší páka při souboji. Klopení prutu rybu víc unaví."},
	},
	navijak = {
		brzda = {n = "Brzda", v = "brzda", k = [1.0, 1.15, 1.30, 1.50], st = ["Plstěná", "Teflonová", "Uhlíková", "Vícelamelová"], cena = 1.1, t = "Udrží větší tah, než začne povolovat vlasec."},
		chod = {n = "Plynulost brzdy", v = "chod", k = [1.0, 0.84, 0.70, 0.55], st = ["Základní", "Jemný rozběh", "Utěsněná", "Bez trhnutí"], cena = 0.9, t = "Brzda povoluje bez trhnutí a vlasec se méně namáhá."},
		prevod = {n = "Převod", v = "v", k = [1.0, 1.10, 1.20, 1.35], st = ["Základní", "Mosazný", "Rychlý", "Závodní"], cena = 1.0, t = "Navine víc vlasce na jedno otočení klikou."},
		civka = {n = "Cívka", v = "m", k = [1.0, 1.20, 1.45, 1.75], st = ["Základní", "Hlubší", "Široká", "Velkoobjemová"], cena = 0.7, t = "Pojme víc vlasce pro ryby, které táhnou daleko."},
	},
	konec = {
		hacek = {n = "Háčky", v = "drzi", k = [1.0, 0.80, 0.62, 0.45], st = ["Ocelové", "Chemicky ostřené", "Kované", "Kované s protihrotem"], ceny = [500, 1800, 5200], ur = [2, 6, 11], t = "Pevněji drží. Ryba se hůř vypne při skoku a na povoleném vlasci."},
		navazec = {n = "Návazec", v = "vid", k = [1.0, 0.82, 0.70, 0.58], zub = [0.0, 0.25, 0.5, 0.8], st = ["Bez návazce", "Fluorokarbon", "Tvrzený fluorokarbon", "Titanové lanko"], ceny = [450, 1700, 4800], ur = [2, 5, 10], t = "Vlasec je u nástrahy méně vidět a odolá ostrým zubům."},
		vabeni = {n = "Vábení", v = "vab", k = [1.0, 1.10, 1.20, 1.32], st = ["Bez vábení", "Krmná směs", "Aromatický olej", "Směs podle vody"], ceny = [400, 1500, 4500], ur = [1, 5, 9], t = "Ryby najdou nástrahu rychleji, čekání na záběr je kratší."},
	},
}
const POTREBA_RYB := [0, 4, 12] # kolik ryb musí prut nebo naviják ulovit před dalším stupněm

const POCATEK := {xp = 0, prut = "cestovni", navijak = "n2500", vlasec = "v020", nastraha = "zizala", technika = "plavana", hloubka = 2.0, brzda = 0.45, vlastni = ["cestovni", "n2500", "v020", "zizala", "kukurice", "trpytka"],
	clun = {sonar = 0, motor = 0, podberak = 0, vezirek = 0}, dily = {}, uziti = {}, atlas = {}, ukoly = {}, legendy = {}, denik = [], n = 0, kg = 0.0, pusteno = 0, vydelek = 0, rad = 0}

static func st() -> Dictionary:
	if not Game.save.has("ryby") or not (Game.save.ryby is Dictionary): Game.save.ryby = {}
	var s: Dictionary = Game.save.ryby
	for k: String in POCATEK: if not s.has(k): s[k] = POCATEK[k].duplicate(true) if POCATEK[k] is Dictionary or POCATEK[k] is Array else POCATEK[k]
	for k: String in POCATEK.clun: if not s.clun.has(k): s.clun[k] = 0 # starší uložená hra
	if not PRUTY.has(s.prut): s.prut = "cestovni"
	if not NAVIJAKY.has(s.navijak): s.navijak = "n2500"
	if not VLASCE.has(s.vlasec): s.vlasec = "v020"
	if not NASTRAHY.has(s.nastraha): s.nastraha = "zizala"
	return s

static func ma(id: String) -> bool: return id in st().vlastni
## Vlastnosti výbavy včetně vylepšení
static func prut() -> Dictionary: return _s_dily("prut", st().prut, PRUTY)
static func navijak() -> Dictionary: return _s_dily("navijak", st().navijak, NAVIJAKY)
static func vlasec() -> Dictionary:
	var id: String = st().vlasec
	var l := stupen("konec", "konec", "navazec")
	var key := "%s%d" % [id, l]
	if not _kes.has(key):
		var x: Dictionary = VLASCE[id].duplicate()
		x.vid = float(x.vid) * float(DILY.konec.navazec.k[l])
		x.zub = maxf(float(x.zub), float(DILY.konec.navazec.zub[l]))
		_kes[key] = x
	return _kes[key]
static func konec(d: String) -> float: return DILY.konec[d].k[stupen("konec", "konec", d)]

static var _kes := {}
static func _s_dily(sk: String, id: String, db: Dictionary) -> Dictionary:
	var key := id
	for d: String in DILY[sk]: key += str(stupen(sk, id, d))
	if not _kes.has(key):
		var x: Dictionary = db[id].duplicate()
		for d: String in DILY[sk]:
			var q: Dictionary = DILY[sk][d]
			x[q.v] = float(x.get(q.v, 1.0)) * float(q.k[stupen(sk, id, d)])
		_kes[key] = x
	return _kes[key]

## Stupeň dílu 0 až 3; id je prut nebo naviják, u koncové výbavy "konec"
static func stupen(_sk: String, id: String, d: String) -> int: return clampi(int((st().dily.get(id, {}) as Dictionary).get(d, 0)), 0, 3)
static func stupne(sk: String, id: String) -> int:
	var n := 0
	for d: String in DILY[sk]: n += stupen(sk, id, d)
	return n
static func uziti(id: String) -> int: return int(st().uziti.get(id, 0))

## Další stupeň dílu: {l, cena, ur, ryb}, prázdné u nejvyššího
static func dalsi(sk: String, id: String, d: String) -> Dictionary:
	var l := stupen(sk, id, d)
	if l >= 3: return {}
	var q: Dictionary = DILY[sk][d]
	if sk == "konec": return {l = l + 1, cena = int(q.ceny[l]), ur = int(q.ur[l]), ryb = 0}
	var x: Dictionary = (PRUTY if sk == "prut" else NAVIJAKY)[id]
	var c := maxf(float(x.cena) * 0.30, 260.0) * float(q.cena) * float([1.0, 1.9, 3.4][l])
	return {l = l + 1, cena = int(round(c / 10.0)) * 10, ur = int(x.ur) + int([0, 2, 5][l]), ryb = int(POTREBA_RYB[l])}

## Co dalšímu stupni brání: "", "nejvyssi", "uroven", "ryby", "kredity"
static func brani(sk: String, id: String, d: String) -> String:
	var n := dalsi(sk, id, d)
	if n.is_empty(): return "nejvyssi"
	if uroven() < int(n.ur): return "uroven"
	if sk != "konec" and uziti(id) < int(n.ryb): return "ryby"
	return "" if Game.save.credits >= int(n.cena) else "kredity"

static func vylepsit(sk: String, id: String, d: String) -> bool:
	if brani(sk, id, d) != "" or (sk != "konec" and not ma(id)): return false
	var n := dalsi(sk, id, d)
	Game.save.credits -= int(n.cena)
	var s := st()
	if not s.dily.has(id): s.dily[id] = {}
	s.dily[id][d] = int(n.l)
	Game.store()
	return true

## Kredity za ponechanou rybu
static func cena(id: String, kg: float) -> int: return int(round(Ryby.cena(id, kg) * float([1.0, 1.15, 1.35][clampi(int(st().clun.vezirek), 0, 2)])))
static func nastraha() -> Dictionary: return NASTRAHY[st().nastraha]
## Druh nástrahy pro ryby: větší varianta patří ke stejnému druhu
static func druh(id: String) -> String: return NASTRAHY[id].get("druh", id)

## Techniky, které jde s vybraným prutem a nástrahou použít
static func techniky(p := "", n := "") -> Array[String]:
	var o: Array[String] = []
	var a: Array = PRUTY[p if p != "" else str(st().prut)].tech
	for t: String in NASTRAHY[n if n != "" else str(st().nastraha)].tech: if t in a: o.append(t)
	return o

## Srovná techniku a nástrahu s prutem. Vrací false, když prut nemá žádnou vlastní nástrahu.
static func srovnej() -> bool:
	var s := st()
	var t := techniky()
	if t.is_empty():
		for n: String in NASTRAHY:
			if ma(n) and not techniky(s.prut, n).is_empty():
				s.nastraha = n
				t = techniky()
				break
	if t.is_empty(): return false
	if not s.technika in t: s.technika = t[0]
	return true

## Další nástraha, kterou prut unese
static func dalsi_nastraha(d: int) -> void:
	var l: Array[String] = []
	for n: String in NASTRAHY: if ma(n) and not techniky("", n).is_empty(): l.append(n)
	if l.is_empty(): return
	var s := st()
	s.nastraha = l[posmod(l.find(s.nastraha) + d, l.size())]
	srovnej()

## Největší bezpečný tah sestavy a co je v ní nejslabší
static func nosnost() -> float: return minf(float(vlasec().kg), float(prut().zat))

static func potreba(ur: int) -> int: return int(round(45.0 * pow(ur - 1.0, 1.62)))
static func uroven(xp := -1) -> int:
	var x: int = xp if xp >= 0 else int(st().xp)
	var u := 1
	while u < 40 and x >= potreba(u + 1): u += 1
	return u
const TITULY := [[1, "Začátečník"], [3, "Příležitostný rybář"], [6, "Zkušený rybář"], [10, "Lovec trofejí"], [15, "Mistr rybář"], [22, "Znalec vod"], [30, "Legenda"]]
static func titul(u := -1) -> String:
	var x := uroven() if u < 0 else u
	var o := ""
	for t: Array in TITULY: if x >= int(t[0]): o = t[1]
	return o

## ---------- úkoly ----------
## typ: druh (ulovit druh), kg (kus nad váhu), pocet (kusů celkem v oblasti nebo druhu), tech (technikou), ruzne (druhů v oblasti), legenda, pustit
const UKOLY := [
	{id = "u1", n = "První úlovek", t = "Ulovit libovolnou rybu.", typ = "pocet", c = 1, xp = 20, kr = 150},
	{id = "u2", n = "Jezerní trojice", t = "Ulovit tři různé druhy v okolí Hallstattu.", typ = "ruzne", r = "hallstatt", c = 3, xp = 50, kr = 400},
	{id = "u3", n = "Hejno okounů", t = "Ulovit 5 okounů.", typ = "druh", d = "okoun", c = 5, xp = 50, kr = 350},
	{id = "u4", n = "Zpátky do vody", t = "Pustit 10 ryb.", typ = "pustit", c = 10, xp = 70, kr = 300},
	{id = "u5", n = "Na umělou mušku", t = "Ulovit 4 ryby muškařením.", typ = "tech", tech = "muska", c = 4, xp = 80, kr = 500},
	{id = "u6", n = "Zelená hrana", t = "Ulovit štiku těžší než 4 kg.", typ = "kg", d = "stika", kg = 4.0, c = 1, xp = 90, kr = 700},
	{id = "u7", n = "Tiché dno", t = "Ulovit lína nebo kapra na položenou.", typ = "seznam", ds = ["lin", "kapr"], tech = "polozena", c = 1, xp = 70, kr = 500},
	{id = "u8", n = "Vysoká jezera", t = "Ulovit pstruha a sivena v Yosemitech nebo pod Grossglocknerem, celkem 6 kusů.", typ = "seznam", ds = ["pstruh_potocni", "pstruh_duhovy", "pstruh_zlaty", "siven_americky", "siven_alpsky", "siven_obrovsky"], rs = ["yosemite", "glockner"], c = 6, xp = 110, kr = 800},
	{id = "u9", n = "Fjordová bedna", t = "Ulovit 8 mořských ryb v Geirangeru.", typ = "seznam", ds = ["treska", "treska_tmava", "polak", "makrela", "platys", "okounik", "mnikovec", "halibut"], rs = ["geiranger"], c = 8, xp = 130, kr = 900},
	{id = "u10", n = "Mrazivá hlubina", t = "Ulovit rybu v hloubce přes 100 m.", typ = "hloubka", hl = 100.0, c = 1, xp = 140, kr = 900},
	{id = "u11", n = "Vláčení za úsvitu", t = "Ulovit pstruha jezerního vláčením.", typ = "seznam", ds = ["pstruh_jezerni"], tech = "vlaceni", c = 1, xp = 160, kr = 1200},
	{id = "u12", n = "Pod mrakodrapy", t = "Ulovit morčáka těžšího než 10 kg.", typ = "kg", d = "morcak", kg = 10.0, c = 1, xp = 150, kr = 1100},
	{id = "u13", n = "Noční směna", t = "Ulovit 4 ryby v noci.", typ = "noc", c = 4, xp = 120, kr = 800},
	{id = "u14", n = "Patagonský host", t = "Ulovit lososa čavyču.", typ = "druh", d = "cavyca", c = 1, xp = 220, kr = 1800},
	{id = "u15", n = "Rychlost zálivu", t = "Ulovit makrelu královskou, barakudu a zlaka.", typ = "vsechny", ds = ["makrela_kralovska", "barakuda", "zlak"], c = 3, xp = 240, kr = 2000},
	{id = "u16", n = "Obr z fjordu", t = "Ulovit halibuta těžšího než 50 kg.", typ = "kg", d = "halibut", kg = 50.0, c = 1, xp = 350, kr = 3000},
	{id = "u17", n = "Plachta nad vlnami", t = "Ulovit plachetníka.", typ = "druh", d = "plachetnik", c = 1, xp = 400, kr = 3500},
	{id = "u18", n = "Dvacet druhů", t = "Zapsat do atlasu 20 druhů.", typ = "atlas", c = 20, xp = 300, kr = 2500},
	{id = "u19", n = "Úplný atlas", t = "Zapsat do atlasu všech 43 druhů.", typ = "atlas", c = 43, xp = 1200, kr = 12000},
	{id = "u20", n = "Výjimečný úlovek", t = "Ulovit jednu z výjimečných ryb.", typ = "legenda", c = 1, xp = 400, kr = 3500},
	{id = "u21", n = "Deset výjimečných", t = "Ulovit všech 10 výjimečných ryb.", typ = "legenda", c = 10, xp = 2000, kr = 20000},
]

static func hotovo(u: Dictionary) -> bool: return bool(st().ukoly.get(u.id + "_ok", false))
static func postup(u: Dictionary) -> int:
	var s := st()
	match str(u.typ):
		"pocet": return mini(int(s.n), u.c)
		"pustit": return mini(int(s.pusteno), u.c)
		"atlas": return mini((s.atlas as Dictionary).size(), u.c)
		"legenda": return mini((s.legendy as Dictionary).size(), u.c)
		"ruzne", "vsechny": return mini((s.ukoly.get(u.id, []) as Array).size() if s.ukoly.get(u.id, []) is Array else 0, u.c)
	return mini(int(s.ukoly.get(u.id, 0)), u.c)

## Zapíše úlovek k úkolům. Vrací nově splněné.
static func _ukoly(r: Dictionary) -> Array:
	var s := st()
	var o: Array = []
	for u: Dictionary in UKOLY:
		if hotovo(u): continue
		var plati := true
		if u.has("tech") and u.tech != r.technika: plati = false
		if u.has("d") and u.d != r.druh: plati = false
		if u.has("ds") and not r.druh in u.ds: plati = false
		if u.has("rs") and not r.oblast in u.rs: plati = false
		if u.has("r") and u.r != r.oblast: plati = false
		if u.has("kg") and float(r.kg) < float(u.kg): plati = false
		if u.typ == "hloubka" and float(r.hloubka) < float(u.hl): plati = false
		if u.typ == "noc" and r.doba != 2: plati = false
		if u.typ in ["ruzne", "vsechny"]:
			if plati:
				var l: Array = s.ukoly.get(u.id, [])
				if not r.druh in l: l.append(r.druh)
				s.ukoly[u.id] = l
		elif plati and not u.typ in ["pocet", "pustit", "atlas", "legenda"]: s.ukoly[u.id] = int(s.ukoly.get(u.id, 0)) + 1
		if postup(u) >= int(u.c): o.append(u)
	for u: Dictionary in o: _splnit(u)
	return o

static func _splnit(u: Dictionary) -> void:
	var s := st()
	s.ukoly[u.id + "_ok"] = true
	s.xp = int(s.xp) + int(u.xp)
	Game.save.credits += int(u.kr)

## Zápis úlovku: atlas, rekordy, zkušenosti. r = druh, kg, cm, oblast, voda, nastraha, technika, hloubka, doba, legenda
static func zapis(r: Dictionary) -> Dictionary:
	var s := st()
	var id: String = r.druh
	var o := {novy = not s.atlas.has(id), rekord = false, ukoly = [], uroven0 = uroven()}
	var z: Dictionary = s.atlas.get(id, {n = 0, kg = 0.0, cm = 0.0, voda = "", oblast = "", na = {}})
	z.n = int(z.n) + 1
	if float(r.kg) > float(z.kg):
		o.rekord = not o.novy
		z.kg = r.kg
		z.cm = r.cm
		z.voda = r.voda
		z.oblast = r.oblast
		z.den = Time.get_date_string_from_system()
	z.na[druh(r.nastraha)] = int(z.na.get(druh(r.nastraha), 0)) + 1
	s.atlas[id] = z
	s.n = int(s.n) + 1
	s.kg = float(s.kg) + float(r.kg)
	for k: String in [s.prut, s.navijak]: s.uziti[k] = int(s.uziti.get(k, 0)) + 1
	var x := Ryby.zkus(id, r.kg)
	if o.novy: x += 30
	if o.rekord: x += int(x * 0.25)
	if r.get("legenda", "") != "":
		x += 300
		var l: Dictionary = s.legendy.get(r.legenda, {})
		l.kg = maxf(float(l.get("kg", 0.0)), r.kg)
		s.legendy[r.legenda] = l
	o.xp = x
	s.xp = int(s.xp) + x
	s.denik.push_front({d = id, kg = r.kg, v = r.voda, l = r.get("legenda", "")})
	if s.denik.size() > 40: s.denik.resize(40)
	o.ukoly = _ukoly(r)
	o.uroven = uroven()
	return o

## Naložení s úlovkem: pustit přidá zkušenosti, ponechat kredity
static func nalozit(id: String, kg: float, pustit: bool) -> Dictionary:
	var s := st()
	var o := {xp = 0, kr = 0, ukoly = []}
	if pustit:
		o.xp = int(Ryby.zkus(id, kg) * 0.6)
		s.xp = int(s.xp) + int(o.xp)
		s.pusteno = int(s.pusteno) + 1
		for u: Dictionary in UKOLY: if u.typ == "pustit" and not hotovo(u) and postup(u) >= int(u.c):
			o.ukoly.append(u)
			_splnit(u)
	else:
		o.kr = cena(id, kg)
		Game.save.credits += int(o.kr)
		s.vydelek = int(s.vydelek) + int(o.kr)
	Game.store()
	return o

static func koupit(id: String, cena: int) -> bool:
	if Game.save.credits < cena or ma(id): return false
	Game.save.credits -= cena
	st().vlastni.append(id)
	Game.store()
	return true
