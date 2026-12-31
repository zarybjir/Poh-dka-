extends Level
## 1-1: chůze, skok, plazení, štětec, bedna na desku, prosba zajíce, slovo KOST → MOST a na závěr souboj o dárky. Každou novou věc učí na místě Lekce s nakresleným předvaděčem.
## Příběh: ježibaba má narozeniny a zve celý les. Děti jdou po stopě Kaňkala stejnou cestou jako hosté a u každé překážky jim uvolní cestu (Host).
## Tajná místa: zahrádka za chalupou, ostrůvek za kalamářem a zajícova spíž, do které vede nora.
var b1: Vec; var mrkev: Vec; var zajic: Vec; var kost: Vec; var pm: Vec; var kalam: Vec; var boss_: Boss; var _zl := false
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
	pole(-9, -3, 5, 4, 0); pole(-9, -13, 4, 10, 0); pole(-5, -16, 11, 4, 0)      # zahrádka za chalupou
	pole(44, -31, 7, 6, 1.5)      # zajícova spíž
	cesta([[-3, 0], [53, .5], [59, .5], [59.5, -12]], 2.0); cesta([[59, -19], [60, -24], [77, -24]], 2.0); cesta([[83, -24], [90, -24]], 2.0)
	start(-1, 0); vyhled(22, 0, 8.5, {"luna": Vector4(-.155, .098, .036, 1.0), "klin": 30}); obr("brk_velky", 22, 0, -3.2, 24.0, -3.4, 4.9, 25)
	kulisa("chalupa", 1, -7.5, {"plocha": 4, "h": 0.5, "rot": 0, "koure": true, "kour": [1.0, 4.6, -.6]}); kulisa("plot", 5.5, -2.6); kulisa("plot", 7.5, -2.6); kulisa("lampa", 9, -2.4); kulisa("studna", 42, -6.5, {"plocha": 2.5}); kulisa("domek_houba", 48, -7, {"plocha": 3.5, "rot": -10}); kulisa("strom_sova", 62, -33, {"plocha": 3.5}); kulisa("cedule", 28, -2.2, {"rot": -45, "znak": "dort", "znak_y": 1.3}); kulisa("cedule", 63.4, -20.0, {"rot": -45, "znak": "dort", "znak_y": 1.3}); kulisa("lavicka", 55.5, -2.2)
	_vyuka(); _hoste(); _tajne()
	dej(Napoveda, 46.2, -.4, {"veta": "u11_bedna", "nez": "d1", "r": 3.0, "kdyz": "h1"}); dej(Napoveda, 43, 1.6, {"veta": "kalamar", "r": 3.2, "nez": "kalam", "vzdy": true}); dej(Napoveda, 59, -10.5, {"veta": "u11_kameny"}); dej(Napoveda, 62, -22, {"veta": "u11_zajic", "nez": "mluvil|mrk|zajic"}); dej(Napoveda, 73, -24, {"veta": "u11_kost", "nez": "most", "vzdy": true, "kdyz": "h3"})
	rada_kapek(3, 0, 10, 0, 5); rada_kapek(12, 0, 14, 0, 3, 1.3); rada_kapek(16, 1, 28, 1, 7); rada_kapek(38, -5.5, 38, -3.5, 3); rada_kapek(40, 1, 46, 2, 4); rada_kapek(59.5, -4, 59.5, -11, 5); kap([[59, -14], [61, -17]]); rada_kapek(70, -25.5, 76, -25.5, 4); rada_kapek(84, -24, 87, -24, 3)
	dej(Tunel, 32.5, .5, {"delka": 2.6, "sirka": 3.0})
	nepritel("kanka", 40, 0, {"id": "k1"}); nepritel("kanka", 48, -2, {"od": 1}); nepritel("kanka", 58.4, -20.6); nepritel("kanka", 65, -21, {"od": 1}); nepritel("kanka", 86, -26); nepritel("pichlous", 72, -22, {"od": 2, "trasa": [[70, -21.5], [76, -21.5]]})
	kalam = dej(Kalamar, 42.6, 2.2, {"naznak": [[44.6, 3.2], [46.6, 8.2]], "metry": 6.0, "id": "kalam", "ukaz": true}); dej(Kalamar, 49.0, 8.4, {"naznak": [[47.2, 8.0], [44.8, 3.0]], "metry": 6.0, "id": "kalam_zpet", "mer": .34});      # druhý kalamář je na ostrůvku na cestu zpátky, jinak by tam šlo uvíznout
	kap([[45.2, 4.6, 1.5], [45.8, 6.2, 1.5], [45, 9.3], [46.5, 10], [48, 9.3], [48.6, 10.8]])
	b1 = dej(Bedna, 46.5, .5, {}); dej(Deska, 50.5, .5, {"id": "d1", "jen_bedna": true}); dej(Brana, 53.5, .5, {"kdyz": "d1"})
	dej(Kasna, 60.5, 2.8, {}); dej(Kasna, 36, 3.0, {"dosah": 3.6})
	mrkev = dej(Nosit, 66.5, -27.5, {"model": "mrkev"}); zajic = dej(Npc, 58, -26.5, {"model": "zajic", "vyska": .9, "chce": "mrkev", "reci": ["zajic_1", "zajic_2"], "prines": _mrkev, "nitky": 3, "dokresli": "u11", "dil": ["dar_kapsa"], "pozdeji": ["dar_mrkev"], "po_kresbe": _do_kapsy, "po": ["zajic_5", "zajic_6"], "da": "klic", "jde": "jde_zajic", "id": "zajic", "stripek": "u11"}); dej(Napoveda, 60, -25, {"veta": "u11_mrkev", "kdyz": "mluvil", "nez": "mrk|zajic", "r": 4.0, "vzdy": true}); dej(Predloha, 62.0, -22.6, {"k": "u11"})
	dej(Brana, 68.5, -23.5, {"klic": true, "id": "zamek"}); pm = dej(Nosit, 75.6, -21.2, {"model": "pismeno_M", "odstin": "ff7a4d"}); dej(Nosit, 70.6, -27.2, {"model": "pismeno_H", "odstin": "ff7a4d"})
	kost = dej(Slovo, 75.4, -24.6, {"slovo": "KOST", "cil": "MOST", "id": "most", "model_z": "kost_velka", "model_do": "mostek_kamenny", "vec": [4.6, 0, .6], "vec_z": [4.6, -2.0, 1.2], "mer": Vector3(1.36, .6, 1.2), "mer_z": 1.0, "pis": [2.6, 1.9, -2.0], "kol_do": Slovo.oblouk(Vector3(1.36, .6, 1.2), Vector3(4.6, 0, .6)), "po": func(): await rekni("u11_kost2"), "tajne": {"H": ["HOST", Taj.host.bind(self, 73.0, -21.6)], "T": ["TOST", Taj.tost.bind(self, 73.2, -21.6)]}}); dej(Nosit, 71.0, -21.0, {"model": "pismeno_T", "odstin": "ff7a4d"}); dej(Stranka, 73.0, -26.6, {"kdyz": "taj"})
	dej(Pismeno, 38, -5.4, {"cislo": 0}); dej(Pismeno, 61, -17, {"cislo": 1, "znak": "E"}); dej(Truhla, 92.5, -21.4, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 55.5, 3.5, {"od": 1})
	dvere_spolu(59.5, -7.5, [0, -1])
	dej(Cil, 91, -24.5)
## Role se jen opakuje: zajíc mrkev dostane a nitky mu ji zase vyrazí z ruky. Pomůže až to, co mu Vypravěč vygumoval: kapsa.
func _mrkev(z: Npc, h: Vec) -> void:
	set_flag("mrk", true); scena(z.global_position + Vector3.UP * .5); zoom = 21.0; await rekni("zajic_3", z); await rekni("zajic_v"); Zvuk.play("nitka", .6); z.rig.play("hod", .5); cam.shake = .2
	var a := h.global_position; var g := z.global_position + Vector3(1.0, 0, .9); var tw := create_tween(); tw.tween_method(func(k: float): h.global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * 1.8; h.rotation.x = k * TAU * 2.0, 0.0, 1.0, dl(.7)); await tw.finished; h.rotation.x = 0.0; Zvuk.play("bedna_dopad", 1.5); await rekni("zajic_4", z); await rekni("u11_kapsa"); konec_sceny(); await z.dokresli()
func _do_kapsy(z: Npc) -> void:
	var a := mrkev.global_position; var g := z.global_position + Vector3.UP * .5; var tw := create_tween(); tw.tween_method(func(k: float): mrkev.global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * 1.2, 0.0, 1.0, dl(.55)); await tw.finished
	mrkev.visible = false; (z.rig.m.find_child("dar_mrkev", true, false) as Node3D).visible = true; z.rig.squash(-.25); Zvuk.play("spravne"); await cekej(.5)
## Výuka na místě: štítek s tlačítkem drží a nakreslená postavička předvádí, dokud si to dítě nezkusí.
func _vyuka() -> void:
	var vse := func(f: Callable) -> bool: return vedouci().any(func(h): return not h.dead) and vedouci().all(func(h): return h.dead or f.call(h))
	dej(Lekce, 0, 0, {"id": "l_chuze", "kde": [0, 0, 7.0], "kdyz": "pozvanka", "veta": "u11_barvy", "akce": ["chuze"], "tx": "jít", "je": func(): return vse.call(func(h): return h.global_position.x > 3.2 or h.global_position.x < -5.0), "kroky": [["od", .4, 1.4], ["jdi", 3.8, 1.4], ["cekej", .4]]})
	dej(Lekce, 9.6, 0, {"id": "l_skok", "kde": [9.6, 0, 3.4], "veta": "u11_skok", "akce": ["skok"], "tx": "skočit", "je": func(): return vse.call(func(h): return h.global_position.x > 14.0 and h.is_on_floor()), "kroky": [["od", 9.6, 1.4], ["jdi", 11.2, 1.4], ["skok", 14.8, 1.4, 1.2], ["jdi", 15.6, 1.4]]})
	dej(Lekce, 29.4, .5, {"id": "l_drep", "kde": [29.4, .5, 2.8], "veta": "u11_drep", "akce": ["drep"], "tx": "držet a plazit se", "je": func(): return vse.call(func(h): return h.global_position.x > 34.0), "kroky": [["od", 28.8, 1.6], ["jdi", 30.4, .7], ["drep"], ["drepjdi", 34.6, .5], ["vstan"], ["jdi", 35.4, .5]]})
	dej(Lekce, 38, 0, {"id": "l_kanka", "kde": [38, 0, 3.6], "veta": "u11_kanka", "akce": ["stetec"], "tx": "mávnout štětcem", "je": func(): return get_flag("k1") or hraci.any(func(h): return h.global_position.x > 42.6), "kroky": [["od", 36.4, -1.6], ["jdi", 37.2, -1.2], ["mavni"], ["mavni"], ["cekej", .3]]})
## Hosté na cestě na oslavu. Každý ukáže, na čem uvázl, a pak běží napřed.
func _hoste() -> void:
	# Přes most jedním tahem a k závěru stránky (Useky.zlodejka), kde jim kaňka sebere dárky. Po souboji běží s dětmi dál ke knize.
	var pres := func(d: float, k: float, dik := {}) -> Dictionary: return {"dela": "zkousi", "kdyz": "most", "rychlost": 4.6, "cesta": [[75.8, -24.1], [84.2, -24.0], [91.0, -24.4 + d * .5], [98.0 + k, -21.0 - k * .5]], "dal": {"dela": "skace", "kdyz": "boss", "id": "", "cesta": [[102.4, -22.6], [108, -24.4 + d * .5], [114.6, -24.5], "zl_b", [118.6, -24.5], [122.0, -24.5 + d * 1.6]]}.merged(dik)}
	dej(Host, 50.5, .5, {"id": "h1", "druh": "pernicek", "mer": 1.15, "dela": "skace", "cuka": [53.5, .5], "uhni": [50.7, -1.7], "rec": "host_1", "slysi": 6.5, "kdyz": "d1", "dik": "host_2", "cesta": [[53.4, .4], [58, .2], [59.4, -4.6], "sp595", [59.2, -10.6], [59, -14, 1.5, 1], [61, -17, 1.5, 1], [60.4, -20.4, 1.5, 1], [62.4, -23.0], [66.9, -22.3], "zamek", [67.6, -23.5], [69.6, -23.5], [73.0, -22.8]],
		"dal": pres.call(1.2, 0.0)})
	dej(Host, 73.6, -26.0, {"id": "h3", "druh": "pernicek", "mer": 1.35, "nese": "darecek", "dela": "stoji", "rec": "host_3", "slysi": 7.0, "chce": "mostek_kamenny", "chce_y": 3.0, "dik": "host_4"}.merged(pres.call(0.0, 1.4, {"dik": "z11_3"}).merged({"dela": "stoji"}, true)))
	dej(Host, 74.8, -27.0, {"druh": "pernicek", "mer": 1.1}.merged(pres.call(-1.2, 2.8)))
func _tajne() -> void:
	tajne("zahradka", 0, -14, 3.2); rada_kapek(-7, -5, -7, -11, 4); kap([[-3, -14], [-1, -14.6], [1, -13.6]]); dej(Truhla, 3.6, -14, {}); dej(Host, -.6, -13.2, {"druh": "pernicek", "mer": 1.1, "dela": "spi", "rot": -30.0}); kulisa("lavicka", -3.4, -15.2)
	tajne("ostruvek", 47, 10, 2.6)
	dej(Nora, 56.8, -27.6, {"kdyz": "zajic", "kam": [47.4, -27.6]}); dej(Nora, 45.2, -29.6, {"kdyz": "zajic", "kam": [58.2, -26.0]}); dej(Napoveda, 57.4, -26.6, {"veta": "les_nora", "kdyz": "zajic", "r": 3.0, "nez": "spiz"}); tajne("spiz", 47.4, -28, 3.0); dej(Truhla, 49.4, -29.6, {}); kap([[46, -27], [47.6, -26.4], [49, -27.2]])
	for q in [[46.6, -30.4, 20], [47.6, -30.6, 90], [48.4, -30.2, 200], [44.8, -26.4, 140]]: dej(Kulisa, q[0], q[1], {"model": "mrkev", "rot": q[2]})
## Po úvodu se snese pozvánka: kam vede cesta a proč tudy jdou i ostatní.
func began() -> void:
	add_child(BalonkyLet.new(self, Rect2(0, -34, 95, 44)))
	await Pribeh.zacatek(self)
	if get_flag("pozvanka") or finished: return
	var q := Mats.model("pozvanka", true); add_child(q); q.scale = Vector3.ONE * .55; var g := start_p + Vector3(2.4, 0, -1.0); scena(start_p + Vector3(1.4, .5, -.4)); zoom = 19.0; var a := g + Vector3(-1.0, 6.0, -1.5); q.global_position = a; q.rotation.y = -.785; Zvuk.play("vytrzena_stranka")
	var tw := create_tween(); tw.tween_method(func(k: float): q.global_position = a.lerp(g, k) + Kamera.right() * sin(k * 9.0) * .8 * (1.0 - k); q.rotation.z = sin(k * 9.0) * .35 * (1.0 - k), 0.0, 1.0, dl(1.9)); await tw.finished; Zvuk.play("stranka")
	await rekni("oslava_1"); await rekni("oslava_2"); konec_sceny(); set_flag("pozvanka", true)
	var u := create_tween(); u.tween_property(q, "scale", Vector3.ONE * .02, .4).set_delay(1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); u.tween_callback(q.queue_free)
func _process(dt: float) -> void:
	super(dt)
	if boss_ and not _zl and is_instance_valid(boss_) and get_flag("most") and ticho() and hraci.any(func(h): return not h.dead and h.is_on_floor() and h.global_position.x > boss_.c.x - 6.6): _zl = true; (boss_ as KankaZlodejka).prichod()
func solve(b: Bot) -> void:
	await b.until(func(): return not talking and time > .5 and get_flag("pozvanka"), 90.0, "úvod")
	await b.go(11.3, 0); await b.jump(14.8, 0); await b.go(19, 0); await b.jump(20.9, 0); await b.jump(23.9, 0); await b.jump(26.9, 0); await b.go(30, .5); await b.crouch(true); await b.go(34.6, .5, .25, 20); await b.crouch(false)
	await b.go(38, -3); await b.go(38, -5.3); await b.go(38, -2); await b.go(44, 2); await b.push(b1, 1, 0, 4); await b.flag("d1"); await b.go(43.6, 2.2); await b.use(42.6, 2.2); await b.go(45, 2.6); await b.go(46.4, 9); await b.go(48, 9.6); await b.go(45.2, 9.4); await b.go(45, 2.4); await b.go(50.5, 2); await b.go(52.4, 1.6); await b.go(55, .5); await b.go(59, 1)
	await b.dvere(59.5, -7.5); await b.go(59, -11.2); await b.jump(59, -14); await b.go(59.4, -14.5); await b.jump(61, -17); await b.jump(60.5, -20); await b.go(63.2, -25); await b.go(63.2, -27.5); await b.jump(65, -27.5); await b.at(mrkev, -1, 0); await b.go(62, -26.5); await b.go(59.3, -26.5); await b.use(58, -26.5); await b.flag("zajic", 40.0); await b.until(func(): return not talking, 40.0)
	await b.go(66, -23.5); await b.wait(1); await b.go(70, -23.5); await b.carry(pm, [[73.6, -23.4]], kost, -.9, .8); await b.flag("most"); await b.until(func(): return not talking); await b.wait(.3); await b.go(76, -24); await b.go(84, -24); await b.go(92, -23); await b.use(92.5, -21.4); await b.wait(1); await b.go(90, -24, .8)
func zk_nav() -> void: Fotograf.navod(self, [["skok", 12.6, 0, 1.6], ["drep", 30.2, .5, 1.9], ["nos", 74.0, -22.4, -.4], ["rada", 46.6, 1.7, .5]])
