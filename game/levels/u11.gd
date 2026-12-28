extends Level
## 1-1: chůze, skok, plazení, štětec, bedna na desku, prosba zajíce, slovo KOST → MOST.
var b1: Vec; var mrkev: Vec; var zajic: Vec; var kost: Vec; var pm: Vec; var kalam: Vec
func build() -> void:
	title = "Na kraji lesa"
	pole(-4, -3, 16, 6, 0); voda(12, -3, 2, 6)
	pole(14, -3, 6, 6, 0); pole(20, -3, 3, 6, .5); pole(23, -3, 3, 6, 1); pole(26, -3, 5, 6, 1.5)
	pole(31, -1, 3, 3, 1.5); pole(34, -3, 19, 6, 1.5); pole(37, -6, 2, 3, 1.5); pole(53, -1, 1, 3, 1.5)
	pole(54, -3, 8, 8, 1.5); pole(57, -12, 5, 9, 1.5)
	dira(43, 3, 9, 5); pole(44, 8, 6, 4, 1.5)      # ostrůvek, kam vede jen nakreslená cesta
	voda(57, -19, 5, 7, .8); pole(58, -15, 2, 2, 1.5); pole(60, -18, 2, 2, 1.5)
	pole(54, -29, 14, 10, 1.5); pole(64, -29, 4, 4, 2.5); pole(68, -25, 1, 3, 1.5); pole(69, -28, 8, 8, 1.5)
	dira(77, -28, 6, 8); pole(83, -28, 12, 8, 1.5)
	cesta([[-3, 0], [53, .5], [59, .5], [59.5, -12]], 2.0); cesta([[59, -19], [60, -24], [77, -24]], 2.0); cesta([[83, -24], [90, -24]], 2.0)
	start(-1, 0); vyhled(22, 0, 8.5, {"luna": Vector4(-.155, .098, .036, 1.0), "klin": 30}); obr("brk_velky", 22, 0, -3.2, 24.0, -3.4, 4.9, 25)
	kulisa("chalupa", 1, -7.5, {"plocha": 4, "h": 0.5, "rot": 0}); kulisa("plot", 5.5, -2.6); kulisa("plot", 7.5, -2.6); kulisa("lampa", 9, -2.4); kulisa("studna", 42, -6.5, {"plocha": 2.5}); kulisa("domek_houba", 48, -7, {"plocha": 3.5, "rot": -10}); kulisa("strom_sova", 62, -33, {"plocha": 3.5}); kulisa("cedule", 28, -2.2, {"rot": -45}); kulisa("lavicka", 55.5, -2.2)
	dej(Napoveda, 4.0, 0, {"veta": "u11_barvy", "r": 2.0}); dej(Napoveda, 9.5, 0, {"veta": "u11_skok"}); dej(Napoveda, 28.5, 0, {"veta": "u11_drep", "r": 2}); dej(Napoveda, 36, 0, {"veta": "u11_kanka", "vzdy": true})
	dej(Napoveda, 46.2, -.4, {"veta": "u11_bedna", "nez": "d1", "r": 2.2}); dej(Napoveda, 43, 1.6, {"veta": "kalamar", "r": 3.2, "nez": "kalam", "vzdy": true}); dej(Napoveda, 59, -10.5, {"veta": "u11_kameny"}); dej(Napoveda, 62, -22, {"veta": "u11_zajic", "nez": "zajic"}); dej(Napoveda, 73, -24, {"veta": "u11_kost", "nez": "most", "vzdy": true})
	rada_kapek(3, 0, 10, 0, 5); rada_kapek(12, 0, 14, 0, 3, 1.3); rada_kapek(16, 1, 28, 1, 7); rada_kapek(38, -5.5, 38, -3.5, 3); rada_kapek(40, 1, 46, 2, 4); rada_kapek(59.5, -4, 59.5, -11, 5); kap([[59, -14], [61, -17]]); rada_kapek(70, -25.5, 76, -25.5, 4); rada_kapek(84, -24, 87, -24, 3)
	dej(Tunel, 32.5, .5, {"delka": 2.6, "sirka": 3.0})
	nepritel("kanka", 40, 0, {"id": "k1"}); nepritel("kanka", 48, -2, {"od": 1}); nepritel("kanka", 58, -21.5); nepritel("kanka", 65, -21, {"od": 1}); nepritel("kanka", 86, -26); nepritel("pichlous", 72, -22, {"od": 2, "trasa": [[70, -21.5], [76, -21.5]]})
	kalam = dej(Kalamar, 42.6, 2.2, {"naznak": [[44.6, 3.2], [46.6, 8.2]], "metry": 6.0, "id": "kalam", "ukaz": true}); dej(Kalamar, 49.0, 8.4, {"naznak": [[47.2, 8.0], [44.8, 3.0]], "metry": 6.0, "id": "kalam_zpet", "mer": .34});      # druhý kalamář je na ostrůvku na cestu zpátky, jinak by tam šlo uvíznout
	kap([[45.2, 4.6, 1.5], [45.8, 6.2, 1.5], [45, 9.3], [46.5, 10], [48, 9.3], [48.6, 10.8]])
	b1 = dej(Bedna, 46.5, .5, {}); dej(Deska, 50.5, .5, {"id": "d1"}); dej(Brana, 53.5, .5, {"kdyz": "d1"})
	dej(Kasna, 60.5, 2.8, {}); dej(Kasna, 36, 3.0, {"dosah": 3.6})
	mrkev = dej(Nosit, 66.5, -27.5, {"model": "mrkev"}); zajic = dej(Npc, 58, -26.5, {"model": "zajic", "vyska": .9, "chce": "mrkev", "reci": ["zajic_1", "zajic_2"], "prines": _mrkev, "nitky": 3, "dokresli": "u11", "dil": ["dar_kapsa"], "pozdeji": ["dar_mrkev"], "po_kresbe": _do_kapsy, "po": ["zajic_5"], "da": "klic", "jde": "jde_zajic", "id": "zajic", "stripek": "u11"}); dej(Napoveda, 60, -25, {"veta": "u11_mrkev", "kdyz": "mluvil", "nez": "mrk", "r": 4.0, "vzdy": true}); dej(Predloha, 62.0, -22.6, {"k": "u11"})
	dej(Brana, 68.5, -23.5, {"klic": true}); pm = dej(Nosit, 75.6, -21.2, {"model": "pismeno_M", "odstin": "ff7a4d"}); dej(Nosit, 70.6, -27.2, {"model": "pismeno_H", "odstin": "ff7a4d"})
	kost = dej(Slovo, 75.4, -24.6, {"slovo": "KOST", "cil": "MOST", "id": "most", "model_z": "kost_velka", "model_do": "mostek_kamenny", "vec": [4.6, 0, .6], "vec_z": [4.6, -2.0, 1.2], "mer": Vector3(1.36, .6, 1.2), "mer_z": 1.0, "pis": [2.6, 1.9, -2.0], "kol_do": Slovo.oblouk(Vector3(1.36, .6, 1.2), Vector3(4.6, 0, .6)), "po": func(): await rekni("u11_kost2"), "tajne": {"H": ["HOST", Taj.host.bind(self, 73.0, -21.6)], "T": ["TOST", Taj.tost.bind(self, 73.2, -21.6)]}}); dej(Nosit, 71.0, -21.0, {"model": "pismeno_T", "odstin": "ff7a4d"}); dej(Stranka, 73.0, -26.6, {"kdyz": "taj"})
	dej(Pismeno, 38, -5.4, {"cislo": 0}); dej(Pismeno, 61, -17, {"cislo": 1, "znak": "E"}); dej(Truhla, 92.5, -21.4, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 55.5, 3.5, {"od": 1})
	dvere_spolu(59.5, -7.5, [0, -1])
	dej(Cil, 91, -24.5)
## Role se jen opakuje: zajíc mrkev dostane a nitky mu ji zase vyrazí z ruky. Pomůže až to, co mu Vypravěč vygumoval: kapsa.
func _mrkev(z: Npc, h: Vec) -> void:
	set_flag("mrk", true); scena(z.global_position + Vector3.UP * .5); zoom = 21.0; await rekni("zajic_3", z); await rekni("zajic_v"); Zvuk.play("nitka", .6); z.rig.play("hod", .5); cam.shake = .2
	var a := h.global_position; var g := z.global_position + Vector3(1.0, 0, .9); var tw := create_tween(); tw.tween_method(func(k: float): h.global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * 1.8; h.rotation.x = k * 12.0, 0.0, 1.0, dl(.7)); await tw.finished; h.rotation.x = 0.0; Zvuk.play("bedna_dopad", 1.5); await rekni("zajic_4", z); await rekni("u11_kapsa"); konec_sceny(); await z.dokresli()
func _do_kapsy(z: Npc) -> void:
	var a := mrkev.global_position; var g := z.global_position + Vector3.UP * .5; var tw := create_tween(); tw.tween_method(func(k: float): mrkev.global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * 1.2, 0.0, 1.0, dl(.55)); await tw.finished
	mrkev.visible = false; (z.rig.m.find_child("dar_mrkev", true, false) as Node3D).visible = true; z.rig.squash(-.25); Zvuk.play("spravne"); await cekej(.5)
func began() -> void: Pribeh.zacatek(self)
func solve(b: Bot) -> void:
	await b.until(func(): return not talking and time > .5, 90.0, "úvod")
	await b.go(11.3, 0); await b.jump(14.8, 0); await b.go(19, 0); await b.jump(20.9, 0); await b.jump(23.9, 0); await b.jump(26.9, 0); await b.go(30, .5); await b.crouch(true); await b.go(34.6, .5, .25, 20); await b.crouch(false)
	await b.go(38, -3); await b.go(38, -5.3); await b.go(38, -2); await b.go(44, 2); await b.push(b1, 1, 0, 4); await b.flag("d1"); await b.go(43.6, 2.2); await b.use(42.6, 2.2); await b.go(45, 2.6); await b.go(46.4, 9); await b.go(48, 9.6); await b.go(45.2, 9.4); await b.go(45, 2.4); await b.go(50.5, 2); await b.go(52.4, 1.6); await b.go(55, .5); await b.go(59, 1)
	await b.dvere(59.5, -7.5); await b.go(59, -11.2); await b.jump(59, -14); await b.go(59.4, -14.5); await b.jump(61, -17); await b.jump(60.5, -20); await b.go(63.2, -25); await b.go(63.2, -27.5); await b.jump(65, -27.5); await b.at(mrkev, -1, 0); await b.go(62, -26.5); await b.go(59.3, -26.5); await b.use(58, -26.5); await b.flag("zajic", 40.0); await b.until(func(): return not talking, 40.0)
	await b.go(66, -23.5); await b.wait(1); await b.go(70, -23.5); await b.carry(pm, [[73.6, -23.4]], kost, -.9, .8); await b.flag("most"); await b.until(func(): return not talking); await b.wait(.3); await b.go(76, -24); await b.go(84, -24); await b.go(92, -23); await b.use(92.5, -21.4); await b.wait(1); await b.go(90, -24, .8)
