extends Level
## 5-1: létající knihy, inkoustové louže, skládání slova, barevné dveře (všechny míchané barvy).
var hon: Honicka; var kn := []; var pi := []; var so := []; var ka := {}; var dv := []; var tr: Vec; var sv: Vec; var sl := ""; var cu: Cukr; var had: Vec; var pr: Vec; var _s2 := false; var cp: Capicka
const UK := [[93, -2.0, 1.3], [98, 2.6, 1.3], [103, -2.0, 1.3], [108, 2.6, 1.3]]
func build() -> void:
	title = "Zakletá knihovna"; sl = ["LES", "DUB", "DRAK"][Game.diff]
	pole(-4, -4, 14, 8, 0); dira(10, -6, 15, 12); pole(25, -5, 15, 10, 2); pole(40, -1, 1, 3, 2); pole(41, -5, 8, 10, 2); pole(49, -1, 1, 3, 2); pole(50, -4, 6, 8, 2); pole(56, -1, 1, 3, 2); pole(57, -5, 12, 10, 2); pole(60, 5, 3, 2, 2); pole(69, -1, 1, 3, 2); pole(70, -3, 20, 7, 2); pole(90, -4, 22, 9, 2); pole(112, -3, 3, 7, 2); pole(107, 5, 4, 3, 2); dira(115, -4, 9, 9); pole(124, -4, 12, 9, 2)
	cesta([[-3, .5], [9.5, .5]], 2); cesta([[25, .5], [114.5, .5]], 2); cesta([[124, 1.1], [134, 1]], 2); start(-1, .5)
	_kanon()
	for q in [[28, -6.6], [31.4, -6.6], [35, -6.6], [43, -6.6], [46.4, -6.6], [60, -6.6], [64, -6.6]]: kulisa("regal_knih", q[0], q[1], {"plocha": 2.4, "h": 2.0})
	kulisa("okno_vitraz", 38.4, -5.9, {"plocha": 1.2, "h": 2.0}); kulisa("okno_vitraz", 53, -5.0, {"plocha": 1.2, "h": 2.0}); kulisa("okno_vitraz", 67, -5.9, {"plocha": 1.2, "h": 2.0}); kulisa("kniha_velka", -2.8, -3.0, {"rot": 25}); kulisa("svicen", 26, -4.2); kulisa("svicen", 39, -4.2); kulisa("svicen", 58, -4.2); kulisa("brk_velky", 48, -8.6, {"plocha": 2, "h": 2.0})
	dvere_spolu(71.5, .5); dej(Napoveda, 3, .5, {"veta": "u51_louze", "r": 2}); dej(Napoveda, 8.6, .5, {"veta": "u51_knihy", "r": 2}); dej(Napoveda, 44, .5, {"veta": "u51_dvere", "nez": "v1"})
	for q in [[4.6, .5], [5.4, -1.2], [5, 2.2]]: dej(Louze, q[0], q[1], {"w": 1.8})
	if Game.diff > 0: dej(Louze, 7.4, .2, {"w": 1.6})
	kn.append(dej(Plosina, 11.6, .5, {"model": "kniha_plosina"})); kn.append(dej(Plosina, 14.4, 1.4, {"model": "kniha_plosina", "body": [[14.4, 1.2, 1.4]], "rychlost": .9, "cekani": 1.0})); kn.append(dej(Plosina, 17.2, .5, {"model": "kniha_plosina", "y": 1.0})); kn.append(dej(Plosina, 20, -.4, {"model": "kniha_plosina", "y": 1.0, "body": [[20, 2.0, -.4]], "rychlost": .9, "cekani": 1.0})); kn.append(dej(Plosina, 22.8, .5, {"model": "kniha_plosina", "y": 2.0}))
	dej(Plosina, 17.2, -2.6, {"model": "kniha_plosina", "y": 1.6})
	# slovo: písmena leží po místnosti, sokly ukazují tvar (na nejvyšší obtížnosti jen obrázek)
	var P := [[27, 3.4], [36.6, 3.6], [31, 3.0], [26.6, -2.8]]
	for i in sl.length():
		pi.append(dej(Nosit, P[i][0], P[i][1], {"model": "pismeno_" + sl[i]})); so.append(dej(Sokl, 31 + i * 1.5, -3.4, {"chce": "pismeno_" + sl[i], "id": "s%d" % i, "ukaz": Game.diff < 2}))
	if Game.diff == 2: dej(Kulisa, 33.2, -4.6, {"model": "cep_drak", "y": 4.2, "meritko": 1.6, "rot": -45})
	hon = dej(Honicka, 32.6, .8, {"id": "hon", "slovo": sl, "pi": pi, "so": so, "navic": [dej(Nosit, 37.6, -1.6, {"model": "pismeno_O"})], "zona": [25.6, -2.0, 39.2, 4.2]})
	dej(Brana, 40.5, .5, {"kdyz": "hon"})
	for q in [["r", 42.4, -3.6], ["b", 44.6, -3.6], ["y", 46.8, -3.6]]: ka[q[0]] = dej(Kalisek, q[1], q[2], {"barva": q[0]})
	dv.append(dej(Brana, 49.5, .5, {"barva": "p", "id": "v1"})); dej(Brana, 69.5, .5, {"kdyz": "cap"})
	dej(Kasna, 27.6, -3.2, {}); dej(Kasna, 52, -2.6, {})
	cp = Capicka.postav(self, 63, .6, {"id": "cap", "kdyz": "sv", "zona": [57, -5, 69, 5], "kola": [["r", "y", "g"], ["b", "o", "y", "g"], ["y", "g", "r", "o", "p"]][Game.diff], "barvy": ["r", "b", "y", "o", "p", ""] if Game.diff < 2 else ["r", "b", "y", "g", "", ""], "mista": [[59.4, -1.6], [66.8, 2.6], [59.2, 3.4], [66.6, -1.2], [63.2, 3.8], [63, .4]]})
	for q in [["r", 57.9], ["b", 60.5], ["y", 63.1]]: ka[q[0]] = dej(Kalisek, q[1], -4.2, {"barva": q[0]})
	sv = dej(Npc, 65.6, -3.4, {"model": "sova", "vyska": .9, "reci": ["sova_u51"], "samo": true, "az": "cap", "po": ["sova_ano2"], "da": "pismeno", "cislo": 1, "jde": "jde_sova", "id": "had", "stripek": "u51", "dovetek": ["ji_0"]}); cp.npc = sv
	nepritel("kanka", 7, 2.4); nepritel("letavka", 30, 1); nepritel("kanka", 35, 2, {"od": 1}); nepritel("kalamarnik", 45, 1.6, {"od": 1}); nepritel("kanka", 45, 2.4, {"do": 0}); nepritel("letavka", 53, 1, {"od": 1}); nepritel("plivnik", 55, 3, {"od": 1}); nepritel("tlustokanka", 46, 2.4)
	rada_kapek(0, .5, 3, .5, 3); kap([[11.6, .5], [14.4, 1.4, .8], [17.2, .5, 1.0], [20, -.4, 1.8], [22.8, .5, 2.0]]); rada_kapek(27, .5, 38, .5, 6); rada_kapek(42, .5, 47, .5, 4); rada_kapek(51, .5, 55, .5, 3); rada_kapek(58, .5, 63, .5, 4)
	dej(Pismeno, 17.2, -2.6, {"cislo": 0, "y": 1.6}); tr = dej(Truhla, 61.5, 6.0, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 39, 3.8, {}); dej(Cil, 133, 1); dej(Kasna, 71, 2.8, {"dosah": 3.6}); dej(Kasna, 88.4, -1.8, {"dosah": 3.6})
	for q in [[72.6, "z1"], [78, "z2"], [83, "z3"]]: dej(Napoveda, q[0], .5, {"veta": "lez_4", "nez": q[1], "tise": true})
	dej(DvereLez, 75, .5, {"barvy": ["b", "y"], "ok": 1, "veta": "lez_1", "sir": 1.75, "slysi": 3.2, "id": "z1"}); dej(DvereLez, 80, .5, {"barvy": ["r", "y"], "ok": 0, "veta": "lez_2", "sir": 1.75, "kdyz": "z1", "id": "z2"}); dej(DvereLez, 85, .5, {"barvy": ["g", "b"], "ok": 0, "veta": "lez_3", "sir": 1.75, "kdyz": "z2", "id": "z3"})
	for q in UK: dej(Tunel, q[0], q[1], {"model": "kniha_tunel", "delka": 2.2, "sirka": 2.2})
	# „Cukr, káva, limonáda“: mezi regály visí oči Vypravěče. Pod knihou se dá schovat i pohnout.
	cu = dej(Cukr, 101, .5, {"zona": [92.4, -5, 110.6, 5], "zpet": [90.6, .5], "ukryty": UK, "oci": [3.0, 2.3, -3.0], "sleduj": true, "mer": 4.6}); rada_kapek(92, .5, 110, .5, 7)
	for q in [[91.6, -5.4], [95.4, -5.4], [100, -5.4], [105.6, -5.4], [110, -5.4]]: kulisa("regal_knih", q[0], q[1], {"plocha": 2.4, "h": 2.0})
	had = dej(Slovo, 113.6, -.9, {"slovo": "HAD", "cil": "HRAD", "id": "hrad", "model_z": "had_velky", "model_do": "hrad", "vec": [5.9, 0, 1.3], "vec_z": [5.6, -.2, 1.4], "mer_z": 1.0, "mer": 1.0, "pis": [.6, 3.4, -.6], "kol_do": _schody(), "po": func(): await rekni("u51_hrad"), "tajne": {"L": ["HLAD", Taj.hlad.bind(self, 112.6, 2.2)], "S": ["SAD", Taj.sad.bind(self, 112.2, 2.0)]}}); dej(Nosit, 105.0, 3.4, {"model": "pismeno_S", "odstin": "ff7a4d"}); dej(Stranka, 108.4, 6.6, {"kdyz": "taj"}); dej(Napoveda, 113, 1.4, {"veta": "u51_had", "nez": "hrad", "vzdy": true})
	pr = dej(Nosit, 109.4, 6.0, {"model": "pismeno_R", "odstin": "ff7a4d"}); dej(Nosit, 111.2, -3.2, {"model": "pismeno_L", "odstin": "ff7a4d"})
## Vyhlídka na začátku: kaňon z regálů, věže z knih do oblak a na konci okno, ze kterého přilétají knihy.
func _kanon() -> void:
	const X := -1.0; const Z := .5; var op := Color(.98, .58, .46)
	vyhled(X, Z, 7.0, {"sklon": 3.0, "zdvih": 4.2, "hory": 0, "volno": 23.0})
	for q in [[14, -5.6, 1.2, Color(.30, .10, .34)], [21, -5.2, 2.0, Color(.44, .15, .38)], [31.5, -5.0, 3.0, Color(.62, .24, .42)], [44, -5.2, 3.6, Color(.82, .38, .44)], [54, -5.0, 3.0, Color(.98, .58, .46)]]: Zar.mraky(self, X, Z, q[0], q[1], q[2], q[3], Color(.40, .16, .40).lerp(Color(.90, .46, .42), q[0] / 60.0), Color(1.0, .74, .56), int(q[0]), [-6, 7])
	for q in [["regal_velky", -11.8, 15, -4.5, 1.0, 36, .0], ["regal_velky", 12.6, 24, -5.0, 1.15, -36, .0], ["regal_velky", -12.2, 29, -6, 1.45, 34, .10], ["knizni_vez_2", 9.6, 34, -8, 1.25, -14, .14], ["knizni_vez_1", -8.4, 41, -8, 1.45, 14, .24], ["knizni_vez_3", 13.0, 46, -8, 1.9, -10, .30]]:
		var n := obr(q[0], X, Z, q[1], q[2], q[3], q[4], q[5]); if q[6] > 0.0: Mats.flash(n, Color(op, q[6]))
	Mats.glow(obr("okno_vitraz", X, Z, 0.4, 56.0, -7.5, 7.0), .35); Zar.obr(self, Zar.halo(24.0, Color(1.0, .66, .36), .75), Zar.bod(X, Z, .4, 57.5, 6.0))
	for q in [[-11.0, 8.0, .45], [-3.5, 11.0, .6], [5.0, 10.0, .5]]: Zar.obr(self, Zar.paprsek(Zar.bod(X, Z, .4 + q[0] * .10, 53, 9.0), Zar.bod(X, Z, q[0], 27, -7.0), q[1], Color(1.0, .74, .46), q[2]))
	for q in [[26, 1.15, 5.0, 2.6, [[-7, 20, 6.5], [-1, 46, 9], [8, 32, 7.5], [4, 15, 6.0]]], [18, 1.5, 6.0, 3.0, [[10, 44, 11], [-2, 54, 5], [-9, 36, 10], [1, 30, 7]]]]: Zar.obr(self, Hejno.new(self, q[0], q[1], q[2], q[3], q[4].map(func(b): return Zar.bod(X, Z, b[0], b[1], b[2]))))
	var h := Hejno.new(self, 13, .9, 6.5, .9); h.klid = [[88.0, 114.0]]; add_child(h)
	kulisa("hnizdo", 67.6, -4.0, {"meritko": 1.5}); add_child(Hejno.new(self, 3, .42, .9, .06, [Vector3(68.5, 3.5, -4.0), Vector3(67.6, 3.7, -4.8), Vector3(66.7, 3.4, -4.0), Vector3(67.6, 3.9, -3.2)]))
	for q in [["knizni_vez_3", 3.5, -8.0, -12.6, .9, 0], ["knizni_vez_1", 17.5, -9.5, -9.0, 1.0, 20], ["knizni_vez_2", 21.5, 3.0, -14.6, .8, -20], ["knizni_vez_1", 11.0, 6.5, -13.8, .85, 200]]: kulisa(q[0], q[1], q[2], {"y": q[3], "meritko": q[4], "rot": q[5] - 45})
## Kolize hradu: schody nahoru, ochoz a schody dolů.
func _schody() -> Array:
	var r := [[4.3, .3, 2.2, 5.9, 1.85, 1.3 + .72]]
	for s in [-1, 1]: r.append([3.3, .3, 2.2, 5.9 + s * 3.31, .95, 1.3 + .72, -s * .655])
	return r
func _process(dt: float) -> void:
	super(dt)
	if sv and sv._said and not sv._busy and not get_flag("sv"): set_flag("sv", true)
	if not _s2 and player and u(Vector3(127, 2, 1), 2.0) and not talking: _s2 = true; _setkani()
func began() -> void: hud.pas("s51_1", Zvuk.say("s51_1")); Zar.nalad(self, 0, {"mlhy": Color(.62, .26, .42), "nahore": Color(.07, .03, .22), "dole": Color(.86, .36, .34), "mrak": Color(.46, .17, .38), "druh": 1.0})
## Kaňkal poprvé mluví přímo s hrdinou.
func _setkani() -> void:
	scena(Vector3(128.6, 2.6, 1)); zoom = 22.0; var k := objev("kankal", 129.6, .4, VOID, "kankal"); k.rotation.y = -PI / 2; await cekej(.5); await rekni("s51_2"); k.play("mavnuti", .5); await cekej(.4); await dojdi(k, 131.4, .0, .5); zmiz(k); herci.erase("kankal"); konec_sceny()
func solve(b: Bot) -> void:
	await b.go(2.6, .5); await b.brush(4.6, .5)
	if Game.diff > 0: await b.go(5.4, .5); await b.brush(7.4, .2)
	await b.go(9.4, .5); await b.jump(11.6, .5, .5); await b.until(func(): return kn[1].global_position.y < .7); await b.jump(14.4, 1.4, .5, 3.0, kn[1]); await b.until(func(): return kn[1].global_position.y > .9); await b.jump(17.2, .5, .5); await b.jump(17.2, -2.6, .5); await b.jump(17.2, .5, .5); await b.until(func(): return kn[3].global_position.y < 1.4); await b.jump(20, -.4, .5, 3.0, kn[3]); await b.until(func(): return kn[3].global_position.y > 1.6); await b.jump(22.8, .5, .5); await b.jump(26, .5)
	await b.go(29, .5); await hon.resit(b)
	await b.go(39, .5); await b.wait(1); await b.go(42, .5); await b.mix("p", ka); await b.go(47.8, .5); await b.brush(49.5, .5); await b.flag("v1"); await b.wait(1); await b.go(54.6, .5)
	await b.go(59, .5); await b.go(61.5, 3); await b.at(tr, 0, -1.2); await b.wait(1); await b.go(61.5, 2); await b.go(65.2, -1.6); await b.flag("sv", 20.0); await cp.resit(b); await b.flag("had", 30); await b.go(67.6, .6); await b.dvere(71.5, .5); await b.go(72, .5)
	await b.go(73.2, 2.2); await b.go(77.4, 2.2); await b.go(78.2, -1.2); await b.go(82.4, -1.2); await b.go(87.4, -1.2); await b.go(89.4, .5)
	await b.cukr(cu, [[112.4, .4]]); await b.go(110.9, 2.2); await b.go(109, 4); await b.carry(pr, [[109, 4.4], [112.4, 1.6]], had, -.5, 1.0); await b.flag("hrad"); await b.until(func(): return not talking, 30.0); await b.wait(.6)
	await b.go(114.6, 1.1); await b.go(126, 1.1, .4, 20.0); await b.wait(.3); await b.until(func(): return not talking, 60.0); await b.go(132, 1, .8)
## Zkouška vzhledu: otevřené oči.
func zk_oci() -> void: cu._f = 2; cu._c = 9.0; cu._vz = 9.0
func zk_cap() -> void: sv._said = true; set_flag("sv", true)
## Zkouška vzhledu: probuzená písmenka.
func zk_ho() -> void: hon._vz = false; hon._rek = true
