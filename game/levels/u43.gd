extends Level
## 4-3: vrchol = kamarádi přinesou králi něco teplého a palác roztaje v louku (Tani).
## předpokoj se svícny, princezna, kluzké schody, souboj s ledovým králem Rampouchem.
var o := []; var pr: Vec; var ko: Vec; var ku: Koulovacka; var boss_: Boss; var tr: Vec; var pk := []; var vis: Visici; var lus: Lustr; var ta: Tani
func build() -> void:
	title = "Palác krále Rampoucha"
	pole(-4, -3, 12, 6, 0); pole(8, -6, 15, 12, 0); pole(23, -1, 1, 3, 0); pole(24, -4, 4, 8, .75, 1); pole(28, -4, 4, 8, 1.5, 1); pole(32, -5, 11, 10, 1.5); pole(43, -1, 2, 3, 1.5)
	kruh(55, .5, 10.4, 1.5); pole(65, -1, 4, 3, 1.5); pole(69, -4, 10, 8, 1.5)
	for c in ter.cells: var d := Vector2(c.x + .5 - 55, c.y + .5 - .5).length(); if d < 10.4 and d > 5.8 and c.x >= 45 and c.x < 65: ter.cells[c][1] = 1
	cesta([[-3, .5], [23.5, .5]], 2, 2); cesta([[32, .5], [45, .5]], 2, 2); cesta([[65, .5], [77, .5]], 2, 2); start(-1, .5)
	# dominanta: ledové varhany; na začátku celé na obzoru, v předpokoji stojí podél zadní stěny
	vyhled(1.6, .3, 6.0, {"sklon": 6.5, "odstup": 34, "zdvih": 4.8, "volno": 10, "klin": 32, "amp": .6, "nebe": {"nahore": Color(.02, .04, .18), "dole": Color(.09, .17, .46)}}); Svetla.zare(self, Svetla.bod(1.6, 6.0, .3, 0, 27.0), 17.0, Color(.30, .65, 1.0), .7, .5)
	Varhany.new(self, obr("varhany", 1.6, .3, 0, 22.0, -3.4, 1.15), Vector3(1.6, 0, .3), Kamera.right(), 5.2, 6.0); Svetla.polarni(self, Svetla.bod(1.6, 3.0, .3, 0, 80), 100.0, 22.0, Color(.2, .7, 1.0), Color(.8, .3, 1.0), .7)
	for x in [11.0, 15.0, 19.0]: ter.flats.append([x, -9.0, 3.2, .25]); _keep_r.append([Vector2(x, -9.0), 4.7])
	Varhany.new(self, kulisa("varhany", 15, -8.2, {"meritko": .72, "y": .1, "vzdy": true}), Vector3(15, 0, 0), Vector3.RIGHT, 7.5, 7.0, true); for q in [[.2, 2.1], [1.7, 2.35], [3.2, 2.1]]: kulisa("snehulak", q[0], q[1], {"rot": 135, "vzdy": true, "meritko": .85})
	kulisa("notovy_stojan", 21.8, -4.9, {"rot": -30}); kulisa("vezicka_led", 37, -9, {"plocha": 3, "h": 1.75}); kulisa("vezicka_led", 74, -8.5, {"plocha": 3, "h": 1.75}); kulisa("lampa", 6.6, -2.4); kulisa("lampa", 33, -4.4); kulisa("lampa", 42, -4.4); kulisa("sane", 4, -2.2, {"rot": 15})
	dej(Napoveda, 9.8, .5, {"veta": "u43_prem", "nez": "o1&o2", "vzdy": true}); dej(Pijak, 7.4, 0, {"d": 6.0, "az": 23.0, "hotovo": "o1&o2"}); dej(Napoveda, 26, .5, {"veta": "u43_schody"}); dej(Napoveda, 46.6, .5, {"veta": "u43_boss", "vzdy": true, "r": 2.6, "nez": "boss"})
	# Přemalovaný předpokoj: žádné kalíšky, barvy se jen přelévají z jedné věci do druhé. Dvě červené, dvě žluté a dvě modré vyjdou přesně.
	var T: Array = ["r", "y", "p", "g"] if Game.diff < 2 else ["g", "p", "o", ""]
	for i in 2: o.append(dej(Nacrt, [15.0, 19.4][i], [-4.2, 4.2][i], {"barva": "o", "start": T[i], "id": "o%d" % (i + 1), "ikona_y": 2.6}))
	for i in 2: var q := {"barva": "b", "start": T[i + 2], "id": "v%d" % (i + 1), "h": 2.6, "ikona_y": 2.6}; var x: float = [11.6, 19.6][i]; var z: float = [4.0, -4.2][i]; o.append(dej(Nacrt, x, z, q)); kap([[x, z, 2.6], [x, z, 3.4]])
	dej(Brana, 23.5, .5, {"druh": "led", "kdyz": "o1&o2"})
	ku = dej(Koulovacka, 38, .5, {"id": "kou", "zona": [32, -5, 43, 5], "snehulaci": [[41.6, -3.4], [41.9, 3.0], [38.2, -4.0]] if Game.diff > 0 else [[41.6, -3.4], [41.9, 3.0]], "hromady": [[34.6, .5], [37.6, 3.6]], "kdyz": "mluvil"}); ku.padla = func(g: Vector3) -> void: ko = pridej(Nosit, g.x, g.z, {"model": "koruna"}); Mats.glow(ko, .3)
	pr = dej(Npc, 34.6, -3.4, {"model": "princezna", "vyska": 1.3, "samo": true, "chce": "koruna", "reci": ["princezna_1", "princezna_2"], "po": ["princezna_3"], "jde": "jde_princezna", "id": "pr", "stripek": "u43"}); dej(Brana, 43.6, .5, {"kdyz": "pr"}); dej(Kasna, 33.2, 2.6, {})
	nepritel("kanka", 13, 1.6); nepritel("letavka", 18, -1); nepritel("kalamarnik", 17, 2, {"od": 1}); nepritel("kanka", 21, 0, {"od": 1});
	dej(Koule, 26, 3, {"model": "koule_snih", "trasa": [[26, -3], [26, 3]], "rychlost": 2.4, "od": 1}); dej(Koule, 30, -3, {"model": "koule_snih", "trasa": [[30, 3], [30, -3]], "rychlost": 2.2})
	rada_kapek(0, .5, 7, .5, 4); rada_kapek(11, .5, 21, .5, 5); rada_kapek(25, .5, 31, .5, 4); rada_kapek(34, .5, 42, .5, 4); rada_kapek(67, .5, 73, .5, 4)
	dej(Pismeno, 21.6, 5, {"cislo": 0}); dej(Pismeno, 31, -3.4, {"cislo": 1}); tr = dej(Truhla, 77.6, -2.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 34, -4, {}); dej(Srdicko, 55, 8.6); dej(Srdicko, 55, -7.6)
	dej(Kalisek, 50, 4.6, {"barva": "r"}); dej(Kalisek, 50, -3.6, {"barva": "y"}); dej(Kalisek, 60, 4.6, {"barva": "y"}); dej(Kalisek, 60, -3.6, {"barva": "r"})
	boss_ = BossKral.new(); boss_.L = self; boss_.p = {"r": 9.8, "stred": [55, .5], "tani": true}; boss_.position = Vector3(57, 1.5, .5); enemies.append(boss_); dej(Brana, 66.4, .5, {"kdyz": "taje"}); ta = dej(Tani, 55, .5, {"id": "taje"}); dej(Cil, 76.4, .5, {"kdyz": "kam2"}); vis = dej(Visici, 72, .5, {"kolikaty": 1, "kdyz": "taje", "id": "kam2", "vety": ["d2_*", "d2_jiskra"]}); dej(Napoveda, 69.0, .5, {"veta": "visi_jiskra", "tise": true, "kdyz": "taje", "nez": "kam2", "r": 6.0}); dej(Stranka, 33.4, 3.9, {"kdyz": "l0"})
	lus = dej(Lustr, 35.2, 3.6, {"kam": [37.6, 1.6], "id": "l0", "kdyz": "pr"}); for q in [[48.6, .5, 51.6, .5], [55, 9, 55, 5.8], [55, -8, 55, -4.8], [61.6, .5, 58.8, .5]]: dej(Lustr, q[0], q[1], {"kam": [q[2], q[3]]})
	# hravé slovo: nic neřeší, ale každé písmeno s ním udělá něco jiného
	dej(Slovo, 72.6, -2.8, {"slovo": "KRÁL", "cil": "KRÁL", "id": "hrave", "pis": [0, 2.3, 0], "tajne": {"B": ["KRAB", Taj.krab.bind(self, 72.4, .4)]}}); dej(Nosit, 71.2, 2.8, {"model": "pismeno_B", "odstin": "ff7a4d"}); dej(Napoveda, 72.6, -1.4, {"veta": "hrave_1", "nez": "_hrave", "r": 2.6})
func _process(dt: float) -> void:
	super(dt)
	if boss_ and is_instance_valid(boss_) and not boss_.active and not boss_.dead and player and u(Vector3(55, 1.5, .5), 8.4): boss_.begin()
func began() -> void: priznak.connect(func(k: String): if k == "boss": _taje())
## Král má zase srdce, ale palác je pořád zmrzlý.
func _taje() -> void:
	while talking or _sc > 0: await get_tree().process_frame
	for q in things: if is_instance_valid(q) and q is Lustr and q != lus: q.visible = false; q.enabled = false      # lustry a jejich kruhy už nejsou potřeba
	ta.zacni(boss_.rig)
func solve(b: Bot) -> void:
	# [věc, barva]: co se z ní vezme, nebo co se do ní přidá (o = ohniště, pak dva gejzíry)
	for q in ([[2, "r"], [1, "r"], [3, "y"], [0, "y"]] if Game.diff < 2 else [[0, "b"], [3, "b"], [2, "r"], [0, "r"], [1, "b"], [2, "b"], [1, "y"]]): await b.go(17 if q[0] else 13.4, .5, .6); await b.uprav(o[q[0]], q[1])
	await b.go(19, 2); await b.flag("o1&o2"); await b.go(21.6, 4.6); await b.go(21.8, .5); await b.wait(1.6); await b.go(23.4, .5); await b.jump(25, .5, .9); await b.go(26.8, .5, .5); await b.jump(29, .5, .9); await b.go(31, .5, .5); await b.go(31.2, -3, .5); await b.go(33.4, 0)
	await b.go(34.4, -1.8); await b.until(func(): return get_flag("mluvil") and not talking, 25.0, "princezna"); await ku.resit(b); await b.wait(.3); await b.carry(ko, [[36, -1.4]], pr, 0, 1.3); await b.flag("pr", 30); await b.go(42.4, .5); await b.wait(1); await b.go(48, .5); await b.boss(boss_); await b.flag("boss"); await ta.resit(b); await b.wait(.3); await b.go(player.global_position.x, clampf(player.global_position.z, -3.0, 3.6), .8); await b.go(55, player.global_position.z * .5, 1.0); await b.go(63.4, .5, .5); await b.go(70, .5); await b.visi(vis); await b.at(tr, -.5, 1.2); await b.wait(1); await b.go(75.2, .5, .8)
func zk_kou() -> void: set_flag("mluvil", true); ku._rek = true; ku._ma[player] = 3; ku._ukaz(player); for e in ku.sn: e.st = "venku"; e.t = 3.0
