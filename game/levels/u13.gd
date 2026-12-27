extends Level
## 1-3: slepá bába s Perníčkem, vybarvení dlaždic, ježibaba, souboj s Velkou kaňkou.
var sb: SlepaBaba; var pk: Vec; var pl_: Vec; var jb: Vec; var jz: Vec; var boss_: Boss; var ka: Vec; var _po := false
func build() -> void:
	title = "Perníková chaloupka"; styl.cesta = "pernik"
	pole(-4, -3, 14, 6, 0); pole(10, -5, 14, 10, 0); pole(12, -10, 4, 5, 1); pole(20, 5, 4, 4, 0); pole(24, -1, 1, 3, 0)
	pole(25, -5, 13, 10, 0); pole(38, -1, 1, 3, 0); pole(39, -3, 7, 6, 0); pole(41, -9, 4, 6, 0)
	voda(41, -17, 4, 8, -.7); pole(41, -12, 1, 1, 0); pole(43, -14, 2, 1, 0); if Game.diff == 0: pole(42, -16, 2, 1, 0)
	voda(45, -17, 5, 8, -.7); pole(47, -14, 2, 2, 0); pole(39, -30, 11, 13, 0); pole(50, -25, 1, 3, 0); kruh(60, -23.5, 9.0, 0); pole(69, -25, 9, 4, 0)
	cesta([[-3, 0], [24, .5], [46, .5]], 2); cesta([[43, 0], [43, -9]], 2); cesta([[43, -17], [44, -23.5], [52, -23.5]], 2); cesta([[68, -23.5], [77, -23.5]], 2)
	start(-1, 0)
	kulisa("chaloupka_kniha", 45.6, -34.4, {"plocha": 7.0, "h": .25}, Rozkladacka); vyhled(44.6, -26.0, 6.0, {"sklon": 23.0, "odstup": 31.0, "zdvih": 2.0, "volno": 0.0}); kulisa("lampa", 41, -28.5); kulisa("lampa", 48.6, -28.5); kulisa("lavicka", 40.2, -26, {"rot": 90}); kulisa("dzban_polevy", 30.5, -7.2, {"plocha": 2.6, "h": 2.5, "rot": 0, "vzdy": true}); kulisa("testo_valek", 20.0, -8.6, {"plocha": 3.4, "h": .5, "rot": -30, "vzdy": true}); kulisa("stan_trh", 4, -6.5, {"plocha": 3, "h": .5})
	dej(Napoveda, 27, .5, {"veta": "u13_dlazdice" if Game.diff == 0 else "u13_tah", "nez": "dl"}); dej(Napoveda, 48.6, -23.5, {"veta": "u13_brana", "nez": "jezi"}); dej(Napoveda, 43, -8, {"veta": "u11_kameny"}); dej(Napoveda, 53.2, -23.5, {"veta": "u13_boss", "r": 2.5, "nez": "boss", "vzdy": true})
	# slepá bába: Perníček jde za zvukem, poleva je na podlaze v cestě
	for q in [[13, -2.6], [13.4, 1.4], [18.4, 1.6], [18.2, -2.6], [21.8, -1.4]]: _keep_r.append([Vector2(q[0], q[1]), 2.6])      # ať není Perníček schovaný v trávě
	sb = dej(SlepaBaba, 17, 0, {"id": "bab", "zona": [10, -5, 24.4, 5], "start": [12.8, -3.2], "domu": [22.0, -3.4], "kaluze": [[15.4, -5, 16.8, 1.2]] if Game.diff == 0 else [[15.0, -5, 16.4, 1.4], [18.9, -1.6, 20.3, 5]], "cesta": [[13.4, 3.4, [15.2, 3.6]], [18.4, 3.2, [19.8, 1.6]], [21.9, -3.3, [22.2, -.8]]] if Game.diff == 0 else [[13.2, 3.4, [15.0, 3.6]], [17.6, 3.4, [17.6, 1.4]], [17.6, -3.4, [19.2, -3.6]], [21.9, -3.3, [22.2, -.8]]]})
	kulisa("chaloupka_pernik", 22, -6.6, {"plocha": 2.0, "h": .05, "rot": 0, "meritko": .72}); dej(Srdicko, 22, 7.6); dej(Brana, 24.5, .5, {"kdyz": "bab"})
	nepritel("pichlous", 14, -7, {"od": 1, "trasa": [[13, -6.5], [15, -6.5]]}); nepritel("plivnik", 45, -1.6, {}); nepritel("kanka", 42, -21, {}); nepritel("letavka", 45, -20, {"od": 1})
	# dlaždice: jedním tahem na vyšší obtížnosti
	pl_ = dej(Policko, 29.5, -1.5, {"id": "dl", "jeden_tah": true, "mapa": ["S##", "###", "###"] if Game.diff == 0 else ["#S##", "#.##", "####", "####"]}); dej(Brana, 38.5, .5, {"kdyz": "dl"})
	dej(Kasna, 40.8, 1.8, {}); ka = dej(Kasna, 47.8, -26.8, {"dosah": 3.9})
	jb = dej(Npc, 43.6, -28, {"model": "jezibaba", "vyska": 1.3, "reci": ["jezibaba_1", "jezibaba_2"], "samo": true, "id": "jezi", "rot": 0}); dej(Brana, 50.5, -23.5, {"kdyz": "jezi"})
	rada_kapek(1, 0, 9, 0, 5); rada_kapek(14, -6, 14, -8, 2); rada_kapek(22, 4, 22, 6.5, 3); rada_kapek(26.5, -3.6, 35, -3.6, 5); rada_kapek(43, -4, 43, -8.5, 3); kap([[41.5, -11.5], [44, -13.5]]); rada_kapek(45, -26.5, 49, -26.5, 3); rada_kapek(70, -23.5, 73, -23.5, 3)
	dej(Pismeno, 13, -9.2, {"cislo": 0}); dej(Pismeno, 44.3, -13.5, {"cislo": 1, "znak": "U"}); dej(Truhla, 36.6, -3.8, {"obsah": "pismeno", "cislo": 2, "kdyz": "dl"}); dej(Srdicko, 48.6, -17.8)
	boss_ = BossKanka.new(); boss_.L = self; boss_.p = {"r": 8.4}; boss_.position = Vector3(62, 0, -23.5); enemies.append(boss_); dej(Srdicko, 60, -31.2); dej(Srdicko, 60, -15.8)
	dej(Brana, 68.8, -23.5, {"kdyz": "boss"}); dej(Cil, 75, -23.5, {"kdyz": "volna"}); dvere_spolu(43, -6, [0, -1], {"sirka": 4.0}); dej(Stranka, 48, -13)
	dej(Predloha, 43.8, -21.2, {"k": "u13"}); dej(Utikac, 7, -2.2, {"mista": [[7, -2.3], [19.5, -6.2], [36.4, 3.6], [44.6, -5.4], [45.4, -29.6]]})
func _process(dt: float) -> void:
	super(dt)
	if not _po and get_flag("boss") and u(Vector3(70.6, 0, -23.5), 1.6) and not talking: _po = true; _scena()
	if boss_ and is_instance_valid(boss_) and not boss_.active and not boss_.dead and player and u(Vector3(60, 0, -23.5), 7.2): boss_.begin()
## Ježibaba přijde varovat, ale vypravěč ji pošle zpátky k troubě.
func _scena() -> void:
	scena(Vector3(72.6, .5, -23.6)); zoom = 23.0; if is_instance_valid(jb): jb.visible = false
	var r := objev("jezibaba", 73.6, -24.6, VOID, "jezibaba"); await cekej(.4); await rekni("s13_1"); r.play("mavnuti", .6); await rekni("s13_2"); Zvuk.play("nitka", .6); var n := Nitky.na(self, r, 3, 15.0, 1.2); r.set_meta("nitky", true); r.pose = "nitky"; cam.shake = .25; await cekej(.5); await rekni("s13_3")
	await dojdi(r, 72.6, -24.8, 1.0); n.queue_free(); r.queue_free(); herci.erase("jezibaba"); jz = pridej(Npc, 72.6, -24.8, {"model": "jezibaba", "vyska": 1.3, "nitky": 3, "dokresli": "u13", "cepice": "cep_kuchar", "rovnou": true, "po": ["jezibaba_3"], "id": "volna", "stripek": "u13"}); await rekni("s13_4"); konec_sceny(); rada("visi_jiskra", "volna")
func solve(b: Bot) -> void:
	await b.go(10.8, .6); await sb.resit(b); await b.until(func(): return not talking, 20.0)
	await b.go(12.5, 2.6); await b.go(12.5, -3); await b.jump(13.4, -6.2); await b.go(13.1, -8.4); await b.go(13.4, -5.6); await b.go(13.4, -3.4); await b.go(13.4, 2.4); await b.go(18, 2.4); await b.go(22, .5)
	await b.go(23, .5); await b.go(27.6, .5); await b.go(27.6, -1.5)
	var pt := [[0, 0], [1, 0], [2, 0], [2, 1], [1, 1], [0, 1], [0, 2], [1, 2], [2, 2]] if Game.diff == 0 else [[0, 0], [0, 1], [0, 2], [0, 3], [1, 3], [1, 2], [2, 2], [2, 3], [3, 3], [3, 2], [3, 1], [2, 1], [2, 0], [3, 0]]
	if Game.diff > 0: pt = [[1, 0], [0, 0], [0, 1], [0, 2], [0, 3], [1, 3], [1, 2], [2, 2], [2, 3], [3, 3], [3, 2], [3, 1], [2, 1], [2, 0], [3, 0]]; await b.go(30.5, -3)
	for q in pt: await b.go(29.5 + q[0], -1.5 + q[1], .15)
	await b.flag("dl"); await b.go(35.4, -3); await b.use(36.6, -3.8); await b.wait(.8); await b.go(37, .5); await b.go(41, 0); await b.go(43, -3); await b.dvere(43, -6); await b.go(41.8, -8.6); await b.jump(41.5, -11.5, .35); await b.jump(43.7, -13.5, .35); if Game.diff == 0: await b.jump(43.1, -15.5, .35)
	await b.jump(43.5, -17.8); await b.go(44, -24.5); await b.go(43.8, -26); await b.flag("jezi"); await b.go(49, -23.5); await b.go(54, -23.5); await b.boss(boss_); await b.flag("boss"); await b.wait(1); await b.go(67, -23.5); await b.go(70.6, -23.5); await b.wait(.3); await b.until(func(): return jz != null and not talking, 60.0); await b.osvobod(jz); await b.go(74, -23.5, .8)
func zk_bab() -> void: sb._rek = true; sb.zvuk(player.global_position)
func zk_bab2() -> void: sb._rek = true; sb._q = player.global_position + Vector3(-1.2, 0, -.6); sb.rig.rotation.y = .8; sb._stop = 99.0; sb.rig.global_position = sb._q
