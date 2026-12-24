extends Level
## 5-2: stoupání na věž: gejzír, paprsek přes zrcadla, ozubená kola hodin, stonek, obláček.
var k := {}; var gz: Vec; var st: Vec; var ob: Vec; var z := []; var kol := []; var hr := []; var pk: Vec; var tr: Vec
const G := "k1&k2"
func build() -> void:
	title = "Věž s hodinami"
	pole(-4, -4, 14, 8, 0); pole(10, -5, 14, 10, 3); pole(24, -1, 1, 3, 3); pole(25, -5, 14, 10, 3); pole(39, -1, 2, 3, 3); pole(41, -4, 7, 8, 3); pole(48, -4, 6, 8, 6); dira(54, -5, 11, 10); pole(65, -5, 15, 10, 7); pole(14, 5, 3, 2, 3)
	cesta([[-3, .5], [9, .5]], 2); cesta([[10, .5], [47, .5]], 2); cesta([[48, .5], [54, .5]], 2); cesta([[65, .5], [78, .5]], 2); start(-1, .5)
	kulisa("zamek_vez", 3, -8, {"plocha": 2.6, "h": .5}); kulisa("hodiny_velke", 32, -7.4, {"plocha": 2.6, "h": 3.0, "meritko": 1.5, "toci": "rucicka_m", "osa_toc": Vector3.FORWARD, "kdyz": G}); kulisa("zamek_vez", 73, -9, {"plocha": 2.6, "h": 7.0}); kulisa("okno_vitraz", 16, -5.9, {"plocha": 1.2, "h": 3.0}); kulisa("okno_vitraz", 20, -5.9, {"plocha": 1.2, "h": 3.0}); kulisa("lampa", 8.4, -3.4); kulisa("lampa", 42, -3.4); kulisa("lampa", 66, -4.4); kulisa("svicen", 26, -4.4); kulisa("svicen", 38, -4.4)
	dej(Napoveda, 4, .5, {"veta": "u52_nahoru", "nez": "gz"}); dej(Napoveda, 12, .5, {"veta": "u52_paprsek", "nez": "p"}); dej(Napoveda, 28, .5, {"veta": "u52_hodiny", "nez": G}); dej(Napoveda, 43, .5, {"veta": "u52_stonek", "nez": "st"}); dej(Napoveda, 50, .5, {"veta": "u52_oblacek", "nez": "ob"})
	k.b0 = dej(Kalisek, 5, -2.8, {"barva": "b"}); gz = dej(Nacrt, 8.6, .5, {"barva": "b", "h": 3.0, "id": "gz"})
	dej(Paprsek, 11.4, 3.8, {"smer": [1, 0]}); z.append(dej(Zrcadlo, 18, 3.8, {"uhel": 1})); z.append(dej(Zrcadlo, 18, -3.8, {"uhel": 6}))
	if Game.diff < 2: dej(Krystal, 22.6, -3.8, {"id": "p"})
	else: z.append(dej(Zrcadlo, 22.4, -3.8, {"uhel": 6})); dej(Krystal, 22.4, 3.8, {"id": "p"})
	dej(Brana, 24.5, .5, {"kdyz": "p"}); dej(Kasna, 27.4, -3.0, {})
	var W := [["ozubene_kolo_l", 30.5, 1.2, 27.4, 3.6], ["ozubene_kolo_m", 32.5, .8, 37.2, 3.6]]
	for i in 2: hr.append(dej(Sokl, W[i][1], -4.0, {"model": "hridel", "vyska": 1.3, "chce": W[i][0], "id": "k%d" % (i + 1), "toci": G, "rychlost": [.7, -1.05][i], "malba": 8.0})); kol.append(dej(Nosit, W[i][3], W[i][4], {"model": W[i][0], "dy": W[i][2]}))
	if Game.diff > 0: dej(Nosit, 34, 3.8, {"model": "ozubene_kolo_s", "dy": .5})
	dej(Brana, 39.8, .5, {"kdyz": G}); k.y = dej(Kalisek, 42, 2.8, {"barva": "y"}); k.b = dej(Kalisek, 43.8, 2.8, {"barva": "b"}); dej(Vedro, 41.8, -2.2); st = dej(Nacrt, 46.4, .5, {"barva": "g", "h": 3.0, "id": "st"})
	dej(Kasna, 49.6, 2.8, {}); k.r = dej(Kalisek, 50, -2.8, {"barva": "r"}); k.b2 = dej(Kalisek, 52, -2.8, {"barva": "b"}); dej(Vedro, 48.8, -2.8); ob = dej(Nacrt, 55.2, .5, {"barva": "p", "id": "ob", "body": [[59.4, 6.6, 2.2], [63.8, 7.0, .5]], "rychlost": 1.7})
	nepritel("kanka", 5, 2); nepritel("letavka", 15, 0); nepritel("kanka", 20, 1.6, {"od": 1}); nepritel("kalamarnik", 35, 1.4, {"od": 1}); nepritel("kanka", 34, 1, {"do": 0}); nepritel("letavka", 45, -1, {"od": 1}); nepritel("letavka", 60, .5, {"od": 2}); nepritel("tlustokanka", 70, 1); nepritel("plivnik", 78.6, 3.8, {"od": 1}); nepritel("pichlous", 74, 2, {"od": 1, "trasa": [[68, 2.4], [76, 2.4]]}); nepritel("kanka", 72, -2, {"od": 1})
	dej(Louze, 71, .5, {"w": 1.8}); dej(Louze, 74, -.4, {"w": 1.6, "od": 1})
	rada_kapek(0, .5, 6, .5, 4); kap([[8.6, .5, 1.4], [8.6, .5, 2.8]]); rada_kapek(12, .5, 23, .5, 5); rada_kapek(26, .5, 38, .5, 5); kap([[45.3, .5, 3.7], [46.9, 1.4, 4.9], [47.5, .5, 5.5]]); rada_kapek(57, 1.4, 62, 1.4, 3); rada_kapek(67, .5, 76, .5, 4)
	dej(Pismeno, 15.5, 6.2, {"cislo": 0}); dej(Pismeno, 53, 3.2, {"cislo": 1}); tr = dej(Truhla, 78.6, -3.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 38, 4, {}); dej(Srdicko, 66.4, 4, {}); dej(Cil, 77, .8)
func solve(b: Bot) -> void:
	await b.at(k.b0, 0, 1.1, true); await b.go(7, .5); await b.brush(8.6, .5); await b.wait(.6); await b.lift(gz, 11.4, .5)
	await b.go(15.5, 4); await b.go(15.5, 5.9); await b.go(15.5, 3); await b.turn(z[0], 5, -.2, -1.1); await b.turn(z[1], 1, -.2, 1.1)
	if z.size() > 2: await b.turn(z[2], 3, -.8, 1.0)
	await b.flag("p"); await b.go(23.6, .5); await b.wait(1); await b.go(27, .5); await b.carry(kol[0], [[30, .5]], hr[0]); await b.go(35, .5); await b.carry(kol[1], [[34, .5]], hr[1]); await b.flag(G); await b.go(38.4, .5); await b.wait(1); await b.go(42, .5)
	await b.mix("g", {"y": k.y, "b": k.b}, -1.1); await b.go(44.2, .5); await b.brush(46.4, .5); await b.wait(1.2); await b.climb(st, 49.6, -.4); await b.go(50, -.4)
	await b.mix("p", {"r": k.r, "b": k.b2}); await b.go(53, 2.8); await b.go(53.2, .5); await b.brush(55.2, .5); await b.wait(.8); await b.hop_on(ob._pl, 55.2, .5, 63.8, .5, 66.4, .5)
	await b.go(68.8, .5); await b.brush(71, .5); await b.go(72.4, -2.4); await b.go(77.4, -2.6); await b.at(tr, -.5, 1.2); await b.wait(1); await b.go(76, .8, .8)
