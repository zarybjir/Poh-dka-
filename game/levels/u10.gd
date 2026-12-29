extends Level
## 1. svět: Zrušená oslava. Ježibaba má narozeniny a Vypravěč oslavu škrtl: za každé místo napsal KONEC a tím ho zastavil. Děti místo vysvobodí, vybarví a ono se rozjede (scripts/oslava/atrakce.gd).
## Jedna mapa, uprostřed prostřený stůl. Osm svíček na dort (v kódu pastelky, kvůli uloženým hrám), každá jinde a za jiný úkol, pořadí je na dětech.
## Svět se otevírá postupně a každou bránu otevře to, co se dítě právě naučilo: kosa ze slova poseká trní, vybarvená houba vynese na sráz k louce, klíč od zajíce odemkne háj, zelené schody vedou na výšinu, pod kmenem se proleze, plot k jezírku podhrabe zajíc, dárek rozbalí oranžová.
## Otevřená brána i hotová lekce se pamatují (save.les), příště už tu nejsou.
## K ježibabě stačí pět svíček (lehká čtyři). Sebraná svíčka zůstává a její místo je barevné. Až je hotové všechno, další návštěva začíná znovu.
##   A louka s kolotočem západ (zajíc, oranžová)   B limonádové jezírko jih (ostrov, fialová)    C háj z trubek a gramofonů východ (melodie, žlutá)   D perníkové městečko s vláčkem (slepá bába, hnědá)
##   E výšina s balónky a vzducholodí (sova, modrá; skála, růžová)   F pec, KOST → MOST (červená)   T hora dárků (zelená)   G sever: stojan, ježibaba a dort o třech patrech: setmění, Velká kaňka, svíčky, ohňostroj
const BRANY := ["kosa", "houba", "zamek", "schody", "br_zkratka", "hrab3", "trni"]
const UKOLY := {"oranzova": [-23, -2, ["zajic"]], "fialova": [1, 18, ["hrab3"]], "zluta": [23, -2, ["mel"]], "hneda": [22, 16, ["bab"]], "modra": [22, -20, ["schody", "had"]], "ruzova": [29, -22, ["schody"]], "cervena": [-22, -22, ["most"]], "zelena": [-15, 14, ["trni"]]}
## Kus světa, který svíčka natrvalo vybarví: [x, z, poloměr].
const KRAJ := {"oranzova": [-23, -1, 13.0], "fialova": [1, 19, 13.0], "zluta": [24, -1, 13.0], "hneda": [23, 18, 13.0], "modra": [21, -19, 11.0], "ruzova": [30, -23, 10.0], "cervena": [-17, -22, 15.0], "zelena": [-16, 17, 13.0]}
## Každé místo má vlastní zem (shaders/oslava.gdshaderinc): střed x, z, poloměr, druh.
const ZONY := [Vector4(0, 0, 10, 1), Vector4(-26, 0, 10.5, 2), Vector4(23, -2, 9, 3), Vector4(2, 18, 10, 4), Vector4(22, 17, 9, 5), Vector4(25, -20, 9, 6), Vector4(-17, 21, 8, 7), Vector4(-17, -21, 11, 8), Vector4(-16, 10.5, 4.5, 9), Vector4(20, -46, 27, 10)]
## Čím je které místo porostlé: [daleko, blízko, na zemi]. Pořadí podle druhu země.
const POROST := {1: [[["lzice_strom", 3], ["vidlicka_strom", 2], ["hrnek_dum", 1]], [["lzice_strom", 1], ["lizatko", 1]], [["pusinky", 3], ["konfety", 2]]], 2: [[["lizatko", 4], ["lizatko_2", 3], ["vlajky", 2]], [["lizatko", 2], ["balonek", 2]], [["trs_kytky", 3], ["konfety", 4]]],
	3: [[["trubka_strom", 5], ["houba_velka", 1]], [["trubka_strom", 2]], [["knofliky", 3], ["trs_jetel", 2]]], 4: [[["brcko", 4], ["lizatko_2", 1]], [["brcko", 2], ["pusinky", 2]], [["pusinky", 4], ["konfety", 1]]], 5: [[["stromek_pernik", 5], ["hulky", 2]], [["stromek_pernik", 1], ["hulky", 2]], [["cukr", 1], ["pusinky", 2], ["konfety", 2], ["pusinky", 2]]],
	6: [[["balonky", 2], ["vata", 3]], [["balonek", 4]], [["trs_kytky", 2], ["konfety", 3]]], 7: [[["darecky", 4], ["hulky", 1]], [["darecek", 4]], [["konfety", 5], ["darecek", 1]]], 8: [[["varecka", 4], ["mouka", 2]], [["mouka", 2], ["varecka", 1]], [["cukr", 1], ["pusinky", 2], ["konfety", 2]]], 9: [[["psanicko", 2], ["lizatko", 2]], [["psanicko", 2]], [["konfety", 5], ["trs_kytky", 2]]], 10: [[["tresen_velka", 2], ["krem", 3], ["jahoda", 1]], [["krem", 3], ["jahoda", 2]], [["pusinky", 1], ["konfety", 4]]]}
var bed: Vec; var kob: Vec; var gj1: Vec; var gj2: Vec; var gj3: Vec; var sch: Vec; var dar: Vec; var mrkev: Vec; var zajic: Vec; var kr: Vec; var gr: Vec; var mel: Vec; var kb: Klubka; var s2: Vec; var sb: SlepaBaba; var kost: Vec; var pm: Vec; var ros: Vec; var pk: Vec; var jb: Vec; var jz: Vec; var boss_: Boss; var _po := false; var _tma := false; var _ohen := false; var ptaci: Hejno; var obzor_: Node3D; var po: Vec; var stu: Vec; var st: Vec; var pl_: Vec; var hb: Vec
var uvod := false              # první návštěva: na pasece Jiskra ukáže, o co jde
var znovu := false             # les už byl jednou celý hotový
func ma(k: String) -> bool: return Barvicka.mam(k)
## Uložené brány a lekce. Kdo les hrál ještě před výukou, má otevřeno všude.
func _nacti() -> void:
	var o: Array = Game.save.les; if Game.args.has("cast") or o.is_empty() and (Barvicka.kolik() > 0 or Game.save.hotovo.has("u13")): o = BRANY.duplicate(); for k in ["chuze", "pismeno", "dones", "skok", "kanka", "barva", "houba", "houba2", "tlac", "vylez", "vys", "rada", "paleta", "paleta2", "schody", "drep", "posli"]: o.append("l_" + k)
	Game.save.les = o; for k in o: set_flag(k, true)
	if get_flag("kosa"): set_flag("posekano", true)
	priznak.connect(func(k: String): if get_flag(k) and (k in BRANY or k.begins_with("l_")) and not k in Game.save.les: Game.save.les.append(k); if not Game.test: Game.store())
func build() -> void:
	title = "Zrušená oslava"; volno = true; otevreny = true
	if Game.args.has("pastelky"): Game.save.pastelky = Barvicka.BARVY.keys().slice(0, int(Game.args.pastelky)); Game.save.hotovo["u13"] = {}; Game.save.stripky = ["u11", "u12", "u13"]
	if Game.save.hotovo.has("u13") and Barvicka.kolik() >= 8: Game.save.pastelky = []; znovu = true
	styl.zony = ZONY; styl.zony_porost = POROST; styl.hustota = .38; _nacti(); kruh(0, 0, 11, 0); pole(-22, 9, 9, 5, 0); pole(-13, 9, 2, 3, 0); voda(-11, 9, 2, 3); pole(-9, 7, 4, 5, 0)
	_paseka(); _louka(); _jezirko(); _haj(); _pernicek(); _vysina(); _most(); _trni(); _sever(); _zahrada(); _vyuka(); _oslava()
	start(-19.6, 10.4)
	uvod = Barvicka.kolik() == 0 and not Game.save.hotovo.has("u13")
	dej(Utikac, -9, -1.5, {"mista": [[-9, -1.5], [16.6, 3.8], [9.6, -16.4], [-18.6, -13.6], [23.6, 9.4], [-7.6, 8.4]]})
	dej(Pismeno, -7, 10.6, {"cislo": 0, "k": "u11"}); rada_kapek(-17.4, 10.5, -7.6, 10.5, 7)
func _pa(k: String, x: float, z: float, kdyz := "") -> Vec: return dej(Barvicka, x, z, {"k": k, "id": "pa_" + k, "kdyz": kdyz})
## Místa hostů u prostřeného stolu: x, z, na kterou stranu se dívají (1 = od kamery ke stolu, -1 = zpoza stolu na nás).
const HOSTE := [[2.6, -3.8, 1], [4.0, -2.5, 1], [5.3, -7.2, -1], [3.9, -8.5, -1], [1.3, -5.2, 1], [6.6, -5.9, -1], [5.3, -1.2, 1], [7.8, -4.6, -1]]
## Paseka: prostřený stůl, u kterého se scházejí vysvobození hosté, tři základní barvy a kašna.
func _paseka() -> void:
	cesta([[-21, 10.5], [-6, 10.5], [0, 2], [0, -9]], 2); cesta([[0, 2], [6, -.5], [14, -.5]], 2); cesta([[0, 2], [-6, -.5], [-14, -.5]], 2); cesta([[0, 2], [.5, 9], [.5, 14]], 2); cesta([[0, 2], [6, 9.5], [11, 9.5]], 2)
	var i := 0
	for k in ["zajic", "sova", "zaba", "mysak", "permonik", "snehulak", "jezek", "princezna"]: var o: Array = HOSTE[i]; dej(Tabornik, o[0], o[1], {"kdo": k, "ohen": [o[0] + o[2], o[1] - o[2]]}); i += 1
	dej(Kalisek, -7.4, -5.2, {"barva": "r"}); dej(Kalisek, -5.9, -6.9, {"barva": "y"}); dej(Kalisek, -4.1, -8.2, {"barva": "b"}); dej(Kasna, -3.4, 5.6)
	nepritel("kanka", -3.6, .8, {"id": "k1"} if not get_flag("l_kanka") else {})
	kulisa("cedule", 8.6, 2.6, {"rot": -45}); kulisa("lampa", -2.6, -9.4); kulisa("lampa", 5.6, 6.2)
	kap([[8, -2], [8, 0], [8, 2], [-8, 2], [-8, -2], [3, 8], [-1, 8], [.6, -8], [5.5, 1]])
## A. Zajíc a mrkev na skále. Skála je dva metry vysoká: k ní se přitlačí bedna a z ní se vyskočí nahoru.
func _louka() -> void:
	kruh(-30.2, -.6, 5.4, 0); kruh(-23, 0, 8.5, 0); pole(-15, -2, 1, 3, .75); pole(-14, -2, 1, 3, 1.5); pole(-13, -2, 2, 3, 2.25); pole(-28, -12, 7, 5, 2); cesta([[-14, -.5], [-21, 0], [-20, 5]], 2); hb = dej(Nacrt, -9.6, -.5, {"barva": "r", "id": "houba", "v": 12.2, "ukaz": true}); bed = dej(Bedna, -23.5, -3.5); nepritel("kanka", -19.4, 4.2)
	if not ma("oranzova"):
		mrkev = dej(Nosit, -26.4, -10, {"model": "mrkev"}); zajic = dej(Npc, -20.4, -2.8, {"model": "zajic", "vyska": .9, "chce": "mrkev", "reci": ["zajic_1", "zajic_2"], "prines": _mrkev, "nitky": 3, "dokresli": "u11", "dil": ["dar_kapsa"], "pozdeji": ["dar_mrkev"], "po_kresbe": _do_kapsy, "po": ["les_zajic"], "da": "klic" if not get_flag("zamek") else "", "jde": "jde_zajic", "id": "zajic", "stripek": "u11"})
		dej(Napoveda, -25, -5.2, {"veta": "osl_mrkev", "nez": "zajic", "kdyz": "l_vylez", "r": 3.0}); dej(Predloha, -19.0, 2.6, {"k": "u11"}); dej(Napoveda, -21, 0, {"veta": "u11_zajic", "nez": "zajic", "r": 3.2})
	else: set_flag("zajic", true)
	_pa("oranzova", -20.8, 1.6, "zajic"); kap([[-27, -8.4], [-25.4, -8.4], [-23.8, -8.4], [-22.4, -9.4]]); dej(Truhla, -22.2, -10.6, {"od": 0}); dej(Kasna, -17.6, 3.6)
	dej(Misto, -27.6, 5.2, {"kdo": "zajic", "id": "hrab2", "kdyz": "schody", "po": _nory}); dej(Nora, -27.6, 5.2, {"kdyz": "hrab2", "kam": [26.8, -15.8]})
func _nory() -> void: jiskra_say("les_nora", true)
## B. Ostrov v jezírku z limonády. Doveze na něj vybarvená kobliha nebo žába.
func _jezirko() -> void:
	pole(-1, 11, 3, 1, 0); pole(-4, 12, 11, 3, 0); voda(-9, 15, 20, 12); kruh(1, 22, 3, 0); pole(7, 16, 2, 2, 0); dej(Pismeno, 8, 17, {"cislo": 1, "k": "u11"}); kob = dej(Nacrt, 1, 14.3, {"barva": "p", "id": "kobliha", "ukaz": true, "vuz": "kobliha", "y": 0.0, "body": [[1, .02, 18.0]], "rychlost": 1.5, "cekani": 2.4})
	_pa("fialova", 1, 22.6); dej(Most, 1, 15, {"y": 0.0, "osa": "z", "delka": 4.0, "kdyz": "pa_fialova"}); dej(Kalisek, -2.9, 12.6, {"barva": "p"}); nepritel("kanka", 4, 13.6)
	dej(Misto, -.8, 14.0, {"kdo": "zaba", "id": "preves", "hotovo": "pa_fialova|kobliha", "po": func(): prenes(Vector3(1, 0, 20.6))}); dej(Napoveda, 1.6, 13.0, {"veta": "osl_ostrov", "nez": "kobliha|pa_fialova", "r": 2.6}); kap([[-.6, 21], [2.6, 21], [-.6, 23.4], [2.6, 23.4]])
	kulisa("lavicka", -3.2, 13.6)
## C. Houbový háj: hudební houby, náčrt houby na římsu, dveře nakreslené na skále a kameny, které ukáže jen světlo.
func _haj() -> void:
	pole(10, -2, 5, 3, 0); pole(15, -8, 15, 14, 1); pole(26, -10, 4, 2, 3.9); pole(27, 3, 3, 3, 3.4); pole(22, 3, 3, 1, .5); pole(22, 4, 3, 5, 0); cesta([[14, -.5], [24, -1], [23.5, 8], [21, 11]], 2)
	mel = dej(Melodie, 23.6, -6.2, {"skupina": "s", "id": "mel", "model": "notovy_stojan", "tony": [[0, 2, 4], [0, 2, 4, 2], [4, 2, 0, 3, 1, 4]]}); if ma("zluta"): set_flag("mel", true)
	for i in 5: if i % 2 == 0 or Game.diff == 2: dej(Zvonek, 20.6 + i * 1.4, -2.8 + (.6 if i % 2 else 0.0), {"ton": i, "skupina": "s"})
	dej(Napoveda, 22, -.4, {"veta": "u12_melodie", "nez": "mel", "r": 2.6}); _pa("zluta", 25.8, -4.4, "mel")
	dej(Kalisek, 16.4, -6.6, {"barva": "r"}); dej(Kalisek, 18.7, -5.9, {"barva": "b"}); dej(Kalisek, 18.4, -2.3, {"barva": "y"}); st = dej(Nacrt, 21.4, -4.4, {"barva": "g", "id": "schody", "h": 2.0, "smer": [0, -1], "ukaz": true}); dej(Tunel, 23.5, 7.0, {"delka": 2.0, "sirka": 3.0, "osa": "z"}); gr = dej(Nacrt, 25.2, 4.4, {"barva": "r", "id": "n1", "v": 12.2}); dej(Pismeno, 28.6, 4.6, {"cislo": 0, "k": "u12", "y": 3.4}); dej(Napoveda, 24.4, 2.2, {"veta": "u12_houba", "nez": "n1", "r": 2.0})
	dej(KresbaDvere, 28, -7.9, {"id": "dvere", "kam": [48, -7.6]}); dej(Napoveda, 27.6, -5.6, {"veta": "u12_dvere", "nez": "dvere", "r": 1.8})
	pole(44, -10, 8, 5, 0); pole(44, -12, 8, 2, 3); dej(KresbaDvere, 48, -9.9, {"par": "dvere", "barva": "r", "kam": [28, -6.4]}); dej(Stopa, 45.6, -9.9, {"y": 1.45, "ikony": ["zaba", "poupe", "barva:g"], "id": "stopa1"}); dej(Truhla, 50.6, -8.6, {"obsah": "pismeno", "cislo": 1, "k": "u12"}); tajne("skrys", 48, -7.6, 3.0); kap([[46.4, -6.4], [48, -6], [49.6, -6.4]])
	dej(Kalisek, 28.9, -.8, {"barva": "y"}); dira(30, -6, 8, 6); for i in 3: dej(Skryta, 31.3 + i * 2.5, -2.6, {"y": 1.0})
	pole(38, -5, 4, 4, 1); dej(Truhla, 40.4, -3, {}); tajne("tma", 40, -3); dej(Napoveda, 28.4, -2.6, {"veta": "osl_tma", "r": 1.6}); dej(Stranka, 39.4, -1.8, {"k": "u12"})
	nepritel("kanka", 18, 3); kulisa("houba_velka", 20, -11, {"plocha": 1.5, "meritko": 1.3}); rada_kapek(16, 0, 22, -1, 5); dej(Srdicko, 16.4, -2.8, {"od": 0})
## D. Perníček a slepá bába.
func _pernicek() -> void:
	pole(7, 8, 5, 3, 0); pole(12, 8, 13, 4, 0); pole(16, 12, 14, 10, 0); cesta([[11, 9.5], [22, 10.5], [23, 16]], 2)
	for q in [[19, 14.4], [19.4, 18.4], [24.4, 18.6], [24.2, 14.4], [27.8, 15.6]]: _keep_r.append([Vector2(q[0], q[1]), 2.6])
	if not ma("hneda"):
		var c := [[13.4, 3.4, [15.2, 3.6]], [18.4, 3.2, [19.8, 1.6]], [21.9, -3.3, [22.2, -.8]]] if Game.diff == 0 else [[13.2, 3.4, [15.0, 3.6]], [17.6, 3.4, [17.6, 1.4]], [17.6, -3.4, [19.2, -3.6]], [21.9, -3.3, [22.2, -.8]]]
		sb = dej(SlepaBaba, 23, 17, {"id": "bab", "zona": [16, 12, 30.4, 22], "start": [18.8, 13.8], "domu": [28.0, 13.6], "kaluze": [[21.4, 12, 22.8, 18.2]] if Game.diff == 0 else [[21.0, 12, 22.4, 18.4], [24.9, 15.4, 26.3, 22]], "cesta": c.map(func(q): return [q[0] + 6, q[1] + 17, [q[2][0] + 6, q[2][1] + 17]])})
	else: set_flag("bab", true)
	_pa("hneda", 26.6, 15.4, "bab"); dej(Kasna, 14.0, 11.0); rada_kapek(11, 8.6, 19, 10.4, 5); dej(Srdicko, 28.6, 20.6)
## E. Výšina: sova s klubky, vysoká skála a zkratka z cesty na sever, na kterou je potřeba modrá kaňka.
func _vysina() -> void:
	pole(20, -12, 5, 4, 3.0); pole(20, -15, 5, 3, 2.0); pole(17, -26, 12, 11, 2.5); pole(29, -26, 5, 6, 5.5); cesta([[22.5, -8], [22.5, -16]], 2); dej(Kalisek, 28.3, -19.4, {"barva": "b"}); gj1 = dej(Nacrt, 28.1, -23.4, {"barva": "b", "id": "gj1", "h": 3.0, "ukaz": true})
	if not ma("modra"):
		s2 = dej(Npc, 24, -23.4 if Game.diff == 0 else -22.4, {"model": "sova", "vyska": .9, "reci": ["sova_u12"], "zada": "had_nitka", "hra": "klub", "dokresli": "u12", "dil": ["dar_bryle"], "vidi": ["sova_vidi"], "po": ["sova_ano"], "jde": "jde_sova", "id": "had", "stripek": "u12"}); dej(Predloha, 21.2, -20.0, {"k": "u12"}); _klubka(); dej(Napoveda, 22, -18, {"veta": "u12_hadanka", "nez": "had", "r": 2.6})
	else: set_flag("had", true)
	dej(Nora, 27.8, -16.6, {"kdyz": "hrab2", "kam": [-28.2, 6.0]}); _pa("modra", 25.4, -17.4, "had"); var rz := _pa("ruzova", 31.4, -23.0); dej(Misto, 27.8, -22.2, {"kdo": "sova", "id": "prines", "cil": rz, "hotovo": "pa_ruzova|gj1"}); dej(Napoveda, 27.4, -20.6, {"veta": "osl_vyska", "nez": "gj1|pa_ruzova", "kdyz": "had", "r": 2.2})
	tajne("skala", 31.4, -23, 2.4); kap([[30.4, -21.4, 5.5], [32.6, -21.4, 5.5], [32.6, -24.6, 5.5], [30.4, -24.6, 5.5]])
## F. KOST → MOST. Na druhou stranu propasti se dá i z cesty na sever, přes dvoumetrový schod.
func _most() -> void:
	pole(-20, -15, 4, 9, 0); pole(-24, -15, 4, 3, 0); pole(-28, -28, 8, 13, .5); dira(-20, -28, 6, 8); pole(-14, -28, 8, 11, .5); pole(-8, -20, 2, 3, 1.25); pole(-6, -20, 4, 3, 2.0); cesta([[-19, -5], [-18, -13], [-22, -14], [-23, -24], [-20, -24]], 2); cesta([[-14, -24], [-10, -22], [-9, -18]], 2)
	pm = dej(Nosit, -21.4, -20.8, {"model": "pismeno_M", "odstin": "ff7a4d"}); dej(Nosit, -26.4, -26.8, {"model": "pismeno_H", "odstin": "ff7a4d"}); dej(Nosit, -26.6, -21.0, {"model": "pismeno_T", "odstin": "ff7a4d"}); dej(Stranka, -24.0, -26.4, {"kdyz": "taj", "k": "u11"})
	kost = dej(Slovo, -21.6, -24.6, {"slovo": "KOST", "cil": "MOST", "id": "most", "model_z": "kost_velka", "model_do": "mostek_kamenny", "vec": [4.6, 0, .6], "vec_z": [4.6, -2.0, 1.2], "mer": Vector3(1.36, .6, 1.2), "mer_z": 1.0, "pis": [2.6, 1.9, -2.0], "kol_do": Slovo.oblouk(Vector3(1.36, .6, 1.2), Vector3(4.6, 0, .6)), "po": func(): await rekni("u11_kost2"), "tajne": {"H": ["HOST", Taj.host.bind(self, -24.0, -21.6)], "T": ["TOST", Taj.tost.bind(self, -23.8, -21.6)]}})
	dej(Napoveda, -23, -22.6, {"veta": "u11_kost", "nez": "most|pa_cervena", "r": 3.0}); _pa("cervena", -10, -25); nepritel("kanka", -11, -21); nepritel("pichlous", -25, -18.4, {"od": 2, "trasa": [[-27, -18.4], [-22, -18.4]]}); dej(Kasna, -21.4, -16.0)
	dej(Misto, -26.4, -16.6, {"kdo": "mysak", "id": "skvira", "po": func(): _dar(-26.4, -16.6, {"obsah": "pismeno", "cislo": 2, "k": "u12"})}); dej(Misto, -12.6, -18.4, {"kdo": "permonik", "id": "rozbij", "po": func(): _dar(-12.6, -18.4, {"obsah": "pismeno", "cislo": 1, "k": "u13"})})
	rada_kapek(-18, -7, -18, -13, 4); rada_kapek(-12, -26.4, -8, -26.4, 3); kap([[-4, -18.5, 2.0], [-7, -18.5, 1.25]])
## Věc, kterou postava našla. Příště už je tu rovnou.
func _dar(x: float, z: float, q: Dictionary) -> void: var v := pridej(Truhla, x, z, q); v.pop(1.4); burst(v.global_position + Vector3.UP * .5, Color(1, .9, .5), 24, "hvezda")
## T. Hora dárků: přes cestu stojí obří dárek, oranžová barva ho rozbalí. Se zajícem se dá podlézt norou.
func _trni() -> void:
	pole(-16, 14, 3, 2, 0); pole(-22, 16, 11, 10, 0); cesta([[-14.5, 11], [-14.5, 20], [-17, 22]], 2)
	if not ma("zelena"):
		dar = dej(Darek, -14.5, 15.2, {"id": "trni", "barva": "o"}) if not get_flag("trni") else null; dej(Napoveda, -15, 12.0, {"veta": "osl_darek", "kdyz": "zajic", "nez": "trni|pa_zelena", "r": 2.4})
	ros = dej(Slovo, -20.2, 11.6, {"slovo": "ROSA", "cil": "KOSA", "id": "kosa", "model_z": "rosa", "model_do": "kosa", "vec": [0, 0, 0], "pis": [0, 2.3, 0], "kol_z": [[1.2, .8, .9, 0, .4, 0]], "po": _kosa, "znovu": true, "tajne": {"B": ["BOSA", Taj.bosa.bind(self)], "V": ["VOSA", Taj.vosa.bind(self)]}}); pk = dej(Nosit, -14.6, 12.2, {"model": "pismeno_K", "odstin": "ff7a4d"}); dej(Nosit, -6.4, 7.8, {"model": "pismeno_B", "odstin": "ff7a4d"}); dej(Nosit, -13.0, 24.6, {"model": "pismeno_V", "odstin": "ff7a4d"})
	dej(Kalisek, -17.2, 13.3, {"barva": "o"}); _pa("zelena", -18, 21); dej(Truhla, -20.6, 17.6, {"obsah": "pismeno", "cislo": 2, "k": "u11"}); nepritel("kanka", -15, 20); nepritel("letavka", -19, 24, {"od": 1}); kap([[-14.4, 18], [-16, 23.6], [-13, 21], [-20.4, 21]])
	dej(Misto, -21.2, 9.8, {"kdo": "zajic", "id": "hrab1", "kdyz": "hrab3", "po": _nory}); dej(Nora, -21.2, 9.8, {"kdyz": "hrab1", "kam": [-20.8, 24.6]}); dej(Nora, -20.0, 23.6, {"kdyz": "hrab1", "kam": [-20.0, 10.4]})
## G. Sever: stojan na svíčky, brána, dvorek ježibaby a narozeninový dort o třech patrech. Nahoře čeká Velká kaňka.
const D1 := Vector3(27, 2.5, -49); const D2 := Vector3(29.5, 5.0, -51.5); const D3 := Vector3(32, 7.5, -54); const R1 := 18.0; const R2 := 13.5; const R3 := 9.2
func _sever() -> void:
	pole(-2, -14, 4, 5, 0); pole(-2, -20, 8, 6, 0); pole(6, -19, 11, 4, 0); pole(-1, -33, 3, 13, 0); pole(-5, -46, 11, 13, 0)
	cesta([[0, -9], [.5, -19], [.5, -33], [0, -41.5], [6, -41.5]], 2); cesta([[1, -17], [16, -17]], 2)
	dej(Stojan, 3.9, -17.6, {"id": "dost"}); dej(Brana, .5, -20.5, {"kdyz": "dost", "osa": "z"}); dej(Napoveda, 1.6, -16.4, {"veta": "osl_brana", "nez": "dost", "r": 2.6}); dej(Kasna, -1.0, -15.4)
	gj2 = dej(Nacrt, -1.3, -18.5, {"barva": "b", "id": "gj2", "h": 2.0, "ukaz": true}); dej(Kalisek, 5.0, -15.0, {"barva": "b"}); gj3 = dej(Nacrt, 15.9, -17.0, {"barva": "b", "id": "gj3", "h": 2.5, "ukaz": true}); dej(Kalisek, 12.4, -18.2, {"barva": "b"}); dej(Pismeno, 14.0, -15.8, {"cislo": 0, "k": "u13"}); rada_kapek(7, -17, 13, -17, 5); nepritel("kanka", 1, -26); nepritel("letavka", 0, -30, {"od": 1}); rada_kapek(.5, -22, .5, -32, 6)
	kulisa("chaloupka_kniha", -.6, -50.4, {"plocha": 7.0, "h": .25}, Rozkladacka); kulisa("lampa", -3, -44.5); kulisa("lampa", 4.6, -44.5); kulisa("lavicka", -3.8, -42, {"rot": 90})
	jb = dej(Npc, -.4, -44, {"model": "jezibaba", "vyska": 1.3, "reci": ["jezibaba_1", "osl_jezi"], "samo": true, "id": "jezi", "rot": 0}); dej(Napoveda, 4.6, -41.5, {"veta": "u13_brana", "nez": "jezi"}); dej(Kasna, 3.8, -38.8, {"dosah": 3.9}); dej(Predloha, -.2, -37.2, {"k": "u13"}); dej(Srdicko, 4.6, -34.2)
	dej(Truhla, -3.4, -35, {"obsah": "pismeno", "cislo": 2, "k": "u13"}); rada_kapek(1, -41.5, 5, -41.5, 3); _dort()
## Dort: spodní patro s válečky a otáčivým talířem, prostřední se zelenými schody, nahoře osm svíček.
func _dort() -> void:
	kruh(D1.x, D1.z, R1, D1.y); kruh(D2.x, D2.z, R2, D2.y); kruh(D3.x, D3.z, R3, D3.y); pole(6, -43, 1, 3, 0); pole(7, -43, 2, 3, .65); pole(9, -43, 2, 3, 1.3); pole(11, -43, 2, 3, 1.9); dej(Brana, 6.5, -41.5, {"kdyz": "jezi"})
	# spodní patro: válečky, čokoládový příkop s talířem a schody z oplatky
	dej(Valecek, 13.6, -42.6, {"body": [[17.4, -37.4]], "od": 0}); dira(19 if Game.diff == 0 else 18, -43, 5 if Game.diff == 0 else 7, 13); dej(Atrakce, 21.5, -36.6, {"druh": "gramodeska", "kdyz": "jezi", "tich": true}); dej(Valecek, 26.4, -33.6, {"body": [[30.6, -35.2]], "od": 1, "faze": .5}); pole(33, -40, 2, 3, 3.75)
	dej(Kasna, 14.6, -45.0, {"dosah": 3.0}); rada_kapek(13, -41, 17.4, -37.6, 4); kap([[25.4, -36, 2.5], [28, -36, 2.5], [31, -36, 2.5]]); dej(Srdicko, 26.0, -38.2)
	# prostřední patro: stoly hostů a schody nahoru
	dej(Kalisek, 26.6, -43.4, {"barva": "y"}); dej(Kalisek, 24.4, -45.2, {"barva": "b"}); sch = dej(Nacrt, 18.3, -53.5, {"barva": "g", "id": "sch", "h": 2.5, "smer": [1, 0], "ukaz": true}); dej(Kasna, 20.8, -48.4, {"dosah": 3.0}); dej(Napoveda, 21.0, -51.0, {"veta": "osl_schody", "nez": "sch", "r": 2.4}); nepritel("kanka", 28, -41.4); nepritel("kanka", 20, -46.4, {"od": 2}); kap([[31, -41, 5.0], [28, -42.4, 5.0], [22.4, -47, 5.0], [19.4, -50.6, 5.0]])
	# vršek
	dej(Napoveda, 24.8, -53.6, {"veta": "u13_boss", "r": 2.2, "nez": "boss", "vzdy": true}); boss_ = BossKanka.new(); boss_.L = self; boss_.p = {"r": 7.9}; boss_.position = Vector3(D3.x + 1.0, D3.y, D3.z); enemies.append(boss_); dej(Srdicko, 26.6, -58.4); dej(Srdicko, 32.0, -46.8)
	var i := 0
	for k: String in Barvicka.BARVY: var a := deg_to_rad(-168.0 + i * 35.0); dej(SvickaNaDort, D3.x + cos(a) * 8.3, D3.z + sin(a) * 8.3, {"k": k, "kdyz": "volna"}); i += 1
	dej(Cil, 32, -51.0, {"kdyz": "ohnostroj"})
## Zahrada za Perníčkovou loukou: cesta k ní se objeví, až děti naplní studánku. Každá barva poupěte vede jinam.
func _zahrada() -> void:
	stu = dej(Studanka, -6.6, 3.0, {"id": "studna"}); dej(Napoveda, -5.4, 2.0, {"veta": "studna_1", "nez": "studna", "r": 1.8})
	dira(21, 22, 4, 3); dira(19, 31, 8, 4); dira(15, 29, 4, 6); pole(19, 25, 8, 6, 0); dej(Most, 23, 22, {"y": 0.0, "osa": "z", "delka": 3.0, "kdyz": "studna"}); tajne("zahrada", 23, 26.5, 2.4)
	po = dej(Poupe, 23, 27.5, {"id": "pou", "v": 14.6, "h": 2.4, "delka": 8.0, "osa": "z", "smer": [-1, 0], "body": [[23, 1.0, 31.6], [15.6, 1.4, 31.6]], "rychlost": 2.1, "cekani": 1.8})
	pole(25, 25, 2, 2, 4.2); pole(25, 27, 2, 2, 2.4); pole(17, 26, 2, 3, 2.4); pole(22, 35, 3, 3, 0); pole(12, 30, 3, 3, 1.4); dej(Truhla, 26.2, 25.8, {}); dej(Truhla, 23.5, 36.8, {}); dej(Stranka, 13.2, 31.2, {"k": "u13"}); kap([[17.7, 26.6], [17.7, 27.4], [17.7, 28.2], [26.2, 28.2], [25.6, 27.6]])
	tajne("vez", 26, 26); tajne("ostrov", 23.5, 36.4); tajne("oblak", 13.5, 31.5); dej(Napoveda, 23, 25.6, {"veta": "poupe_1", "r": 1.8, "nez": "pou_r|pou_b|pou_y|pou_g|pou_o|pou_p"}); dej(Kalisek, 20, 26, {"barva": "g"}); dej(Kalisek, 20, 29.6, {"barva": "r"})
	dej(Stopa, 24.94, 28.1, {"y": 1.4, "natoc": -90, "svetlo": true, "ikony": ["mysak", "poupe", "barva:y"], "id": "stopa2"})
## Výuka: brány a lekce. Každá lekce skončí tím, že to dítě samo udělá.
func lek(k: String, kde: Array, kdyz: String, p: Dictionary) -> void: if not get_flag("l_" + k): p.merge({"id": "l_" + k, "kde": kde, "kdyz": kdyz, "veta": p.get("veta", "les_" + k)}); dej(Lekce, kde[0], kde[1], p)
func brana(k: String, x: float, z: float, p := {}) -> void: if not get_flag(k): p.id = k; dej(Brana, x, z, p)
func vse(f: Callable) -> bool: return hraci.any(func(h): return not h.dead and f.call(h))
func ma_b(c: String) -> bool: return vse(func(h): return h.ma(c))
func naskale() -> bool: return get_flag("zajic") or vse(func(h): return h.global_position.z < -7.0 and h.global_position.z > -12.2 and h.global_position.x < -20.8 and h.global_position.y > 1.5)
func _vyuka() -> void:
	if not get_flag("kosa"): pl_ = dej(Brana, -12.4, 10.5, {"druh": "trny", "kdyz": "posekano", "id": "plot"})
	brana("zamek", 12.6, -.5, {"klic": true}); brana("br_zkratka", 10.5, 9.5, {"kdyz": "zkratka"})
	if not get_flag("hrab3"): dej(Brana, .5, 11.5, {"kdyz": "hrab3", "id": "plot2", "osa": "z"}); dej(Misto, -.9, 9.7, {"kdo": "zajic", "id": "hrab3", "sam": true})
	if not get_flag("zamek"): dej(Napoveda, 11.0, -.5, {"veta": "les_zamek", "kdyz": "!zajic", "nez": "zamek", "r": 1.8})
	if not get_flag("l_posli"): set_flag("_r_misto_posli", true)
	if not get_flag("l_paleta2"): for k in ["paleta_2", "paleta_spolu"]: set_flag("_r_" + k, true)
	# palouk: chůze, písmeno, kosa
	lek("chuze", [-19, 11, 5], "", {"akce": ["chuze"], "tx": "jít", "je": func(): return vse(func(h): return h.global_position.distance_to(start_p) > 3.0), "kroky": [["jdi", -18.6, 12.2], ["jdi", -15.8, 12.2]]})
	lek("pismeno", [-17, 11, 7], "l_chuze", {"akce": ["pouzit"], "tx": "zvednout písmeno", "je": func(): return get_flag("kosa") or vse(func(h): return h.held == pk), "kroky": [["jdi", -17.6, 11.8], ["jdi", -15.6, 11.8], ["vezmi", "pismeno_K"], ["cekej", .5]]})
	lek("dones", [-17, 11, 7], "l_pismeno", {"akce": ["pouzit"], "tx": "dát ke slovu", "je": func(): return get_flag("kosa"), "kroky": [["jdi", -16.6, 12.6], ["vezmi", "pismeno_K"], ["jdi", -18.9, 12.6], ["poloz"], ["cekej", .4]]})
	lek("skok", [-12.6, 10.5, 3.6], "posekano", {"akce": ["skok"], "tx": "skočit", "je": func(): return vse(func(h): return h.global_position.x > -9.0 and h.is_on_floor()), "kroky": [["jdi", -13.0, 10.0], ["jdi", -11.5, 10.0], ["skok", -8.3, 10.0, 1.2], ["jdi", -7.4, 10.0]]})
	# paseka: kaňka, barva, houba k louce
	lek("kanka", [0, 0, 12], "predstaveno", {"akce": ["stetec"], "tx": "mávnout štětcem", "je": func(): return get_flag("k1") or get_flag("houba"), "kroky": [["jdi", -5.6, 2.2], ["jdi", -4.6, 1.4], ["mavni"], ["mavni"]]})
	lek("barva", [-2, -1, 10], "l_kanka", {"akce": ["stetec"], "tx": "namočit štětec", "je": func(): return get_flag("houba") or ma_b("r"), "kroky": [["jdi", -4.8, -3.2], ["jdi", -6.5, -4.6], ["mavni"], ["cekej", .4]]})
	lek("houba", [-6, -1, 9], "l_barva", {"akce": ["stetec"], "tx": "vybarvit houbu", "je": func(): return get_flag("houba"), "kroky": [["jdi", -6.4, -1.2], ["jdi", -8.4, -.8], ["mavni"], ["cekej", .4]]})
	lek("houba2", [-6, -1, 9], "l_houba", {"akce": ["skok"], "tx": "skočit na houbu", "je": func(): return get_flag("zajic") or vse(func(h): return h.global_position.x < -10.8 and h.global_position.z < 3.0 and h.global_position.y > .6), "kroky": [["jdi", -7.2, -.5], ["jdi", -8.2, -.5], ["skok", -9.6, -.5, 1.3], ["skok", -12.4, -.5, 2.0]]})
	# louka: bedna ke skále
	if not ma("oranzova"):
		lek("tlac", [-24, -2, 9], "mluvil", {"veta": "osl_tlac", "akce": ["chuze"], "tx": "tlačit bednu", "je": func(): return naskale() or bed.global_position.z < -6.0, "kroky": [["jdi", -22.4, -1.6], ["jdi", -23.5, -2.4], ["jdi", -23.5, -5.4], ["cekej", .4]]})
		lek("vylez", [-24, -3, 9], "l_tlac", {"veta": "osl_vylez", "akce": ["skok"], "tx": "skočit na bednu", "je": naskale, "kroky": [["jdi", -23.5, -4.4], ["skok", -23.5, -6.5, 1.3], ["skok", -23.5, -9.0, 2.2]]})
	# háj: vyšší skok, nápověda, míchání zelené, schody
	lek("vys", [13.4, -.5, 2.8], "zamek", {"akce": ["skok"], "tx": "držet a skočit výš", "je": func(): return vse(func(h): return h.global_position.x > 15.1 and h.is_on_floor()), "kroky": [["jdi", 13.2, -1.2], ["jdi", 14.0, -1.2], ["skok", 16.0, -1.2, 1.3], ["jdi", 17.0, -1.2]]})
	lek("rada", [18, -.5, 4], "l_vys", {"akce": ["napoveda"], "tx": "nápověda", "je": func(): return get_flag("ptal") or get_flag("schody")})
	lek("paleta", [19.4, -4.4, 4.4], "l_vys", {"spolu": "les_spolu", "akce": ["stetec"], "tx": "nabrat modrou a žlutou", "akce_spolu": ["stetec", "pouzit"], "je": func(): return get_flag("schody") or ma_b("g"), "kroky": [["jdi", 19.6, -3.8], ["jdi", 18.8, -4.8], ["mavni"], ["jdi", 18.5, -3.4], ["mavni"], ["cekej", .4]]})
	lek("paleta2", [19.4, -4.4, 5], "l_paleta", {"akce": ["paleta"], "tx": "otevřít paletu", "je": func(): return get_flag("schody") or vse(func(h): return h.color == "g"), "kroky": [["jdi", 19.4, -3.4], ["ukaz", "paleta", 1.6], ["cekej", .3]]})
	lek("schody", [20, -4.4, 5], "l_paleta2", {"akce": ["stetec"], "tx": "vybarvit", "je": func(): return get_flag("schody"), "kroky": [["jdi", 20.4, -2.6], ["jdi", 21.4, -3.4], ["mavni"], ["cekej", .4]]})
	# za hájem: plazení; paseka, jih: zajíc podhrabe plot k jezírku
	lek("drep", [23.5, 4.8, 3.0], "", {"akce": ["drep"], "tx": "držet a plazit se", "je": func(): return vse(func(h): return h.global_position.z > 8.1 and h.global_position.x > 11.0), "kroky": [["jdi", 23.0, 4.5], ["jdi", 23.0, 5.4], ["drep"], ["drepjdi", 23.0, 8.6], ["vstan"], ["jdi", 23.0, 9.6]]})
	lek("posli", [0, 8.4, 4.2], "zamek", {"veta": "misto_posli", "akce": ["pouzit"], "tx": "poslat zajíce", "je": func(): return get_flag("hrab3"), "kroky": [["jdi", -3.6, 7.4], ["jdi", -2.2, 9.0], ["ukaz", "pouzit", 1.0]]})
## Tři klubka se zamotanými nitkami. Tu první drží sova.
func _klubka() -> void:
	var a := [[63.5, 2.3], [61.8, 2.4], [60.5, 3.6], [61.4, 5.1], [63.3, 4.6], [65.0, 5.2], [65.4, 6.6], [63.9, 7.6]]
	if Game.diff == 1: a = [[63.4, 3.2], [61.8, 2.0], [60.3, 3.2], [61.2, 5.2], [63.6, 5.6], [64.8, 4.2], [66.0, 5.4], [65.0, 6.8], [63.9, 7.7]]
	if Game.diff == 2: a = [[63.4, 3.2], [61.8, 2.0], [60.3, 3.2], [61.2, 5.2], [63.6, 5.6], [64.6, 4.2], [63.2, 3.9], [62.4, 5.6], [64.0, 6.8], [66.0, 6.0], [65.6, 7.4], [63.9, 7.9]]
	var n := [a, [[65.9, 1.0], [65.7, 3.0], [64.0, 3.9], [62.2, 3.7], [62.5, 5.9], [61.2, 6.5], [59.9, 7.0]], [[62.3, .8], [60.8, 1.6], [61.6, 4.2], [63.6, 6.4], [65.0, 6.2], [66.1, 7.6]]]
	if Game.diff == 2: n.append([[59.3, 3.6], [61.4, 4.2], [63.0, 2.6], [65.0, 3.2], [65.2, 1.4]])
	kb = dej(Klubka, 23, -20.5, {"id": "klub", "kdyz": "had_hra", "zona": [18, -25, 27, -16], "nitky": n.map(func(u_): return u_.map(func(q): return [q[0] - 40, q[1] - 25]))}); _keep_r.append([Vector2(22.6, -20.6), 4.6])
## Obří věci, podle kterých se pozná, kde děti jsou. Každá se rozjede, když se najde svíčka jejího místa.
func _oslava() -> void:
	var A := func(druh: String, x: float, z: float, kdyz: String, p := {}) -> void: p.model = druh; p.druh = druh; p.kdyz = kdyz; kulisa(druh, x, z, p, Atrakce)
	A.call("hostina", 4.6, -5.6, "zajic", {"kol": [7.8, .84, 1.9], "cedule": [0, 3.4, .4]}); A.call("konvice_dum", 8.4, -10.6, "zajic", {"plocha": 2.6, "h": .1, "rot": -45}); kulisa("hrnek_dum", -9.4, -9.4, {"plocha": 2.0, "h": .1, "rot": -45})
	A.call("pozvanka", -14.6, 6.6, "kosa", {"plocha": 2.4, "h": .05, "cedule": [0, 3.0, .8]})
	A.call("kolotoc", -30.6, -1.0, "pa_oranzova", {"cedule": [0, 2.7, 3.2]}); kulisa("vlajky", -17.4, -5.6, {"plocha": 1.0, "h": 0, "rot": -45})
	A.call("gramodeska", 22.8, .8, "pa_zluta", {"mer": .85, "cedule": [0, 1.9, 0]}); A.call("gramofon", 27.6, -11.8, "pa_zluta", {"plocha": 2.0, "h": 1.0, "mer": 1.15})
	A.call("fontana_limo", 7.2, 21.0, "pa_fialova", {"y": -.55, "kol": [4.2, .5, 4.2], "cedule": [0, 3.2, 1.6]}); dej(Lodicky, 0, 0, {"y": -.35, "model": "kobliha", "kdyz": "pa_fialova", "mista": [[-4.6, 18.6, 1.7], [-4.8, 23.4, 1.6], [6.6, 25.0, 1.2]], "meritko": .8})
	A.call("domek_pernik_2", 27.8, 9.4, "pa_hneda", {"plocha": 2.2, "h": .05}); A.call("domek_pernik_1", 32.4, 13.6, "pa_hneda", {"plocha": 2.2, "h": .05}); A.call("domek_pernik_3", 32.6, 18.8, "pa_hneda", {"plocha": 2.2, "h": .05}); A.call("domek_pernik_1", 13.4, 14.6, "pa_hneda", {"plocha": 2.0, "h": .05}); A.call("domek_pernik_3", 13.4, 19.6, "pa_hneda", {"plocha": 2.0, "h": .05})
	dej(Vlacek, 17.2, 16.0, {"kdyz": "pa_hneda", "stoji": 6.4, "body": [[17.2, 20.8], [17.2, 13.2], [28.8, 13.2], [28.8, 20.8]]})
	A.call("balonky", 31.4, -16.6, "pa_modra", {"plocha": 1.8, "h": 2.5}); dej(Vzducholod, 15.6, -22.6, {"y": 2.55, "id": "let", "kdyz": "pa_modra", "rot": 90.0, "vystup": [18.4, -22.6], "body": [[27, 9, -30], [40, 13, -34], [44, 14, -14], [36, 13, 4], [26, 12, 14], [6, 12, 18], [-14, 12, 18], [-26, 13, 4], [-24, 13, -16], [-8, 14, -28], [8, 16, -36], [22, 15, -40], [27, 9, -32]]})
	A.call("hora_darku", -11.6, 18.4, "pa_zelena", {"plocha": 2.6, "h": .05, "cedule": [0, 3.6, 1.8]}); A.call("pec", -21.6, -31.0, "pa_cervena", {"plocha": 3.2, "h": .5, "cedule": [0, 3.6, 2.2]})
	for q in [[-20, .5, 5.0], [20, 0, 4.6], [1.0, 13.0, 3.4], [22, 15.5, 5.0], [21.5, -18.6, 4.2], [-17, 20, 3.6], [-22.5, -20, 4.0]]: cam.vyhledy.append([Vector3(q[0], 0, q[1]), q[2], 31.0, 36.0, 1.2])      # první příchod: celé místo najednou
	kulisa("studna", -31.8, 9.8, {"plocha": 2.0}); vyhled(31.5, -23.0, 2.6, {"sklon": -6.0, "odstup": 27.0, "zdvih": 3.0, "volno": 4.0, "luna": Vector4(.20, .13, .035, 1.0)}); _obzor()
## Z vysoké skály je v dálce vidět dort. Hoří na něm svíčky, které už děti našly.
func _obzor() -> void:
	var n := obr("dort_obzor", 31.5, -23, 4.0, 40.0, -6.0, 1.5, 0); obzor_ = n; var i := 0
	for k: String in Barvicka.BARVY:
		var o := Barvicka.mam(k); for w in ["vosk_%d" % i, "plamen_%d" % i]: var q := n.find_child(w, true, false) as Node3D; if q: q.visible = o; if o and w.begins_with("vosk"): Mats.tint(q, Barvicka.barva(k))
		i += 1
# ---------------------------------------------------------------- průběh
## Kdo už je volný. Při nové hře v dokončeném lese čeká zajíc i sova zase na vysvobození.
func volni() -> Array: return Pruvodce.volni().filter(func(k): return get_flag("zajic") and (not zajic or zajic.has_meta("odesel")) if k == "zajic" else get_flag("had") if k == "sova" else true)
## Jiskra vede k nejbližší pastelce, která ještě chybí, a když jich je dost, na sever.
func kroky() -> Array:
	var h := player.global_position; if h.z < -21.0 and h.x < 34.0 and get_flag("dost") and (h.x > -2.0 and h.x < 3.0 or h.z < -30.0): return ["jezi", "boss", "volna"]
	var k := UKOLY.keys().filter(func(q): return not ma(q)); k.sort_custom(func(x, y): return _dalka(x, h) < _dalka(y, h)); var o := []
	for q in [["kosa"], ["houba"], [] if ma("oranzova") else UKOLY.oranzova[2] + ["pa_oranzova"], ["zamek"]]: for w in q: if not get_flag(w): return [w]      # první brány jdou po sobě
	if Barvicka.kolik() >= [4, 5, 5][Game.diff]: return ["dost", "jezi", "boss", "volna"]
	for q in k: o.append_array(UKOLY[q][2] + ["pa_" + q])
	return o
func _dalka(k: String, h: Vector3) -> float: var q: Array = UKOLY[k]; return Vector2(h.x - q[0], h.z - q[1]).length() + (18.0 if k == "ruzova" and not get_flag("had") else 0.0)
## Nalezená pastelka vybarví svůj kus lesa.
func pastelka(q: Vec) -> void:
	var k: String = q.p.k; var o: Array = KRAJ[k]; var c := Barvicka.barva(k); var g := q.global_position; malba.splash(Vector3(o[0], g.y, o[1]), o[2], 9.0); burst(g + Vector3.UP, c, 40, "hvezda"); fountain(g + Vector3.UP); Zvuk.play("vyreseno"); Zvuk.play("rozliti"); Game.rumble(.3, .6, .4); hud.refresh(); hud.pastelka(k, cam.unproject_position(g + Vector3.UP)); got_drops(5, g + Vector3.UP)
	var n := Barvicka.kolik(); await cekej(1.0); if not is_inside_tree(): return
	if k == "oranzova" and not get_flag("zamek") and not Game.test: malba.splash(Vector3(12, 0, -.5), 4.0); _ukaz(Vector3(11.6, .5, -.5))
	jiskra_pak("osl_vse" if n == 8 else "les_klic" if k == "oranzova" and not get_flag("zamek") else "osl_dost" if n == [4, 5, 5][Game.diff] else "osl_svicka")
func began() -> void:
	if get_flag("kosa"): pk.queue_free()      # trní je posekané, u slova ROSA zbývají jen tajná písmena
	if get_flag("kosa"): _ptaci()
	add_child(BalonkyLet.new(self, Rect2(-30, -30, 64, 60)))
	if get_flag("schody"): st.live(false)
	if get_flag("houba"): hb.live(false)
	if get_flag("zajic") and not get_flag("zamek"): klice = 1; hud.refresh()      # klíč z minula zůstal v kapse
	if uvod and not get_flag("kosa"):      # velké slovo by v úvodu zakrylo děti
		if ros: _slovo_po_uvodu()
		Pribeh.zacatek(self)
	if get_flag("l_skok") or not uvod: set_flag("predstaveno", true)
	for k in KRAJ: if ma(k): malba.splash(Vector3(KRAJ[k][0], 0, KRAJ[k][1]), KRAJ[k][2], 60.0)
## Co se v lese hledá a kam to patří: kamera ukáže pastelku na louce a stojan u brány.
func _predstav() -> void:
	scena(player.global_position + Vector3(1, 0, -1)); zoom = 20.0; await rekni("osl_start")
	for q in [Vector3(-23.4, 0, -2.4), Vector3(3.9, 0, -17.6)]: malba.splash(q, 5.5, 7.0)
	cam.focus = Vector3(-23.4, 0, -2.4); zoom = 15.0; await cekej(2.6); cam.focus = Vector3(2.6, 0, -18.4); await rekni("osl_cil"); await cekej(.6); konec_sceny(); set_flag("predstaveno", true)
func ask_hint() -> void:
	set_flag("ptal", true); for q in things: if q is Lekce and q.bezi and q.id != "l_rada" and not talking: q.rekni(); vod.ukaz(true); return
	super()
func finish() -> void:
	super(); if finished: for k in ["u11", "u12", "u13"]: if not Game.save.hotovo.has(k): Game.save.hotovo[k] = Game.save.hotovo[id].duplicate()
	Game.store()
func _process(dt: float) -> void:
	super(dt)
	if uvod and ready_ and not talking and get_flag("l_skok") and u(Vector3(-5, 0, 8), 5.0): uvod = false; _predstav()
	if ready_ and not get_flag("br_zkratka") and not get_flag("zkratka") and u(Vector3(12.8, 0, 9.5), 1.8): set_flag("zkratka", true); jiskra_say("les_zkratka")
	if not ready_: return
	if not _tma and get_flag("jezi") and not talking and u(Vector3(14.0, 2.0, -42.5), 4.0): _tma = true; _setmeni()
	if not _po and get_flag("boss") and not talking and u(D3, 9.5): _po = true; _scena()
	if not _ohen and (get_flag("svicky") or get_flag("volna") and Barvicka.kolik() == 0) and not talking: _ohen = true; _finale()
	if boss_ and is_instance_valid(boss_) and not boss_.active and not boss_.dead and player and u(D3 + Vector3(1, 0, 0), 6.9): boss_.begin()
## Role se jen opakuje: zajíc mrkev dostane a nitky mu ji zase vyrazí z ruky. Pomůže až to, co mu Vypravěč vygumoval: kapsa.
func _mrkev(z: Npc, h: Vec) -> void:
	set_flag("mrk", true); scena(z.global_position + Vector3.UP * .5); zoom = 21.0; await rekni("zajic_3", z); await rekni("zajic_v"); Zvuk.play("nitka", .6); z.rig.play("hod", .5); cam.shake = .2
	var a := h.global_position; var g := z.global_position + Vector3(1.0, 0, .9); var tw := create_tween(); tw.tween_method(func(k: float): h.global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * 1.8; h.rotation.x = k * 12.0, 0.0, 1.0, dl(.7)); await tw.finished; h.rotation.x = 0.0; Zvuk.play("bedna_dopad", 1.5); await rekni("zajic_4", z); await rekni("u11_kapsa"); konec_sceny(); await z.dokresli()
func _do_kapsy(z: Npc) -> void:
	var a := mrkev.global_position; var g := z.global_position + Vector3.UP * .5; var tw := create_tween(); tw.tween_method(func(k: float): mrkev.global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * 1.2, 0.0, 1.0, dl(.55)); await tw.finished
	mrkev.visible = false; (z.rig.m.find_child("dar_mrkev", true, false) as Node3D).visible = true; z.rig.squash(-.25); Zvuk.play("spravne"); await cekej(.5)
## Kosa vyletí, poseká živý plot k potůčku a vrátí se.
func _kosa() -> void:
	var k: Node3D = ros._b; var a := k.position; var g: Vector3 = to_local(Vector3(-13.4, 0, 9.4)) - ros.position; g.y = 1.0; cam.focus = Vector3(-14.4, .5, 10.8); var t := create_tween(); t.tween_property(k, "position", g, dl(.9)).set_trans(Tween.TRANS_SINE)
	for i in 3: t.tween_callback(Zvuk.play.bind("stetec", .8)); t.tween_callback(func(): burst(Vector3(-12.6, 1.0, 9.6 + i * .9), Color(.4, .7, .3), 18)); t.tween_property(k, "rotation:y", TAU * (i + 1), dl(.4)).set_trans(Tween.TRANS_CUBIC); t.parallel().tween_property(k, "position", g + Vector3(0, 0, .8 * (i + 1)), dl(.4))
	await t.finished; set_flag("posekano", true); await cekej(.7)
	_ptaci(); jiskra_pak("osl_pozvanka"); var q := create_tween(); q.tween_property(k, "position", a, dl(.6)); q.parallel().tween_property(k, "rotation:y", 0.0, dl(.6)); await q.finished
## Hejno papírových ptáků roznáší pozvánky nad celým světem.
func _ptaci() -> void:
	if ptaci: return
	ptaci = Hejno.new(self, 9 if Game.mobil else 16, .55, 5.0, .9, [Vector3(-14, 5, 7), Vector3(2, 6, -4), Vector3(20, 7, -4), Vector3(26, 7, 12), Vector3(8, 6, 16), Vector3(-12, 7, 20), Vector3(-24, 6, 4), Vector3(-20, 7, -16), Vector3(-8, 6, -8)]); add_child(ptaci)
## Na prvním patře dortu se setmí a kamera ukáže, kdo sedí nahoře.
func _setmeni() -> void:
	noc(true); obri.erase(obzor_); obzor_.visible = false; Svetla.trpyt(self, D3 + Kamera.up_dir() * 34.0 + Vector3.UP * 9.0, Vector3(34, 13, 2), Color(1, .94, .74) * 1.6, 110, .8); scena(D3 + Vector3(-2, 0, 2)); zoom = 52.0; cam.naklon = -12.0; malba.splash(D3, 30.0, 26.0); await rekni("osl_noc"); await cekej(.8); konec_sceny()
## Ježibaba přijde na dort, ale vypravěč ji pošle zpátky k troubě.
func _scena() -> void:
	var g := D3 + Vector3(.6, 0, -.4); scena(g + Vector3(0, .5, .6)); zoom = 23.0; if is_instance_valid(jb): jb.visible = false
	var r := objev("jezibaba", g.x + 1.0, g.z + .2, VOID, "jezibaba"); await cekej(.4); await rekni("s13_1"); r.play("mavnuti", .6); await rekni("s13_2"); Zvuk.play("nitka", .6); var n := Nitky.na(self, r, 3, 15.0, 1.2); r.set_meta("nitky", true); r.pose = "nitky"; cam.shake = .25; await cekej(.5); await rekni("s13_3")
	await dojdi(r, g.x, g.z, 1.0); n.queue_free(); r.queue_free(); herci.erase("jezibaba"); jz = pridej(Npc, g.x, g.z, {"model": "jezibaba", "vyska": 1.3, "nitky": 3, "dokresli": "u13", "cepice": "cep_kuchar", "rovnou": true, "po": ["jezibaba_3", "osl_svicky"], "id": "volna", "stripek": "u13"}); await rekni("s13_4"); konec_sceny(); rada("visi_jiskra", "volna")
## Svíčky hoří: hosté se seběhnou, nad dortem je ohňostroj a celý svět má barvy.
func _finale() -> void:
	set_flag("_r_osl_svicky", true); scena(D3 + Vector3(-1.5, 1.4, 1.5)); zoom = 47.0; cam.naklon = -20.0; malba.splash(D3, 60.0, 16.0); Zvuk.play("vyreseno"); Zvuk.music("vitezstvi"); var o := Ohnostroj.new(); o.L = self; o.stred = D3 + Vector3.UP * .5; add_child(o); var i := 0
	for k: String in ["zajic", "sova"] + Pruvodce.volni().filter(func(q): return not q in ["zajic", "sova"]).slice(0, 3): var a := deg_to_rad(20.0 + i * 32.0); var h := objev(k, D3.x + cos(a) * 5.4, D3.z + sin(a) * 5.4); h.pose = "jasa"; h.rotation.y = -.785; i += 1; await cekej(.25)
	if is_instance_valid(jz) and jz.get("rig"): jz.rig.pose = "jasa"
	await rekni("osl_konec", jz); await cekej(5.0); set_flag("ohnostroj", true); konec_sceny()
func _slovo_po_uvodu() -> void:
	ros.visible = false; await get_tree().process_frame; while _sc > 0: await get_tree().process_frame
	ros.visible = true; ros.scale = Vector3.ONE * .01; create_tween().tween_property(ros, "scale", Vector3.ONE, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); Zvuk.play("vyreseno", 1.2, -8)
# ---------------------------------------------------------------- zkouška automatem
func solve(b: Bot) -> void:
	var cast: String = Game.args.get("cast", "")
	if cast != "": await _cast(b, cast); return
	await b.until(func(): return not talking and time > .5, 90.0, "úvod"); await _s_palouk(b); await _s_paseka(b); await _s_zajic(b); await _s_most(b); await _s_zamek(b); await _s_haj(b); await _s_schody(b); await _s_vysina(b); await b.go(11, -16.2); await b.go(6, -16.2); await b.go(1, -16.4); await b.go(1, -12); await b.go(0, -8); await b.go(-1.2, 0); await b.go(-2.6, 4.4); await b.wait(.6); await b.go(0, -1); await b.go(8, -.5); await _do_haje(b); await b.go(22, 0); await _s_bab(b); await _s_ostrov(b); await _s_trni(b); await _s_sever(b)
## --cast=haj,bab: jen vybrané kouty, začíná se na pasece.
func _cast(b: Bot, c: String) -> void:
	await b.until(func(): return not talking and time > .5, 90.0, "úvod")
	if c.split(",")[0] in ["zajic", "most"]: await _k(b, -17, -.5)      # za srázem
	else: await _k(b, 0, -3)
	for q in c.split(","): await call("_s_" + q, b)
	print("CASTI ", c, " pastelky ", Game.save.pastelky, " tajná ", nalezena()); get_tree().quit()
func _vec(k: String) -> Vec: return things.filter(func(q): return q.id == k)[0]
func _k(b: Bot, x: float, z: float) -> void: if b.fail == "": player.global_position = floor_pos(Vector3(x, 0, z)) + Vector3.UP * .1; player.safe = player.global_position; cam.jump_to(player.global_position); await b.wait(.5)
func _s_palouk(b: Bot) -> void:
	await b.go(-15.6, 11.4); await b.flag("l_chuze"); await b.carry(pk, [[-18.6, 12.6]], ros, 1.0, .9); await b.flag("kosa", 20.0); await b.until(func(): return not talking and pl_.open, 20.0, "kosa poseká plot"); await b.wait(1.0)
	await b.go(-11.9, 10.5); await b.jump(-8.2, 10.5); await b.flag("l_skok"); await b.go(-6, 9); await b.until(func(): return get_flag("predstaveno") and not talking, 30.0, "paseka")
func _s_paseka(b: Bot) -> void:
	await b.go(-5, 2.4); await b.flag("l_kanka", 25.0); await b.go(-5, -3); await b.namichej("r"); await b.flag("l_barva"); await b.go(-7.6, -1.0); await b.brush(-9.6, -.5); await b.flag("houba"); await b.wait(.6); await b.bounce(-9.6, -.5, -12.2, -.5); await b.flag("l_houba2"); await b.go(-13.6, -.5); await b.go(-16, -.5)
func _do_haje(b: Bot) -> void:
	for i in 4: if player.global_position.x < 15.2 and b.fail == "": await b.go(13.6, -.5); await b.jump(16.4, -.5); await b.wait(.3)      # kamarád na schodu může skok zastavit
## Klíč od zajíce odemkne branku do háje.
func _s_zamek(b: Bot) -> void:
	await b.go(0, -5); await b.go(8.4, -.8); await b.go(11.4, -.5); await b.flag("zamek", 12.0); await b.wait(1.4)
## Zelené schody na výšinu a plazení do Perníčkovy louky.
func _s_schody(b: Bot) -> void:
	await b.go(26, -1.4); await b.go(20, -1.6); await b.go(19.4, -4.0); await b.namichej("g"); await b.go(21.4, -2.6); await b.brush(21.4, -4.4); await b.flag("schody"); await b.wait(1.4)
func _s_zajic(b: Bot) -> void:
	await b.go(-19, -1); await b.go(-22, -.6); await b.go(-24, -3.4)
	await b.go(-22.0, -1.8); await b.go(-23.5, -2.2); for i in 4: if bed.global_position.z > -6.0: await b.push(bed, 0, -1, 1)
	await b.wait(.4); await b.jump(-23.5, -6.5, .4); await b.wait(.3); await b.jump(-23.5, -8.6); await b.go(-25.0, -9.4); await b.at(mrkev, 1, 0); await b.go(-22, -8.4); await b.go(-22, -5.6); await b.go(-21.6, -2.6); await b.use(-20.4, -2.8); await b.flag("zajic", 40.0); await b.until(func(): return not talking, 40.0); await b.wait(.6); await b.go(-20.8, 1.6); await b.flag("pa_oranzova")
## Nora z louky na výšinu (--cast=nora).
func _s_nora(b: Bot) -> void:
	zk_tabor(); Pruvodce.prijmi(self, "zajic", player.global_position); await _k(b, -24, 3)
	await b.go(-27.0, 4.0); await b.wait(1.5); await b.go(-26.4, 5.2); await b.use(-27.6, 5.2); await b.flag("hrab2", 12.0); await b.wait(.5); await b.use(-27.6, 5.2); await b.wait(1.5); await b.until(func(): return player.global_position.x > 20.0, 4.0, "nora na výšinu"); await b.go(27.0, -15.7); await b.use(27.8, -16.6); await b.wait(1.5); await b.until(func(): return player.global_position.x < 0.0, 4.0, "nora zpátky")
func _s_most(b: Bot) -> void:
	await b.go(-19, -4); await b.go(-18, -13.2); await b.go(-22, -13.4); await b.jump(-23.2, -16.4); await b.go(-23.2, -20)
	await b.carry(pm, [[-23.4, -23.4]], kost, -.9, .8); await b.flag("most"); await b.until(func(): return not talking); await b.wait(.4); await b.go(-21, -24); await b.go(-13, -24); await b.go(-10, -25); await b.flag("pa_cervena"); await b.go(-9, -18.5); await b.jump(-7, -18.5); await b.jump(-4.6, -18.5); await b.go(-1, -18.5)
	await b.go(2.6, -17.0); await b.go(4.0, -15.4); await b.namichej("b"); await b.go(.0, -18.4); await b.brush(-1.3, -18.5); await b.flag("gj2"); await b.wait(.6); await b.lift(gj2, -4, -18.4); await b.go(-1, -18.8); await b.go(1.4, -17); await b.go(1, -12); await b.go(0, -8)
func _s_ostrov(b: Bot) -> void:
	if not get_flag("hrab3"):
		await b.go(1.6, 7); await b.go(.2, 8.6); await b.wait(1.5)
		for i in 4: if not get_flag("hrab3"): await b.use(-.9, 9.7); await b.wait(1.6)
		await b.flag("hrab3", 12.0); await b.wait(1.4)
	await b.go(.5, 9); await b.go(.5, 12.4); await b.go(3.4, 12.8, 1.3); await b.go(-1.6, 12.9, .5); await b.namoc("p"); await b.go(1, 13.0, .5); await b.brush(1, 14.3); await b.flag("kobliha"); await b.wait(.6)
	await b.hop_on(kob._pl, 1, 14.3, 1, 18.0, 1, 20.6)
	await b.go(1, 22.6); await b.flag("pa_fialova"); await b.wait(2.0); await b.go(1, 18); await b.go(1, 13); await b.go(6.4, 14.4); await b.jump(7.8, 17.0, .5); await b.wait(.3); await b.jump(6.4, 14.2, .5); await b.go(.5, 13); await b.go(.5, 9); await b.go(0, 7)
func _s_trni(b: Bot) -> void:
	await b.go(-5.6, 8.4); await b.go(-8.4, 10.5); await b.jump(-11.9, 10.5); await b.go(-14.5, 11.6)
	await b.go(-15.8, 12.4); await b.namoc("o"); await b.go(-14.5, 12.8); await b.brush(-14.5, 15.2); await b.flag("trni", 6.0)
	await b.wait(1.4); await b.go(-14.5, 13); await b.go(-14.5, 18); await b.go(-18, 21); await b.flag("pa_zelena"); await b.go(-19.6, 18.4); await b.use(-20.6, 17.6); await b.wait(.8); await b.go(-14.5, 18); await b.go(-14.5, 12); await b.go(-12.8, 10.5); await b.go(-11.6, 10.5); await b.jump(-8.2, 10.5); await b.go(-5, 7.6); await b.go(0, 5)
func _s_haj(b: Bot) -> void:
	await b.go(8, -.5); await _do_haje(b); await b.go(21.6, -4.8); await b.go(23.6, -5.0); await b.melody(mel); await b.flag("mel"); await b.go(25.8, -4.4); await b.flag("pa_zluta")
	player.zas = {"r": 9}; player.set_color("r"); await b.go(24.6, 1.4); await b.go(25.2, 2.9); await b.brush(25.2, 4.4); await b.wait(.5); await b.bounce(25.2, 4.4, 28.2, 4.4); await b.go(28.6, 4.6); await b.wait(.4); await b.go(26.4, 5.2); await b.go(26.4, 2.4)
	await b.go(27.6, -3); player.zas = {"r": 9}; player.set_color("r"); await b.go(28, -6.2); await b.brush(28, -7.9); await b.flag("dvere"); await b.use(28, -7.9); await b.wait(1.4); await b.go(49.6, -7.8); await b.use(50.6, -8.6); await b.go(48, -8.4); await b.use(48, -9.9); await b.wait(1.4)
	await b.go(28.2, -2.6); player.zas = {"y": 9}; player.set_color("y"); await b.wait(.6)
	for x in [31.3, 33.8, 36.3, 39.0]: await b.jump(x, -2.6, .4); await b.wait(.4)
	await b.wait(.4)
	for x in [36.3, 33.8, 31.3, 28.6]: await b.jump(x, -2.6, .4); await b.wait(.4)
	player.set_color("")
func _s_bab(b: Bot) -> void:
	if Game.args.has("cast"): await _k(b, 23.4, 1.6)
	await b.go(23.4, 1.4); await b.go(23.4, 5.2); await b.crouch(true); await b.go(23.4, 9.0, .25, 20); await b.crouch(false); await b.go(20.4, 10.6); await b.go(18.6, 13.0); await b.go(18.5, 17.6); await sb.resit(b); await b.until(func(): return not talking, 20.0); await b.wait(.5); await b.go(26.6, 15.4); await b.flag("pa_hneda"); await b.go(22, 12.6); await b.go(22, 10); await b.go(13, 9.5); await b.flag("br_zkratka"); await b.wait(1.2); await b.go(6, 8.6); await b.go(1, 6)
func _s_vysina(b: Bot) -> void:
	if Game.args.has("cast"): await _k(b, 21.4, -1.6)
	await b.climb(st, 21.4, -10); await b.go(22.4, -11.4); await b.go(22.4, -14); await b.jump(22.4, -16.6); await b.go(22.8, s2.position.z); await b.use(s2.position.x, s2.position.z); await kb.resit(b); await b.flag("had", 30.0); await b.until(func(): return not talking, 30.0); await b.wait(1.0); await b.go(25.4, -17.4); await b.flag("pa_modra")
	await b.go(26.6, -21.6); await b.wait(1.5); for i in 4: if not _vec("prines")._busy and not ma("ruzova"): await b.go(26.8, -21.8); await b.use(27.8, -22.2)
	await b.flag("pa_ruzova", 12.0)
	await b.go(27.6, -21.6); await b.namichej("b"); await b.go(27.2, -22.6); await b.brush(28.1, -23.4); await b.flag("gj1"); await b.wait(.6); await b.lift(gj1, 30.6, -23.2); await b.go(31.4, -23); await b.wait(.4); await b.go(28.2, -21.6); await b.go(19, -17); await b.go(15.6, -17)
## Studánka, zahrada a všechny barvy poupěte (--cast=zahrada).
func _s_zahrada(b: Bot) -> void:
	Game.save.kapky = 200; await _k(b, -5.4, 4.0); await b.use(-6.6, 3.0); await b.flag("studna"); await _k(b, 23, 20.6); await b.wait(1.5); await b.go(23.6, 21); await b.go(23.2, 26.0)
	for c in ["r", "y", "g", "p", "b"]:
		await b.go(22.6, 26.0); player.zas = {c: 3}; player.set_color(c); await b.brush(23, 27.5); await b.flag("pou_" + c); await b.wait(.6)
		if c == "r": await b.bounce(23, 27.5, 25.7, 26.2); await b.go(23, 25.6)
		if c == "y": await b.go(23, 36.0); await b.go(23, 26.6)
		if c == "g": await b.climb(po, 17.9, 27.4); await b.go(20, 27.4); await b.go(22.4, 25.8)
		if c == "p": await b.hop_on(po._pl, 23, 27.5, 15.6, 31.6, 13.6, 31.4); await b.wait(.4); await b.hop_on(po._pl, 15.6, 31.6, 23, 27.5, 21.4, 26.4)
		if c == "b": await b.lift(po, 25.6, 27.9); await b.go(23.6, 29.4); await b.go(22.6, 29.4)
		if c != "b": player.set_color(""); player.saje = c; await b.brush(23, 27.5); await b.until(func(): return not po.done)
## Vysvobozené postavy: výběr u ohně a jejich místa (--cast=postavy).
func _s_postavy(b: Bot) -> void:
	zk_tabor(); await b.wait(.5)
	for q in [["zaba", "preves"], ["mysak", "skvira"], ["permonik", "rozbij"], ["zajic", "hrab1"]]:
		var t: Vec = things.filter(func(x): return x is Tabornik and x.p.kdo == q[0])[0]; await _k(b, t.global_position.x + .5, t.global_position.z + .9); await b.use(t.global_position.x, t.global_position.z); await b.until(func(): return is_instance_valid(pruvodce) and pruvodce.druh == q[0], 3.0, "vybrat " + q[0])
		var m := _vec(q[1]); await _k(b, m.global_position.x + (.9 if q[0] == "zaba" else 1.3), m.global_position.z - .9 if q[0] == "zaba" else m.global_position.z + 1.0); await b.wait(1.2); await b.use(m.global_position.x, m.global_position.z); await b.until(func(): return m.done, 12.0, "práce " + q[0]); await b.wait(1.6); print("PRACE ", q, " hráč ", player.global_position.snappedf(.1), " truhel ", things.filter(func(x): return x is Truhla).size())
## Druhá návštěva: co už děti mají, zůstává (--cast=navrat s --pastelky=5 nebo 8).
func _s_navrat(b: Bot) -> void: await b.wait(1.0); print("NAVRAT pastelky ", Game.save.pastelky, " znovu ", znovu, " na mapě ", things.filter(func(q): return q is Barvicka and not q.has_meta("vzato")).size(), " zajíc ", zajic != null, " sova ", s2 != null, " volní ", volni(), " kroky ", kroky())
func _s_sever(b: Bot) -> void:
	if Game.args.has("cast"): for q in Barvicka.BARVY.keys().slice(0, 6): if not ma(q): Game.save.pastelky.append(q)
	if Game.args.has("cast"): await _k(b, 4, -15.6)
	await b.go(5, -16); await b.go(2.4, -16); await b.flag("dost", 8.0); await b.wait(1.5); await b.go(.5, -18.5); await b.go(.5, -24); await b.go(.5, -34); await b.go(-2.4, -36); await b.use(-3.4, -35); await b.wait(.6); await b.go(-.2, -39.5); await b.go(-.2, -42); await b.flag("jezi"); await b.until(func(): return not talking, 30.0); await _s_dort(b)
## Výstup na dort, souboj, svíčky.
func _s_dort(b: Bot) -> void:
	if Game.args.get("cast", "") == "dort": set_flag("jezi", true); Game.save.pastelky = Barvicka.BARVY.keys().slice(0, 5); for q in things: if q is SvickaNaDort: q.setup()
	if Game.args.get("cast", "") == "dort": await _k(b, 4, -41.5)
	await b.go(4.6, -41.5); await b.go(6.4, -41.5); await b.jump(8, -41.5); await b.jump(10, -41.5); await b.jump(12, -41.5); await b.jump(14, -41.8); await b.until(func(): return get_flag("noc") and not talking, 30.0, "setmění"); await b.go(17.0, -37.0); await b.jump(20.6, -36.8); await b.go(23.0, -36.2, .5); await b.jump(26.0, -36.0); await b.go(28, -35.0); await b.go(32.4, -36.0); await b.go(34.0, -36.2); await b.jump(34.0, -38.6); await b.jump(33.6, -41.0)
	await b.go(28, -42); await b.go(26.4, -44.6); await b.namichej("g"); await b.go(22.8, -48.4); await b.go(20.4, -50.6); await b.go(17.6, -51.8); await b.brush(18.3, -53.5); await b.flag("sch"); await b.wait(1.4); await b.climb(sch, 24.0, -53.5); await b.go(28, -54); await b.boss(boss_); await b.flag("boss"); await b.until(func(): return jz != null and not talking, 60.0); await b.osvobod(jz); await b.until(func(): return not talking, 40.0)
	for q in things.filter(func(x): return x is SvickaNaDort and x.ma()): var o: Vector3 = q.global_position.lerp(D3, .16); await b.go(o.x, o.z, .4); if not q.hori: await b.brush(q.global_position.x, q.global_position.z)
	await b.flag("ohnostroj", 40.0); await b.until(func(): return not talking, 20.0); await b.go(32, -51.0, .8)
## Zkoušky vzhledu (--volej=).
## Zkouška vzhledu: --volej=zk_lekce --lekce=drep začne rovnou touto lekcí.
func zk_lekce() -> void:
	talking = false; uvod = false; var k := "l_" + str(Game.args.lekce); malba.splash(player.global_position, 16.0, 60.0)
	for q in ["predstaveno", "kosa", "posekano", "mluvil", "zajic", "zamek", "schody"]: if {"kosa": "l_skok", "posekano": "l_skok", "mluvil": "l_obarvi", "zajic": "l_vys", "zamek": "l_vys", "schody": "l_drep"}.get(q, "l_chuze") in _poradi(k): set_flag(q, true)
	for q in things: if q is Lekce and q.id != k and q.id in _poradi(k): q.hotovo = true; set_flag(q.id, true)
func zk_kosa() -> void: talking = false; malba.splash(player.global_position, 16.0, 60.0); player.pick(pk); await cekej(.4); var h := player.held; player.drop(false); ros.place(h)
func _poradi(k: String) -> Array: var o := things.filter(func(q): return q is Lekce).map(func(q): return q.id); return o.slice(0, o.find(k) + 1)
func zk_tabor() -> void: talking = false; Game.save.stripky = ["u11", "u12", "u21", "u22", "u31", "u41", "u42", "u43"]; set_flag("zajic", true); set_flag("had", true); if zajic: zajic.set_meta("odesel", true)
func zk_pastelka() -> void: talking = false; for q in things: if q is Barvicka and q.global_position.distance_to(player.global_position) < 6.0: q.vezmi()
func zk_hrab() -> void: zk_tabor(); Pruvodce.prijmi(self, "zajic", player.global_position + Vector3(-1, 0, 0)); await cekej(.3); _vec("hrab2").use(player)
func zk_finale() -> void: talking = false; Game.save.pastelky = Barvicka.BARVY.keys(); _po = true; _tma = true; await _setmeni(); boss_.dead = true; boss_.visible = false; player.global_position = D3; player.frozen = false; for q in things: if q is SvickaNaDort: q.visible = true; q.zapal()
func zk_let() -> void: talking = false; malba.splash(Vector3.ZERO, 200.0, 9999.0, 190.0); for q in things: if q is Vzducholod: q.use(player)
## Obrázky do přehledu Jak se hraje: --volej=zk_nav --vse=1 --snimek=složka/nav.png uloží nav_<karta>.png.
func zk_nav() -> void:
	talking = false; uvod = true; hud.root.visible = false; for q in things: if q is Lekce: q.hotovo = true
	var pl := player; pl.frozen = false; jiskra.visible = false; hb.live(false); hud.root.visible = true; for c in hud.root.get_children(): if c is CanvasItem and not c is Paleta: c.visible = false
	for q in [["skok", -8.3, .2, 1.2], ["drep", 23.3, 8.7, .4], ["stetec", 1.2, 4.4, .4], ["barva", -6.6, -4.4, -1.6], ["paleta", -4.6, -6.4, 0.0], ["kamarad", 6.4, 2.6, -.6], ["rada", 10.0, .6, .6]]:
		pl.global_position = floor_pos(Vector3(q[1], 0, q[2])) + Vector3.UP * .05; pl.set_physics_process(true); pl.velocity = Vector3.ZERO; pl.pal = -1.0; pl.call("_set_crouch", false); pl.rig.pose = ""; pl.dir = Vector3(-.7, 0, .7).rotated(Vector3.UP, q[3]).normalized(); cam.jump_to(pl.global_position); zoom = 12.5; cam.odst = 12.5; cam.dist = 12.5; jiskra.visible = q[0] == "rada"
		if q[0] == "drep": pl.call("_set_crouch", true)
		if q[0] == "stetec": nepritel("kanka", q[1] + 1.3, q[2] + .5); add_child(enemies[-1]); enemies[-1].setup()
		if q[0] == "kamarad": Pruvodce.prijmi(self, "zajic", pl.global_position + Vector3(-1.4, 0, .2))
		await cekej(1.0); pl.set_physics_process(false); if q[0] == "paleta": pl.zas = {"b": 3, "y": 3}; pl.pal = .5; await cekej(.3)
		if q[0] == "drep": pl.call("_set_crouch", true); pl.rig.pose = "drep"; await cekej(.2)
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(Game.args.snimek).get_base_dir() + "/nav_%s.png" % q[0]); pl.set_physics_process(true)
	get_tree().quit()
func zk_ohen() -> void: talking = false; noc(true); cam.focus = D3; zoom = 47.0; cam.naklon = -20.0; var o := Ohnostroj.new(); o.L = self; o.stred = D3; o.trva = 60.0; add_child(o)
func zk_les() -> void: zk_tabor(); Game.save.pastelky = ["cervena", "zluta", "modra", "ruzova"]
func zk_les_mapa() -> void: zk_les(); zk_mapa()
func zk_konec() -> void: zk_les(); Game.save.pismena = {"u11": [0, 1, 2], "u12": [0]}; finished = true; hud.results()
