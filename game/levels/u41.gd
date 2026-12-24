extends Level
## 4-1: led, sněhové koule, sněhulákův nos, vítr na úzké cestě, oheň roztaví ledovou stěnu.
var sn: Vec; var mr: Vec; var kr: Vec; var ky: Vec; var oh: Vec; var tr: Vec; var ku: Vec
func build() -> void:
	title = "Zasněžená pláň"
	pole(-4, -3, 12, 6, 0); pole(8, -6, 15, 12, 0, 1); povrch(13, -2, 4, 5, 0); dira(9, -5, 3, 2); dira(18, 2, 3, 3); pole(23, -4, 8, 8, 0); pole(31, -1, 1, 3, 0)
	pole(32, -3, 4, 6, 0); dira(36, -7, 16, 14); pole(36, -1, 5, 3, 0); pole(41, -2, 3, 4, 0); pole(44, 0, 8, 2, 0); pole(41, -5, 2, 3, 0); pole(52, -4, 9, 8, 0); pole(61, -1, 1, 3, 0); pole(62, -5, 13, 10, 0); pole(64, -2, 6, 4, 0, 1)
	cesta([[-3, .5], [8, .5]], 2, 2); cesta([[23, .5], [36, .5]], 2, 2); cesta([[52, .5], [63, .5]], 2, 2); cesta([[70, .5], [73, .5]], 2, 2); start(-1, .5)
	kulisa("sane", 6.4, -2.2, {"rot": 25}); kulisa("vezicka_led", 27, -9, {"plocha": 3}); kulisa("vezicka_led", 68, -9.5, {"plocha": 3}); kulisa("lampa", 24, -3.4); kulisa("lampa", 53, -3.4); kulisa("lampa", 71.5, -4); kulisa("chalupa", 1, -8, {"plocha": 4, "h": .25})
	dej(Napoveda, 4, .5, {"veta": "u41_snehulak", "nez": "sn", "r": 2}); dej(Napoveda, 8.6, .5, {"veta": "u41_led", "r": 1.6}); dej(Napoveda, 34, .5, {"veta": "u41_vitr"}); dej(Napoveda, 56, .5, {"veta": "u41_ohen", "nez": "o1"})
	sn = dej(Npc, 3.6, -1.9, {"model": "snehulak", "vyska": 1.3, "chce": "mrkev", "reci": ["snehulak_1", "snehulak_2"], "po": ["snehulak_3"], "da": "klic", "id": "sn"}); mr = dej(Nosit, 20.6, -4.6, {"model": "mrkev"}); dej(Brana, 31.5, .5, {"klic": true})
	dej(Koule, 11.5, 5, {"model": "koule_snih", "trasa": [[12.4, -1.4], [12.4, 5]], "rychlost": 2.8, "od": 1}); ku = dej(Koule, 18.4, -5, {"model": "koule_snih", "trasa": [[18.4, 1.2], [18.4, -5]], "rychlost": 2.6})
	dej(Vitr, 38.5, .5, {"w": 5.0, "d": 3.0, "sila": [0, 3.6], "strida": [1.6, 2.0]}); dej(Vitr, 48, 1.0, {"w": 8.0, "d": 3.0, "sila": [0, -3.4], "strida": [1.6, 2.2]})
	kr = dej(Kalisek, 54, -2.8, {"barva": "r"}); ky = dej(Kalisek, 56.4, -2.8, {"barva": "y"}); dej(Vedro, 54, 3.0); oh = dej(Nacrt, 59.4, -2.0, {"barva": "o", "id": "o1", "ikona_y": 1.5}); dej(Brana, 61.5, .5, {"druh": "led", "kdyz": "o1"})
	dej(Kasna, 25.6, -2.4, {}); dej(Kasna, 57.6, 2.8, {})
	nepritel("kanka", 15, 0); nepritel("kanka", 28, 2, {"od": 1}); nepritel("letavka", 27, 0); nepritel("letavka", 45, 0, {"od": 1}); nepritel("pichlous", 55, 1.5, {"od": 1, "trasa": [[53, 1.6], [58, 1.6]]}); nepritel("kalamarnik", 66, 2.8, {"od": 1}); nepritel("kanka", 65, -3.4); nepritel("plivnik", 72, 3.4, {"od": 2}); nepritel("tlustokanka", 71, -2, {"od": 2})
	rada_kapek(0, .5, 6, .5, 4); rada_kapek(10, .5, 20, .5, 6); rada_kapek(24, .5, 30, .5, 4); rada_kapek(37, .5, 41, .5, 3); rada_kapek(45, 1, 51, 1, 4); rada_kapek(64, 0, 69, 0, 4); kap([[42, -3.6]])
	dej(Pismeno, 42, -4.2, {"cislo": 0}); dej(Pismeno, 9, 5.2, {"cislo": 1}); tr = dej(Truhla, 73.6, -3.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 30, 3.2, {}); dej(Cil, 72.6, .8)
func solve(b: Bot) -> void:
	await b.go(3.4, -.6); await b.use(3.6, -1.9); await b.wait(.5); await b.until(func(): return not talking, 30); await b.go(7.6, .5); await b.go(9, 4.6, .4); await b.go(12, 2.6, .5); await b.go(15, .5); await b.gap(ku, -.2); await b.go(20.6, -.2, .4); await b.carry(mr, [[20.6, -.2], [15, .5, 1], [9, .5], [6, .5]], sn, .2, 1.3, ku, 0.0)
	await b.flag("sn", 20); await b.go(7.6, .5); await b.go(15, .5); await b.gap(ku, 0); await b.go(22, 0, .5); await b.go(30, .5); await b.wait(1.2); await b.go(35, .5); await b.go(37, 0); await b.go(41.6, -.4); await b.go(42, -4.0); await b.go(42, 0); await b.go(43.4, .8); await b.go(52.8, 1); await b.go(54, 0)
	await b.mix("o", {"y": ky, "r": kr}); await b.go(58.0, -1.6); await b.brush(59.4, -2.0); await b.flag("o1"); await b.wait(2); await b.go(60.4, .5); await b.go(63, .5); await b.go(70, .6, .5); await b.go(73, -2.4); await b.use(73.6, -3.6); await b.wait(1); await b.go(71.6, .8, .9)
