extends Level
## 4-2: ledové bedny kloužou až k překážce, kluziště s dírami, stonek, melodie zvonků.
var bd := []; var ky: Vec; var kb: Vec; var st: Vec; var zv: Vec; var tr: Vec; var jz: Vec; var ja: Vec
func build() -> void:
	title = "Klouzavý labyrint"
	pole(-4, -3, 10, 6, 0); pole(6, -5, 11, 10, 0, 1); pole(17, -1, 2, 3, 0); pole(19, -5, 11, 10, 0, 1); pole(30, -1, 2, 3, 0)
	pole(32, -4, 6, 8, 0); pole(38, -6, 18, 12, 0, 1); pole(56, -4, 9, 8, 0); pole(65, -4, 9, 8, 3); pole(74, -1, 1, 3, 3); pole(75, -4, 9, 8, 3)
	for q in [[41, -6, 2, 6], [45, 0, 2, 6], [49, -6, 2, 7], [53, 1, 1, 5]]: dira(q[0], q[1], q[2], q[3])
	if Game.diff > 0: dira(43, 3, 2, 2)
	cesta([[-3, .5], [6, .5]], 2, 2); cesta([[17, .5], [19, .5]], 2, 2); cesta([[30, .5], [38, .5]], 2, 2); cesta([[56, .5], [65, .5]], 2, 2); cesta([[65, .5], [82, .5]], 2, 2); start(-1, .5)
	kulisa("vezicka_led", 12, -9.5, {"plocha": 3}); kulisa("vezicka_led", 25, -9.5, {"plocha": 3}); kulisa("lampa", 33, -3.4); kulisa("lampa", 57, -3.4); kulisa("sane", 35.6, -3.0, {"rot": -30}); kulisa("palac_led", 70, -10, {"plocha": 5, "h": 3.25})
	dej(Napoveda, 5, .5, {"veta": "u42_bedna", "nez": "d1"}); dej(Napoveda, 19, .5, {"veta": "u42_bedna2", "nez": "d2"}); dej(Napoveda, 37, .5, {"veta": "u42_kluziste"}); dej(Napoveda, 59, .5, {"veta": "u42_stonek", "nez": "st"}); dej(Napoveda, 67, .5, {"veta": "u42_zvonky", "nez": "mel"})
	# 1. místnost: jeden náraz do kamene
	bd.append(dej(Bedna, 8.5, -1.5, {"druh": "led"})); _kamen(14.5, -1.5); dej(Deska, 13.5, -1.5, {"id": "d1", "jen_bedna": true}); dej(Paka, 7, 4.3, {"reset": true, "dosah": 10.0}); dej(Brana, 17.6, .5, {"kdyz": "d1"})
	if Game.diff > 0: bd.append(dej(Bedna, 15.5, 2.5, {"druh": "led"})); _kamen(8.5, 2.5); dej(Deska, 9.5, 2.5, {"id": "d1b", "jen_bedna": true})
	# 2. místnost: dva nárazy, okraj místnosti bednu zastaví
	bd.append(dej(Bedna, 21.5, -2.5, {"druh": "led", "id": "b2"})); _kamen(27.5, -2.5); _kamen(26.5, 3.5); dej(Deska, 26.5, 2.5, {"id": "d2", "jen_bedna": true}); dej(Paka, 20, 4.3, {"reset": true, "dosah": 10.0}); dej(Brana, 30.6, .5, {"kdyz": "d2"})
	if Game.diff > 0: _kamen(22.5, 1.5); _kamen(24.5, -.5)
	dej(Kasna, 34, 2.6, {}); dej(Kasna, 58.4, 2.6, {})
	ja = dej(Nosit, 40, 4.6, {"model": "houba_jedla"}); jz = dej(Npc, 63, -2.6, {"model": "jezek", "vyska": .6, "chce": "houba_jedla", "reci": ["jezek_1"], "po": ["jezek_2"], "da": "pismeno", "cislo": 1, "id": "jez"})
	ky = dej(Kalisek, 57.4, -2.6, {"barva": "y"}); kb = dej(Kalisek, 60, -2.6, {"barva": "b"}); st = dej(Nacrt, 62.8, 1.2, {"barva": "g", "h": 3.0, "id": "st"})
	zv = dej(Melodie, 70, -3, {"model": "snehulak", "skupina": "z", "id": "mel", "tony": [[0, 1, 2], [2, 0, 1, 3], [1, 3, 0, 2, 0]]}); for i in Hra.diff(3, 4, 4): dej(Zvonek, 67.4 + i * 1.8, 2.4, {"ton": i, "skupina": "z", "model": "zvonek"})
	dej(Brana, 74.5, .5, {"kdyz": "mel"})
	nepritel("letavka", 12, 1); nepritel("kanka", 35, -1); nepritel("letavka", 46, -2, {"od": 1}); nepritel("letavka", 48, 3); nepritel("kanka", 60, 2.6, {"od": 1}); nepritel("kalamarnik", 69, 0, {"od": 1}); nepritel("kanka", 78, 2); nepritel("pichlous", 79, -1.5, {"od": 1, "trasa": [[76, -2], [81, -2]]}); nepritel("plivnik", 54.5, -4.6, {"od": 2})
	rada_kapek(0, .5, 5, .5, 3); rada_kapek(33, .5, 37, .5, 3); kap([[39.5, 0], [40, 2.4], [42, 2.4], [44, 1.2], [44, -2], [46, -2], [48, -2], [48, 2.4], [50, 2.6], [52, 1.4], [52.4, -1.4], [54.6, -.6]]); rada_kapek(57, .5, 61, .5, 3); rada_kapek(67, .5, 73, .5, 4); rada_kapek(76, .5, 80, .5, 3)
	dej(Pismeno, 44, -5, {"cislo": 0}); tr = dej(Truhla, 82.6, -2.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 29, -4.2, {}); dej(Cil, 81.4, .8)
func _kamen(x: float, z: float) -> void: dej(Kulisa, x, z, {"model": "skala_snih", "kol": [.96, 1.2, .96], "meritko": .62})
func solve(b: Bot) -> void:
	await b.go(6, .5, .5); await b.push(bd[0], 1, 0, 1); await b.flag("d1")
	if Game.diff > 0: await b.go(14.6, .5, .5); await b.go(16.4, 1.4, .5); await b.push(bd[1], -1, 0, 1); await b.flag("d1b")
	await b.go(16.4, .5, .5); await b.wait(1); await b.go(19.6, .5, .5); await b.go(20.2, -2.5, .3); var q: Vec = bd[-1]; await b.push(q, 1, 0, 1); await b.wait(.4); await b.go(25.2, -3.8, .5); await b.push(q, 0, 1, 1); await b.flag("d2")
	await b.go(28.2, .5, .5); await b.wait(1); await b.go(33, .5); await b.go(37, .5); await b.go(39.4, 1, .4); await b.go(39.6, 3.6, .4)
	await b.carry(ja, [[40, 2.4], [42.4, 2.0], [44, .8], [44, -2.4], [44, -4.4], [44, -1.6], [47.6, -1.6], [48, 2.6], [51.6, 2.6], [51.8, -1.2], [55, -1.2], [57.4, .5], [60, .5]], jz); await b.flag("jez", 20); await b.mix("g", {"y": ky, "b": kb}); await b.go(60.6, 1.2); await b.brush(62.8, 1.2); await b.wait(1.2); await b.climb(st, 66, .4)
	await b.melody(zv); await b.flag("mel"); await b.go(73, .5); await b.wait(1); await b.go(76, .5); await b.go(82, -1.4); await b.at(tr, -.5, 1.2); await b.wait(1); await b.go(80.2, .8, .8)
