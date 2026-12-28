class_name Tazeni
extends RefCounted
## Dynamické tažení: oblast je rozdělená na úseky, výsledek každé bitvy posune frontu a určí další možnosti.
## Celý stav je jeden slovník uložený v Game.save.tazeni, aby se dalo kdykoli pokračovat.

## Druhy úseků: název, režim při útoku a při obraně, co přináší
const KIND := {
	"stab": {name = "Hlavní velitelství", att = "army", def = "waves", gain = "Jeho pádem tažení končí."},
	"letiste": {name = "Letiště", att = "army", def = "waves", gain = "Každý den dodá letoun."},
	"sklad": {name = "Sklad", att = "army", def = "duel", gain = "Každý den dodá 12 jednotek zásob."},
	"obec": {name = "Údolí", att = "zones", def = "zones", gain = "Každý den dodá 5 jednotek zásob."},
	"prusmyk": {name = "Průsmyk", att = "duel", def = "duel", gain = "Otevírá cestu do dalších úseků."},
	"stanice": {name = "Pozorovací stanice", att = "race", def = "duel", gain = "Odhaluje cíl chystaného útoku."},
}
## Úseky: název, x, z, druh, směr bojiště. První patří hráči a poslední protivníkovi, oba jako velitelství.
const MAPS := {
	"hallstatt": [["Altaussee", 9300, -9300, "stab", 220], ["Obertraun", 4150, -2800, "letiste", 270], ["Hallstatt", 1500, -4000, "obec", 0], ["Steeg", 0, -9200, "sklad", 180], ["Krippenstein", 5200, 600, "stanice", 230], ["Plassen", -2100, -4600, "prusmyk", 270], ["Gosau", -7100, -6000, "obec", 200], ["Dachstein", -1500, 3600, "prusmyk", 225], ["Gosausee", -8600, 700, "sklad", 200], ["Hunerkogel", 1500, 7600, "stanice", 250], ["Filzmoos", -7600, 9000, "stab", 45]],
	"glockner": [["Fusch", 7000, -9300, "stab", 200], ["Ferleiten", 5600, -5000, "letiste", 200], ["Mooserboden", -200, -8300, "sklad", 200], ["Wiesbachhorn", 2300, -6300, "prusmyk", 220], ["Fuscher Törl", 6900, -1300, "obec", 190], ["Riffltor", -3900, -3200, "stanice", 200], ["Pasterze", -200, 400, "prusmyk", 230], ["Hochtor", 9300, 1300, "sklad", 180], ["Heiligenblut", 8300, 5500, "obec", 250], ["Teischnitz", -3200, 4600, "letiste", 200], ["Kals", -5700, 9200, "stab", 30]],
	"geiranger": [["Eidsdal", 6300, -9000, "stab", 190], ["Eidsvatnet", 6300, -4400, "letiste", 200], ["Åkerneset", -2900, -5000, "obec", 200], ["Oaldsbygda", 0, -9300, "stanice", 190], ["Oaldsegga", 2600, -3700, "prusmyk", 200], ["Geiranger", 7900, 3000, "sklad", 230], ["Sedm sester", 2400, 3000, "obec", 270], ["Ljøen", -6400, 1300, "prusmyk", 200], ["Blåhornet", 6000, 7300, "stanice", 250], ["Sunnylven", -3800, 4000, "letiste", 230], ["Hellesylt", -8600, 7600, "stab", 45]],
	"eiger": [["Interlaken", -8000, -9600, "stab", 140], ["Wilderswil", -7000, -6700, "letiste", 150], ["Faulhorn", 1800, -9000, "stanice", 180], ["Lütschental", -1700, -5400, "obec", 110], ["Grindelwald", 5100, -4000, "sklad", 200], ["Lauterbrunnen", -4700, 500, "obec", 180], ["Kleine Scheidegg", -300, 300, "prusmyk", 150], ["Schilthorn", -9200, 3400, "sklad", 120], ["Jungfraujoch", 900, 4600, "prusmyk", 150], ["Schreckhorn", 7800, 1500, "stanice", 200], ["Konkordia", 4800, 9000, "stab", 320]],
	"zion": [["Springdale", -4300, 9400, "stab", 30], ["Rockville", -8300, 8300, "letiste", 40], ["Pine Creek", 1700, 6000, "obec", 30], ["Dvůr patriarchů", 0, 2800, "prusmyk", 10], ["Checkerboard Mesa", 7700, 4800, "sklad", 340], ["Coalpits", -6300, 2400, "stanice", 30], ["Angels Landing", 2100, -500, "obec", 350], ["Subway", -7300, -4400, "prusmyk", 60], ["Orderville", 6300, -4300, "letiste", 330], ["The Narrows", 2000, -5600, "sklad", 0], ["Kolob", -4700, -9200, "stab", 160]],
	"yosemite": [["Arch Rock", -10600, 2900, "stab", 80], ["El Capitan", -4600, 2300, "letiste", 84], ["Badger Pass", -6000, 8700, "sklad", 40], ["Boundary Hill", -4300, -3300, "stanice", 110], ["Yosemite Village", -200, 100, "obec", 85], ["Glacier Point", 900, 3300, "prusmyk", 50], ["Ostrander", 2300, 9100, "stanice", 20], ["Little Yosemite", 7300, 1300, "obec", 80], ["Kaňon Tenaya", 6500, -3700, "prusmyk", 45], ["Mount Hoffmann", 4900, -9700, "sklad", 80], ["Tenaya Lake", 10500, -8700, "stab", 225]],
	"fitzroy": [["Bahía Túnel", 7800, 10600, "stab", 340], ["El Chaltén", 9100, 5700, "letiste", 310], ["Pliegue Tumbado", 2700, 7600, "stanice", 320], ["Laguna Capri", 5000, 1700, "sklad", 300], ["Laguna Torre", 100, 4200, "obec", 300], ["Chorrillo del Salto", 8300, -1300, "prusmyk", 330], ["Laguna Sucia", 1300, -900, "prusmyk", 300], ["Ledovec Torre", -4900, 1800, "stanice", 340], ["Piedra del Fraile", 1500, -6100, "obec", 280], ["Río de las Vueltas", 5600, -9600, "letiste", 250], ["Paso Marconi", -8300, -7600, "stab", 120]],
	"newyork": [["Liberty Island", -5000, 6700, "stab", 40], ["Red Hook", -1700, 7600, "letiste", 30], ["Jersey City", -5600, 2300, "sklad", 40], ["Wall Street", -2000, 4200, "obec", 40], ["Williamsburg", 1500, 3700, "prusmyk", 20], ["Midtown", -100, -900, "obec", 30], ["Hoboken", -4300, -1700, "stanice", 40], ["Queens", 5600, -500, "sklad", 330], ["Central Park", 1400, -4300, "prusmyk", 30], ["LaGuardia", 8000, -4800, "letiste", 290], ["Harlem", 4300, -9000, "stab", 200]],
	"dubaj": [["Marina", -9300, 8900, "stab", 45], ["Palma Džumejra", -8700, 5200, "obec", 45], ["Al Barsha", -5200, 6900, "letiste", 50], ["Burdž al-Arab", -5000, 2500, "stanice", 45], ["Al Quoz", -700, 2900, "sklad", 45], ["Džumejra", -400, -3100, "prusmyk", 50], ["Centrum", 3500, -3600, "obec", 45], ["Ras al-Chór", 7300, -900, "stanice", 10], ["Dubajský rám", 5800, -7800, "prusmyk", 30], ["Mejdan", 3300, 1800, "letiste", 20], ["Dajra", 8600, -9400, "stab", 225]],
}
## Sousední úseky podle pořadí
const LINKS := {
	"hallstatt": [[0, 1], [0, 3], [1, 2], [1, 4], [2, 3], [2, 5], [2, 7], [3, 5], [4, 7], [4, 9], [5, 6], [5, 7], [6, 8], [7, 8], [7, 9], [8, 10], [9, 10]],
	"glockner": [[0, 1], [0, 2], [1, 3], [1, 4], [2, 3], [2, 5], [3, 6], [3, 5], [4, 6], [4, 7], [5, 6], [6, 8], [6, 9], [7, 8], [8, 9], [5, 9], [9, 10]],
	"geiranger": [[0, 1], [0, 3], [1, 4], [1, 5], [2, 3], [2, 4], [2, 7], [4, 6], [5, 6], [5, 8], [6, 9], [6, 8], [7, 9], [7, 10], [8, 9], [9, 10]],
	"eiger": [[0, 1], [0, 2], [1, 3], [1, 5], [1, 7], [2, 3], [2, 4], [3, 4], [3, 6], [4, 6], [4, 9], [5, 6], [5, 7], [6, 8], [7, 8], [8, 9], [8, 10], [9, 10]],
	"zion": [[0, 1], [0, 2], [1, 5], [2, 3], [2, 4], [3, 5], [3, 6], [4, 6], [4, 8], [5, 7], [6, 7], [6, 8], [6, 9], [8, 9], [7, 10], [9, 10]],
	"yosemite": [[0, 1], [0, 2], [1, 3], [1, 4], [1, 5], [2, 5], [2, 6], [3, 4], [3, 9], [4, 5], [4, 8], [5, 7], [6, 7], [7, 8], [8, 9], [7, 10], [8, 10], [9, 10]],
	"fitzroy": [[0, 1], [0, 2], [1, 3], [1, 5], [2, 3], [2, 4], [3, 4], [3, 5], [3, 6], [4, 6], [4, 7], [5, 9], [5, 8], [6, 7], [6, 8], [8, 9], [7, 10], [8, 10]],
	"newyork": [[0, 1], [0, 2], [1, 3], [1, 4], [2, 3], [2, 6], [3, 4], [3, 5], [4, 5], [4, 7], [5, 6], [5, 7], [5, 8], [6, 8], [7, 8], [7, 9], [8, 10], [9, 10]],
	"dubaj": [[0, 1], [0, 2], [1, 3], [2, 3], [2, 4], [3, 4], [3, 5], [4, 5], [4, 9], [5, 6], [9, 6], [9, 7], [6, 7], [6, 8], [7, 10], [8, 10]],
}
const TIMES := [["Ráno", 11.0, 100.0], ["Poledne", 44.0, 180.0], ["Podvečer", 13.0, 258.0]]
const HQ := 7 # tolik úseků je potřeba držet před útokem na velitelství protivníka
const DIFF := ["Nízká", "Střední", "Vysoká"]
const COST := {posila = 20, pruzkum = 10, opevneni = 16, rakety = 8}
const PREP := {
	posila = ["Posila", "Do bitvy nastoupí o jeden vlastní letoun víc."],
	rakety = ["Rakety navíc", "Každý letoun hráče nese o čtyři rakety víc."],
	pruzkum = ["Průzkum", "Odhalí cíl útoku, který protivník chystá."],
	opevneni = ["Opevnění", "Zvolený vlastní úsek lépe odolá příštímu útoku."],
}

static func fresh(region: String, diff: int, players: int, seed_ := 0) -> Dictionary:
	var n: int = MAPS[region].size()
	var own := []
	for i in n: own.append(0 if i < 4 else 1)
	var fort := []
	for i in n: fort.append(0)
	var d := {region = region, diff = diff, n = players, day = 1, phase = 0, wx = "polojasno", own = own, fort = fort, planes = [10, [9, 12, 15][diff]], sup = 30, plan = {}, seen = false, prep = [], log = [], won = 0, lost = 0, kills = 0, down = 0, over = 0, seed = seed_ if seed_ else int(Time.get_unix_time_from_system()), k = 0}
	_plan(d)
	return d

static func sec(d: Dictionary, i: int) -> Dictionary:
	var a: Array = MAPS[d.region][i]
	return {name = a[0], x = float(a[1]), z = float(a[2]), kind = a[3], head = float(a[4])}

static func near(d: Dictionary, i: int) -> Array[int]:
	var o: Array[int] = []
	for l: Array in LINKS[d.region]:
		if l[0] == i: o.append(l[1])
		elif l[1] == i: o.append(l[0])
	return o

## Úseky druhé strany, na které se dá zaútočit z úseků strany t
static func reach(d: Dictionary, t: int) -> Array[int]:
	var o: Array[int] = []
	for i in d.own.size():
		if t == 0 and i == d.own.size() - 1 and count(d, 0) < HQ: continue
		if int(d.own[i]) != t and near(d, i).any(func(k: int) -> bool: return int(d.own[k]) == t): o.append(i)
	return o

static func count(d: Dictionary, t: int, kind := "") -> int:
	var n := 0
	for i in d.own.size(): n += int(int(d.own[i]) == t and (kind == "" or MAPS[d.region][i][3] == kind))
	return n

static func _rng(d: Dictionary) -> RandomNumberGenerator:
	d.k = int(d.k) + 1
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d/%d" % [int(d.seed), int(d.k)])
	return r

static func _say(d: Dictionary, t: String) -> void:
	d.log.push_front("Den %d  ·  %s" % [int(d.day), t])
	if d.log.size() > 30: d.log.resize(30)

## Kam protivník příště zaútočí: láká ho velitelství na dosah, cenné a slabě bráněné úseky
static func _plan(d: Dictionary) -> void:
	var r := _rng(d)
	d.plan = {}
	d.seen = count(d, 0, "stanice") > 0
	var best := -1
	var bv := -1e9
	for i in reach(d, 1):
		var v: float = {"stab": 3.0, "letiste": 2.2, "sklad": 1.6, "stanice": 1.3, "obec": 1.1, "prusmyk": 0.9}[sec(d, i).kind] + r.randf() * 2.4 - float(d.fort[i]) * 0.9
		var from := near(d, i).filter(func(k: int) -> bool: return int(d.own[k]) == 1).size()
		v += 0.35 * from
		if sec(d, i).kind == "stab": v -= 1.8 * maxf(0.0, 2.0 - from)
		if v > bv:
			bv = v
			best = i
	if best < 0: return
	var src := near(d, best).filter(func(k: int) -> bool: return int(d.own[k]) == 1)
	d.plan = {to = best, from = src[r.randi() % src.size()]}

static func threatened(d: Dictionary) -> int: return int(d.plan.to) if d.plan.has("to") else -1

static func strength(d: Dictionary, t: int) -> int: return clampi(2 + int(int(d.planes[t]) / 5.0), 2, 4)

static func bought(d: Dictionary, k: String) -> bool: return k in d.prep

static func buy(d: Dictionary, k: String, at := -1) -> bool:
	if int(d.sup) < COST[k] or bought(d, k) or (k == "pruzkum" and d.seen) or (k == "opevneni" and (at < 0 or int(d.own[at]) != 0 or int(d.fort[at]) >= 2)): return false
	d.sup = int(d.sup) - COST[k]
	match k:
		"pruzkum": d.seen = true
		"opevneni": d.fort[at] = int(d.fort[at]) + 1
		_: d.prep.append(k)
	return true

## Jaká bitva se v úseku odehraje, když tam hráč poletí; prázdná, když se tam bojovat nedá
static func fight(d: Dictionary, i: int) -> Dictionary:
	var s := sec(d, i)
	var att: bool = int(d.own[i]) == 1
	if att and not i in reach(d, 0): return {}
	if not att and not i in reach(d, 1): return {}
	var mode: String = KIND[s.kind]["att" if att else "def"]
	var us := mini(strength(d, 0) + int(bought(d, "posila")), 5)
	var them := mini(strength(d, 1) + int(int(d.n) == 2) + int(int(d.diff) == 2), 5)
	var ai := clampi(int(d.diff) + (1 if s.kind == "stab" and att else 0), 0, 2)
	var b := {mode = mode, size = us, foes = them, ai = ai, arena = [clampf(s.x, -7600.0, 7600.0), clampf(s.z, -7600.0, 7600.0), s.head]}
	match mode:
		"duel": b.goal = 10 if int(d.n) == 1 else 14
		"zones": b.goal = 150
		"army": b.goal = 130 if s.kind == "stab" else 80
		"waves":
			b.goal = 2
			b.need = 6 if s.kind == "stab" else 4
		"race": b.size = 2
	return {b = b, att = att, i = i, s = s}

static func mission(d: Dictionary, i: int, seats: Array) -> Dictionary:
	var f := fight(d, i)
	var t: Array = TIMES[int(d.phase)]
	var m := Missions.battle(f.b, d.region, d.wx, t[1], t[2], false, seats)
	m.merge(season(d), true)
	m.tazeni = {i = i, att = f.att}
	m.name = "%s  –  %s" % [f.s.name, "útok" if f.att else "obrana"]
	m.extra_missiles = 4 if bought(d, "rakety") else 0
	if f.b.mode == "waves": m.desc = "Obrana úseku proti %d vlnám letounů. Počet návratů do boje je omezený, každá vlna jeden přidá." % f.b.need
	if f.b.mode == "race": m.desc = "Kurýrní let se snímky stanice. Úsek padne, když některý z hráčů doletí do cíle před kurýry protivníka."
	return m

## Hory během tažení projdou podzimem do zimy
static func season(d: Dictionary) -> Dictionary:
	var base: float = Missions.REGIONS[d.region].winter
	if d.region in ["newyork", "zion"]: return {autumn = 1.0 if int(d.day) > 2 else 0.0, winter = 0.0}
	if d.region == "dubaj" or base > 0.5: return {autumn = 0.0, winter = base}
	return {autumn = 1.0 if int(d.day) in [3, 4] else 0.0, winter = 1.0 if int(d.day) > 4 else 0.0}

static func season_name(d: Dictionary) -> String:
	var s := season(d)
	return "zima" if s.winter > 0.5 else ("podzim" if s.autumn > 0.5 else "léto")

## Výsledek bitvy hráče: posune frontu, odečte ztráty, vyhodnotí útok protivníka a připraví další kolo.
## Vrací řádky, které se ukážou na mapě.
static func apply(d: Dictionary, i: int, win: bool, kills: int, lost: int) -> Array[String]:
	var out: Array[String] = []
	if int(d.over) != 0: return out
	var r := _rng(d)
	var s := sec(d, i)
	var att: bool = int(d.own[i]) == 1
	d.kills = int(d.kills) + kills
	d.down = int(d.down) + lost
	d.won = int(d.won) + int(win)
	d.lost = int(d.lost) + int(not win)
	# ztráty letounů: i vítěz o něco přijde
	var a := clampi(int(lost * 0.5) + (0 if win else 2), 0, 4)
	var b := clampi(int(kills * 0.35) + (2 if win else 0), 0, 5)
	d.planes[0] = maxi(int(d.planes[0]) - a, 1)
	d.planes[1] = maxi(int(d.planes[1]) - b, 0)
	var plan: Dictionary = d.plan
	if att:
		if win:
			d.own[i] = 0
			d.fort[i] = 0
			d.sup = int(d.sup) + 10
			out.append("%s: úsek obsazen" % s.name)
		else: out.append("%s: útok odražen" % s.name)
	elif win:
		d.fort[i] = mini(int(d.fort[i]) + 1, 2)
		out.append("%s: úsek ubráněn" % s.name)
	if plan.has("to"):
		var to := int(plan.to)
		var ps := sec(d, to)
		if int(d.own[int(plan.from)]) == 0:
			out.append("%s: chystaný útok odpadl, protivník ztratil výchozí úsek" % ps.name)
		elif to == i:
			if not win:
				d.own[to] = 1
				d.fort[to] = 0
				out.append("%s: úsek ztracen" % ps.name)
		else:
			var p: float = 0.52 + 0.035 * (int(d.planes[1]) - int(d.planes[0])) + [-0.12, 0.0, 0.10][int(d.diff)] - 0.24 * float(d.fort[to])
			if ps.kind == "stab": p -= 0.25
			if r.randf() < clampf(p, 0.06, 0.88):
				d.own[to] = 1
				d.fort[to] = 0
				out.append("%s: protivník obsadil úsek" % ps.name)
			else:
				d.fort[to] = maxi(int(d.fort[to]) - 1, 0)
				d.planes[1] = maxi(int(d.planes[1]) - 1, 0)
				out.append("%s: útok protivníka odražen" % ps.name)
	if not att and not win and (not plan.has("to") or int(plan.to) != i): out.append("%s: hlídka se vrátila se ztrátami" % s.name)
	for t in out: _say(d, t)
	d.prep = []
	var n: int = d.own.size()
	if int(d.own[n - 1]) == 0:
		d.over = 1
		_say(d, "Velitelství protivníka obsazeno, tažení skončilo vítězstvím")
		return out
	if int(d.own[0]) == 1:
		d.over = -1
		_say(d, "Vlastní velitelství padlo, tažení skončilo porážkou")
		return out
	# čas a zásobování
	d.phase = int(d.phase) + 1
	if int(d.phase) > 2:
		d.phase = 0
		d.day = int(d.day) + 1
		var p0 := count(d, 0, "letiste") + 1
		var p1 := count(d, 1, "letiste") + 1 + int(int(d.diff) == 2)
		var z := count(d, 0, "sklad") * 12 + count(d, 0, "obec") * 5 + 6
		d.planes[0] = mini(int(d.planes[0]) + p0, 20)
		d.planes[1] = mini(int(d.planes[1]) + p1, 20)
		d.sup = mini(int(d.sup) + z, 120)
		out.append("Nový den: letouny +%d, zásoby +%d" % [p0, z])
	d.wx = _weather(d, r)
	_plan(d)
	return out

static func _weather(d: Dictionary, r: RandomNumberGenerator) -> String:
	var o: Array = {"dubaj": ["jasno", "jasno", "polojasno", "opar"], "newyork": ["jasno", "polojasno", "kupy", "zataženo", "bouře"], "zion": ["jasno", "jasno", "polojasno", "kupy", "bouře"], "yosemite": ["jasno", "jasno", "polojasno", "kupy", "bouře"], "fitzroy": ["jasno", "polojasno", "kupy", "zataženo", "bouře", "bouře"]}.get(d.region, ["jasno", "polojasno", "polojasno", "kupy", "zataženo", "bouře"])
	if season(d).winter > 0.5: o = ["jasno", "polojasno", "kupy", "zataženo", "sněžení", "sněžení"]
	# počasí se mění postupně
	if d.wx in o and r.randf() < 0.35: return d.wx
	return o[r.randi() % o.size()]
