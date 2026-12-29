extends Level
## 1. svět: Les osmi pastelek. Jedna mapa, uprostřed paseka s tábořištěm. Osm pastelek, každá jinde a za jiný úkol.
## Les se otevírá postupně a každou bránu otevře to, co se dítě právě naučilo: kosa ze slova poseká trní, vybarvená houba vynese na sráz k louce, klíč od zajíce odemkne háj, zelené schody vedou na výšinu, pod kmenem se proleze, plot k jezírku podhrabe zajíc, trní spálí oranžová kaňka.
## Otevřená brána i hotová lekce se pamatují (save.les), příště už tu nejsou.
## K ježibabě stačí pět (lehká čtyři). Sebraná pastelka zůstává: příště už na mapě není a její kus lesa je barevný. Až je les celý hotový, další návštěva začíná znovu.
## Skoro každý úkol má víc řešení: kaňka jako nářadí, slovo, nebo postava, která jde s dětmi.
##   A louka západ (zajíc, oranžová)   B jezírko jih (ostrov, fialová)    C houbový háj východ (melodie, žlutá)   D perníčkova louka (slepá bába, hnědá)
##   E výšina (sova, modrá; skála, růžová)   F KOST → MOST (červená)   T trní (zelená)   G sever: stojan, ježibaba, Velká kaňka
const BRANY := ["kosa", "houba", "zamek", "schody", "br_zkratka", "hrab3", "trni"]
const UKOLY := {"oranzova": [-23, -2, ["zajic"]], "fialova": [1, 18, ["hrab3"]], "zluta": [23, -2, ["mel"]], "hneda": [22, 16, ["bab"]], "modra": [22, -20, ["schody", "had"]], "ruzova": [29, -22, ["schody"]], "cervena": [-22, -22, ["most"]], "zelena": [-15, 14, ["trni"]]}
## Kus lesa, který pastelka natrvalo vybarví: [x, z, poloměr].
const KRAJ := {"oranzova": [-23, -1, 13.0], "fialova": [1, 19, 13.0], "zluta": [24, -1, 13.0], "hneda": [23, 18, 13.0], "modra": [21, -19, 11.0], "ruzova": [30, -23, 10.0], "cervena": [-17, -22, 15.0], "zelena": [-16, 17, 13.0]}
var mrkev: Vec; var zajic: Vec; var kr: Vec; var gr: Vec; var mel: Vec; var kb: Klubka; var s2: Vec; var sb: SlepaBaba; var kost: Vec; var pm: Vec; var ros: Vec; var pk: Vec; var trn: Vec; var jb: Vec; var jz: Vec; var boss_: Boss; var _po := false; var po: Vec; var stu: Vec; var st: Vec; var pl_: Vec; var hb: Vec
var uvod := false              # první návštěva: na pasece Jiskra ukáže, o co jde
var znovu := false             # les už byl jednou celý hotový
func ma(k: String) -> bool: return Barvicka.mam(k)
## Uložené brány a lekce. Kdo les hrál ještě před výukou, má otevřeno všude.
func _nacti() -> void:
	var o: Array = Game.save.les; if Game.args.has("cast") or o.is_empty() and (Barvicka.kolik() > 0 or Game.save.hotovo.has("u13")): o = BRANY.duplicate(); for k in ["chuze", "pismeno", "dones", "skok", "kanka", "barva", "houba", "houba2", "obarvi", "vezmi", "postav", "vyskoc", "vys", "rada", "paleta", "paleta2", "schody", "drep", "posli"]: o.append("l_" + k)
	Game.save.les = o; for k in o: set_flag(k, true)
	if get_flag("kosa"): set_flag("posekano", true)
	priznak.connect(func(k: String): if get_flag(k) and (k in BRANY or k.begins_with("l_")) and not k in Game.save.les: Game.save.les.append(k); if not Game.test: Game.store())
func build() -> void:
	title = "Les osmi pastelek"; volno = true; otevreny = true
	if Game.args.has("pastelky"): Game.save.pastelky = Barvicka.BARVY.keys().slice(0, int(Game.args.pastelky)); Game.save.hotovo["u13"] = {}; Game.save.stripky = ["u11", "u12", "u13"]
	if Game.save.hotovo.has("u13") and Barvicka.kolik() >= 8: Game.save.pastelky = []; znovu = true
	_nacti(); kruh(0, 0, 11, 0); pole(-22, 9, 9, 5, 0); pole(-13, 9, 2, 3, 0); voda(-11, 9, 2, 3); pole(-9, 7, 4, 5, 0)
	_paseka(); _louka(); _jezirko(); _haj(); _pernicek(); _vysina(); _most(); _trni(); _sever(); _zahrada(); _vyuka()
	start(-19.6, 10.4); _les()
	uvod = Barvicka.kolik() == 0 and not Game.save.hotovo.has("u13")
	dej(Utikac, -9, -1.5, {"mista": [[-9, -1.5], [16.6, 3.8], [9.6, -16.4], [-18.6, -13.6], [23.6, 9.4], [-7.6, 8.4]]})
	dej(Pismeno, -7, 10.6, {"cislo": 0, "k": "u11"}); rada_kapek(-17.4, 10.5, -7.6, 10.5, 7)
func _pa(k: String, x: float, z: float, kdyz := "") -> Vec: return dej(Barvicka, x, z, {"k": k, "id": "pa_" + k, "kdyz": kdyz})
## Paseka: oheň, u kterého čekají vysvobozené postavy, tři základní barvy, kalamář s kaňkami a kašna.
func _paseka() -> void:
	cesta([[-21, 10.5], [-6, 10.5], [0, 2], [0, -9]], 2); cesta([[0, 2], [6, -.5], [14, -.5]], 2); cesta([[0, 2], [-6, -.5], [-14, -.5]], 2); cesta([[0, 2], [.5, 9], [.5, 14]], 2); cesta([[0, 2], [6, 9.5], [11, 9.5]], 2)
	dej(Kulisa, 1.5, 2.5, {"model": "ohniste", "kol": [.8, .6, .8]}); var i := 0
	for k in ["zajic", "sova", "zaba", "mysak", "permonik", "snehulak", "jezek", "princezna"]: var a := -2.6 + i * .72; dej(Tabornik, 1.5 + cos(a) * 2.5, 2.5 + sin(a) * 2.5, {"kdo": k, "ohen": [1.5, 2.5]}); i += 1
	dej(Kalisek, -7.4, -5.2, {"barva": "r"}); dej(Kalisek, -5.9, -6.9, {"barva": "y"}); dej(Kalisek, -4.1, -8.2, {"barva": "b"}); dej(Kasna, -3.4, 5.6)
	dej(Kankoviste, 6.4, -6.2); dej(Napoveda, 5.6, -5.0, {"veta": "les_kankoviste", "r": 2.4}); nepritel("kanka", -3.6, .8, {"id": "k1"} if not get_flag("l_kanka") else {})
	kulisa("cedule", 8.6, 2.6, {"rot": -45}); kulisa("lampa", -2.6, -6.6); kulisa("lampa", 5.6, 6.2)
	kap([[8, -2], [8, 0], [8, 2], [-8, 2], [-8, -2], [3, 8], [-1, 8], [3, -8], [5.5, 0]])
## A. Zajíc a mrkev na skále. Skála je dva metry vysoká: vynese na ni kaňka, červená, zelená i modrá.
func _louka() -> void:
	kruh(-23, 0, 8.5, 0); pole(-15, -2, 1, 3, .75); pole(-14, -2, 1, 3, 1.5); pole(-13, -2, 2, 3, 2.25); pole(-28, -12, 7, 5, 2); cesta([[-14, -.5], [-21, 0], [-20, 5]], 2); hb = dej(Nacrt, -9.6, -.5, {"barva": "r", "id": "houba", "v": 12.2, "ukaz": true}); kr = dej(Kalisek, -28.6, -1.6, {"barva": "r"}); dej(Kankoviste, -29.2, 2.4); nepritel("kanka", -26, 0)
	if not ma("oranzova"):
		mrkev = dej(Nosit, -26.4, -10, {"model": "mrkev"}); zajic = dej(Npc, -20.4, -2.8, {"model": "zajic", "vyska": .9, "chce": "mrkev", "reci": ["zajic_1", "zajic_2"], "prines": _mrkev, "nitky": 3, "dokresli": "u11", "dil": ["dar_kapsa"], "pozdeji": ["dar_mrkev"], "po_kresbe": _do_kapsy, "po": ["les_zajic"], "da": "klic" if not get_flag("zamek") else "", "jde": "jde_zajic", "id": "zajic", "stripek": "u11"})
		dej(Napoveda, -25, -5.2, {"veta": "les_mrkev", "nez": "zajic", "r": 3.0}); dej(Predloha, -19.0, 2.6, {"k": "u11"}); dej(Napoveda, -21, 0, {"veta": "u11_zajic", "nez": "zajic", "r": 3.2})
	else: set_flag("zajic", true)
	_pa("oranzova", -23.4, -2.4, "zajic"); kap([[-27, -8.4], [-25.4, -8.4], [-23.8, -8.4], [-22.4, -9.4]]); dej(Truhla, -22.2, -10.6, {"od": 0}); dej(Kasna, -18.6, 4.6)
	dej(Misto, -27.6, 5.2, {"kdo": "zajic", "id": "hrab2", "kdyz": "schody", "po": _nory}); dej(Nora, -27.6, 5.2, {"kdyz": "hrab2", "kam": [26.8, -15.8]})
func _nory() -> void: jiskra_say("les_nora", true)
## B. Ostrov v jezírku. Dostane na něj fialová kaňka, žába, nebo kámen, který ukáže jen světlo žluté kaňky.
func _jezirko() -> void:
	pole(-1, 11, 3, 1, 0); pole(-4, 12, 11, 3, 0); voda(-9, 15, 20, 12); kruh(1, 22, 3, 0); pole(7, 16, 2, 2, 0); dej(Pismeno, 8, 17, {"cislo": 1, "k": "u11"}); dej(Skryta, 4.4, 16.5, {"y": 0.0})
	_pa("fialova", 1, 22.6); dej(Most, 1, 15, {"y": 0.0, "osa": "z", "delka": 4.0, "kdyz": "pa_fialova"}); dej(Kalisek, -2.9, 12.6, {"barva": "p"}); dej(Kankoviste, 5.8, 13.0); nepritel("kanka", 4, 13.6)
	dej(Misto, -.8, 14.0, {"kdo": "zaba", "id": "preves", "hotovo": "pa_fialova", "po": func(): prenes(Vector3(1, 0, 20.6))}); dej(Napoveda, 1.6, 13.0, {"veta": "les_ostrov", "nez": "pa_fialova", "r": 2.6}); kap([[-.6, 21], [2.6, 21], [-.6, 23.4], [2.6, 23.4]])
	kulisa("lekin", -5.5, 18.5, {"y": -.55}); kulisa("lekin", 5.8, 21.5, {"y": -.55}); kulisa("lavicka", -3.2, 13.6)
## C. Houbový háj: hudební houby, náčrt houby na římsu, dveře nakreslené na skále a kameny, které ukáže jen světlo.
func _haj() -> void:
	pole(10, -2, 5, 3, 0); pole(15, -8, 15, 14, 1); pole(26, -10, 4, 2, 3.9); pole(27, 3, 3, 3, 3.4); pole(22, 3, 3, 1, .5); pole(22, 4, 3, 5, 0); cesta([[14, -.5], [24, -1], [23.5, 8], [21, 11]], 2)
	mel = dej(Melodie, 23.6, -6.2, {"skupina": "s", "id": "mel", "model": "notovy_stojan", "tony": [[0, 2, 4], [0, 2, 4, 2], [4, 2, 0, 3, 1, 4]]}); if ma("zluta"): set_flag("mel", true)
	for i in 5: if i % 2 == 0 or Game.diff == 2: dej(Zvonek, 20.6 + i * 1.4, -2.8 + (1.4 if i % 2 else 0.0), {"ton": i, "skupina": "s"})
	dej(Napoveda, 22, -.4, {"veta": "u12_melodie", "nez": "mel", "r": 2.6}); _pa("zluta", 25.8, -4.4, "mel")
	dej(Kalisek, 16.4, -6.6, {"barva": "r"}); dej(Kalisek, 18.7, -5.9, {"barva": "b"}); dej(Kalisek, 18.4, -2.3, {"barva": "y"}); st = dej(Nacrt, 21.4, -4.4, {"barva": "g", "id": "schody", "h": 2.0, "smer": [0, -1], "ukaz": true}); dej(Tunel, 23.5, 7.0, {"delka": 2.0, "sirka": 3.0, "osa": "z"}); gr = dej(Nacrt, 25.2, 4.4, {"barva": "r", "id": "n1", "v": 12.2}); dej(Pismeno, 28.6, 4.6, {"cislo": 0, "k": "u12", "y": 3.4}); dej(Napoveda, 24.4, 2.2, {"veta": "u12_houba", "nez": "n1", "r": 2.0})
	dej(KresbaDvere, 28, -7.9, {"id": "dvere", "kam": [48, -7.6]}); dej(Napoveda, 27.6, -5.6, {"veta": "u12_dvere", "nez": "dvere", "r": 1.8})
	pole(44, -10, 8, 5, 0); pole(44, -12, 8, 2, 3); dej(KresbaDvere, 48, -9.9, {"par": "dvere", "barva": "r", "kam": [28, -6.4]}); dej(Stopa, 45.6, -9.9, {"y": 1.45, "ikony": ["zaba", "poupe", "barva:g"], "id": "stopa1"}); dej(Truhla, 50.6, -8.6, {"obsah": "pismeno", "cislo": 1, "k": "u12"}); tajne("skrys", 48, -7.6, 3.0); kap([[46.4, -6.4], [48, -6], [49.6, -6.4]])
	dej(Kalisek, 28.9, -.8, {"barva": "y"}); dej(Kankoviste, 16.6, 4.2); dira(30, -6, 8, 6); for i in 3: dej(Skryta, 31.3 + i * 2.5, -2.6, {"y": 1.0})
	pole(38, -5, 4, 4, 1); dej(Truhla, 40.4, -3, {}); tajne("tma", 40, -3); dej(Napoveda, 28.4, -2.6, {"veta": "u12_tma", "r": 1.6}); dej(Stranka, 39.4, -1.8, {"k": "u12"})
	nepritel("kanka", 18, 3); kulisa("houba_velka", 20, -11, {"plocha": 1.5, "meritko": 1.3}); rada_kapek(16, 0, 22, -1, 5); dej(Srdicko, 16.4, -2.8, {"od": 0})
## D. Perníček a slepá bába.
func _pernicek() -> void:
	pole(7, 8, 5, 3, 0); pole(12, 8, 13, 4, 0); pole(16, 12, 14, 10, 0); cesta([[11, 9.5], [22, 10.5], [23, 16]], 2)
	for q in [[19, 14.4], [19.4, 18.4], [24.4, 18.6], [24.2, 14.4], [27.8, 15.6]]: _keep_r.append([Vector2(q[0], q[1]), 2.6])
	if not ma("hneda"):
		var c := [[13.4, 3.4, [15.2, 3.6]], [18.4, 3.2, [19.8, 1.6]], [21.9, -3.3, [22.2, -.8]]] if Game.diff == 0 else [[13.2, 3.4, [15.0, 3.6]], [17.6, 3.4, [17.6, 1.4]], [17.6, -3.4, [19.2, -3.6]], [21.9, -3.3, [22.2, -.8]]]
		sb = dej(SlepaBaba, 23, 17, {"id": "bab", "zona": [16, 12, 30.4, 22], "start": [18.8, 13.8], "domu": [28.0, 13.6], "kaluze": [[21.4, 12, 22.8, 18.2]] if Game.diff == 0 else [[21.0, 12, 22.4, 18.4], [24.9, 15.4, 26.3, 22]], "cesta": c.map(func(q): return [q[0] + 6, q[1] + 17, [q[2][0] + 6, q[2][1] + 17]])})
	else: set_flag("bab", true)
	_pa("hneda", 26.6, 15.4, "bab"); kulisa("chaloupka_pernik", 28, 9.6, {"plocha": 2.0, "h": .05, "rot": 0, "meritko": .72}); kulisa("stan_trh", 13.6, 5.4, {"plocha": 2.0, "h": .3}); dej(Kasna, 14.0, 11.0); rada_kapek(11, 8.6, 19, 10.4, 5); dej(Srdicko, 28.6, 20.6)
## E. Výšina: sova s klubky, vysoká skála a zkratka z cesty na sever, na kterou je potřeba modrá kaňka.
func _vysina() -> void:
	pole(20, -12, 5, 4, 3.0); pole(20, -15, 5, 3, 2.0); pole(17, -26, 12, 11, 2.5); pole(29, -26, 5, 6, 5.5); cesta([[22.5, -8], [22.5, -16]], 2); dej(Kalisek, 28.3, -19.4, {"barva": "b"}); dej(Kankoviste, 28.2, -24.8)
	if not ma("modra"):
		s2 = dej(Npc, 24, -23.4 if Game.diff == 0 else -22.4, {"model": "sova", "vyska": .9, "reci": ["sova_u12"], "zada": "had_nitka", "hra": "klub", "dokresli": "u12", "dil": ["dar_bryle"], "vidi": ["sova_vidi"], "po": ["sova_ano"], "jde": "jde_sova", "id": "had", "stripek": "u12"}); dej(Predloha, 21.2, -20.0, {"k": "u12"}); _klubka(); dej(Napoveda, 22, -18, {"veta": "u12_hadanka", "nez": "had", "r": 2.6})
	else: set_flag("had", true)
	dej(Nora, 27.8, -16.6, {"kdyz": "hrab2", "kam": [-28.2, 6.0]}); _pa("modra", 25.4, -17.4, "had"); var rz := _pa("ruzova", 31.4, -23.0); dej(Misto, 27.8, -22.2, {"kdo": "sova", "id": "prines", "cil": rz, "hotovo": "pa_ruzova"}); dej(Napoveda, 27.4, -20.6, {"veta": "les_vyska", "nez": "pa_ruzova", "kdyz": "had", "r": 2.2})
	tajne("skala", 31.4, -23, 2.4); kap([[30.4, -21.4, 5.5], [32.6, -21.4, 5.5], [32.6, -24.6, 5.5], [30.4, -24.6, 5.5]]); kulisa("strom_sova", 14.4, -26, {"plocha": 3.0, "h": 1.5})
## F. KOST → MOST. Na druhou stranu propasti se dá i z cesty na sever, přes dvoumetrový schod.
func _most() -> void:
	pole(-20, -15, 4, 9, 0); pole(-24, -15, 4, 3, 0); pole(-28, -28, 8, 13, .5); dira(-20, -28, 6, 8); pole(-14, -28, 8, 11, .5); pole(-8, -20, 2, 3, 1.25); pole(-6, -20, 4, 3, 2.0); cesta([[-19, -5], [-18, -13], [-22, -14], [-23, -24], [-20, -24]], 2); cesta([[-14, -24], [-10, -22], [-9, -18]], 2)
	pm = dej(Nosit, -21.4, -20.8, {"model": "pismeno_M", "odstin": "ff7a4d"}); dej(Nosit, -26.4, -26.8, {"model": "pismeno_H", "odstin": "ff7a4d"}); dej(Nosit, -26.6, -21.0, {"model": "pismeno_T", "odstin": "ff7a4d"}); dej(Stranka, -24.0, -26.4, {"kdyz": "taj", "k": "u11"})
	kost = dej(Slovo, -21.6, -24.6, {"slovo": "KOST", "cil": "MOST", "id": "most", "model_z": "kost_velka", "model_do": "mostek_kamenny", "vec": [4.6, 0, .6], "vec_z": [4.6, -2.0, 1.2], "mer": Vector3(1.36, .6, 1.2), "mer_z": 1.0, "pis": [2.6, 1.9, -2.0], "kol_do": Slovo.oblouk(Vector3(1.36, .6, 1.2), Vector3(4.6, 0, .6)), "po": func(): await rekni("u11_kost2"), "tajne": {"H": ["HOST", Taj.host.bind(self, -24.0, -21.6)], "T": ["TOST", Taj.tost.bind(self, -23.8, -21.6)]}})
	dej(Napoveda, -23, -22.6, {"veta": "u11_kost", "nez": "most|pa_cervena", "r": 3.0}); _pa("cervena", -10, -25); nepritel("kanka", -11, -21); nepritel("pichlous", -25, -18.4, {"od": 2, "trasa": [[-27, -18.4], [-22, -18.4]]}); dej(Kasna, -21.4, -16.0)
	dej(Misto, -26.4, -16.6, {"kdo": "mysak", "id": "skvira", "po": func(): _dar(-26.4, -16.6, {"obsah": "pismeno", "cislo": 2, "k": "u12"})}); dej(Misto, -12.6, -18.4, {"kdo": "permonik", "id": "rozbij", "po": func(): _dar(-12.6, -18.4, {"obsah": "pismeno", "cislo": 1, "k": "u13"})})
	rada_kapek(-18, -7, -18, -13, 4); rada_kapek(-12, -26.4, -8, -26.4, 3); kap([[-4, -18.5, 2.0], [-7, -18.5, 1.25]]); kulisa("chalupa", -13, -11, {"plocha": 4, "h": .3, "rot": 0})
## Věc, kterou postava našla. Příště už je tu rovnou.
func _dar(x: float, z: float, q: Dictionary) -> void: var v := pridej(Truhla, x, z, q); v.pop(1.4); burst(v.global_position + Vector3.UP * .5, Color(1, .9, .5), 24, "hvezda")
## T. Louka v trní: branku spálí oranžová kaňka, prosekne kosa z rosy, nebo se zajícem podleze norou.
func _trni() -> void:
	pole(-16, 14, 3, 2, 0); pole(-22, 16, 11, 10, 0); cesta([[-14.5, 11], [-14.5, 20], [-17, 22]], 2)
	if not ma("zelena"):
		trn = dej(Brana, -14.5, 14.8, {"druh": "trny", "id": "trni", "osa": "z"}) if not get_flag("trni") else null; dej(Napoveda, -15, 12.0, {"veta": "les_trni2", "kdyz": "l_vyskoc", "nez": "trni|pa_zelena", "r": 2.4})
	ros = dej(Slovo, -20.2, 11.6, {"slovo": "ROSA", "cil": "KOSA", "id": "kosa", "model_z": "rosa", "model_do": "kosa", "vec": [0, 0, 0], "pis": [0, 2.3, 0], "kol_z": [[1.2, .8, .9, 0, .4, 0]], "po": _kosa, "znovu": true, "tajne": {"B": ["BOSA", Taj.bosa.bind(self)], "V": ["VOSA", Taj.vosa.bind(self)]}}); pk = dej(Nosit, -14.6, 12.2, {"model": "pismeno_K", "odstin": "ff7a4d"}); dej(Nosit, -6.4, 7.8, {"model": "pismeno_B", "odstin": "ff7a4d"}); dej(Nosit, -13.0, 24.6, {"model": "pismeno_V", "odstin": "ff7a4d"})
	dej(Kalisek, -17.2, 13.3, {"barva": "o"}); _pa("zelena", -18, 21); dej(Truhla, -20.6, 17.6, {"obsah": "pismeno", "cislo": 2, "k": "u11"}); nepritel("kanka", -15, 20); nepritel("letavka", -19, 24, {"od": 1}); kap([[-14.4, 18], [-16, 23.6], [-13, 21], [-20.4, 21]])
	dej(Misto, -21.2, 9.8, {"kdo": "zajic", "id": "hrab1", "kdyz": "hrab3", "po": _nory}); dej(Nora, -21.2, 9.8, {"kdyz": "hrab1", "kam": [-20.8, 24.6]}); dej(Nora, -20.0, 23.6, {"kdyz": "hrab1", "kam": [-20.0, 10.4]})
## G. Sever: stojan na pastelky, brána, dvorek ježibaby a Velká kaňka.
func _sever() -> void:
	pole(-2, -14, 4, 5, 0); pole(-2, -20, 8, 6, 0); pole(6, -19, 11, 4, 0); pole(-1, -33, 3, 13, 0); pole(-5, -46, 11, 13, 0); pole(6, -41, 1, 3, 0); kruh(16, -39.5, 9.0, 0); pole(25, -41, 9, 4, 0)
	cesta([[0, -9], [.5, -19], [.5, -33], [0, -39.5], [8, -39.5]], 2); cesta([[1, -17], [16, -17]], 2); cesta([[24, -39.5], [33, -39.5]], 2)
	dej(Stojan, 3.9, -17.6, {"id": "dost"}); dej(Brana, .5, -20.5, {"kdyz": "dost", "osa": "z"}); dej(Napoveda, 1.6, -16.4, {"veta": "les_brana", "nez": "dost", "r": 2.6}); dej(Kasna, -1.0, -15.4)
	dej(Kalisek, 12.4, -18.2, {"barva": "b"}); dej(Kankoviste, 8.8, -18.0); dej(Pismeno, 15.6, -18.2, {"cislo": 0, "k": "u13"}); rada_kapek(7, -17, 15, -17, 5); nepritel("kanka", 1, -26); nepritel("letavka", 0, -30, {"od": 1}); rada_kapek(.5, -22, .5, -32, 6)
	kulisa("chaloupka_kniha", 1.6, -50.4, {"plocha": 7.0, "h": .25}, Rozkladacka); vyhled(.6, -42.0, 6.0, {"sklon": 23.0, "odstup": 31.0, "zdvih": 2.0, "volno": 0.0}); kulisa("lampa", -3, -44.5); kulisa("lampa", 4.6, -44.5); kulisa("lavicka", -3.8, -42, {"rot": 90})
	jb = dej(Npc, -.4, -44, {"model": "jezibaba", "vyska": 1.3, "reci": ["jezibaba_1", "jezibaba_2"], "samo": true, "id": "jezi", "rot": 0}); dej(Napoveda, 4.6, -39.5, {"veta": "u13_brana", "nez": "jezi"}); dej(Brana, 6.5, -39.5, {"kdyz": "jezi"}); dej(Kasna, 3.8, -42.8, {"dosah": 3.9}); dej(Predloha, -.2, -37.2, {"k": "u13"}); dej(Srdicko, 4.6, -34.2)
	dej(Truhla, -3.4, -35, {"obsah": "pismeno", "cislo": 2, "k": "u13"}); rada_kapek(1, -42.5, 5, -42.5, 3); dej(Napoveda, 9.2, -39.5, {"veta": "u13_boss", "r": 2.5, "nez": "boss", "vzdy": true})
	boss_ = BossKanka.new(); boss_.L = self; boss_.p = {"r": 8.4}; boss_.position = Vector3(18, 0, -39.5); enemies.append(boss_); dej(Srdicko, 16, -47.2); dej(Srdicko, 16, -31.8)
	dej(Brana, 24.8, -39.5, {"kdyz": "boss"}); dej(Cil, 31, -39.5, {"kdyz": "volna"}); rada_kapek(26, -39.5, 29, -39.5, 3)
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
func kanky() -> Array: return things.filter(func(q): return q is Kamarad)
func naskale() -> bool: return get_flag("zajic") or vse(func(h): return h.global_position.z < -7.0 and h.global_position.z > -12.2 and h.global_position.x < -20.8 and h.global_position.y > 1.5)
func _vyuka() -> void:
	if not get_flag("kosa"): pl_ = dej(Brana, -12.4, 10.5, {"druh": "trny", "kdyz": "posekano", "id": "plot"})
	brana("zamek", 12.6, -.5, {"klic": true}); brana("br_zkratka", 10.5, 9.5, {"kdyz": "zkratka"})
	if not get_flag("hrab3"): dej(Brana, .5, 11.5, {"kdyz": "hrab3", "id": "plot2", "osa": "z"}); dej(Misto, -.9, 9.7, {"kdo": "zajic", "id": "hrab3", "sam": true})
	if not get_flag("zamek"): dej(Napoveda, 11.0, -.5, {"veta": "les_zamek", "kdyz": "!zajic", "nez": "zamek", "r": 1.8})
	if not get_flag("l_posli"): set_flag("_r_misto_posli", true)
	if not get_flag("l_vezmi"): set_flag("_r_kan_poloz", true)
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
	# louka: kaňka jako nářadí
	if not ma("oranzova"):
		lek("obarvi", [-24, -1, 10], "mluvil", {"akce": ["stetec"], "tx": "obarvit kaňku", "je": func(): return naskale() or not kanky().is_empty(), "kroky": [["jdi", -25.6, -1.4], ["jdi", -27.5, -1.5], ["mavni"], ["jdi", -26.0, 1.0], ["mavni"], ["cekej", .3]]})
		lek("vezmi", [-24, -1, 10], "l_obarvi", {"akce": ["pouzit"], "tx": "vzít do náruče", "je": func(): return naskale() or vse(func(h): return h.held is Kamarad), "kroky": [["jdi", -26.4, .4], ["jdi", -25.4, -1.2], ["vezmi"], ["cekej", .5]]})
		lek("postav", [-24, -1, 10], "l_vezmi", {"akce": ["pouzit"], "tx": "postavit u skály", "je": func(): return naskale() or kanky().any(func(k): return not k.nese and k.global_position.z < -4.4), "kroky": [["jdi", -25.4, -1.2], ["vezmi"], ["jdi", -24.8, -4.8], ["poloz"], ["cekej", .5]]})
		lek("vyskoc", [-24, -3, 10], "l_postav", {"akce": ["skok"], "tx": "skočit na kaňku", "je": naskale, "kroky": [["jdi", -24.6, -3.6], ["skok", -24.8, -5.6, 1.3], ["skok", -25.0, -9.0, 2.2]]})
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
## Obří muchomůrky: vyhlídka z vysoké skály a pak mezi jednotlivými kouty lesa. U kamery stojí jen nízko.
func _les() -> void:
	kulisa("muchomurka_obri", -17.5, -32.5, {"plocha": 2.4, "h": .5, "rot": 30, "dosah": 12.0}, Muchomurka); kulisa("muchomurka_vysoka", 37.5, -25.0, {"plocha": 2.0, "h": 2.5, "vys": 9.0, "okruh": 3.6, "rot": 20}, Muchomurka)
	kulisa("muchomurka_obri", 35.6, -14, {"plocha": 2.6, "h": 1.0, "rot": -45}, Muchomurka); kulisa("muchomurka_vysoka", -32.6, -14, {"plocha": 2.0, "h": .5, "vys": 9.0, "okruh": 3.6, "rot": 60}, Muchomurka); kulisa("muchomurka_obri", 14, -52.5, {"plocha": 2.6, "h": .5, "rot": 10}, Muchomurka)
	kulisa("domek_houba", -9.6, 16.6, {"plocha": 2.4, "h": .3, "rot": -10}); kulisa("domek_houba", 33.4, 4.2, {"plocha": 2.6, "h": .6}); kulisa("studna", -31.8, 9.8, {"plocha": 2.0})
	dej(Houbicky, 0, 0, {"mista": [[17.0, -7.4], [18.2, -7.5], [19.4, -7.4]], "ton": 0}); dej(Houbicky, 0, 0, {"mista": [[-9.4, -4.2], [-10.0, -3.0], [-8.6, -6.0]], "ton": 0})
	vyhled(31.5, -23.0, 2.6, {"sklon": -6.0, "odstup": 27.0, "zdvih": 3.0, "volno": 4.0, "luna": Vector4(.20, .13, .035, 1.0)})
	for o in [["muchomurka_obri", -12.5, 26.0, -5.0, 1.1, -20], ["muchomurka_vysoka", -7.5, 34.0, -4.0, 1.35, 90], ["muchomurka_obri", 6.0, 38.0, -4.0, 1.5, 60], ["muchomurka_vysoka", -19.0, 40.0, -5.0, 1.8, 10]]:
		var n := obr(o[0], 31.5, -23, o[1], o[2], o[3], o[4], o[5]); var lu: Node3D = n.find_child("lupeny", true, false); Mats.flash(n, Color(.42, .60, .74, clampf(o[2] / 60.0 - .10, 0, .5))); Mats.flash(lu, Color(1, .74, .42, clampf(o[2] / 60.0 - .2, 0, .4))); Mats.glow(lu, .35)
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
	jiskra_pak("les_vse" if n == 8 else "les_klic" if k == "oranzova" and not get_flag("zamek") else "les_dost" if n == [4, 5, 5][Game.diff] else "les_pastelka")
func began() -> void:
	if get_flag("kosa"): pk.queue_free()      # trní je posekané, u slova ROSA zbývají jen tajná písmena
	if get_flag("schody"): st.live(false)
	if get_flag("houba"): hb.live(false)
	if get_flag("zajic") and not get_flag("zamek"): klice = 1; hud.refresh()      # klíč z minula zůstal v kapse
	if uvod and not get_flag("kosa"): Pribeh.zacatek(self)
	if get_flag("l_skok") or not uvod: set_flag("predstaveno", true)
	for k in KRAJ: if ma(k): malba.splash(Vector3(KRAJ[k][0], 0, KRAJ[k][1]), KRAJ[k][2], 60.0)
## Co se v lese hledá a kam to patří: kamera ukáže pastelku na louce a stojan u brány.
func _predstav() -> void:
	scena(player.global_position + Vector3(1, 0, -1)); zoom = 20.0; await rekni("les_start2")
	for q in [Vector3(-23.4, 0, -2.4), Vector3(3.9, 0, -17.6)]: malba.splash(q, 5.5, 7.0)
	cam.focus = Vector3(-23.4, 0, -2.4); zoom = 15.0; await cekej(2.6); cam.focus = Vector3(2.6, 0, -18.4); await rekni("les_cil"); await cekej(.6); konec_sceny(); set_flag("predstaveno", true)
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
	if not _po and get_flag("boss") and u(Vector3(26.6, 0, -39.5), 1.6) and not talking: _po = true; _scena()
	if boss_ and is_instance_valid(boss_) and not boss_.active and not boss_.dead and player and u(Vector3(16, 0, -39.5), 7.2): boss_.begin()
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
	var q := create_tween(); q.tween_property(k, "position", a, dl(.6)); q.parallel().tween_property(k, "rotation:y", 0.0, dl(.6)); await q.finished
## Ježibaba přijde varovat, ale vypravěč ji pošle zpátky k troubě.
func _scena() -> void:
	scena(Vector3(28.6, .5, -39.6)); zoom = 23.0; if is_instance_valid(jb): jb.visible = false
	var r := objev("jezibaba", 29.6, -40.6, VOID, "jezibaba"); await cekej(.4); await rekni("s13_1"); r.play("mavnuti", .6); await rekni("s13_2"); Zvuk.play("nitka", .6); var n := Nitky.na(self, r, 3, 15.0, 1.2); r.set_meta("nitky", true); r.pose = "nitky"; cam.shake = .25; await cekej(.5); await rekni("s13_3")
	await dojdi(r, 28.6, -40.8, 1.0); n.queue_free(); r.queue_free(); herci.erase("jezibaba"); jz = pridej(Npc, 28.6, -40.8, {"model": "jezibaba", "vyska": 1.3, "nitky": 3, "dokresli": "u13", "cepice": "cep_kuchar", "rovnou": true, "po": ["jezibaba_3"], "id": "volna", "stripek": "u13"}); await rekni("s13_4"); konec_sceny(); rada("visi_jiskra", "volna")
# ---------------------------------------------------------------- zkouška automatem
## Obarvená kaňka z ruky na místo x,z. Automat ji nevyrábí u kalamáře, jen ji zvedne, donese a postaví.
func _kanka(b: Bot, c: String, x: float, z: float, ox := 0.0, oz := 0.95, n := 0) -> Kamarad:
	if b.fail != "": return null
	await b.until(func(): return player.is_on_floor() and not player.dead); var k := Kamarad.novy(self, "kanka", c, player.global_position + (Vector3(.95, 0, 0) if is_floor(player.global_position.x + 1.3, player.global_position.z) else Vector3(-.95, 0, 0)), player); await b.wait(1.0); await b.use(k.global_position.x + .01, k.global_position.z); if not k.nese: await b.wait(.4); await b.use(k.global_position.x + .3, k.global_position.z)
	if player.held != k and n < 3: await b.wait(2.0); return await _kanka(b, c, x, z, ox, oz, n + 1)      # odnesla ho bublina ke kamarádovi
	if player.held != k: b.bad("nezvedl kaňku " + c); return k
	await b.go(x + ox, z + oz, .12); await b.face(x, z); await b.tap("pouzit"); await b.wait(1.0); if k.nese: await b.face(x, z); await b.tap("pouzit"); await b.wait(1.0)      # stisk se ztratil v zásahu
	if k.nese: b.bad("nepostavil kaňku " + c)
	if k._ceka: await b.go(x + ox * 1.9, z + oz * 1.9); await b.until(func(): return k._n != null, 3.0, "kaňka začne")
	return k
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
	var k := await _kanka(b, "r", -25, -5.6); await b.bounce(k.global_position.x, k.global_position.z, -25.4, -9.0); await b.at(mrkev, 1, 0); await b.go(-22, -8.4); await b.go(-22, -5.6); await b.go(-21.6, -2.6); await b.use(-20.4, -2.8); await b.flag("zajic", 40.0); await b.until(func(): return not talking, 40.0); await b.wait(.6); await b.go(-23.4, -2.4); await b.flag("pa_oranzova")
## Nora z louky na výšinu (--cast=nora).
func _s_nora(b: Bot) -> void:
	zk_tabor(); Pruvodce.prijmi(self, "zajic", player.global_position); await _k(b, -24, 3)
	await b.go(-27.0, 4.0); await b.wait(1.5); await b.go(-26.4, 5.2); await b.use(-27.6, 5.2); await b.flag("hrab2", 12.0); await b.wait(.5); await b.use(-27.6, 5.2); await b.wait(1.5); await b.until(func(): return player.global_position.x > 20.0, 4.0, "nora na výšinu"); await b.go(27.0, -15.7); await b.use(27.8, -16.6); await b.wait(1.5); await b.until(func(): return player.global_position.x < 0.0, 4.0, "nora zpátky")
func _s_most(b: Bot) -> void:
	await b.go(-19, -4); await b.go(-18, -13.2); await b.go(-22, -13.4); await b.jump(-23.2, -16.4); await b.go(-23.2, -20)
	await b.carry(pm, [[-23.4, -23.4]], kost, -.9, .8); await b.flag("most"); await b.until(func(): return not talking); await b.wait(.4); await b.go(-21, -24); await b.go(-13, -24); await b.go(-10, -25); await b.flag("pa_cervena"); await b.go(-9, -18.5); await b.jump(-7, -18.5); await b.jump(-4.6, -18.5); await b.go(-1, -18.5)
	var k := await _kanka(b, "b", -1.2, -18.2, .95, 0); await b.lift(k._n, -4, -18.2); await b.go(-1, -18.8); await b.go(1.4, -17); await b.go(1, -12); await b.go(0, -8)
func _s_ostrov(b: Bot) -> void:
	if not get_flag("hrab3"):
		await b.go(1.6, 7); await b.go(.2, 8.6); await b.wait(1.5)
		for i in 4: if not get_flag("hrab3"): await b.use(-.9, 9.7); await b.wait(1.6)
		await b.flag("hrab3", 12.0); await b.wait(1.4)
	await b.go(.5, 9); await b.go(.5, 12.4); await b.go(3.4, 12.8, 1.3); await b.go(1, 12.8, .5); var k := await _kanka(b, "p", 1, 14.2, 0, -.95); 
	for q in enemies: if is_instance_valid(q) and q.global_position.distance_to(player.global_position) < 9.0 and not q is Boss: q.queue_free()      # odhánění kaňky by mu tu jeho přebarvilo
	if k: var e: Vector3 = k._n._pl._pts[-1]; await b.hop_on(k._n._pl, k._n.global_position.x, k._n.global_position.z, e.x, e.z, 1, 20.6)
	await b.go(1, 22.6); await b.flag("pa_fialova"); await b.wait(2.0); await b.go(1, 18); await b.go(1, 13); await b.go(6.4, 14.4); await b.jump(7.8, 17.0, .5); await b.wait(.3); await b.jump(6.4, 14.2, .5); await b.go(.5, 13); await b.go(.5, 9); await b.go(0, 7)
func _s_trni(b: Bot) -> void:
	await b.go(-5.6, 8.4); await b.go(-8.4, 10.5); await b.jump(-11.9, 10.5); await b.go(-14.5, 11.6)
	var k := await _kanka(b, "o", -14.5, 13.0, 0, -.95); await b.until(func(): return get_flag("trni"), 6.0, "trní spálené"); if k: k.odlet()
	await b.wait(1.4); await b.go(-14.5, 13); await b.go(-14.5, 18); await b.go(-18, 21); await b.flag("pa_zelena"); await b.go(-19.6, 18.4); await b.use(-20.6, 17.6); await b.wait(.8); await b.go(-14.5, 18); await b.go(-14.5, 12); await b.go(-12.8, 10.5); await b.go(-11.6, 10.5); await b.jump(-8.2, 10.5); await b.go(-5, 7.6); await b.go(0, 5)
func _s_haj(b: Bot) -> void:
	await b.go(8, -.5); await _do_haje(b); await b.go(21.6, -4.8); await b.go(23.6, -5.0); await b.melody(mel); await b.flag("mel"); await b.go(25.8, -4.4); await b.flag("pa_zluta")
	player.zas = {"r": 9}; player.set_color("r"); await b.go(24.6, 1.4); await b.go(25.2, 2.9); await b.brush(25.2, 4.4); await b.wait(.5); await b.bounce(25.2, 4.4, 28.2, 4.4); await b.go(28.6, 4.6); await b.wait(.4); await b.go(26.4, 5.2); await b.go(26.4, 2.4)
	await b.go(27.6, -3); player.zas = {"r": 9}; player.set_color("r"); await b.go(28, -6.2); await b.brush(28, -7.9); await b.flag("dvere"); await b.use(28, -7.9); await b.wait(1.4); await b.go(49.6, -7.8); await b.use(50.6, -8.6); await b.go(48, -8.4); await b.use(48, -9.9); await b.wait(1.4)
	await b.go(28.2, -2.6); var k := Kamarad.novy(self, "kanka", "y", player.global_position, player); await b.wait(1.0); await b.use(k.global_position.x + .3, k.global_position.z)
	for x in [31.3, 33.8, 36.3, 39.0]: await b.jump(x, -2.6, .4); await b.wait(.4)
	await b.wait(.4)
	for x in [36.3, 33.8, 31.3, 28.6]: await b.jump(x, -2.6, .4); await b.wait(.4)
	await b.throw_down()
func _s_bab(b: Bot) -> void:
	if Game.args.has("cast"): await _k(b, 23.4, 1.6)
	await b.go(23.4, 1.4); await b.go(23.4, 5.2); await b.crouch(true); await b.go(23.4, 9.0, .25, 20); await b.crouch(false); await b.go(20.4, 10.6); await b.go(17.4, 13.0); await b.go(16.9, 17.6); await sb.resit(b); await b.until(func(): return not talking, 20.0); await b.wait(.5); await b.go(26.6, 15.4); await b.flag("pa_hneda"); await b.go(22, 12.6); await b.go(22, 10); await b.go(13, 9.5); await b.flag("br_zkratka"); await b.wait(1.2); await b.go(6, 8.6); await b.go(1, 6)
func _s_vysina(b: Bot) -> void:
	if Game.args.has("cast"): await _k(b, 21.4, -1.6)
	await b.climb(st, 21.4, -10); await b.go(22.4, -11.4); await b.go(22.4, -14); await b.jump(22.4, -16.6); await b.go(22.8, s2.position.z); await b.use(s2.position.x, s2.position.z); await kb.resit(b); await b.flag("had", 30.0); await b.until(func(): return not talking, 30.0); await b.wait(1.0); await b.go(25.4, -17.4); await b.flag("pa_modra")
	await b.go(26.6, -21.6); await b.wait(1.5); for i in 4: if not _vec("prines")._busy and not ma("ruzova"): await b.go(26.8, -21.8); await b.use(27.8, -22.2)
	await b.flag("pa_ruzova", 12.0)
	await b.go(27.6, -21.6); var k := await _kanka(b, "b", 27.8, -23.4, 0, .95); await b.lift(k._n, 30.6, -23.2); await b.go(31.4, -23); await b.wait(.4); await b.go(28.2, -21.6); await b.go(19, -17); await b.go(15.6, -17)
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
	await b.go(5, -16); await b.go(2.4, -16); await b.flag("dost", 8.0); await b.wait(1.5); await b.go(.5, -18.5); await b.go(.5, -24); await b.go(.5, -34); await b.go(-2.4, -36); await b.use(-3.4, -35); await b.wait(.6); await b.go(-.2, -39.5); await b.go(-.2, -42); await b.flag("jezi"); await b.go(4.6, -39.5); await b.go(10, -39.5); await b.boss(boss_); await b.flag("boss"); await b.wait(1); await b.go(23, -39.5); await b.go(26.6, -39.5); await b.wait(.3); await b.until(func(): return jz != null and not talking, 60.0); await b.osvobod(jz); await b.go(30, -39.5, .8)
## Zkoušky vzhledu (--volej=).
## Zkouška vzhledu: --volej=zk_lekce --lekce=drep začne rovnou touto lekcí.
func zk_lekce() -> void:
	talking = false; uvod = false; var k := "l_" + str(Game.args.lekce); malba.splash(player.global_position, 16.0, 60.0)
	for q in ["predstaveno", "kosa", "posekano", "mluvil", "zajic", "zamek", "schody"]: if {"kosa": "l_skok", "posekano": "l_skok", "mluvil": "l_obarvi", "zajic": "l_vys", "zamek": "l_vys", "schody": "l_drep"}.get(q, "l_chuze") in _poradi(k): set_flag(q, true)
	for q in things: if q is Lekce and q.id != k and q.id in _poradi(k): q.hotovo = true; set_flag(q.id, true)
func zk_kosa() -> void: talking = false; malba.splash(player.global_position, 16.0, 60.0); player.pick(pk); await cekej(.4); var h := player.held; player.drop(false); ros.place(h)
func _poradi(k: String) -> Array: var o := things.filter(func(q): return q is Lekce).map(func(q): return q.id); return o.slice(0, o.find(k) + 1)
func zk_tabor() -> void: talking = false; Game.save.stripky = ["u11", "u12", "u21", "u22", "u31", "u41", "u42", "u43"]; set_flag("zajic", true); set_flag("had", true); if zajic: zajic.set_meta("odesel", true)
func zk_nese() -> void: talking = false; var k := Kamarad.novy(self, "kanka", "r", player.global_position + Vector3(1, 0, 0), player); player.pick(k)
func zk_pastelka() -> void: talking = false; for q in things: if q is Barvicka and q.global_position.distance_to(player.global_position) < 6.0: q.vezmi()
func zk_sest() -> void:
	talking = false; for i in 6: Kamarad.novy(self, "kanka", "rbygop"[i], player.global_position + Vector3([-2.6, 0, 2.6][i % 3], 0, -2.6 if i < 3 else 2.6), player)
func zk_hrab() -> void: zk_tabor(); Pruvodce.prijmi(self, "zajic", player.global_position + Vector3(-1, 0, 0)); await cekej(.3); _vec("hrab2").use(player)
func zk_les() -> void: zk_tabor(); Game.save.pastelky = ["cervena", "zluta", "modra", "ruzova"]
func zk_les_mapa() -> void: zk_les(); zk_mapa()
func zk_konec() -> void: zk_les(); Game.save.pismena = {"u11": [0, 1, 2], "u12": [0]}; finished = true; hud.results()
