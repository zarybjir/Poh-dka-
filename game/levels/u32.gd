extends Level
## 3-2: paprsek a zrcadla, plovoucí kameny nad lávou, páky podle obrázku, obláček (fialová).
var z := []; var bk: Vec; var pl_ := []; var pk := []; var kr: Vec; var kb: Vec; var ob: Vec; var tr: Vec
func build() -> void:
	title = "Krystalový sál"
	pole(-4, -4, 16, 8, 0); pole(12, -1, 1, 3, 0); pole(13, -6, 16, 12, 0); pole(29, -1, 1, 3, 0)
	pole(30, -3, 4, 6, 0); voda(34, -6, 14, 12, -.7); pole(40, -4, 2, 2, 0); pole(48, -5, 12, 10, 0); pole(60, -1, 1, 3, 0); pole(61, -4, 6, 8, 0)
	dira(67, -5, 13, 10); pole(80, -4, 12, 8, 1); pole(72, 3, 3, 2, 0)
	cesta([[-3, .5], [33.5, .5]], 2); cesta([[48, .5], [66.5, .5]], 2); cesta([[80, .5], [90, .5]], 2); start(-1, .5)
	kulisa("draci_hnizdo", 20, -9.5, {"plocha": 3.4, "h": 1.25}); kulisa("lampa", 31, -2.4); kulisa("lampa", 49, -4.4); kulisa("lampa", 81, -3.4); kulisa("krystal_velky", 5.5, -6.5, {"plocha": 1.5}); kulisa("krystal_velky", 55, -8, {"plocha": 2, "meritko": 1.3})
	dej(Napoveda, 3, .5, {"veta": "u32_zrcadlo", "nez": "k1", "r": 3.5}); dej(Napoveda, 16, .5, {"veta": "u32_bedna", "nez": "k2"}); dej(Napoveda, 32, .5, {"veta": "u32_lava"}); dej(Napoveda, 51, .5, {"veta": "u32_paky", "nez": "a&!b&!c&d" if Game.diff > 0 else "a&c"}); dej(Napoveda, 63, .5, {"veta": "u32_oblacek", "nez": "ob"})
	dej(Paprsek, 2.5, -2.8, {"smer": [1, 0]}); z.append(dej(Zrcadlo, 8.5, -2.8, {"uhel": 1})); dej(Krystal, 8.5, 3.0, {"id": "k1"}); dej(Brana, 12.5, .5, {"kdyz": "k1"})
	dej(Paprsek, 14.5, 4.4, {"smer": [1, 0]}); z.append(dej(Zrcadlo, 20.5, 4.4, {"uhel": 2})); z.append(dej(Zrcadlo, 20.5, -4.4, {"uhel": 4}))
	if Game.diff < 2: dej(Krystal, 27, -4.4, {"id": "k2"})
	else: z.append(dej(Zrcadlo, 26.5, -4.4, {"uhel": 0})); dej(Krystal, 26.5, 4.0, {"id": "k2"})
	bk = dej(Bedna, 20.5, -.5, {"druh": "kamen"}); dej(Brana, 29.5, .5, {"kdyz": "k2"})
	pl_.append(dej(Plosina, 35.4, .5, {"model": "plosina_kamen", "body": [[39, 0, .5]], "rychlost": 1.5, "cekani": 1.0})); pl_.append(dej(Plosina, 42.6, .5, {"model": "plosina_kamen", "body": [[46.4, 0, .5]], "rychlost": 1.5, "cekani": 1.0}))
	dej(Plosina, 40.8, .5, {"model": "plosina_kamen", "meritko": .75} if Game.diff == 0 else {"model": "plosina_kamen", "meritko": .6})
	# páky: destičky nad nimi ukazují hvězdu (nahoře) nebo měsíc (dole)
	var n := 3 if Game.diff == 0 else 4; var ids := ["a", "b", "c", "d"]; var hv := [true, false, true] if Game.diff == 0 else [true, false, false, true]
	for i in n:
		pk.append(dej(Paka, 51 + i * 2.0, -3.4, {"id": ids[i], "stav": not hv[i] and i != 1})); dej(Kulisa, 51 + i * 2.0, -4.6, {"model": "podstavec", "meritko": .8}); dej(Kulisa, 51 + i * 2.0, -4.6, {"model": "tvar_hvezda" if hv[i] else "tvar_mesic", "y": .6, "rot": -25})
	dej(Brana, 60.5, .5, {"kdyz": "a&!b&c" if Game.diff == 0 else "a&!b&!c&d"})
	dej(Kasna, 15, -4.4, {}); dej(Kasna, 50, 3, {})
	kr = dej(Kalisek, 62.4, -2.8, {"barva": "r"}); kb = dej(Kalisek, 64.4, -2.8, {"barva": "b"}); dej(Vedro, 62.4, 3.0); ob = dej(Nacrt, 68.2, .5, {"barva": "p", "id": "ob", "body": [[73.4, 0, 1.4], [78.8, 1.0, .5]], "rychlost": 1.7})
	nepritel("kanka", 24, 2); nepritel("letavka", 17, -2, {"od": 1}); nepritel("kanka", 53, 2); nepritel("kalamarnik", 56, 1, {"od": 1}); nepritel("letavka", 44, 2, {"od": 2}); nepritel("plivnik", 58.6, 3.8, {"od": 1}); nepritel("letavka", 74, 0, {"od": 2}); nepritel("kanka", 84, 2); nepritel("pichlous", 85, -1, {"od": 1, "trasa": [[82, -2], [88, -2]]})
	rada_kapek(0, .5, 6, .5, 4); rada_kapek(15, .5, 27, .5, 5); rada_kapek(31, .5, 33, .5, 2); kap([[37, .5], [40.8, .5], [44.5, .5]]); rada_kapek(50, .5, 58, .5, 4); rada_kapek(70, 1, 77, 1, 4); rada_kapek(82, .5, 87, .5, 3); kap([[41, -2.4], [40.6, -3.4]])
	dej(Pismeno, 41, -3.4, {"cislo": 0}); dej(Pismeno, 73.4, 4.2, {"cislo": 1}); tr = dej(Truhla, 90.8, -2.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 27.6, -5.2, {}); dej(Cil, 88.6, .8)
func solve(b: Bot) -> void:
	await b.go(6, .5); await b.turn(z[0], 3); await b.flag("k1"); await b.wait(1); await b.go(11, .5); await b.go(14.4, .5)
	await b.go(19, -.5); await b.push(bk, 1, 0, 2); await b.turn(z[1], 5, -1.1, -.6); await b.turn(z[2], 1, -.8, 1.0)
	if z.size() > 3: await b.turn(z[3], 3, -1.0, .8)
	await b.flag("k2"); await b.go(24.4, -2.8); await b.go(24.4, 1.5); await b.go(28.4, .5); await b.wait(1); await b.go(33.4, .5)
	await b.hop_on(pl_[0], 35.4, .5, 38.6, .5, 40.8, .5); await b.jump(41, -2.9, .5); await b.jump(40.8, .5, .3); await b.hop_on(pl_[1], 42.6, .5, 46.2, .5, 49.2, .5)
	for i in pk.size():
		var want: bool = [true, false, true][i] if Game.diff == 0 else [true, false, false, true][i]
		if pk[i].v != want: await b.at(pk[i], 0, 1.1)
	await b.go(58, .5); await b.wait(1.4); await b.go(62.4, .5); await b.at(kr, 0, 1.1, true); await b.at(kb, 0, 1.1, true); await b.go(66, .5); await b.brush(68.2, .5); await b.wait(.8)
	await b.hop_on(ob._pl, 68.2, .5, 73.4, 1.4, 73.4, 4.0); await b.go(73.4, 3.6); await b.hop_on(ob._pl, 73.4, 1.4, 78.8, .5, 81.6, .5); await b.go(89.4, -1.6); await b.at(tr, -.5, 1.2); await b.wait(1); await b.go(87.4, .8, .8)
