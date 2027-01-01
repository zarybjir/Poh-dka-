extends Level
## 2-2 Mlýn, který neklape: hlasy plavou náhonem dál, myšák si ten svůj schoval. Závěr stránky (Useky.hrnky) = skořápky s vodníkem.
## Valící se sudy, barevné dveře, voda a bedny, vory, řada tvarů, myšák.
var kb: Vec; var ky: Vec; var kr: Vec; var d1: Vec; var d2: Vec; var kal: Vec; var v1: Vec; var v2: Vec; var bm: Vec; var mys: Vec; var sk: Skatulata; var tr: Vec; var gz: Vec; var pa: Vec; var vlk: Vec; var vla: Vlak; var po: Vec
func build() -> void:
	title = "Mlýn, který neklape"; music = "ticho"; styl.vlneni = .55
	dej(Hlasky, 50, -5, {"body": [[45.6, -5.4], [70, -5.8], [95, -5.6], [112, -5.2]], "n": 11}); dej(Hlasky, 33, 0, {"body": [[31.4, -3.0], [33.6, 3.0]], "n": 2}); dej(Napoveda, .4, 0, {"veta": "t22_1", "nez": "klape", "r": 1.8, "vzdy": true})
	pole(-4, -3, 10, 6, 0); pole(6, -7, 14, 14, 0); pole(20, -4, 11, 8, 0); pole(26, -7, 3, 3, 0)
	voda(36, -34, 40, 27, -.6); voda(31, -4, 5, 8, -.6); pole(36, -4, 9, 8, 0); pole(38, 4, 3, 3, 0)
	voda(45, -7, 68, 12, -.6); pole(54, -2, 7, 4, 0); pole(54, 2, 3, 3, 1); pole(106, -2, 7, 4, 0)
	pole(113, -4, 14, 8, 0); pole(127, -4, 5, 8, 3); pole(132, -4, 9, 8, 3)
	cesta([[-3, 0], [30.5, 0]], 2); cesta([[36, 0], [44.5, 0]], 2); cesta([[113, 0], [125, 0]], 2); cesta([[127, 0], [138, 0]], 2); start(-1, 0)
	# tajné místo: obrázek v zahradě 1-2 napoví, že poupě u myšáka má být žluté
	voda(24, 4, 7, 5, -.6); pole(26, 9, 3, 3, 0); po = dej(Poupe, 27.4, 3.0, {"id": "pou", "h": 1.8, "smer": [-1, 0], "delka": 6.4, "osa": "z"}); dej(Truhla, 27.5, 11.2, {}); tajne("poupe", 27.4, 10.3)
	kulisa("vetrnik", 12, -12, {"plocha": 4, "h": 1.25, "toci": "vrtule", "osa_toc": Vector3.BACK, "rychlost": .6}); _mlyn(); kulisa("mostek_kamenny", 120, -8.5, {"plocha": 3}); kulisa("lampa", 21.5, -3.5); kulisa("lampa", 114, -3.5); kulisa("sud", 7, -6.2); kulisa("sud", 8, -6.4); kulisa("sud", 18.8, -6.3)
	dej(Napoveda, 5.4, 0, {"veta": "u22_sudy", "r": 1.8}); dej(Napoveda, 22, 0, {"veta": "u22_dvere", "nez": "d1"}); dej(Napoveda, 29.4, .6, {"veta": "kalamar", "nez": "za_vodou", "r": 2.2}); dej(Napoveda, 43, 0, {"veta": "u22_vor"})
	dej(Koule, 9, -5.5, {"model": "sud", "trasa": [[9, 5.5], [9, -5.5]], "rychlost": 3.0}); dej(Koule, 13, 5.5, {"model": "sud", "trasa": [[13, -5.5], [13, 5.5]], "rychlost": 3.4}); dej(Koule, 17, -5.5, {"model": "sud", "trasa": [[17, 5.5], [17, -5.5]], "rychlost": 4.2, "od": 1})
	mys = dej(Npc, 27.5, -6.0, {"model": "mysak", "vyska": .7, "reci": ["mysak_1"], "az": "venku", "po": ["mysak_2"], "da": "pismeno", "cislo": 0, "jde": "jde_mysak", "id": "mys", "stripek": "u22"}); for x in [26.5, 28.5]: dej(Kulisa, x, -4.5, {"model": "sud", "kol": [1.0, 1.6, 1.0]})
	bm = dej(Bedna, 27.5, -4.5, {}); dej(Napoveda, 28.2, -1.4, {"veta": "u22_mysak", "nez": "venku", "r": 2.6, "vzdy": true})
	kb = dej(Kalisek, 21.8, 2.8, {"barva": "b"}); ky = dej(Kalisek, 23.6, 2.8, {"barva": "y"}); d1 = dej(Brana, 25.5, 0, {"barva": "g", "id": "d1"}); 
	for z in [[-4, -1.6], [1.6, 4]]: _zed(25.5, z[0], z[1])
	kal = dej(Kalamar, 29.8, 2.6, {"naznak": [[31, 1.2], [33.4, 1.2], [36, .4]], "metry": 7.0, "id": "kal", "ukaz": true}); dej(Kalamar, 37.2, 2.8, {"metry": 7.0, "id": "kal_zpet", "mer": .34}); dej(Srdicko, 39.5, 5.6)
	dej(Kasna, 38, -2.6, {}); dej(Predloha, 42.2, -.4, {"k": "u22"})
	v1 = dej(Plosina, 46.4, 0, {"model": "vor", "body": [[52.6, 0, 0]], "rychlost": 1.8, "jizda": true, "id": "vor"}); pa = dej(Nosit, 55.2, 3.4, {"model": "pismeno_A", "odstin": "ff7a4d"}); dej(Nosit, 56.4, 2.7, {"model": "pismeno_E", "odstin": "ff7a4d"}); dej(Stranka, 59.6, 1.2, {"kdyz": "taj"})
	vlk = dej(Slovo, 58.4, -1.3, {"slovo": "VLK", "cil": "VLAK", "id": "vlak", "zmizi": true, "model_z": "vlk", "vec": [.4, -.5, -2.3], "pis": [.2, 2.7, -2.0], "mer_z": 1.0, "rot": -45, "po": _kola, "tajne": {"E": ["VLEK", Taj.vlek.bind(self, 57.0, .3)]}}); dej(Napoveda, 57.4, 0, {"veta": "u22_vlk", "nez": "vlak", "vzdy": true})
	vla = dej(Vlak, 58.2, -3.6, {"y": 0.0, "kdyz": "vlak", "do": 107.4, "id": "jizda", "prekazky": [[70, "nahore"], [80, "dole"], [90, "nahore"], [99, "dole"]] if Game.diff < 2 else [[68, "nahore"], [74, "dole"], [80, "nahore"], [85, "nahore"], [90, "dole"], [95, "nahore"], [100, "dole"]]}); dej(Kasna, 55.0, -1.0, {}); dej(Kasna, 110.6, 1.0, {})
	gz = dej(Nacrt, 125, 0, {"barva": "b", "h": 3.0, "id": "gz"}); dej(Kalisek, 123.6, 3.0, {"barva": "b"})
	# škatulata s mlýnskými myškami
	sk = dej(Skatulata, 117.7, 0, {"id": "skat", "r": 2.45, "zona": [113.4, -4, 122, 4]})
	dej(Brana, 122.3, 0, {"kdyz": "skat"}); for z in [[-4, -1.6], [1.6, 4]]: _zed(122.3, z[0], z[1])
	nepritel("kanka", 23, 1.5); nepritel("letavka", 41, 1); nepritel("letavka", 57, .5); nepritel("kanka", 40, 5, {"od": 1}); nepritel("kalamarnik", 130, -2.4, {"od": 1}); nepritel("kanka", 133, 1.5); nepritel("tlustokanka", 135, -1, {"od": 1})
	rada_kapek(1, 0, 5, 0, 3); rada_kapek(11, 0, 11, 5, 3); rada_kapek(15, 0, 15, -5, 3); rada_kapek(27, 1.5, 32, 1.5, 4); rada_kapek(37, 0, 43, 0, 4); rada_kapek(47, 0, 52, 0, 4); kap([[125, 0, 1.4], [125, 0, 2.8]]); rada_kapek(129, 0, 135, 0, 4)
	dej(Pismeno, 54.6, 4.4, {"cislo": 1}); tr = dej(Truhla, 139.6, -2.6, {"obsah": "pismeno", "cislo": 2}); dej(Cil, 137.6, .4)
## Mlýn na knihy: vyhlídka z ostrova před vorem. Dál po cestě schnou stránky a po náhonu plují lodičky. Písmena jsou ve hře jen ta, která jdou vzít.
func _mlyn() -> void:
	vyhled(44.2, 0, 8.0, {"kam_x": 40.0, "sklon": 5.5, "odstup": 31.0, "zdvih": 4.4, "volno": 17.0, "od": 2, "dno": -4.0, "amp": .7, "luna": Vector4(.10, .16, .05, .9), "luna_barva": Color(1, .86, .5)}); dej(Dokresli, 44.2, 0, {"dosah": 7.4}); dej(MlynZKnih, 44.2, 0, {"y": -.6})
	kulisa("snura_stranek", 23.2, -5.6, {"plocha": 2.4, "h": .1, "rot": 0, "vzdy": true}, Pradlo); kulisa("snura_stranek", 118.6, 5.4, {"plocha": 2.4, "h": .1, "rot": 0}, Pradlo); kulisa("kniha_hromada", 3.4, -5.0, {"plocha": 2.0, "h": .1})
	dej(Lodicky, 45, 0, {"y": -.55, "meritko": .8, "mista": [[34.4, -2.6, .5], [34.6, 2.9, .4], [48.6, 2.8, .7], [50.6, -3.6, .8], [47.4, -4.8, .6]]})
func _zed(x: float, z0: float, z1: float) -> void: for i in maxi(1, roundi((z1 - z0) / 1.2)): dej(Kulisa, x, z0 + (i + .5) * (z1 - z0) / maxi(1, roundi((z1 - z0) / 1.2)), {"model": "sud", "kol": [.9, 1.6, (z1 - z0) / maxi(1, roundi((z1 - z0) / 1.2))]})
## Vypravěč ten vlak nikdy nechtěl, tak mu nedal kola. Nakreslí mu je děti, stejně jako kdysi.
func _kola() -> void:
	vla.kola(false); await cekej(.7); Zvuk.play("bedna_dopad", .7); cam.shake = .3; await rekni("u22_kola"); await hud.dokresli("u22", true); cam.focus = vla.global_position + Vector3(1.6, .4, 0); await cekej(.3); vla.kola(true); await cekej(1.0); await rekni("u22_vlak"); rada("u22_vlak", "jizda")
func solve(b: Bot) -> void:
	await b.go(7, 0); await _mezi(b, 0); await b.go(11, 0); await _mezi(b, 1); await b.go(15, 0)
	if Game.diff > 0: await _mezi(b, 2)
	await b.go(20.4, 0); await b.go(21.8, 0); await b.at(kb, 0, -1.1, true); await b.at(ky, 0, -1.1, true); await b.go(24, 0); await b.brush(25.5, 0); await b.flag("d1"); await b.wait(1)
	if Game.args.has("tajna"): var z := player.zas; player.zas = {"y": 1}; player.set_color("y"); await b.go(27.4, 1.3); await b.brush(27.4, 3.0); await b.flag("pou_y"); await b.wait(1.2); await b.go(27.4, 10.0); await b.until(func(): return "poupe" in nalezena(), 3.0, "tajné místo"); await b.go(27.4, 1.3); player.zas = z; player.set_color("")
	await b.go(27.4, 0); await b.pull(bm, 0, 1, 1); await b.flag("mys", 40); await b.until(func(): return not talking, 40.0); await b.go(28.7, -2.2)
	await b.go(28.6, -1); await b.go(29.8, 1.4); await b.use(29.8, 2.6); await b.go(30.5, 1.2); await b.go(33.6, 1.2, .5); await b.go(37, .4); await b.go(38, 0)
	await b.go(44.2, 0); await b.ride(v1, 55, 0); await b.go(55.6, .8); await b.jump(55.4, 2.6); await b.go(54.7, 4.0); await b.carry(pa, [[55.4, 1.2]], vlk, -.4, .9); await b.flag("vlak"); await b.until(func(): return not talking, 30.0); await b.vlak(vla); await b.go(107.4, 0); await b.go(114, 0)
	await sk.resit(b); await b.until(func(): return not talking, 20.0); await b.go(121, 0); await b.wait(1); await b.go(123.6, 1.9); await b.brush(123.6, 3.0); await b.go(123.4, 0); await b.brush(125, 0); await b.wait(.6); await b.lift(gz, 128.4, 0); await b.go(138.6, -1.4); await b.at(tr, -.4, 1.2); await b.wait(1); await b.go(136.6, .4, .8)
var _kl := 0.0
var _ki := 0
func _process(dt: float) -> void:
	super(dt); _kl -= dt
	if _kl <= 0.0 and get_flag("klape"): _kl = .5; _ki += 1; Zvuk.play("deska_dolu", .8 if _ki % 4 else 1.05, -15.0 if _ki % 4 else -11.0)      # mlýn zase klape
	if player and player.global_position.x > 36.6 and not get_flag("za_vodou"): set_flag("za_vodou", true)
	if bm and not get_flag("venku") and bm.global_position.distance_to(Vector3(27.5, 0, -4.5)) > .9 and not bm.moving: set_flag("venku", true)
## Počká, až sud odjede od cesty.
func _mezi(b: Bot, i: int) -> void:
	var q: Vec = things.filter(func(v): return v is Koule)[i]; var last := [q.global_position.z]
	await b.until(func(): var z: float = q.global_position.z; var pryc := absf(z) > absf(last[0]) and absf(z) > 1.2 and absf(z) < 3.0; last[0] = z; return pryc, 15.0, "sud")
func zk_skat() -> void: sk._rek = true
