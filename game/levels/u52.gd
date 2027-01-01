extends Level
## 5-2: závěr stránky (Useky.odvoz) = děti si samy vymyslí, kdo je odveze dál.
## stoupání na věž: gejzír, houpačky a zastavený čas, kukačkové hodiny, stonek, obláček.
var k := {}; var gz: Vec; var st: Vec; var ob: Vec; var hp := []; var zv: Stopky; var ku: Kukacka; var tr: Vec; var nic: Vec; var pc: Vec; var hd := []; var ho: Hon; var _s1 := false
const G := "kuk"
func build() -> void:
	title = "Věž s hodinami"
	pole(-4, -4, 14, 8, 0); pole(10, -5, 4, 10, 3); dira(14, -5, 7, 10); pole(21, -5, 3, 10, 3); pole(24, -1, 1, 3, 3); pole(25, -5, 14, 10, 3); pole(39, -1, 2, 3, 3); pole(41, -4, 7, 8, 3); pole(48, -4, 6, 8, 6); dira(54, -5, 11, 10); pole(65, -5, 15, 10, 7); pole(10, 5, 3, 2, 3); dira(80, -5, 12, 10); pole(92, -3, 5, 7, 7); dira(97, -5, 11, 10); pole(108, -3, 5, 7, 7); dira(113, -5, 11, 10); pole(124, -3, 5, 7, 7); for i in 8: pole(129 + i * 4, [-1, -2, 0, 1, -1, -2, 0, -1][i], 4, 4, 8.0 + i)
	pole(161, -4, 12, 8, 16.0)
	cesta([[-3, .5], [9, .5]], 2); cesta([[10, .5], [47, .5]], 2); cesta([[48, .5], [54, .5]], 2); cesta([[65, .5], [79, .5]], 2); cesta([[162, 0], [171, 0]], 2); start(-1, .5); _mesic()
	kulisa("hodiny_velke", 32, -7.4, {"plocha": 2.6, "h": 3.0, "meritko": 1.5, "toci": "rucicka_m", "osa_toc": Vector3.FORWARD, "kdyz": G}); kulisa("zamek_vez", 73, -9, {"plocha": 2.6, "h": 7.0}); kulisa("okno_vitraz", 16, -5.9, {"plocha": 1.2, "h": 3.0}); kulisa("okno_vitraz", 20, -5.9, {"plocha": 1.2, "h": 3.0}); kulisa("lampa", 8.4, -3.4); kulisa("lampa", 42, -3.4); kulisa("lampa", 66, -4.4); kulisa("svicen", 26, -4.4); kulisa("svicen", 38, -4.4)
	dej(Napoveda, 4, .5, {"veta": "u52_nahoru", "nez": "gz"}); dej(Napoveda, 12, .5, {"veta": "stop_0", "nez": "p"}); dej(Napoveda, 43, .5, {"veta": "u52_prem", "nez": "st"}); dej(Napoveda, 50, .5, {"veta": "u52_prem2", "nez": "ob"}); dej(Pijak, 40.6, .5, {"d": 3.0, "az": 48.0, "hotovo": "st"})
	k.b0 = dej(Kalisek, 5, -2.8, {"barva": "b"}); gz = dej(Nacrt, 8.6, .5, {"barva": "b", "h": 3.0, "id": "gz"})
	# houpačky ve věži: zvon zastaví čas a houpačky zůstanou viset, kde zrovna jsou
	for i in 3: hp.append(dej(Houpacka, 15.4 + i * 2.1, .5, {"y": 3.0, "rozkyv": Hra.diff(2.6, 3.4, 3.6), "rytmus": [1.0, -1.0, 2.0][i]}))
	zv = dej(Stopky, 12.6, 3.0, {"hlavni": true, "zona": [9.8, 25.0], "za": 21.3, "id": "p"}); dej(Stopky, 22.4, 3.2, {})
	dej(Kasna, 27.4, -3.0, {})
	ku = dej(Kukacka, 32.4, .3, {"r": 3.9, "zona": [26, -5, 39, 5], "id": G})
	dej(Brana, 39.8, .5, {"kdyz": G}); k.p = dej(Nacrt, 42.8, 2.8, {"barva": "r", "start": "p", "id": "pr", "ikona_y": 2.6, "v": 10.5}); st = dej(Nacrt, 42.8, .5, {"barva": "g", "start": "y", "delka": 1.5, "h": 3.0, "id": "st", "ikona_y": 1.9})
	dej(Kasna, 49.6, 2.8, {}); k.r = dej(Kalisek, 50, -2.8, {"barva": "r"}); dej(Kalisek, 52.0, -2.8, {"barva": "b"})      # jediná modrá by se dala vynést dolů přes piják nebo přepsat červenou a cesta nahoru by zmizela
	ob = dej(Nacrt, 55.2, .5, {"barva": "p", "start": "g", "h": 1.6, "ikona_y": 2.8, "id": "ob", "body": [[59.4, 6.6, 2.2], [63.8, 7.0, .5]], "rychlost": 1.7})
	nepritel("kanka", 5, 2); nepritel("kanka", 22.6, -2.4, {"od": 1}); nepritel("kalamarnik", 43.6, -2.4, {"od": 1}); nepritel("letavka", 45, -1, {"od": 1}); nepritel("letavka", 60, .5, {"od": 2}); nepritel("tlustokanka", 70, 1); nepritel("plivnik", 78.6, 3.8, {"od": 1}); nepritel("pichlous", 74, 2, {"od": 1, "trasa": [[68, 2.4], [76, 2.4]]}); nepritel("kanka", 72, -2, {"od": 1})
	dej(Louze, 71, .5, {"w": 1.8}); dej(Louze, 74, -.4, {"w": 1.6, "od": 1})
	rada_kapek(0, .5, 6, .5, 4); kap([[8.6, .5, 1.4], [8.6, .5, 2.8]]); kap([[11.4, .5], [15.4, .5, 3.3], [17.5, .5, 3.3], [19.6, .5, 3.3], [23, .5]]); rada_kapek(26, 4.3, 38, 4.3, 5); kap([[45.3, .5, 3.7], [46.9, 1.4, 4.9], [47.5, .5, 5.5]]); rada_kapek(57, 1.4, 62, 1.4, 3); rada_kapek(67, .5, 76, .5, 4)
	dej(Pismeno, 11.5, 6.2, {"cislo": 0}); dej(Pismeno, 53, 3.2, {"cislo": 1}); tr = dej(Truhla, 78.6, -3.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 38, 4, {}); dej(Srdicko, 66.4, 4, {}); dej(Cil, 170, .4)
	nic = dej(Slovo, 78.6, .5, {"slovo": "NIC", "cil": "NOC", "id": "noc1", "vec": [5, 0, 0], "pis": [1.4, 3.0, -1.4], "po": func(): noc(true); await rekni("noc_v"), "tajne": {"T": ["NIT", Taj.nit.bind(self, 75.4, 3.0)]}}); pc = dej(Nosit, 67, -3.6, {"model": "pismeno_O", "odstin": "ff7a4d"}); dej(Nosit, 69, 4, {"model": "pismeno_T", "odstin": "ff7a4d"}); dej(Stranka, 77.6, 3.6, {"kdyz": "taj"}); dej(Napoveda, 76.6, .5, {"veta": "u52_nic", "nez": "noc1", "vzdy": true})
	for i in 5: dej(Dlazdice, 81.2 + i * 2.4, [.5, 1.3, .3, -.6, .5][i], {"kdyz": "noc", "y": 7.0})
	dej(Kasna, 93.6, -1.4, {"dosah": 3.6}); hd.append(dej(Hodiny, 95.4, 2.8, {"kdyz": "noc1"})); dej(Napoveda, 94, 1, {"veta": "noc_1", "nez": "@hodiny"})
	var DN := ["!noc", "!noc", "!noc", "!noc"] if Game.diff == 0 else ["!noc", "!noc", "noc", "noc"]
	for i in 4: dej(Dlazdice, 98.4 + i * 2.6, [.5, 1.2, .2, .6][i], {"kdyz": DN[i], "y": 7.0, "model": "slunecnice" if DN[i] == "!noc" else "dlazdice_hvezda"})
	if Game.diff > 0: hd.append(dej(Hodiny, 101.0, 3.4, {"kdyz": "noc1", "y": 7.0})); dej(Plosina, 101.0, 3.1, {"model": "plosina_kamen", "y": 7.0})
	dej(Kasna, 109.4, -1.6, {"dosah": 3.6}); hd.append(dej(Hodiny, 111.4, 2.8, {"kdyz": "noc1"})); DN = ["noc", "noc", "noc", "noc"] if Game.diff == 0 else ["noc", "noc", "!noc", "!noc"]
	for i in 4: dej(Dlazdice, 114.4 + i * 2.6, [.5, -.3, .8, .4][i], {"kdyz": DN[i], "y": 7.0, "model": "slunecnice" if DN[i] == "!noc" else "dlazdice_hvezda"})
	if Game.diff > 0: hd.append(dej(Hodiny, 117.0, -3.0, {"kdyz": "noc1", "y": 7.0})); dej(Plosina, 117.0, -2.7, {"model": "plosina_kamen", "y": 7.0})
	dej(Kasna, 125.4, -1.4, {"dosah": 3.6}); var tr_ := [[126.0, .5]]; for i in 8: tr_.append([131 + i * 4, [1, 0, 2, 3, 1, 0, 2, 1][i]])
	tr_.append([163.5, 0]); ho = dej(Hon, 126, .5, {"druh": "guma", "trasa": tr_, "start": [131.0, 1, 1.9], "rychlost": 3.5, "veta": "guma_3", "id": "guma"}); for i in 8: kap([[131 + i * 4, [1, 0, 2, 3, 1, 0, 2, 1][i], 8.0 + i]])
## Měsíc je ciferník: na začátku visí vysoko nad věží, nahoře na věži je na dosah a v noci svítí.
func _mesic() -> void:
	var hm := HodMesic.new(self); vyhled(-1, .5, 7.0, {"sklon": 1.0, "zdvih": 4.6, "hory": 0, "volno": 20.0}); vyhled(169.0, 0, 7.5, {"sklon": 1.0, "zdvih": 4.3, "odstup": 36, "hory": 0, "volno": 16.0})
	hm.mesic(-1, .5, -3.5, 46, 11.0, 5.2, .8); hm.mesic(169, 0, -2.0, 34, 22.4, 7.6)
	for q in [[-1.0, .5, 0.0, 1.0], [169.0, 0.0, 16.0, 1.25]]:
		for w in [[13, -7.0, 1.0, Color(.12, .07, .30)], [21, -6.0, 1.8, Color(.17, .11, .38)], [30, -5.5, 2.4, Color(.26, .17, .48)], [42, -5.0, 2.6, Color(.36, .25, .58)]]: Zar.mraky(self, q[0], q[1], w[0], q[2] + w[1], w[2], w[3], w[3].lerp(Color(.50, .38, .70), .5), Color(.80, .72, .95), int(w[0] + q[0]))
		for w in [[-11.0, 18, -4.6, 5.0, .22, .10], [-4.6, 19.5, -6.4, 3.2, -.34, .16], [11.0, 27, -4.0, 6.0, -.18, .26], [-15.5, 32, -1.5, 6.5, -.15, .40], [4.0, 36, -5.5, 5.4, .2, .45]]: hm.kolo(Zar.bod(q[0], q[1], w[0], w[1], q[2] + w[2]), w[3] * q[3], w[4], false, Color(.30, .20, .54, w[5]))
	var v := obr("vez_stroj", -1, .5, 5.0, 33, -6.0, .92, 8); Mats.flash(v, Color(.40, .28, .60, .12)); v = obr("vez_stroj", -1, .5, -13.0, 40, -7.0, .8, -20); Mats.flash(v, Color(.44, .32, .66, .30)); for w in [[-13.5, 25, 6.0, .9, 20, .08], [13.5, 30, 3.0, 1.0, -14, .18]]: v = obr("vez_stroj", 169, 0, w[0], w[1], w[2], w[3], w[4]); Mats.flash(v, Color(.36, .26, .62, w[5]))
	for q in [[57.0, -1.5, 5.0, .16], [63.0, 4.0, 3.6, -.22], [83.5, 3.0, 4.6, -.18], [88.5, -3.0, 4.2, .2], [100.0, -2.5, 4.4, .18], [105.0, 3.6, 3.8, -.21], [116.0, 3.4, 4.6, .17], [121.5, -2.4, 4.0, -.2]]: hm.kolo(Vector3(q[0], -1.5 + fmod(q[0], 3.0) * .4, q[1]), q[2], q[3], true)
	for q in [[13.0, 1.3, 1.3], [15.15, 1.75, .95], [67.4, 4.8, 1.5], [70.0, 5.5, 1.2], [72.5, 4.9, 1.4]]: hm.kolo(Vector3(q[0], q[1], 5.5), q[2], .5 / q[2] * (1.0 if int(q[0] * .5) % 2 else -1.0), false, Color(0, 0, 0, 0), true)
	for q in [[32.0, 3.0], [72.5, 7.0]]: hm.stin(Vector3(q[0], q[1], .5), 7.5)
func began() -> void:
	for i in 2: Zar.nalad(self, i, {"mlhy": Color(.36, .25, .56), "nahore": Color(.03, .03, .16), "dole": Color(.40, .26, .62) if i else Color(.92, .52, .52), "mrak": Color(.20, .14, .42) if i else Color(.62, .34, .56), "druh": 4.0})
func _process(dt: float) -> void:
	super(dt)
	if not _s1 and player and v_pruhu(163.7, 174.0, -5.0, 5.0, 16.0) and not talking: _s1 = true; _tecka()
func _tecka() -> void:
	scena(Vector3(167, 16.6, 0)); zoom = 22.0; var k := objev("kankal", 168.2, -1.0, VOID, "kankal"); k.pose = "sedi"; await cekej(.5); await rekni("s52_1"); k.pose = "stoj"; await rekni("s52_2"); await _podpisy(); await cekej(.3); zmiz(k); herci.erase("kankal"); konec_sceny(); noc(true); pridej(Vzkaz, 168.2, -1.0, {"stripek": "u52", "r": 2.4})
## Zvrat: na první stránce jsou podpisy. Děti poznají vlastní písmo.
func _podpisy() -> void:
	var r := {}; var i := 0; for h in hraci: r[h.kdo] = h.rig
	for d in ["anicka", "kubik", "lucinka"]:
		if not r.has(d): var g := objev(d, 165.4 + i * 1.1, 1.7 + i * .2); g.rotation.y = 1.2; r[d] = g; i += 1
		herci[d] = r[d]
	hud.karta("prvni"); Zvuk.play("vytrzena_stranka"); await cekej(.9)
	for d in ["anicka", "kubik", "lucinka"]: await rekni("pod_" + d)
	hud.karta(""); jiskra.hop(); for d in r: r[d].set_meta("poza", "jasa")
	await rekni("pod_jiskra"); await rekni("pod_v"); cam.shake = .4
	for d in r:
		r[d].remove_meta("poza"); herci.erase(d); if not hraci.any(func(h): return h.rig == r[d]): zmiz(r[d])
func solve(b: Bot) -> void:
	await b.at(k.b0, 0, 1.1, true); await b.go(7, .5); await b.brush(8.6, .5); await b.wait(.6); await b.lift(gz, 11.4, .5)
	await b.go(11.5, 5.8); await b.go(11.6, 3.0); await b.face(12.6, 3.0)
	for i in 12:
		if get_flag("stoji") and hp.all(func(q): return absf(q._z_()) < 1.3): break
		if get_flag("stoji"): await b.tap("stetec"); await b.wait(.6)
		await b.until(func(): return hp.all(func(q): return absf(q.kde(.2)) < 1.0), 15.0, "houpačky v řadě"); await b.tap("stetec"); await b.wait(.6)
	await b.go(13.3, .5); for q in hp: await b.jump(q.global_position.x, q.global_position.z, .5, 3.0, q)
	await b.jump(22.2, .5, .6); await b.flag("p"); await b.go(26.6, 3.4); await ku.resit(b); await b.go(38.4, 3.0); await b.go(38.6, .5); await b.wait(1); await b.go(42, .5)
	await b.uprav(k.p, "b"); await b.go(44.2, .5); await b.uprav(st, "b"); await b.wait(1.2); await b.climb(st, 49.6, -.4); await b.go(50, -.4)
	await b.go(53, 2.8); await b.go(53.2, .5); await b.uprav(ob, "y"); await b.namichej("r"); await b.go(53, 2.8); await b.go(53.2, .5); await b.uprav(ob, "r"); await b.wait(.8); await b.hop_on(ob._pl, 55.2, .5, 63.8, .5, 66.4, .5)
	await b.go(68.8, .5); await b.brush(71, .5); await b.go(72.4, -2.4); await b.go(77.4, -2.6); await b.at(tr, -.5, 1.2); await b.wait(1); await b.go(74, -2.6); await b.go(72, -2.8); await b.carry(pc, [[69, -2.6], [74, -2.6], [77, -1]], nic, -.8, 1.0); await b.flag("noc1"); await b.until(func(): return not talking, 60.0); await b.wait(1.2); await b.go(79.2, .5)
	for i in 5: await b.jump(81.2 + i * 2.4, [.5, 1.3, .3, -.6, .5][i], .4)
	await b.jump(93.4, .8); await b.at(hd[0], -.2, -1.1); await b.wait(1.2); await b.go(96.2, .5)
	await b.jump(98.4, .5, .4); await b.jump(101, 1.2, .4)
	if Game.diff > 0: await b.jump(101, 2.5, .3); await b.use(101, 3.4); await b.wait(1.0); await b.jump(103.6, .2, .5)
	else: await b.jump(103.6, .2, .4)
	await b.jump(106.2, .6, .4); await b.jump(109.2, .6); await b.at(hd[2 if Game.diff > 0 else 1], -.2, -1.1) if not get_flag("noc") else await b.wait(.1); await b.wait(1.2); await b.go(112.2, .5)
	await b.jump(114.4, .5, .4); await b.jump(117, -.3, .4)
	if Game.diff > 0: await b.jump(117, -1.9, .3); await b.use(117, -3.0); await b.wait(1.0)
	await b.jump(119.6, .8, .5); await b.jump(122.2, .4, .4); await b.jump(125, .5); await b.go(128.4, .6)
	const SZ := [-1, -2, 0, 1, -1, -2, 0, -1]
	for i in 8: var z := .8 if i == 0 else (maxf(SZ[i], SZ[i - 1]) + minf(SZ[i], SZ[i - 1]) + 4.0) * .5; await b.go(128.2 + i * 4, z, .25); await b.jump(130.3 + i * 4, z, .6)
	await b.go(160.2, 0, .3); await b.jump(162.3, 0, .6); await b.go(165.5, 0); await b.wait(.3); await b.until(func(): return not talking, 60.0); await b.go(169, .4, .8)
func zk_stop() -> void: zv.prepni(true)
func zk_kuk() -> void: ku._rek = true
