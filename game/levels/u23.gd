extends Level
## 2-3 Vodníkův dvůr: zvonky u hrnečků, házení žabek, tečka na schovávané, souboj s vodníkem Brčálem. Každý zásah vypustí hlasy z jednoho obřího hrnečku.
## Vrchol: v noci děti zahrají vodníkovi ukolébavku na hrnečky (Ukolebavka), celý dvůr se přidá a on usne.
var zv: Vec; var zk: Zabky; var zb: Vec; var boss_: Boss; var ky: Vec; var mo: Vec; var ba: Vec; var tr: Vec; var vis: Visici; var uk: Ukolebavka; var _bs := false; var vo: SamaVoda
func build() -> void:
	title = "Vodníkův dvůr"
	voda(34, -30, 40, 19, -.6); voda(34, -11, 21, 6, -.6); voda(50, -11, 23, 4, -.6); voda(66, -8, 7, 4, -.6); pole(-4, -3, 14, 6, 0); pole(10, -5, 10, 10, 0); pole(20, -1, 2, 3, 0); pole(22, -5, 12, 10, 0)
	voda(34, -5, 6, 10, -.6); pole(40, -5, 10, 10, 0); pole(41, 5, 4, 4, 0); pole(50, -1, 2, 3, 0)
	for i in range(50, 73): for j in range(-11, 12): if Vector2(i + .5 - 62, j + .5).length() < 10.4 and not ter.cells.has(Vector2i(i, j)): dira(i, j, 1, 1, -.6)
	kruh(62, 0, 5.4, 0); pole(50, -1, 7, 3, 0); pole(67, -1, 6, 3, 0); pole(73, -4, 10, 8, 0)
	cesta([[-3, 0], [33.5, .5]], 2); cesta([[40, 0], [57, .5]], 2); cesta([[67, .5], [80, .5]], 2); kruh_t(62, 0, 2.2); start(-1, 0)
	kulisa("mlyn", 28, -10, {"plocha": 5, "h": .5, "toci": "kolo", "osa_toc": Vector3.BACK, "rychlost": .5}); _hrnicky(); kulisa("lampa", 41, -4.4); kulisa("lampa", 49, -4.4); kulisa("studna", 14.5, -8.5, {"plocha": 2.5}); kulisa("chalupa", 78, -9, {"plocha": 4, "h": .5})
	dej(Napoveda, 8, 0, {"veta": "u23_zvonky", "nez": "mel"}); dej(Napoveda, 42, 0, {"veta": "u23_zluta", "nez": "mo"}); dej(Napoveda, 52, .5, {"veta": "u23_boss", "vzdy": true, "nez": "boss"})
	zv = dej(Melodie, 15, -3.6, {"model": "zaba", "skupina": "z", "id": "mel", "tony": [[0, 1, 2], [0, 2, 1, 3], [3, 1, 0, 2, 1]]})
	for i in Hra.diff(3, 4, 4): dej(Zvonek, 12.4 + i * 1.8, 1.8, {"ton": i, "skupina": "z", "model": "zvonek"})
	dej(Brana, 20.6, .5, {"kdyz": "mel"})
	# házení žabek: kamínek doskáče přes vodu ke zvonu a most se zvedne
	zk = dej(Zabky, 32.8, -2.6, {"id": "zab", "zona": [27, -5, 34, 2], "cil": 40.6}); dej(Most, 34, 0, {"delka": 6.0, "kdyz": "zab"})
	dej(Kasna, 42.4, -2.8, {}); zb = dej(Npc, 46, -3.4, {"model": "zajic" if false else "zaba", "vyska": .8, "reci": ["zaba_u23"], "samo": true, "id": "zb"}); vo = dej(SamaVoda, 45, 0, {"kdyz": "zb", "id": "had", "zona": [40, -5, 50, 5], "mista": [[41.4, 3.6], [48.8, -3.2], [44.2, .4], [41.2, -1.0], [48.6, 1.6]], "utek": [38.0, 1.5]}); dej(Brana, 50.6, .5, {"kdyz": "had"})
	ky = dej(Kalisek, 47.4, 3.4, {"barva": "y"}); voda(45, 5, 5, 13, -.6); voda(37, 5, 4, 13, -.6); voda(41, 9, 4, 9, -.6); pole(41, 13, 4, 3, 0); mo = dej(Nacrt, 43, 9, {"barva": "y", "delka": 4.0, "osa": "z", "id": "mo"}); tr = dej(Truhla, 43.8, 14.6, {"obsah": "pismeno", "cislo": 1})      # ostrůvek je celý ve vodě, bez mostu se na něj nedá dostat
	nepritel("kanka", 13, -1); nepritel("letavka", 18, 0, {"od": 1}); nepritel("kanka", 28, 1.5); nepritel("plivnik", 32.5, 3.6, {}); nepritel("pichlous", 26, 3, {"od": 1, "trasa": [[23, 3], [30, 3]]}); nepritel("kalamarnik", 45, 1, {"od": 1}); nepritel("kanka", 44, 2, {"do": 0}); nepritel("letavka", 43, 7, {"od": 2})
	rada_kapek(1, 0, 8, 0, 5); rada_kapek(23, .5, 31, .5, 5); rada_kapek(35, 0, 39, 0, 3); rada_kapek(41.5, 7.5, 44, 7.5, 3); rada_kapek(43, 9.5, 43, 12.5, 3); rada_kapek(52, .5, 55, .5, 3); rada_kapek(74, .5, 77, .5, 3)
	dej(Pismeno, 33, -4.2, {"cislo": 0}); dej(Pismeno, 81.4, -3, {"cislo": 2}); dej(Srdicko, 48.6, -4)
	ba = dej(Kasna, 53.6, -.0 + 0.0, {"dosah": 2.0}) if false else null; dej(Srdicko, 62, 4.4); dej(Srdicko, 62, -4.4)
	dvere_spolu(71, .5)
	boss_ = BossVodnik.new(); boss_.L = self; boss_.p = {"r": 9.6, "stred": [62, 0], "mista": [[69, 4.2], [69, -4.2], [62, -8], [55.4, -5], [55.4, 5.6], [62, 8]]}; boss_.position = Vector3(69, -.55, -4.2); enemies.append(boss_)
	uk = dej(Ukolebavka, 62, 0, {"id": "usnul"}); var i := 0
	for q in [["zaba", 57.6, -1.4, 1.0], ["mysak", 58.8, -3.0, 1.1], ["zaba", 60.4, -4.2, .85], ["zaba", 66.6, 1.8, .95], ["kachnatko", 65.4, 3.4, 1.1], ["mysak", 58.0, 2.4, .95], ["kachnatko", 61.0, 4.6, .9]]: dej(Host, q[1], q[2], {"druh": q[0], "mer": q[3], "dela": "tanci", "kdy": "sbor", "rot": i * 51.0}); i += 1
	dej(Lodicky, 62, 0, {"y": -.6, "kdyz": "boss", "mista": [[53.6, 7.6, .8], [57.0, -8.6, .9], [66.4, -8.8, .7], [71.2, 5.4, .6], [62.6, 8.6, .9]]}); dej(Hlasky, 62, 0, {"kdyz": "boss", "y": -.1, "n": 9, "body": [[53.4, 3.6], [57.4, 7.6], [62.6, 8.4], [68.0, 6.6], [70.6, 3.0]]})
	dej(Napoveda, 37, .6, {"veta": "t23_1", "r": 2.2}); dej(Brana, 68.4, .5, {"kdyz": "usnul"}); dej(Cil, 80.6, .5, {"kdyz": "kam1"}); vis = dej(Visici, 76, .5, {"kolikaty": 0, "kdyz": "usnul", "id": "kam1", "vety": ["d1_*", "d1_jiskra", "d1_vypr"]}); dej(Napoveda, 73.6, .5, {"veta": "visi_jiskra", "nez": "kam1", "kdyz": "usnul", "vzdy": true}); dej(Plosina, 37, 2.7, {"model": "lekin"}); dej(Stranka, 37, 2.7)
	# hravé slovo: nic neřeší, ale každé písmeno s ním udělá něco jiného
	dej(Slovo, 2.8, -2.3, {"slovo": "VODA", "cil": "VODA", "id": "hrave", "pis": [0, 2.3, 0], "tajne": {"S": ["SODA", Taj.soda.bind(self)], "M": ["MÓDA", Taj.moda.bind(self)]}}); dej(Nosit, 1.0, 1.9, {"model": "pismeno_S", "odstin": "ff7a4d"}); dej(Nosit, 5.2, 1.9, {"model": "pismeno_M", "odstin": "ff7a4d"}); dej(Napoveda, 2.8, -0.8999999999999999, {"veta": "hrave_1", "nez": "_hrave", "r": 2.6})
## Vodníkovy hrnečky: vyhlídka z mostu. Pod pokličkami blikají dušičky, po souboji vyletí ven.
func _hrnicky() -> void:
	vyhled(37, 0, 6.4, {"sklon": 10.0, "odstup": 30.0, "zdvih": 2.6, "volno": 17.0, "od": 2, "dno": -4.0, "amp": .6, "luna": Vector4(.12, .15, .06, 1.0)})
	dej(Dokresli, 37, 0, {"dosah": 5.0})
	var j := 0
	for q in [[37.4, -6.2, .85, -30, 1], [50.6, -8.7, 1.1, -60, 1], [42.4, -19.8, 1.45, -20, 0], [52.2, -18.9, 1.3, -65, 0], [61.9, -13.8, 1.15, -35, 1], [70.6, -7.2, .95, -30, 1]]: dej(HrnicekDusicka, q[0], q[1], {"y": -.6, "meritko": q[2], "rot": q[3], "svetlo": q[4] == 1, "kdy": "hl%d" % (j + 1)}); j += 1
	kulisa("snura_vodnika", 5.0, -4.9, {"plocha": 2.8, "h": .1, "rot": 0, "kape": 1, "vzdy": true}, Pradlo); dej(Lodicky, 37, 3, {"y": -.6, "mista": [[36.2, 3.8, .5], [39.0, -3.8, .4]]})
func kruh_t(cx: float, cz: float, r: float) -> void: for c in ter.cells: if Vector2(c.x + .5 - cx, c.y + .5 - cz).length() < r: ter.cells[c][1] = 1
var _vb := false
func _process(dt: float) -> void:
	super(dt)
	if get_flag("had") and not _vb and not talking: _vb = true; talk(["zaba_u23b"], zb)
	if boss_ and is_instance_valid(boss_) and not boss_.active and not boss_.dead and player and u(Vector3(62, 0, 0), 4.4): _souboj()
func began() -> void: priznak.connect(func(k: String): if k == "boss": _vecer())
## Vodník nejdřív řekne, proč hlasy nechce vydat.
func _souboj() -> void:
	if _bs: return
	_bs = true; malba.splash(Vector3(62, 0, -2), 17.0, 22.0); scena(boss_.global_position + Vector3.UP); herci["vodnik"] = boss_.rig; await rekni("t23_2"); herci.erase("vodnik"); konec_sceny(); boss_.begin()
## Po souboji padne noc a na dvoře vyrostou hrnečky na ukolébavku.
func _vecer() -> void:
	noc(true); uk.vod = boss_.rig; await get_tree().create_timer(.2, false).timeout; if is_instance_valid(boss_): dojdi(boss_.rig, 65.0, -2.7, .9, 1.8)
	uk.postav()
func solve(b: Bot) -> void:
	await b.go(10.6, -1.4); await b.melody(zv); await b.flag("mel"); await b.go(19, .5); await b.go(24, 0)
	await b.go(28, -1); await zk.resit(b); await b.wait(1.5); await b.go(33, -3.4); await b.go(33, 0); await b.go(41, 0); await b.go(42.4, -.6)
	await b.go(47.4, 1); await b.at(ky, 0, -1.1, true); await b.go(43.4, 4); await b.go(43, 7.4); await b.brush(43, 9); await b.wait(1.2); await b.go(43, 13.6); await b.at(tr, -1.2, 0); await b.wait(.8); await b.go(43, 13.6); await b.go(43, 7.4); await b.go(43.4, 2); await b.go(46, -2.2)
	await b.flag("zb", 30); await vo.resit(b); await b.until(func(): return not talking, 20.0); await b.go(49, .5); await b.wait(1); await b.go(60, .5); await b.until(func(): return boss_.active, 40.0, "vodník"); await b.boss(boss_); await b.flag("boss"); await b.until(func(): return uk.mel != null and not talking, 30.0); await b.melody(uk.mel); await b.flag("usnul", 60.0); await b.until(func(): return not talking, 60.0); await b.go(66, .5); await b.dvere(71, .5); await b.go(74, .5); await b.visi(vis); await b.go(81, -2.4); await b.go(79.6, .5, .8)
func zk_voda() -> void: set_flag("zb", true); vo._rek = true; vo._kde = player.global_position + Vector3(1.0, 0, .3)

## Zkouška vzhledu: letící žabka.
func zk_za() -> void: zk._rek = true; zk.use(player)
