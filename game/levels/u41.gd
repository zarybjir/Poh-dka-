extends Level
## 4-1: všechno mrzne, protože králi někdo vzal srdce. Závěr stránky (Useky.zaveje) = zvířátka zasypaná lavinou a oheň.
## led, sněhové koule, sněhulákův nos, vítr na úzké cestě, oheň roztaví ledovou stěnu.
var sn: Vec; var bs: Vec; var k0 := []; var vz: Vec; var ky: Vec; var oh: Vec; var tr: Vec; var ku: Vec; var led: Vec; var pm: Vec; var me: Vec; var ho: Hon; var _prem := false
const SV := [[78, -3, 7, 7, 0.0], [85, -3, 6, 6, -.6], [91, -2, 6, 6, -1.2], [99, -4, 6, 7, -1.8], [105, -3, 7, 6, -2.4], [112, -2, 6, 6, -3.0], [120, -3, 6, 6, -3.6], [126, -3, 7, 7, -4.2]]
func build() -> void:
	title = "Zasněžená pláň"; styl.mlha_y = -10.0
	pole(-4, -3, 12, 6, 0); pole(8, -6, 15, 12, 0, 1); povrch(13, -2, 4, 5, 0); dira(9, -5, 3, 2); dira(18, 2, 3, 3); pole(23, -4, 8, 8, 0); pole(31, -1, 1, 3, 0)
	pole(32, -3, 4, 6, 0); dira(36, -7, 16, 14); pole(36, -1, 5, 3, 0); pole(41, -2, 3, 4, 0); pole(44, -1 if Game.diff < 2 else 0, 8, 3 if Game.diff < 2 else 2, 0); pole(41, -5, 2, 3, 0); pole(52, -4, 9, 8, 0); pole(61, -1, 1, 3, 0); pole(62, -5, 13, 10, 0); pole(64, -2, 6, 4, 0, 1); pole(75, -1, 3, 3, 0)
	for q in SV: pole(q[0], q[1], q[2], q[3], q[4])
	pole(97, -4, 2, 7, -1.8) if Game.diff == 0 else dira(97, -5, 2, 9); pole(118, -3, 2, 6, -3.6) if Game.diff == 0 else dira(118, -5, 2, 10); dira(133, -5, 2, 10); pole(135, -4, 11, 8, -4.2)
	cesta([[-3, .5], [8, .5]], 2, 2); cesta([[23, .5], [36, .5]], 2, 2); cesta([[52, .5], [63, .5]], 2, 2); cesta([[70, .5], [82, .5], [94, 1], [104, -.5], [122, 0], [132, .5]], 2, 2); cesta([[135, .5], [144, .5]], 2, 2); start(-1, .5)
	# dominanta: kopec za větrným mostem je spící medvěd, nad ním polární záře
	vyhled(32.2, .3, 4.8, {"sklon": 5.5, "odstup": 34, "zdvih": 4.4, "volno": 10, "klin": 36, "amp": .55, "nebe": {"nahore": Color(.02, .04, .18), "dole": Color(.10, .20, .50)}}); SpiciMedved.new(self, obr("medved_kopec", 32.2, .3, 4.0, 25.0, -2.1, 1.5, 12)); Svetla.polarni(self, Svetla.bod(32.2, 2.5, .3, 0, 80), 100.0, 26.0, Color(.10, 1.0, .55), Color(.62, .25, 1.0), .7)
	for q in [[24.6, -1.6, 100], [26.0, -.6, 70], [27.5, -1.5, 95], [29.0, -.4, 75], [33.2, 1.9, 80], [34.6, 1.2, 100]]: kulisa("stopa_medved", q[0], q[1], {"rot": q[2] + 90})
	kulisa("snura_ponozky", 27.2, -3.4, {"rot": -8}); kulisa("snura_ponozky", 56.6, -5.6, {"plocha": 3, "h": 0.0, "rot": 0})
	kulisa("sane", 6.4, -2.2, {"rot": 25}); kulisa("vezicka_led", 68, -9.5, {"plocha": 3}); kulisa("lampa", 24, -3.4); kulisa("lampa", 53, -3.4); kulisa("lampa", 71.5, -4); kulisa("chalupa", 1, -8, {"plocha": 4, "h": .25})
	dej(Napoveda, 4, .5, {"veta": "u41_snehulak", "nez": "mluvil", "r": 2}); dej(Predloha, -.8, .7, {"k": "u41"}); dej(Napoveda, 8.6, .5, {"veta": "u41_led", "r": 1.6}); dej(Napoveda, 34, .5, {"veta": "u41_vitr"}); dej(Napoveda, 54.6, .8, {"veta": "u41_prem", "nez": "o1", "vzdy": true}); dej(Pijak, 52.6, 0, {"d": 8.0, "az": 61.0, "hotovo": "o1"})
	sn = dej(Npc, 3.6, -1.9, {"model": "snehulak", "vyska": 1.3, "reci": ["snehulak_1", "snehulak_2"], "samo": true, "az": "ledsn", "dokresli": "u41", "pred": ["snehulak_z"], "dil": ["dar_sala"], "po": ["snehulak_3"], "da": "klic", "jde": "jde_snehulak", "id": "sn", "stripek": "u41"}); dej(Brana, 3.6, -1.0, {"druh": "led", "osa": "z", "sirka": 2.4, "id": "ledsn", "vys": .5, "malba": 8.0}); bs = dej(Bedna, 1.5, 1.5, {}); k0 = [dej(Kalisek, -1.6, -2.4, {"barva": "r"}), dej(Kalisek, .2, -2.4, {"barva": "y"})]; dej(Napoveda, 2.2, .4, {"veta": "u41_bedna", "nez": "ledsn", "r": 2.6, "kdyz": "mluvil"}); dej(Brana, 31.5, .5, {"klic": true})
	dej(Koule, 11.5, 5, {"model": "koule_snih", "trasa": [[12.4, -1.4], [12.4, 5]], "rychlost": 2.8, "od": 1}); ku = dej(Koule, 18.4, -5, {"model": "koule_snih", "trasa": [[18.4, 1.2], [18.4, -5]], "rychlost": 2.6})
	dej(Vitr, 38.5, .5, {"w": 5.0, "d": 3.0, "sila": [0, 3.6], "strida": [1.6, 2.0]}); dej(Vitr, 48, 1.0, {"w": 8.0, "d": 3.0, "sila": [0, -3.4], "strida": [1.6, 2.2]})
	vz = dej(Nacrt, 55.6, 2.2, {"barva": "b", "start": "p", "h": 2.6, "id": "vz", "ikona_y": 2.6}); kap([[55.6, 2.2, 2.4], [55.6, 2.2, 3.4]]); ky = dej(Kalisek, 56.4, -2.8, {"barva": "y"}); oh = dej(Nacrt, 59.4, -2.0, {"barva": "o", "id": "o1", "ikona_y": 1.5}); dej(Brana, 61.5, .5, {"druh": "led", "kdyz": "o1"})
	dej(Kasna, 25.6, -2.4, {}); dej(Kasna, 58.4, 2.8, {})
	dvere_spolu(28.5, .5)
	nepritel("kanka", 15, 0); nepritel("kanka", 28, 2, {"od": 1}); nepritel("letavka", 27, 0); nepritel("letavka", 45, 0, {"od": 1}); nepritel("pichlous", 55, 1.5, {"od": 1, "trasa": [[53, 1.6], [58, 1.6]]}); nepritel("kalamarnik", 66, 2.8, {"od": 1}); nepritel("kanka", 65, -3.4); nepritel("plivnik", 72, 3.4, {"od": 2}); nepritel("tlustokanka", 71, -2, {"od": 2})
	rada_kapek(0, .5, 6, .5, 4); rada_kapek(10, .5, 20, .5, 6); rada_kapek(24, .5, 30, .5, 4); rada_kapek(37, .5, 41, .5, 3); rada_kapek(45, 1, 51, 1, 4); rada_kapek(64, 0, 69, 0, 4); kap([[42, -3.6]])
	dej(Pismeno, 42, -4.2, {"cislo": 0}); dej(Pismeno, 9, 5.2, {"cislo": 1}); tr = dej(Truhla, 73.6, -3.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 30, 3.2, {}); dej(Cil, 143, .6); dej(Kasna, 80, -1.6, {"dosah": 3.4}); dej(Stranka, 71.6, 3.6, {"kdyz": "taj"})
	led = dej(Slovo, 74.0, .5, {"slovo": "LED", "cil": "MED", "id": "med", "model_z": "stena_led", "model_do": "med_hrnec", "vec": [2.4, 0, 0], "vec_z": [2.4, 0, 0], "mer_z": 1.0, "mer": 1.1, "rot": 90, "pis": [.6, 3.2, -1.6], "kol_z": [[1.2, 4, 3.6, 2.4, 2, 0]], "po": _medved, "tajne": {"V": ["LEV", Taj.lev.bind(self, 70.6, .6)], "T": ["LET", Taj.let_.bind(self)]}}); pm = dej(Nosit, 64.4, 3.9, {"model": "pismeno_M", "odstin": "ff7a4d"}); dej(Nosit, 66.8, -4.2, {"model": "pismeno_V", "odstin": "ff7a4d"}); dej(Nosit, 69.2, 3.6, {"model": "pismeno_T", "odstin": "ff7a4d"}); dej(Napoveda, 71.6, .5, {"veta": "u41_led2", "nez": "med", "vzdy": true})
	ho = dej(Hon, 80, .5, {"druh": "lavina", "trasa": [[77, .5], [84, .5], [94, 1.2], [104, -.5], [114, 1], [122, 0], [133.4, .5]], "start": [85.6, .5, 2.2], "cara": true, "rychlost": 4.3, "veta": "lavina_1", "id": "lavina"}); rada_kapek(87, .5, 95, 1, 4); rada_kapek(100, -.5, 110, -.5, 5); rada_kapek(114, .5, 117, .5, 2); rada_kapek(121, 0, 131, .5, 5)
	kulisa("vezicka_led", 141, -9, {"plocha": 3, "h": -3.9})
func _process(dt: float) -> void:
	super(dt)
	if not _prem and player and not talking and player.global_position.x > 46.5 and player.global_position.x < 60.0 and not get_flag("o1"): _prem = true; hud.pas("prem_1", Zvuk.say("prem_1"))
## Ledová stěna se změní v hrnec medu, medvěd ho sní a odejde z cesty.
func _medved() -> void:
	var r := objev("medved", 79.4, .6, VOID, "medved"); await rekni("u41_med"); await dojdi(r, 77.4, .6, .7, .5); r.pose = "jasa"; Zvuk.play("prasknuti", .7); if led._b: led._b.visible = false
	burst(Vector3(76.6, .8, .5), Color(1, .75, .2), 24); await cekej(.5); await rekni("u41_med2"); await dojdi(r, 79.0, 3.0, .9); r.pose = "sedi"; herci.erase("medved")
func solve(b: Bot) -> void:
	await b.go(1.6, .2); await b.wait(.6); await b.until(func(): return not talking, 30); await b.namichej("o"); await b.go(1.6, .2); await b.brush(1.5, 1.5); await b.push(bs, 1, 0, 2); await b.push(bs, 0, -1, 1); await b.flag("ledsn"); await b.wait(.3); await b.until(func(): return not talking, 40)
	await b.flag("sn", 40); await b.go(4.8, 2.4); await b.go(7.6, 1.5); await b.go(9, 4.6, .4); await b.go(12, 2.6, .5); await b.go(15, .5); await b.gap(ku, 0); await b.go(24, .5, .5); await b.dvere(28.5, .5); await b.go(30.4, .5); await b.wait(1.2); await b.go(35, .5); await b.go(37, 0); await b.go(41.6, -.4); await b.go(42, -4.0); await b.go(42, 0); await b.go(43.4, .8); await b.go(52.8, 1); await b.go(54, 0)
	await b.uprav(vz, "r"); await b.wait(.3); await b.namichej("o"); await b.go(58.0, -1.6); await b.brush(59.4, -2.0); await b.flag("o1"); await b.wait(2); await b.go(60.4, .5); await b.go(63, .5); await b.go(70, .6, .5); await b.go(73, -2.4); await b.use(73.6, -3.6); await b.wait(1); await b.go(70, 1); await b.go(64.6, 2.4, .5); await b.carry(pm, [[70, 1.6]], led, -.7, .4); await b.flag("med"); await b.until(func(): return not talking, 60.0); await b.wait(.4); await b.go(78.6, .5); await b.go(84, .5)
	await b.go(96.4, .9); if Game.diff > 0: await b.jump(99.8, .2)
	await b.go(104, -.5, .5); await b.go(117.4, .5, .3); if Game.diff > 0: await b.jump(120.9, .2)
	await b.go(132.4, .5, .3); await b.jump(136, .5); await b.go(142, .6, .8)
