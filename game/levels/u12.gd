extends Level
## 1-2: kalíšek a červené náčrty, pružicí houby, písnička na oslavu, bedny do vody, sova, ROSA → KOSA a na závěr záchrana kapely.
## Jedna cesta. Perníčci s dárkem jdou stejným směrem a u každé překážky ukážou, co nejde: zeď je vysoká, bez písničky je zavřeno, ve vodě by se rozmočili.
## Tajná místa: skrýš za dveřmi nakreslenými na skále a zahrádka za vyschlou studánkou.
var k1: Vec; var n1: Vec; var n2: Vec; var n3: Vec; var sova: Vec; var b1: Vec; var b2: Vec; var s2: Vec; var tr: Vec; var pk: Vec; var ros: Vec; var br: Node3D; var hl: Hledac; var kb: Klubka
func build() -> void:
	title = "Muchomůrková stezka"
	pole(-4, -3, 12, 6, 0); pole(8, -4, 8, 8, 0); pole(16, -4, 8, 8, 2.5); pole(20, -8, 4, 4, 2.5)
	pole(20, -12, 4, 4, 5.0); pole(24, -12, 8, 5, 5.0)
	voda(32, -12, 8, 5, 3.7); pole(40, -13, 11, 9, 5.0); pole(44, -4, 5, 5, 5.0)
	pole(45, 1, 3, 1, 5.0); pole(42, 2, 9, 6, 5.0); voda(51, 2, 4, 6, 4.4); pole(55, 0, 8, 9, 5.0)
	pole(63, 3, 1, 3, 5.0); pole(64, 0, 9, 9, 5.0); pole(66, -4, 4, 4, 5.0); pole(66, -9, 4, 5, 7.5); dira(70, -9, 7, 5); pole(77, -11, 7, 9, 7.5); pole(84, -8, 1, 3, 7.5); pole(85, -11, 8, 9, 7.5); pole(79, -13, 4, 2, 8.7); pole(93, -11, 21, 9, 7.5); pole(114, -10, 7, 7, 7.5)
	pole(48, -15, 4, 2, 8.4); pole(46, -34, 8, 5, 5.0); pole(46, -36, 8, 2, 8.0)      # skrýš za dveřmi
	pole(78, 3, 6, 6, 5.0); dira(73, 4, 5, 4)      # zahrádka za studánkou
	cesta([[-3, 0], [15, 0]], 2); cesta([[16, 0], [22, 0], [22, -8]], 2); cesta([[22, -10], [32, -9.5]], 2); cesta([[40, -9], [46.5, -8], [46.5, 5], [51, 5]], 2); cesta([[55, 4.5], [68, 4.5], [68, -9]], 2); cesta([[77, -6.5], [119, -6.5]], 2)
	start(-1, 0)
	_les()
	for h in [[30, -16], [84, -15]]: kulisa("houba_velka", h[0], h[1], {"plocha": 1.5, "meritko": 1.3})
	kulisa("gramofon", 54.6, -8.8, {"plocha": 2.7, "h": 5.4, "druh": "gramofon", "kdyz": "mel"}, Atrakce)      # rozehraje se, jakmile děti zahrají písničku
	kulisa("domek_houba", 13, -8.5, {"plocha": 3, "h": .5}); kulisa("strom_sova", 45, -17.5, {"plocha": 3.5, "h": 5.5}); kulisa("studna", 74, -4, {"plocha": 2}); kulisa("lampa", 44, -3.5); kulisa("cedule", 12.6, -3.3, {"rot": -45, "znak": "dort", "znak_y": 1.3}); kulisa("cedule", 56.0, .8, {"rot": -45, "znak": "dort", "znak_y": 1.3}); kulisa("vlajky", 26.5, -12.6, {"plocha": 1.2, "h": 5.0, "rot": -45}); kulisa("vlajky", 95, -11.8, {"plocha": 1.2, "h": 7.5, "rot": -45})
	dej(Napoveda, 5, 0, {"veta": "u12_kalisek", "vzdy": true, "nez": "n1"}); dej(Napoveda, 20, -2, {"veta": "u12_houba", "nez": "n2"}); dej(Napoveda, 44, -9, {"veta": "u12_melodie", "nez": "mel", "kdyz": "h7"}); dej(Napoveda, 49, 4.5, {"veta": "u12_voda", "nez": "@bedna", "kdyz": "h8"}); dej(Napoveda, 58, 4, {"veta": "u12_hadanka", "nez": "had_hra|had"})
	k1 = dej(Kalisek, 10, -2.6, {"barva": "r"}); n1 = dej(Nacrt, 14.4, 0, {"barva": "r", "id": "n1", "v": 12.2}); n2 = dej(Nacrt, 22, -6, {"barva": "r", "id": "n2", "v": 12.2})
	rada_kapek(1, 0, 8, 0, 5); kap([[14.4, 0, 2], [14.4, 0, 3], [15.4, 0, 3.4]]); rada_kapek(18, 0, 22, 0, 3); kap([[22, -6, 4.6], [22, -7, 5.8]]); rada_kapek(24, -9.5, 31, -9.5, 4); rada_kapek(46.5, -3, 46.5, 0, 3); rada_kapek(56, 7.5, 62, 7.5, 4); rada_kapek(66, 7, 71, 7, 3); rada_kapek(79, -6.5, 83, -6.5, 3)
	nepritel("letavka", 21, 0, {}); nepritel("kanka", 28, -9, {"od": 1}); nepritel("letavka", 45, 4.5, {"od": 1}); nepritel("kanka", 66, 6); nepritel("kanka", 71, 2, {"od": 1}); nepritel("letavka", 88, -5); nepritel("pichlous", 60, 1, {"od": 1, "trasa": [[56, 1], [61.5, 1]]})
	dej(Plosina, 33.4, -9.5, {"kdyz": "prkno", "model": "prkno", "body": [[38.6, 5.0, -9.5]], "rychlost": 1.9, "cekani": 1.2})
	sova = dej(Melodie, 46, -12, {"model": "notovy_stojan", "skupina": "s", "id": "mel", "tony": [[0, 2, 4], [0, 2, 4, 2], [4, 2, 0, 3, 1, 4]]})
	for i in 5: if i % 2 == 0 or Game.diff == 2: dej(Zvonek, 42 + i * 1.9, -9.2 + (.9 if i % 2 else 0.0), {"ton": i, "skupina": "s"})
	dej(Brana, 46.5, 1.5, {"osa": "z", "kdyz": "mel"}); dej(Kasna, 43.2, 6.6)
	b1 = dej(Bedna, 48.5, 5.5, {"id": "@bedna", "plav": [1.5, 0]}); b2 = dej(Bedna, 47.5, 3.5, {"od": 1, "id": "@bedna", "plav": [1.5, 0]})
	s2 = dej(Npc, 60, 1.6 if Game.diff == 0 else 2.6, {"model": "sova", "vyska": .9, "reci": ["sova_u12"], "zada": "had_nitka", "hra": "klub", "dokresli": "u12", "dil": ["dar_bryle"], "vidi": ["sova_vidi"], "po": ["u12_nitka", "sova_ano"], "jde": "jde_sova", "id": "had", "stripek": "u12", "stoji": true}); dej(Brana, 63.5, 4.5, {"kdyz": "had"}); dej(Predloha, 57.2, 5.0, {"k": "u12"}); _klubka()
	dej(Kalisek, 70.5, 3.4, {"barva": "r"}); n3 = dej(Nacrt, 68, -2.6, {"barva": "r", "id": "n3", "v": 12.2}); dej(Plosina, 71.2, -6.5, {"model": "list_plosina", "meritko": 1.25, "body": [[75.8, 7.5, -6.5]], "rychlost": 1.6})
	dej(Pismeno, 22.8, -4.6, {"cislo": 0, "y": 2.5}); dej(Pismeno, 50.2, -10.4, {"cislo": 1, "znak": "E"}); ros = dej(Slovo, 82.6, -8.2, {"slovo": "ROSA", "cil": "KOSA", "id": "kosa", "model_z": "rosa", "model_do": "kosa", "vec": [0, 0, 0], "pis": [0, 2.3, 0], "kol_z": [[1.2, .8, .9, 0, .4, 0]], "po": _kosa, "znovu": true, "tajne": {"B": ["BOSA", Taj.bosa.bind(self)], "V": ["VOSA", Taj.vosa.bind(self)]}}); dej(Nosit, 82.6, -4.0, {"model": "pismeno_V", "odstin": "ff7a4d"}); dej(Stranka, 81, -12); pk = dej(Nosit, 78.4, -3.0, {"model": "pismeno_K", "odstin": "ff7a4d"}); dej(Brana, 84.5, -6.5, {"druh": "trny", "kdyz": "kosa"}); dej(Napoveda, 80.6, -6.5, {"veta": "u12_rosa", "nez": "kosa"})
	dej(Nosit, 78.2, -9.6, {"model": "pismeno_B", "odstin": "ff7a4d"})
	tr = dej(Truhla, 91.4, -9.5, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 86, -10)
	for h in UKRYT: dej(Kulisa, h[0], h[1], {"model": "houba_velka", "meritko": 1.35, "kol": [.8, 2.0, .8], "rot": h[0] * 40.0})
	hl = dej(Hledac, 103, -6.5, {"zona": [93.4, -11, 113.6, -2], "zpet": [91.6, -6.5], "ukryty": UKRYT, "trasa": [[95, -8], [103, -5], [112.4, -8], [104, -8.4], [95, -4.6]] if Game.diff > 0 else [[95, -6.5], [112.4, -6.5]], "rychlost": 3.4}); rada_kapek(94.5, -6.5, 112, -6.5, 8)
	dvere_spolu(46.5, -1.6, [0, 1]); _hoste(); _tajne()
	dej(Kasna, 87, -3.4); dej(Cil, 117.6, -6)
## Perníčci s dárkem a malý perníček, který s houbami zkouší písničku.
func _hoste() -> void:
	for i in 2:
		var o: float = i * .95; var dar := {"nese": "darecek"} if i == 0 else {}
		dej(Host, 12.6 - o, 2.2 + o * .6, {"usek": 1, "druh": "pernicek", "mer": 1.35 - .25 * i, "dela": "zkousi" if i else "stoji", "kdyz": "n1", "cesta": [[14.2, .9], [14.4, 0], [17.6, .2 + o, 2.5, 1], [20.6, -4.6 + o]], "slysi": 6.0,
			"dal": {"usek": 2, "dela": "zkousi" if i else "stoji", "kdyz": "n2", "cesta": [[22.0, -5.0], [22.0, -6.0], [22.0, -9.4, 5.0, 1], [31.4, -9.6], [33.4, -9.5, 5.36], [36.0, -9.5, 5.58], [38.6, -9.5, 5.36], [41.4, -9.0], [43.4, -5.6], [45.6, -3.0], [48.0 + .3 * i, -2.5 - i]],
			"dal": {"usek": 3, "dela": "mava", "kdyz": "mel", "cesta": [[46.5, -2.9], "sp465", [46.5, -.4], [46.5, 2.8], [48.9 + i * .7, 6.9 - i * 4.5]],
			"dal": {"usek": 4, "dela": "mava" if i else "stoji", "kdyz": "@bedna", "cesta": [_k_vode, _na_bednu, _za_vodu, [58.4, 7.6 + o * .5]]}.merged({"id": "h8", "rec": "host_11", "dik": "host_12"} if i == 0 else {}).merged({
			"dal": {"usek": 5, "dela": "mava", "kdyz": "had", "id": "", "cesta": [[62.4, 4.6], [66, 4.6], [66.6 - i * .9, 1.4 + i * .5]],
			"dal": {"usek": 6, "dela": "zkousi" if i else "stoji", "kdyz": "n3", "cesta": _na_houbu(i)}}})}}}.merged({"id": "h5", "rec": "host_5", "dik": "host_6"} if i == 0 else {}).merged(dar))
	dej(Host, 44.6, -6.4, {"id": "h7", "druh": "pernicek", "mer": 1.15, "dela": "diriguje", "rec": "host_7", "slysi": 6.5, "kdyz": "mel", "dik": "host_8", "cesta": [[46.4, -4.4], [46.5, -3.4], "sp465", [46.5, 1.4], [44.6, 5.2]],
		"dal": {"dela": "mava", "id": "", "kdyz": "@bedna", "cesta": [_k_vode, _na_bednu, _za_vodu, [56.8, 6.8]],
		"dal": {"dela": "mava", "kdyz": "had", "cesta": [[60.4, 4.8], [66, 4.8], [70.2, 1.2]], "dal": {"dela": "mava", "kdyz": "n3", "cesta": _na_houbu(2)}}}})
## Přes červenou houbu nahoru na polici.
func _na_houbu(i: int) -> Array: return [[68, -1.0], [68, -2.4], [67.4 + i * .8, -5.6, 7.5, 1], [67.6 + i * .9, -7.4 + i * .5]]
## Zajíc má mrkev slíbenou ježibabě, tak běží napřed s hosty.
func odchod(kdo: String, kde: Vector3) -> bool:
	if kdo != "zajic" or get_flag("n3"): return false
	jiskra_pak("zajic_napred"); pridej(Host, kde.x, kde.z, {"druh": "zajic", "mer": 1.0, "dela": "mava", "kdyz": "had", "cesta": [[62.4, 4.4], [66.0, 4.0], [69.0, 1.0]], "dal": {"dela": "mava", "kdyz": "n3", "cesta": _na_houbu(3)}}); return true
## Bedna, která plave ve vodě, a kudy se přes ni jde.
func _plave() -> Vector3:
	for q in things: if is_instance_valid(q) and q is Bedna and q.floating: return q.global_position
	return Vector3(53.0, 4.0, 5.5)
func _k_vode() -> Array: return [50.4, _plave().z]
func _na_bednu() -> Array: var q := _plave(); return [q.x, q.z, q.y + 1.0, 0]
func _za_vodu() -> Array: return [55.9, _plave().z, 5.0, 0]
func _tajne() -> void:
	dej(KresbaDvere, 50, -12.9, {"id": "dvere", "kam": [50, -31.4]}); dej(Napoveda, 49.4, -11.0, {"veta": "u12_dvere", "nez": "dvere", "r": 1.9, "kdyz": "mel"}); dej(KresbaDvere, 50, -33.9, {"par": "dvere", "barva": "r", "kam": [49.8, -11.4]}); tajne("skrys", 50, -31.4, 3.2); dej(Truhla, 52.6, -32.4, {}); kap([[48, -30.4], [50, -29.8], [52, -30.4]]); kulisa("pastelky_obri", 44.4, -35, {"plocha": 1.4, "h": 5.0, "meritko": .5}); dej(Host, 47.4, -32.6, {"druh": "pernicek", "mer": 1.1, "dela": "tanci"})
	dej(Studanka, 71.4, 6.2, {"id": "studna"}); dej(Napoveda, 70.6, 5.4, {"veta": "studna_1", "nez": "studna", "r": 1.8}); dej(Most, 73, 5.8, {"y": 5.0, "delka": 5.0, "kdyz": "studna", "bez_stopy": true}); tajne("zahrada", 81, 6, 2.8); dej(Truhla, 82.4, 4.2, {}); dej(Srdicko, 79.4, 8.0); kap([[80, 4.6], [81.4, 6.6], [83, 7.6]])
	for q in [[79.2, 3.8], [83.2, 5.8], [81.0, 8.4]]: dej(Kulisa, q[0], q[1], {"model": "trs_kytky", "meritko": 1.5})
## Tři klubka se zamotanými nitkami. Tu první drží sova.
func _klubka() -> void:
	var a := [[59.5, 2.3], [57.8, 2.4], [56.5, 3.6], [57.4, 5.1], [59.3, 4.6], [61.0, 5.2], [61.4, 6.6], [59.9, 7.6]]
	if Game.diff == 1: a = [[59.4, 3.2], [57.8, 2.0], [56.3, 3.2], [57.2, 5.2], [59.6, 5.6], [60.8, 4.2], [62.0, 5.4], [61.0, 6.8], [59.9, 7.7]]
	if Game.diff == 2: a = [[59.4, 3.2], [57.8, 2.0], [56.3, 3.2], [57.2, 5.2], [59.6, 5.6], [60.6, 4.2], [59.2, 3.9], [58.4, 5.6], [60.0, 6.8], [61.4, 6.0], [61.0, 7.4], [59.6, 7.9]]
	var n := [a, [[61.9, 1.0], [61.7, 3.0], [60.0, 3.9], [58.2, 3.7], [58.5, 5.9], [57.2, 6.5], [55.9, 7.0]], [[58.3, .8], [56.8, 1.6], [57.6, 4.2], [59.6, 6.4], [61.0, 6.2], [62.3, 6.9 if Game.diff < 2 else 8.3]]]
	if Game.diff == 2: n.append([[55.3, 3.6], [57.4, 4.2], [59.0, 2.6], [61.0, 3.2], [61.2, 1.4]])
	kb = dej(Klubka, 59, 4.5, {"id": "klub", "drzi": [60, 1.6 if Game.diff == 0 else 2.6], "kdyz": "had_hra", "zona": [54, 0, 63, 9], "nitky": n}); _keep_r.append([Vector2(58.6, 4.4), 4.6])
## Les obřích muchomůrek: vyhlídka hned na začátku, pak rostou podél celé stezky, u kamery jen hluboko pod ní.
func _les() -> void:
	vyhled(9.6, -1.4, 5.6, {"sklon": 1.0, "odstup": 29.0, "zdvih": 3.4, "volno": 12.0, "luna": Vector4(.20, .13, .035, 1.0)})
	dej(Dokresli, 2.0, 0); kulisa("muchomurka_obri", 4, -6.4, {"plocha": 2.6, "h": .5}, Muchomurka)
	for o in [["muchomurka_vysoka", 8.4, 17.0, -4.0, 1.25, 30], ["muchomurka_obri", -12.5, 22.0, -5.0, 1.0, -20], ["muchomurka_vysoka", -7.5, 30.0, -4.0, 1.35, 90], ["muchomurka_obri", 6.0, 34.0, -4.0, 1.5, 60], ["muchomurka_vysoka", -19.0, 36.0, -5.0, 1.8, 10]]:
		var n := obr(o[0], 2, 0, o[1], o[2], o[3], o[4], o[5]); var lu: Node3D = n.find_child("lupeny", true, false); Mats.flash(n, Color(.42, .60, .74, clampf(o[2] / 60.0 - .10, 0, .5))); Mats.flash(lu, Color(1, .74, .42, clampf(o[2] / 60.0 - .2, 0, .4))); Mats.glow(lu, .35)
	kulisa("muchomurka_vysoka", 17.4, -8.2, {"plocha": 2.0, "h": 2.5, "vys": 9.0, "okruh": 3.6, "rot": 20}, Muchomurka)
	kulisa("muchomurka_obri", 39.5, -19.5, {"plocha": 5.8, "h": -2.0, "rot": 40, "dosah": 13.0}, Muchomurka)
	kulisa("muchomurka_obri", 59.2, -3.4, {"plocha": 3.4, "h": 6.25, "rot": -45}, Muchomurka); kulisa("muchomurka_vysoka", 66, 13.5, {"plocha": 4.4, "h": -5.0, "vys": 9.0, "okruh": 3.6, "rot": 60, "dosah": 12.0, "svetlo": false}, Muchomurka)
	for h in [[99, 3.4, -4.5], [108.5, 4.4, -5.5]]: kulisa("muchomurka_vysoka", h[0], h[1], {"plocha": 4.4, "h": h[2], "vys": 9.0, "okruh": 3.6, "rot": h[0] * 30.0, "dosah": 12.0, "svetlo": false}, Muchomurka)
	kulisa("muchomurka_obri", 121, -13.8, {"plocha": 4.4, "h": 9.25}, Muchomurka)
	dej(Houbicky, 0, 0, {"mista": [[42.6, -12.3], [44.2, -12.5], [47.8, -12.5]], "ton": 0}); dej(Houbicky, 0, 0, {"mista": [[114.6, -9.3], [115.8, -9.5], [117.0, -9.4], [118.2, -9.5], [119.4, -9.3], [120.3, -8.4]], "ton": 0})
const UKRYT := [[97, -8.4, 1.5], [101.6, -4.4, 1.5], [106.2, -8.4, 1.5], [110.6, -4.4, 1.5]]
## Kosa vyletí, dvakrát sekne do trní a zapíchne se do země.
func _kosa() -> void:
	var k: Node3D = ros._b; var a := k.position; var t := create_tween(); t.tween_property(k, "position", a + Vector3(1.0, 1.0, 1.7), dl(.4)).set_trans(Tween.TRANS_BACK)
	for i in 2: t.tween_callback(Zvuk.play.bind("stetec", .8)); t.tween_property(k, "rotation:y", TAU * (i + 1), dl(.45)).set_trans(Tween.TRANS_CUBIC)
	await t.finished; burst(Vector3(84.5, 8.4, -6.5), Color(.4, .7, .3), 24)
	k.rotation.y = 0.0; var q := create_tween(); q.tween_property(k, "position", a + Vector3(-.4, 0, -.9), dl(.4)); await q.finished
func began() -> void:
	add_child(BalonkyLet.new(self, Rect2(0, -40, 125, 50)))
	br = Mats.model("mostek_kamenny"); add_child(br); br.position = Vector3(36, 4.9, -9.5); br.scale = Vector3(1.72, .7, 1.3)
func _process(dt: float) -> void:
	super(dt)
	if player and not get_flag("prkno") and hraci.any(func(h): return h.global_position.x > 27.4 and h.is_on_floor()) and not talking:
		set_flag("prkno", true); _rozbehni(); for x in [32, 36, 40, 43]: malba.linka(Vector3(x, 5, -9.5), 4.2, 12.0)
		Pribeh.prepis(self, Vector3(35, 5, -9.5), Vector3(41.0, 5.0, -10.4), "sk12_1", "sk12_2", _bez_mostu, ["sk12_3", "sk12_4"])
## Perníčci s dárkem musí být za roklí dřív, než most spadne. Kdo ještě stojí, rozběhne se hned odtud, kdo už běží, doběhne.
func _rozbehni() -> void:
	var n := 0
	for q in things:
		if not is_instance_valid(q) or not q is Host or int(q.p.get("usek", 9)) > 2: continue
		var g: Vector3 = q.global_position
		if int(q.p.usek) < 2: q.na(2, 3, Vector3(22.6 - n * .9, 5.0, -10.4))
		elif not q.hotovo: q.na(2, 1 if g.z > -7.0 else 3, g)
		n += 1
## Kdo to do pádu mostu nestihl (přeskočená scéna), je rovnou na druhé straně.
func _pres_most() -> void:
	var n := 0; for q in things: if is_instance_valid(q) and q is Host and int(q.p.get("usek", 9)) < 3 and q.global_position.x < 40.4: q.na(2, 8, Vector3(41.4 - n * .9, 5.0, -9.5)); n += 1
func _bez_mostu() -> void:
	_pres_most(); cam.shake = .6; Zvuk.play("bedna_dopad", .6); burst(br.position + Vector3.UP, Color("4a3b86"), 30); var t := create_tween().set_parallel(); t.tween_property(br, "position:y", -9.0, dl(.9)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); t.tween_property(br, "rotation:z", .5, dl(.9)); await t.finished; br.queue_free()
func solve(b: Bot) -> void:
	await b.at(k1, 0, 1, true); await b.go(12.8, 0); await b.brush(14.4, 0); await b.wait(.5); await b.bounce(14.4, 0, 17.2, 0); await b.go(22, -1); await b.go(22.8, -4.4); await b.go(22, -4.4); await b.brush(22, -6); await b.wait(.5); await b.bounce(22, -6, 22, -9.2)
	await b.go(28.4, -9.5); await b.until(func(): return not talking, 60.0); await b.go(31.2, -9.5); await b.until(func(): return things.any(func(q): return q is Plosina and absf(q.global_position.x - 33.4) < .3)); await b.jump(33.4, -9.5); await b.until(func(): return pos_plos(0).x > 38.3); await b.jump(41, -9.5)
	await b.melody(sova); await b.flag("mel"); await b.go(49.9, -11.8); await b.go(46.5, -6); await b.dvere(46.5, -1.6); await b.go(46.5, 2.8, .3)
	if Game.diff > 0: await b.go(45.5, 5.5)
	await b.push(b1, 1, 0, 3); await b.wait(1)
	await b.go(50.4, 5.5); await b.wait(.6); await b.jump(53.0, 5.5, .4); await b.jump(55.8, 5.5); await b.go(58.8, s2.position.z); await b.use(s2.position.x, s2.position.z); await kb.resit(b); await b.flag("had", 30.0); await b.go(62, 4.5); await b.go(65, 4.5)
	await b.go(69.4, 3.4); await b.brush(70.5, 3.4); await b.go(68, -1); await b.brush(68, -2.6); await b.wait(.5); await b.bounce(68, -2.6, 68, -5.6); await b.go(69.3, -6.5); await b.until(func(): return pos_plos(1).x < 71.4); await b.jump(71.2, -6.5); await b.until(func(): return pos_plos(1).x > 75.6); await b.jump(78, -6.5)
	await b.carry(pk, [[80.6, -6.0]], ros, -.6, 1.4); await b.flag("kosa"); await b.until(func(): return not talking, 30.0); await b.wait(1.2); await b.go(81.6, -6.5); await b.go(86.5, -6.5); await b.go(90.2, -9.5); await b.use(91.4, -9.5); await b.wait(1); await b.go(91.4, -6.5); await _ruka(b); await b.go(116.8, -6.4, .8)
func _ruka(b: Bot) -> void:
	await b.hledac(hl, [[97, -7.2], [101.6, -5.6], [106.2, -7.2], [110.6, -5.6], [115.2, -6.4]])
func pos_plos(i: int) -> Vector3: return things.filter(func(q): return q is Plosina)[i].global_position
## Zkouška vzhledu: rozjitá nitka.
func zk_kl() -> void: set_flag("had_hra", true); kb._k = kb._b[0].size() / 2; kb._rek = true; player.global_position = kb._b[0][kb._k + 2]
func zk_nav() -> void: Fotograf.navod(self, [["stetec", 5.0, .6, .6], ["barva", 9.0, -1.7, 2.6], ["paleta", 12.9, -.6, 1.0]])
