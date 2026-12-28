extends Level
## 1-2: kalíšek a červené náčrty, pak rozcestí se třemi cestami v libovolném pořadí (hudební houby, voda se sovou, slovo ROSA). Každá dokreslí třetinu mostu.
## Tajná místa: římsa, skrýš za nakreslenými dveřmi, kameny pro žlutou kaňku, zahrada za studánkou a tři cíle poupěte.
var k1: Vec; var n1: Vec; var n2: Vec; var n3: Vec; var sova: Vec; var b1: Vec; var b2: Vec; var s2: Vec; var tr: Vec; var pk: Vec; var ros: Vec; var br: Node3D; var trn: Vec; var dv: Vec; var stu: Vec; var po: Vec; var prk: Vec; var lst: Vec; var hl: Hledac; var kb: Klubka
func build() -> void:
	title = "Muchomůrková stezka"; volno = true
	pole(-4, -3, 12, 6, 0); pole(8, -4, 8, 8, 0); pole(16, -4, 8, 8, 2.5); pole(20, -8, 4, 4, 2.5)
	pole(20, -12, 4, 4, 5.0); pole(24, -12, 8, 5, 5.0); dira(32, -12, 8, 5)
	_rozcesti(); _hudba(); _voda(); _nahoru(); _zahrada(); _skrys(); _konec()
	cesta([[-3, 0], [15, 0]], 2); cesta([[16, 0], [22, 0], [22, -8]], 2); cesta([[22, -10], [32, -9.5]], 2)
	start(-1, 0); _les()
	for h in [[30, -16], [84, -17]]: kulisa("houba_velka", h[0], h[1], {"plocha": 1.5, "meritko": 1.3})
	kulisa("domek_houba", 13, -8.5, {"plocha": 3, "h": .5}); kulisa("cedule", 12.6, -3.3, {"rot": -45})
	dej(Napoveda, 5, 0, {"veta": "u12_kalisek", "vzdy": true, "nez": "n1"}); dej(Napoveda, 20, -2, {"veta": "u12_houba", "nez": "n2"})
	k1 = dej(Kalisek, 10, -2.6, {"barva": "r"}); n1 = dej(Nacrt, 14.4, 0, {"barva": "r", "id": "n1", "v": 12.2}); n2 = dej(Nacrt, 22, -6, {"barva": "r", "id": "n2", "v": 12.2})
	rada_kapek(1, 0, 8, 0, 5); kap([[14.4, 0, 2], [14.4, 0, 3], [15.4, 0, 3.4]]); rada_kapek(18, 0, 22, 0, 3); kap([[22, -6, 4.6], [22, -7, 5.8]]); rada_kapek(24, -9.5, 31, -9.5, 4)
	nepritel("letavka", 21, 0, {}); nepritel("kanka", 28, -9, {"od": 1}); dej(Pismeno, 22.8, -4.6, {"cislo": 0, "y": 2.5})
	prk = dej(Plosina, 33.4, -9.5, {"kdyz": "prkno", "model": "prkno", "body": [[38.6, 5.0, -9.5]], "rychlost": 1.9, "cekani": 1.2})
	priznak.connect(func(k: String): if k in CESTY: _kus())
## Rozcestí: paseka, ze které vedou tři cesty v libovolném pořadí. Každá dokreslí třetinu mostu na druhou stranu.
const CESTY := ["mel", "had", "kosa"]
func _rozcesti() -> void:
	pole(40, -12, 14, 11, 5.0); dira(54, -10, 15, 7); cesta([[40, -9.5], [47, -7], [53, -6.5]], 2); cesta([[47, -7], [44, -13]], 2); cesta([[47, -7], [49, -1]], 2); cesta([[47, -7], [52, -13]], 2)
	for i in 3: dej(Most, 54 + i * 5, -6.5, {"y": 5.0, "delka": 5.0, "nacrt": true, "kdyz": "kus%d" % (i + 1), "malba": 7.0})
	dej(Kasna, 41.4, -3.4); kulisa("lampa", 45.6, -11.2); kulisa("lavicka", 48.4, -11.3); dej(Kalisek, 53.0, -10.6, {"barva": "r"}); dej(Napoveda, 45, -8, {"veta": "u12_rozcesti", "r": 3.2, "nez": "kus1"})
	rada_kapek(43, -8.6, 49, -6.6, 4); nepritel("kanka", 50, -4, {})
func _kus() -> void:
	var n := CESTY.filter(func(k): return get_flag(k)).size(); await get_tree().create_timer(.9, false).timeout
	for i in n: set_flag("kus%d" % (i + 1), true)
	await get_tree().create_timer(1.6, false).timeout; if not rychle(): jiskra_say("u12_kus%d" % n, true)
## 1. cesta vlevo nahoru: hudební houby. Za nimi je skála, na které jsou nakreslené dveře.
func _hudba() -> void:
	pole(42, -15, 3, 3, 5.0); pole(40, -26, 9, 11, 5.0); pole(40, -28, 9, 2, 7.9); pole(47, -21, 2, 3, 7.2); dira(49, -26, 1, 13); cesta([[43.5, -13], [43.5, -23]], 2)
	kulisa("strom_sova", 43, -32.5, {"plocha": 3.5, "h": 6.5}); dej(Napoveda, 43.5, -17.5, {"veta": "u12_melodie", "nez": "mel"})
	sova = dej(Melodie, 43.4, -24.2, {"skupina": "s", "id": "mel", "tony": [[0, 2, 4], [0, 2, 4, 2], [4, 2, 0, 3, 1, 4]]})
	for i in 5: if i % 2 == 0 or Game.diff == 2: dej(Zvonek, 40.9 + i * 1.4, -20.6 + (1.6 if i % 2 else 0.0), {"ton": i, "skupina": "s"})
	dv = dej(KresbaDvere, 47.4, -25.9, {"id": "dvere", "kam": [54, -37.6]}); dej(Napoveda, 47.2, -23.6, {"veta": "u12_dvere", "nez": "dvere", "r": 2.0})
	nepritel("kanka", 45.5, -17.6, {}); dej(Pismeno, 48, -19.4, {"cislo": 1, "znak": "E"}); tajne("rimsa", 48, -19.5); kap([[43.5, -14.5], [43.5, -16.5]])
## 2. cesta vpravo dolů: voda, sova s klubky a zkratka zpátky na paseku.
func _voda() -> void:
	pole(47, -1, 5, 3, 5.0); pole(45, 2, 10, 6, 5.0); voda(55, 2, 3, 6, 4.4); voda(52, -1, 6, 3, 4.4); pole(58, 0, 9, 9, 5.0); pole(58, -5, 3, 5, 5.0)
	cesta([[49, -1], [49.5, 4], [55, 5]], 2); cesta([[58, 4.5], [62, 4.5], [59.5, -4]], 2); dej(Most, 54, -3.5, {"y": 5.0, "delka": 4.0, "kdyz": "had"})
	dej(Napoveda, 52.4, 4.5, {"veta": "u12_voda"}); dej(Napoveda, 62, 4, {"veta": "u12_hadanka", "nez": "had"}); rada_kapek(60, 7.5, 66, 7.5, 4); rada_kapek(49.4, -.5, 49.4, 2.5, 3)
	b1 = dej(Bedna, 52.5, 5.5, {}); b2 = dej(Bedna, 51.5, 3.5, {"od": 1}); nepritel("letavka", 48, 4.5, {"od": 1}); nepritel("pichlous", 64, 1, {"od": 1, "trasa": [[60, 1], [65.5, 1]]})
	s2 = dej(Npc, 64, 1.6 if Game.diff == 0 else 2.6, {"model": "sova", "vyska": .9, "reci": ["sova_u12"], "zada": "had_nitka", "hra": "klub", "dokresli": "u12", "dil": ["dar_bryle"], "vidi": ["sova_vidi"], "po": ["sova_ano"], "jde": "jde_sova", "id": "had", "stripek": "u12"}); dej(Predloha, 61.2, 5.0, {"k": "u12"}); _klubka()
	stu = dej(Studanka, 46.6, 5.6, {"id": "studna"}); dej(Napoveda, 47.4, 4.6, {"veta": "studna_1", "nez": "studna", "r": 1.6})
## 3. cesta rovně nahoru: houba, plošina a slovo ROSA. Kosa prosekne trní a otevře seskok zpátky k rozcestí.
func _nahoru() -> void:
	pole(50, -19, 4, 7, 5.0); pole(50, -24, 4, 5, 7.5); dira(54, -24, 7, 5); pole(61, -26, 7, 10, 7.5); pole(54, -19, 7, 3, 7.5); pole(63, -28, 4, 2, 9.35); cesta([[52, -13], [52, -22]], 2); cesta([[61, -21.5], [66, -20]], 2)
	n3 = dej(Nacrt, 52, -17.6, {"barva": "r", "id": "n3", "v": 12.2}); lst = dej(Plosina, 55.2, -21.5, {"model": "list_plosina", "meritko": 1.25, "body": [[59.8, 7.5, -21.5]], "rychlost": 1.6}); kap([[52, -17.6, 7.2], [52, -19, 8.2]])
	ros = dej(Slovo, 66.6, -23.2, {"slovo": "ROSA", "cil": "KOSA", "id": "kosa", "model_z": "rosa", "model_do": "kosa", "vec": [0, 0, 0], "pis": [0, 2.3, 0], "kol_z": [[1.2, .8, .9, 0, .4, 0]], "po": _kosa, "znovu": true, "tajne": {"B": ["BOSA", Taj.bosa.bind(self)], "V": ["VOSA", Taj.vosa.bind(self)]}}); dej(Nosit, 66.6, -18.4, {"model": "pismeno_V", "odstin": "ff7a4d"}); dej(Stranka, 65, -27); pk = dej(Nosit, 62.4, -18.2, {"model": "pismeno_K", "odstin": "ff7a4d"}); dej(Nosit, 62.2, -24.6, {"model": "pismeno_B", "odstin": "ff7a4d"})
	trn = dej(Brana, 60.3, -17.5, {"druh": "trny", "kdyz": "kosa"}); dej(Napoveda, 64.4, -21.5, {"veta": "u12_rosa", "nez": "kosa"}); kap([[58, -17.5], [56, -17.5], [54.6, -17.5]]); nepritel("kanka", 65, -19.4, {})
	# skryté kameny: ukáže je jen žlutá kaňka
	dira(68, -26, 8, 9); for i in 3: dej(Skryta, 69.2 + i * 2.5, -21.5, {"y": 7.5})
	pole(76, -23, 3, 3, 7.5); dej(Truhla, 77.6, -21.5, {}); tajne("tma", 77.2, -21.5); dej(Napoveda, 66.6, -21.4, {"veta": "u12_tma", "r": 1.7, "kdyz": "kosa"})
## Zahrada: cesta k ní se objeví, až děti naplní studánku. Každá barva poupěte vede jinam.
func _zahrada() -> void:
	dira(45, 8, 4, 3); dira(43, 17, 8, 4); dira(39, 15, 4, 6); pole(43, 11, 8, 6, 5.0); dej(Most, 47, 8, {"y": 5.0, "osa": "z", "delka": 3.0, "kdyz": "studna"}); tajne("zahrada", 47, 12.5, 2.4)
	po = dej(Poupe, 47, 13.5, {"id": "pou", "v": 14.6, "h": 2.4, "delka": 8.0, "osa": "z", "smer": [-1, 0], "body": [[47, 6.0, 17.6], [39.6, 6.4, 17.6]], "rychlost": 2.1, "cekani": 1.8})
	pole(49, 11, 2, 2, 9.2); pole(49, 13, 2, 2, 7.4); pole(41, 12, 2, 3, 7.4); pole(46, 21, 3, 3, 5.0); pole(36, 16, 3, 3, 6.4); dej(Truhla, 50.2, 11.8, {}); dej(Truhla, 47.5, 22.8, {}); dej(Truhla, 36.8, 16.7, {}); kap([[41.7, 12.6], [41.7, 13.4], [41.7, 14.2], [50.2, 14.2], [49.6, 13.6]])
	tajne("vez", 50, 12); tajne("ostrov", 47.5, 22.4); tajne("oblak", 37.5, 17.5); dej(Napoveda, 47, 11.6, {"veta": "poupe_1", "r": 1.8, "nez": "pou_r|pou_b|pou_y|pou_g|pou_o|pou_p"})
	dej(Stopa, 48.94, 14.1, {"y": 6.4, "natoc": -90, "svetlo": true, "ikony": ["mysak", "poupe", "barva:y"], "id": "stopa2"})
## Skrýš za nakreslenými dveřmi.
func _skrys() -> void:
	pole(50, -40, 8, 5, 5.0); pole(50, -42, 8, 2, 8.0); dej(KresbaDvere, 54, -39.9, {"par": "dvere", "barva": "r", "kam": [47.2, -24.4]}); dej(Stopa, 51.6, -39.9, {"y": 6.45, "ikony": ["zaba", "poupe", "barva:g"], "id": "stopa1"}); dej(Truhla, 56.6, -38.6, {}); tajne("skrys", 54, -37.6, 3.0)
	kulisa("pastelky_obri", 60.5, -41, {"plocha": 1.6, "h": 5.0, "meritko": .5}); dej(Kulisa, 50.8, -36.2, {"model": "papirky"}); dej(Kulisa, 57.2, -36.4, {"model": "hobliny"}); kap([[52.4, -36.4], [54, -36], [55.6, -36.4]])
## Za mostem: chodba, kterou prohledává ruka.
func _konec() -> void:
	pole(69, -11, 8, 7, 5.0); pole(77, -11, 21, 9, 5.0); pole(98, -10, 7, 7, 5.0); cesta([[69, -6.5], [103, -6.5]], 2)
	tr = dej(Truhla, 75.4, -9.5, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 70, -10); nepritel("letavka", 72, -5.4)
	for h in UKRYT: dej(Kulisa, h[0], h[1], {"model": "houba_velka", "meritko": 1.35, "kol": [.8, 2.0, .8], "rot": h[0] * 40.0})
	hl = dej(Hledac, 87, -6.5, {"zona": [77.4, -11, 97.6, -2], "zpet": [75.6, -6.5], "ukryty": UKRYT, "trasa": [[79, -8], [87, -5], [96.4, -8], [88, -8.4], [79, -4.6]] if Game.diff > 0 else [[79, -6.5], [96.4, -6.5]], "rychlost": 3.4}); rada_kapek(78.5, -6.5, 96, -6.5, 8); dej(Napoveda, 76, -6.5, {"veta": "ruka_1"})
	dvere_spolu(71.6, -6.5, [1, 0]); dej(Kasna, 74.6, -4.8); dej(Cil, 101.6, -6)
const UKRYT := [[81, -8.4, 1.5], [85.6, -4.4, 1.5], [90.2, -8.4, 1.5], [94.6, -4.4, 1.5]]
## Jiskra ukazuje nejdřív cestu, na které hráči zrovna jsou, na pasece pak první nehotovou.
func kroky() -> Array:
	var h := player.global_position; if h.x < 39.0: return ["n1", "n2"] if h.x < 18.0 else ["n2"] if h.x < 24.0 else []
	var v := [["mel"], ["had"] if h.x > 57.5 and h.z > -5.2 or things.any(func(q): return q is Bedna and q.floating) else ["@bedna", "had"], ["n3", "kosa"] if h.y < 7.0 else ["kosa"]]; var i := 0
	if h.z > -1.0 or h.x > 57.5 and h.z > -5.2: i = 1
	elif h.z < -13.0 and h.x > 49.5: i = 2
	v.push_front(v.pop_at(i)); return v[0] + v[1] + v[2] if h.x < 69.0 or h.z > -2.0 or h.z < -12.0 else []
## Tři klubka se zamotanými nitkami. Tu první drží sova.
func _klubka() -> void:
	var a := [[63.5, 2.3], [61.8, 2.4], [60.5, 3.6], [61.4, 5.1], [63.3, 4.6], [65.0, 5.2], [65.4, 6.6], [63.9, 7.6]]
	if Game.diff == 1: a = [[63.4, 3.2], [61.8, 2.0], [60.3, 3.2], [61.2, 5.2], [63.6, 5.6], [64.8, 4.2], [66.0, 5.4], [65.0, 6.8], [63.9, 7.7]]
	if Game.diff == 2: a = [[63.4, 3.2], [61.8, 2.0], [60.3, 3.2], [61.2, 5.2], [63.6, 5.6], [64.6, 4.2], [63.2, 3.9], [62.4, 5.6], [64.0, 6.8], [66.0, 6.0], [65.6, 7.4], [63.9, 7.9]]
	var n := [a, [[65.9, 1.0], [65.7, 3.0], [64.0, 3.9], [62.2, 3.7], [62.5, 5.9], [61.2, 6.5], [59.9, 7.0]], [[62.3, .8], [60.8, 1.6], [61.6, 4.2], [63.6, 6.4], [65.0, 6.2], [66.1, 7.6]]]
	if Game.diff == 2: n.append([[59.3, 3.6], [61.4, 4.2], [63.0, 2.6], [65.0, 3.2], [65.2, 1.4]])
	kb = dej(Klubka, 63, 4.5, {"id": "klub", "kdyz": "had_hra", "zona": [58, 0, 67, 9], "nitky": n}); _keep_r.append([Vector2(62.6, 4.4), 4.6])
## Les obřích muchomůrek: vyhlídka hned na začátku, pak rostou podél celé stezky, u kamery jen hluboko pod ní.
func _les() -> void:
	vyhled(2.0, 0, 7.5, {"sklon": -6.0, "odstup": 27.0, "zdvih": 3.0, "volno": 12.0, "luna": Vector4(.20, .13, .035, 1.0)})
	dej(Dokresli, 2.0, 0); kulisa("muchomurka_obri", 4, -6.4, {"plocha": 2.6, "h": .5}, Muchomurka)
	for o in [["muchomurka_vysoka", 8.4, 17.0, -4.0, 1.25, 30], ["muchomurka_obri", -12.5, 22.0, -5.0, 1.0, -20], ["muchomurka_vysoka", -7.5, 30.0, -4.0, 1.35, 90], ["muchomurka_obri", 6.0, 34.0, -4.0, 1.5, 60], ["muchomurka_vysoka", -19.0, 36.0, -5.0, 1.8, 10]]:
		var n := obr(o[0], 2, 0, o[1], o[2], o[3], o[4], o[5]); var lu: Node3D = n.find_child("lupeny", true, false); Mats.flash(n, Color(.42, .60, .74, clampf(o[2] / 60.0 - .10, 0, .5))); Mats.flash(lu, Color(1, .74, .42, clampf(o[2] / 60.0 - .2, 0, .4))); Mats.glow(lu, .35)
	kulisa("muchomurka_vysoka", 17.4, -8.2, {"plocha": 2.0, "h": 2.5, "vys": 9.0, "okruh": 3.6, "rot": 20}, Muchomurka)
	kulisa("muchomurka_obri", 34.5, -21, {"plocha": 4.0, "h": -2.0, "rot": 40, "dosah": 13.0}, Muchomurka)
	kulisa("muchomurka_obri", 72, -31, {"plocha": 2.4, "h": 6.0, "rot": -45}, Muchomurka); kulisa("muchomurka_vysoka", 70, 13.5, {"plocha": 4.4, "h": -5.0, "vys": 9.0, "okruh": 3.6, "rot": 60, "dosah": 12.0, "svetlo": false}, Muchomurka)
	for h in [[83, 3.4, -7.0], [92.5, 4.4, -8.0]]: kulisa("muchomurka_vysoka", h[0], h[1], {"plocha": 4.4, "h": h[2], "vys": 9.0, "okruh": 3.6, "rot": h[0] * 30.0, "dosah": 12.0, "svetlo": false}, Muchomurka)
	kulisa("muchomurka_obri", 105, -13.4, {"plocha": 2.6, "h": 5.5}, Muchomurka)
	dej(Houbicky, 0, 0, {"mista": [[40.6, -25.4], [42.0, -25.5], [45.6, -25.5]], "ton": 0}); dej(Houbicky, 0, 0, {"mista": [[98.6, -9.3], [99.8, -9.5], [101.0, -9.4], [102.2, -9.5], [103.4, -9.3], [104.3, -8.4]], "ton": 0})
## Kosa vyletí, dvakrát sekne do trní a zapíchne se do země.
func _kosa() -> void:
	var k: Node3D = ros._b; var a := k.position; var t := create_tween(); t.tween_property(k, "position", a + Vector3(1.0, 1.0, 1.7), dl(.4)).set_trans(Tween.TRANS_BACK)
	for i in 2: t.tween_callback(Zvuk.play.bind("stetec", .8)); t.tween_property(k, "rotation:y", TAU * (i + 1), dl(.45)).set_trans(Tween.TRANS_CUBIC)
	await t.finished; burst(trn.global_position + Vector3.UP, Color(.4, .7, .3), 24)
	var q := create_tween(); q.tween_property(k, "position", a + Vector3(-.4, 0, -.9), dl(.4)); q.parallel().tween_property(k, "rotation:y", 0.0, dl(.4)); await q.finished
func began() -> void:
	br = Mats.model("mostek_kamenny"); add_child(br); br.position = Vector3(36, 4.9, -9.5); br.scale = Vector3(1.72, .7, 1.3)
func _process(dt: float) -> void:
	super(dt)
	if player and not get_flag("prkno") and hraci.any(func(h): return h.global_position.x > 27.4 and h.is_on_floor()) and not talking: set_flag("prkno", true); Pribeh.prepis(self, Vector3(35, 5, -9.5), Vector3(38, 6.1, -9.5), "sk12_1", "sk12_2", _bez_mostu, ["sk12_3", "sk12_4"])
func _bez_mostu() -> void:
	cam.shake = .6; Zvuk.play("bedna_dopad", .6); burst(br.position + Vector3.UP, Color("4a3b86"), 30); var t := create_tween().set_parallel(); t.tween_property(br, "position:y", -9.0, dl(.9)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); t.tween_property(br, "rotation:z", .5, dl(.9)); await t.finished; br.queue_free()
func solve(b: Bot) -> void:
	await b.at(k1, 0, 1, true); await b.go(12.8, 0); await b.brush(14.4, 0); await b.wait(.5); await b.bounce(14.4, 0, 17.2, 0); await b.go(22, -1); await b.go(22.8, -4.4); await b.go(22, -4.4); await b.brush(22, -6); await b.wait(.5); await b.bounce(22, -6, 22, -9.2)
	await b.go(28.4, -9.5); await b.until(func(): return not talking, 60.0); await b.go(31.2, -9.5); await b.until(func(): return absf(prk.global_position.x - 33.4) < .3); await b.jump(33.4, -9.5); await b.until(func(): return prk.global_position.x > 38.3); await b.jump(41, -9.5)
	await b.go(43.5, -10); await b.go(43.5, -20); await b.melody(sova); await b.flag("mel"); await b.go(45, -18); await b.go(43.5, -16); await b.go(43.5, -11); await b.go(49, -5)
	await b.go(49.4, 2.8, .3); await b.go(49.4, 5.5); await b.push(b1, 1, 0, 3); await b.wait(1)
	await b.go(54.4, 5.5); await b.jump(55.5, 5.5, .5); await b.jump(59.2, 5.5); await b.go(62.8, s2.position.z); await b.use(s2.position.x, s2.position.z); await kb.resit(b); await b.flag("had", 30.0); await b.until(func(): return not talking, 30.0); await b.go(59.5, 1); await b.go(59.5, -3.5); await b.wait(1.5); await b.go(52.6, -3.5); await b.go(52, -9.2)
	await b.brush(53.0, -10.6); await b.go(52, -15.8); await b.brush(52, -17.6); await b.wait(.5); await b.bounce(52, -17.6, 52, -20.6); await b.go(53.3, -21.5); await b.until(func(): return lst.global_position.x < 55.4); await b.jump(55.2, -21.5); await b.until(func(): return lst.global_position.x > 59.6); await b.jump(62, -21.5)
	await b.carry(pk, [[64.6, -21.0]], ros, -.6, 1.4); await b.flag("kosa"); await b.until(func(): return not talking, 30.0); await b.wait(1.2); await b.go(62, -17.6); await b.go(55, -17.6); await b.go(52.8, -15.4); await b.go(52, -7.5); await b.flag("kus3"); await b.wait(2.0)
	if Game.args.has("tajna"): await _tajna(b)
	await b.go(53, -6.5); await b.go(61, -6.5); await b.go(70, -6.5); await b.dvere(71.6, -6.5); await b.go(73.6, -9.0); await b.use(75.4, -9.5); await b.wait(1); await b.go(75.4, -6.5); await _ruka(b); await b.go(100.8, -6.4, .8)
## Zkouška tajných míst (--tajna): dveře na skále, studánka a všech šest barev poupěte.
func _tajna(b: Bot) -> void:
	player.zas = {"r": 9, "b": 9, "y": 9}; await b.go(52, -9); await b.go(43.5, -10); await b.go(43.5, -18); await b.go(46.6, -23.6); player.set_color("r"); await b.brush(47.4, -25.9); await b.flag("dvere"); await b.use(47.4, -25.9); await b.wait(1.2); await b.go(54, -37.0); await b.go(56.2, -37.6); await b.use(56.6, -38.6); await b.go(54, -38.2); await b.use(54, -39.9); await b.wait(1.2); await b.go(43.5, -18); await b.go(43.5, -10); await b.go(49, -5); await b.go(49.4, 3)
	await b.go(52, -7.5); await b.go(52, -15.8); await b.bounce(52, -17.6, 52, -20.6); await b.go(53.3, -21.5); await b.until(func(): return lst.global_position.x < 55.4); await b.jump(55.2, -21.5); await b.until(func(): return lst.global_position.x > 59.6); await b.jump(62, -21.5); await b.go(66.4, -21.5); var ka := Kamarad.novy(self, "kanka", "y", player.global_position + Vector3(-.9, 0, 0), player); await b.wait(1.0); await b.use(ka.global_position.x + .01, ka.global_position.z); if player.held != ka: b.bad("nezvedl žlutou kaňku")
	await b.go(67.4, -21.5); await b.wait(.8)
	for x in [69.2, 71.7, 74.2, 76.8]: await b.jump(x, -21.5, .4)
	await b.wait(.4)
	for x in [74.2, 71.7, 69.2, 67.0]: await b.jump(x, -21.5, .4)
	await b.tap("pouzit"); await b.wait(1.0); if player.held: b.bad("nepostavil žlutou kaňku")
	await b.go(62, -17.6); await b.go(55, -17.6); await b.go(52.8, -15.4); await b.go(52, -7.5); await b.go(49, -5); await b.go(49.4, 3)
	Game.save.kapky = 200; await b.go(47.4, 4.2); await b.use(46.6, 5.6); await b.flag("studna"); await b.wait(2.5); await b.go(47.9, 6.6); await b.go(47.2, 12.0)
	for c in ["r", "y", "g", "p", "b"]:
		await b.go(46.6, 12.0); player.zas = {c: 3}; player.set_color(c); await b.brush(47, 13.5); await b.flag("pou_" + c); await b.wait(.6)
		if c == "r": await b.bounce(47, 13.5, 49.7, 12.2); await b.go(47, 11.6)
		if c == "y": await b.go(47, 22.0); await b.go(47, 12.6)
		if c == "g": await b.climb(po, 41.9, 13.4); await b.go(44, 13.4); await b.go(46.4, 11.8)
		if c == "p": await b.hop_on(po._pl, 47, 13.5, 39.6, 17.6, 37.6, 17.4); await b.until(func(): return "oblak" in nalezena(), 3.0, "ostrov s obláčkem"); await b.hop_on(po._pl, 39.6, 17.6, 47, 13.5, 45.4, 12.4)
		if c == "b": await b.lift(po, 49.6, 13.9); await b.go(47.6, 15.4); await b.go(46.6, 15.4)
		if c == "b": await b.until(func(): return nalezena().size() == tajna.size() or not "rimsa" in nalezena(), 2.0, "všechna tajná místa"); print("TAJNA ", nalezena(), " z ", tajna.map(func(q): return q[0]))
		if c != "b": player.set_color(""); player.saje = c; await b.brush(47, 13.5); await b.until(func(): return not po.done)
func _ruka(b: Bot) -> void:
	await b.hledac(hl, [[81, -7.2], [85.6, -5.6], [90.2, -7.2], [94.6, -5.6], [99.2, -6.4]])
## Zkouška vzhledu: rozjitá nitka.
func zk_kl() -> void: set_flag("had_hra", true); kb._k = kb._b[0].size() / 2; kb._rek = true; player.global_position = kb._b[0][kb._k + 2]
