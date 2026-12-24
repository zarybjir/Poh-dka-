extends Level
## 5-1: létající knihy, inkoustové louže, skládání slova, barevné dveře (všechny míchané barvy).
var kn := []; var pi := []; var so := []; var ka := {}; var dv := []; var tr: Vec; var sv: Vec; var sl := ""
func build() -> void:
	title = "Zakletá knihovna"; sl = ["LES", "DUB", "DRAK"][Game.diff]
	pole(-4, -4, 14, 8, 0); dira(10, -6, 15, 12); pole(25, -5, 15, 10, 2); pole(40, -1, 1, 3, 2); pole(41, -5, 8, 10, 2); pole(49, -1, 1, 3, 2); pole(50, -4, 6, 8, 2); pole(56, -1, 1, 3, 2); pole(57, -5, 12, 10, 2); pole(60, 5, 3, 2, 2)
	cesta([[-3, .5], [9.5, .5]], 2); cesta([[25, .5], [67, .5]], 2); start(-1, .5)
	for q in [[1, -5.6], [4, -5.6], [7, -5.6], [28, -6.6], [31.4, -6.6], [35, -6.6], [43, -6.6], [46.4, -6.6], [60, -6.6], [64, -6.6]]: kulisa("regal_knih", q[0], q[1], {"plocha": 1.4, "h": 0.0 if q[0] < 20 else 2.0})
	kulisa("okno_vitraz", 38.4, -5.9, {"plocha": 1.2, "h": 2.0}); kulisa("okno_vitraz", 53, -5.0, {"plocha": 1.2, "h": 2.0}); kulisa("okno_vitraz", 67, -5.9, {"plocha": 1.2, "h": 2.0}); kulisa("kniha_velka", -2.8, -3.0, {"rot": 25}); kulisa("svicen", 26, -4.2); kulisa("svicen", 39, -4.2); kulisa("svicen", 58, -4.2); kulisa("brk_velky", 48, -8.6, {"plocha": 2, "h": 2.0})
	dej(Napoveda, 3, .5, {"veta": "u51_louze", "r": 2}); dej(Napoveda, 8.6, .5, {"veta": "u51_knihy", "r": 2}); dej(Napoveda, 28, .5, {"veta": "u51_slovo", "nez": "slovo"}); dej(Napoveda, 44, .5, {"veta": "u51_dvere", "nez": "v1&v2"})
	for q in [[4.6, .5], [5.4, -1.2], [5, 2.2]]: dej(Louze, q[0], q[1], {"w": 1.8})
	if Game.diff > 0: dej(Louze, 7.4, .2, {"w": 1.6})
	kn.append(dej(Plosina, 11.6, .5, {"model": "kniha_plosina"})); kn.append(dej(Plosina, 14.4, 1.4, {"model": "kniha_plosina", "body": [[14.4, 1.2, 1.4]], "rychlost": .9, "cekani": 1.0})); kn.append(dej(Plosina, 17.2, .5, {"model": "kniha_plosina", "y": 1.0})); kn.append(dej(Plosina, 20, -.4, {"model": "kniha_plosina", "y": 1.0, "body": [[20, 2.0, -.4]], "rychlost": .9, "cekani": 1.0})); kn.append(dej(Plosina, 22.8, .5, {"model": "kniha_plosina", "y": 2.0}))
	dej(Plosina, 17.2, -2.6, {"model": "kniha_plosina", "y": 1.6})
	# slovo: písmena leží po místnosti, sokly ukazují tvar (na nejvyšší obtížnosti jen obrázek)
	var P := [[27, 3.4], [36.6, 3.6], [31, 3.0], [26.6, -2.8]]
	for i in sl.length():
		pi.append(dej(Nosit, P[i][0], P[i][1], {"model": "pismeno_" + sl[i]})); so.append(dej(Sokl, 31 + i * 1.5, -3.4, {"chce": "pismeno_" + sl[i], "id": "s%d" % i, "ukaz": Game.diff < 2}))
	if Game.diff == 2: dej(Kulisa, 33.2, -4.6, {"model": "cep_drak", "y": 4.2, "meritko": 1.6, "rot": -45})
	else: dej(Nosit, 37.6, -1.6, {"model": "pismeno_O"})
	dej(Brana, 40.5, .5, {"kdyz": "s0&s1&s2" + ("&s3" if sl.length() > 3 else "")})
	for q in [["r", 42.4, -3.6], ["b", 44.6, -3.6], ["y", 46.8, -3.6]]: ka[q[0]] = dej(Kalisek, q[1], q[2], {"barva": q[0]})
	dej(Vedro, 42.4, 3.6); dv.append(dej(Brana, 49.5, .5, {"barva": "p", "id": "v1"})); dv.append(dej(Brana, 56.5, .5, {"barva": ["g", "g", "o"][Game.diff], "id": "v2"}))
	dej(Kasna, 27.6, -3.2, {}); dej(Kasna, 52, -2.6, {})
	sv = dej(Npc, 64, -2.4, {"model": "sova", "vyska": .9, "reci": ["sova_u51"], "hadanka": "had_kniha", "po": ["sova_ano2"], "da": "pismeno", "cislo": 1, "id": "had"})
	nepritel("kanka", 7, 2.4); nepritel("letavka", 30, 1); nepritel("kanka", 35, 2, {"od": 1}); nepritel("kalamarnik", 45, 1.6, {"od": 1}); nepritel("kanka", 45, 2.4, {"do": 0}); nepritel("letavka", 53, 1, {"od": 1}); nepritel("plivnik", 67.6, 3.8, {"od": 1}); nepritel("tlustokanka", 61, 1.6); nepritel("pichlous", 60, -2, {"od": 2, "trasa": [[58.4, -2], [62, -2]]})
	rada_kapek(0, .5, 3, .5, 3); kap([[11.6, .5], [14.4, 1.4, .8], [17.2, .5, 1.0], [20, -.4, 1.8], [22.8, .5, 2.0]]); rada_kapek(27, .5, 38, .5, 6); rada_kapek(42, .5, 47, .5, 4); rada_kapek(51, .5, 55, .5, 3); rada_kapek(58, .5, 63, .5, 4)
	dej(Pismeno, 17.2, -2.6, {"cislo": 0, "y": 1.6}); tr = dej(Truhla, 61.5, 6.0, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 39, 3.8, {}); dej(Cil, 66.8, .8)
func solve(b: Bot) -> void:
	await b.go(2.6, .5); await b.brush(4.6, .5)
	if Game.diff > 0: await b.go(5.4, .5); await b.brush(7.4, .2)
	await b.go(9.4, .5); await b.jump(11.6, .5, .5); await b.until(func(): return kn[1].global_position.y < .7); await b.jump(14.4, 1.4, .5, 3.0, kn[1]); await b.until(func(): return kn[1].global_position.y > .9); await b.jump(17.2, .5, .5); await b.jump(17.2, -2.6, .5); await b.jump(17.2, .5, .5); await b.until(func(): return kn[3].global_position.y < 1.4); await b.jump(20, -.4, .5, 3.0, kn[3]); await b.until(func(): return kn[3].global_position.y > 1.6); await b.jump(22.8, .5, .5); await b.jump(26, .5)
	for i in sl.length(): await b.go(32, .5); await b.carry(pi[i], [[31 + i * 1.5, 0]], so[i])
	await b.go(39, .5); await b.wait(1); await b.go(42, .5); await b.mix("p", ka); await b.go(47.8, .5); await b.brush(49.5, .5); await b.flag("v1"); await b.wait(1); await b.mix(["g", "g", "o"][Game.diff], ka); await b.go(48, .5); await b.go(54.6, .5); await b.brush(56.5, .5); await b.flag("v2"); await b.wait(1)
	await b.go(59, .5); await b.go(61.5, 3); await b.at(tr, 0, -1.2); await b.wait(1); await b.go(61.5, 2); await b.go(64, -.6); await b.at(sv, 0, 1.2); await b.flag("had", 30); await b.go(65.6, .8, .8)
