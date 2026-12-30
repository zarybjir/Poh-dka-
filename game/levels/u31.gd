extends Level
## 3-1: Vypravěč zhasl pod horou všechna světla, v dálce něco naříká. Závěr stránky (Useky.lampicky) = permoníčci ve tmě.
## Lucerna a skryté plošiny, jízda důlním vozíkem, na opičky se stínem.
var luc: Vec; var so: Vec; var sk := []; var voz: Vec; var op: Opicky; var tr: Vec; var pm: Vec; var hor: Vec; var pn: Vec; var b3: Vec; var ho: Hon
func build() -> void:
	title = "Dračí brána"
	pole(-4, -3, 14, 6, 0); dira(10, -5, 14, 10); pole(24, -4, 9, 8, 0); pole(33, -1, 1, 3, 0); pole(34, -4, 9, 8, 0)
	dira(43, -8, 24, 14); pole(67, -5, 13, 10, 0); pole(80, -1, 1, 3, 0); pole(81, -4, 12, 8, 0); pole(71, 5, 3, 2, 0); pole(87, -4, 4, 2, 2.0)
	pole(93, -1, 3, 3, 0); pole(96, -1, 14, 3, 0); dira(110, -3, 2, 7); pole(112, -1, 9, 3, 0); pole(118, 2, 3, 7, 0); pole(121, 6, 10, 3, 0); dira(131, 3, 2, 9); pole(133, 4, 12, 7, 0)
	cesta([[-3, 0], [9.5, 0]], 2); cesta([[24, .5], [42.5, .5]], 2); cesta([[67, .5], [119.5, .5], [119.5, 7.5], [143, 7.5]], 2); start(-1, 0)
	# dominanta: jízda vozíkem kolem hlavy spícího draka
	vyhled(54, -2.4, 11.5, {"sklon": 8.5, "odstup": 36, "zdvih": 4.2, "volno": 17, "klin": 34, "amp": .7, "nebe": {"nahore": Color(.06, .05, .22), "dole": Color(.34, .40, .86), "mrak": Color(.40, .46, .95), "druh": 2}}); SpiciDrak.new(self, obr("drak_hlava", 54, -2.4, -3.0, 29.0, -4.2, 1.85, -50), 54, -2.4, 9.5)
	kulisa("drak_zavit", 17.5, -1.4, {"y": -3.1, "rot": -6}); kulisa("cedule_zzz", 26.4, 2.6, {"rot": -45}); kulisa("lestena_supina", 38.2, -3.3, {"rot": -30})
	kulisa("draci_brana", 1.5, -7.5, {"plocha": 4.5, "h": .25}); kulisa("lampa", 25, -3.4); kulisa("lampa", 41.6, -3.4); kulisa("lampa", 82, -3.4); kulisa("sud", 35, -3.4); kulisa("sud", 36, -3.5); kulisa("cedule", 40.6, 2.8, {"rot": -45})
	pm = dej(Npc, 3.4, -2, {"model": "permonik", "vyska": 1.0, "reci": ["permonik_1", "permonik_2"], "samo": true, "dokresli": "u31", "po_kresbe": func(_n: Npc): luc.rozsvit(); await cekej(.8), "po": ["permonik_3"], "jde": "jde_permonik", "id": "pm"}); luc = dej(Nosit, 6.6, -1.4, {"model": "lucerna", "svetlo": true, "zhasla": true}); dej(Predloha, .1, .6, {"k": "u31"})
	dej(Napoveda, 8, 0, {"veta": "u31_lucerna", "kdyz": "pm", "nez": "so"}); dej(Napoveda, 28, 0, {"veta": "u31_podstavec", "nez": "so"}); dej(Napoveda, 38, 0, {"veta": "u31_vozik"})
	for q in [[11.4, .2], [13.9, .5], [16.4, 0], [18.9, .4], [21.5, .2]]: sk.append(dej(Skryta, q[0], q[1], {}))
	dej(Skryta, 16.4, -3.0, {}); so = dej(Sokl, 31, -2.8, {"model": "podstavec", "chce": "lucerna", "id": "so"}); dej(Brana, 33.5, .5, {"kdyz": "so"})
	dej(Vzkaz, 28.6, -3.85, {"stripek": "u31", "svetlo": true, "rot": 0, "vys": 1.75, "r": 3.4})
	# vozík po kolejích nad propastí
	var T := [[44.2, .5], [50, .5], [50, -4.5], [58, -4.5], [58, 1.5], [65.4, 1.5]]
	voz = dej(Plosina, T[0][0], T[0][1], {"model": "vozik", "meritko": 1.25, "jizda": true, "rychlost": 3.0, "body": T.slice(1).map(func(q): return [q[0], 0.0, q[1]])})
	for i in T.size() - 1:
		var a := Vector2(T[i][0], T[i][1]); var c := Vector2(T[i + 1][0], T[i + 1][1]); var n := roundi(a.distance_to(c) / 2.0)
		for k in n: var q := a.lerp(c, (k + .5) / n); dej(Kulisa, q.x, q.y, {"model": "koleje", "y": Plosina.KOLEJ, "rot": 0 if absf(c.x - a.x) > .1 else 90})
	op = dej(Opicky, 74.3, -4.0, {"id": "op", "zona": [67, -5, 80, 5], "kruh": [72.4, -2.0]}); dej(Brana, 80.5, .5, {"kdyz": "op"})
	dej(Kasna, 26.4, -2.6, {}); dej(Kasna, 68.8, 3.6, {})
	nepritel("kanka", 28, 1.5); nepritel("letavka", 37, 0); nepritel("kanka", 39, -2, {"od": 1}); nepritel("letavka", 50, -2, {"od": 1}); nepritel("letavka", 58, -1, {"od": 1}); nepritel("kanka", 85, 1.5); nepritel("tlustokanka", 86, -1, {"od": 1}); nepritel("plivnik", 91.8, 2.6, {"od": 2}); nepritel("kalamarnik", 29, 0, {"od": 2})
	rada_kapek(0, 0, 8, 0, 4); kap([[11.4, .2], [13.9, .5], [18.9, .4], [21.5, .2], [16.4, -3]]); rada_kapek(35, .5, 41, .5, 4); rada_kapek(47, .5, 50, .5, 2); rada_kapek(50, -2, 50, -4.5, 2); rada_kapek(53, -4.5, 58, -4.5, 3); rada_kapek(58, -1, 58, 1.5, 2); rada_kapek(61, 1.5, 64, 1.5, 2); rada_kapek(83, .5, 88, .5, 3)
	dej(Pismeno, 16.4, -3.0, {"cislo": 0}); dej(Pismeno, 72.5, 6.2, {"cislo": 1}); tr = dej(Truhla, 91.6, -2.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 42, 3, {}); dej(Cil, 142, 7.6)
	hor = dej(Slovo, 91.6, .5, {"slovo": "HORA", "cil": "NORA", "id": "nora", "model_z": "skala_1", "model_do": "skala_tunel", "vec": [2.9, 0, 0], "mer_z": Vector3(1.5, 2.3, 2.2), "mer": Vector3(1.25, 1.0, .9), "pis": [.6, 3.0, -1.6], "kol_z": [[1.6, 5, 3.4, 2.9, 2.5, 0]], "kol_do": [[2.6, 2.4, 3.4, 2.9, 1.86, 0]], "tajne": {"K": ["KORA", Taj.kora.bind(self, 94.5, .5)], "Z": ["ZORA", Taj.zora.bind(self, 88.4, 1.0)]}}); dej(Nosit, 84.6, -3.0, {"model": "pismeno_Z", "odstin": "ff7a4d"}); dej(Napoveda, 88.6, .5, {"veta": "u31_hora", "nez": "nora", "vzdy": true})
	pn = dej(Nosit, 88.2, -3.0, {"model": "pismeno_N", "odstin": "ff7a4d"}); dej(Nosit, 89.8, -3.2, {"model": "pismeno_K", "odstin": "ff7a4d"}); b3 = dej(Bedna, 87.5 if Game.diff == 0 else 84.5, -1.5, {"druh": "kamen"}); dej(Stranka, 83, 3.2, {"kdyz": "taj"}); dej(Kasna, 97.6, 1.4, {"dosah": 1.8})
	ho = dej(Hon, 96, .5, {"druh": "balvan", "trasa": [[95.6, .5], [119.5, .5], [119.5, 7.5], [131.6, 7.5]], "start": [102, .5, 1.5], "rychlost": 4.4, "veta": "balvan_1", "id": "balvan"}); rada_kapek(104, .5, 118, .5, 7); rada_kapek(119.5, 2, 119.5, 7, 3); rada_kapek(122, 7.5, 130, 7.5, 5)
## Z hloubky se ozve drak. Zatím nikdo neví, že nestraší, ale naříká.
func began() -> void:
	await get_tree().create_timer(dl(1.0), false).timeout; if finished: return
	Zvuk.play("drak_rev", .7, -9); cam.shake = .35; jiskra_pak("t31_1")
func solve(b: Bot) -> void:
	await b.go(2, 0); await b.flag("pm", 30); await b.go(6.4, -.2); await b.use(6.6, -1.4); await b.go(9.4, 0); await b.jump(11.4, .2, .5); await b.jump(13.9, .5, .5); await b.jump(16.4, 0, .5); await b.jump(16.4, -3, .5); await b.jump(16.4, 0, .5); await b.jump(18.9, .4, .5); await b.jump(21.5, .2, .5); await b.jump(25, .4)
	await b.go(29.4, 0); await b.at(so, -.4, 1.1); if not get_flag("so"): await b.carry(luc, [], so, -.4, 1.1)
	await b.flag("so"); await b.wait(1.2); await b.go(35, .5); await b.go(42.3, .5); await b.ride(voz, 68, .5)
	await op.resit(b); await b.go(72.4, 3); await b.go(72.4, 6); await b.go(72.4, 3.2); await b.go(78.4, 3.2); await b.go(79, .5); await b.wait(1); await b.go(83, .5); await b.go(90.4, -1.6); await b.at(tr, -.5, 1.2); await b.wait(1); await b.go(88.4, .6)
	if Game.diff > 0: await b.go(83.5, .8); await b.push(b3, 1, 0, 3)
	await b.go(87.5, .2); await b.jump(87.5, -1.5, .3); await b.jump(87.9, -2.6, .4); await b.carry(pn, [[88.4, -2.4], [88.8, 0]], hor, -.6, .6); await b.flag("nora"); await b.until(func(): return not talking, 30.0); await b.wait(.4); await b.go(91.8, .5); await b.crouch(true); await b.go(97.2, .5, .3, 20); await b.crouch(false); await b.go(102, .5); await b.go(109.4, .5); await b.jump(112.8, .5); await b.go(119.4, .5, .5); await b.go(119.4, 7.4, .5); await b.go(130.3, 7.5, .4); await b.jump(134, 7.5); await b.go(141.4, 7.6, .8)
func zk_op() -> void: op._rek = true
