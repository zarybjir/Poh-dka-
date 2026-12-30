extends Level
## 1-3: slepá bába s Perníčkem, barevný koberec pro hosty, ježibaba, souboj s Velkou kaňkou a nakonec narozeninová oslava.
## Oslava: hosté, kterým děti cestou pomohly, tančí kolem dortu, jezdí vláček a kolotoč. Děti vyskočí na dort, zapálí šest svíček a začne ohňostroj.
## Tajné místo: sklep pod chaloupkou.
var sb: SlepaBaba; var pk: Vec; var pl_: Vec; var jb: Vec; var jz: Vec; var boss_: Boss; var ka: Vec; var _po := false; var jh: Host
const DORT := Vector3(93, 2.0, -24)
func build() -> void:
	title = "Perníková chaloupka"; styl.cesta = "pernik"
	pole(-4, -3, 14, 6, 0); pole(10, -5, 14, 10, 0); pole(12, -10, 4, 5, 1); pole(20, 5, 4, 4, 0); pole(24, -1, 1, 3, 0)
	pole(25, -5, 13, 10, 0); pole(38, -1, 1, 3, 0); pole(39, -3, 7, 6, 0); pole(41, -9, 4, 6, 0)
	voda(41, -17, 4, 8, -.7); pole(41, -12, 1, 1, 0); pole(43, -14, 2, 1, 0); if Game.diff == 0: pole(42, -16, 2, 1, 0)
	voda(45, -17, 5, 8, -.7); pole(47, -14, 2, 2, 0); pole(39, -30, 11, 13, 0); pole(50, -25, 1, 3, 0); kruh(60, -23.5, 9.0, 0); pole(69, -25, 2, 3, 0); pole(71, -25, 12, 4, 0); kruh(93, -24, 12.0, 0); pole(71, -28, 3, 3, 0); pole(74, -26, 2, 1, 0); kruh(85.0, -32.4, 4.4, 0); kruh(93, -24, 4.0, 1.0); kruh(93, -24, 1.7, 2.0)      # plácek před pecí, palouk a na něm dort o dvou patrech
	pole(29, -33, 7, 6, -1.0)      # sklep
	cesta([[-3, 0], [24, .5], [46, .5]], 2); cesta([[43, 0], [43, -9]], 2); cesta([[43, -17], [44, -23.5], [52, -23.5]], 2); cesta([[68, -23.5], [88, -23.5]], 2); cesta([[73.0, -23.5], [72.8, -27.2]], 2); _slavnost(); _hoste()
	start(-1, 0); kulisa("pec", 75.2, -29.5, {"plocha": 2.6, "h": .1, "druh": "pec"}, Atrakce)
	kulisa("chaloupka_kniha", 45.6, -34.4, {"plocha": 7.0, "h": .25}, Rozkladacka); vyhled(44.6, -26.0, 6.0, {"sklon": 23.0, "odstup": 31.0, "zdvih": 2.0, "volno": 0.0}); kulisa("lampa", 41, -28.5); kulisa("lampa", 48.6, -28.5); kulisa("lavicka", 40.2, -26, {"rot": 90}); kulisa("dzban_polevy", 30.5, -7.2, {"plocha": 2.6, "h": 2.5, "rot": 0, "vzdy": true}); kulisa("testo_valek", 20.0, -8.6, {"plocha": 3.4, "h": .5, "rot": -30, "vzdy": true}); kulisa("stan_trh", 4, -6.5, {"plocha": 3, "h": .5})
	dej(Napoveda, 27, .5, {"veta": "u13_dlazdice" if Game.diff == 0 else "u13_tah", "nez": "dl", "kdyz": "h9", "vzdy": true}); dej(Napoveda, 48.6, -23.5, {"veta": "u13_brana", "nez": "jezi"}); dej(Napoveda, 43, -8, {"veta": "u11_kameny"}); dej(Napoveda, 53.2, -23.5, {"veta": "u13_boss", "r": 2.5, "nez": "boss", "vzdy": true})
	# slepá bába: Perníček jde za zvukem, poleva je na podlaze v cestě
	for q in [[13, -2.6], [13.4, 1.4], [18.4, 1.6], [18.2, -2.6], [21.8, -1.4]]: _keep_r.append([Vector2(q[0], q[1]), 2.6])      # ať není Perníček schovaný v trávě
	sb = dej(SlepaBaba, 17, 0, {"id": "bab", "zona": [10, -5, 24.4, 5], "start": [12.8, -3.2], "domu": [22.0, -3.4], "kaluze": [[15.4, -5, 16.8, 1.2]] if Game.diff == 0 else [[15.0, -5, 16.4, 1.4], [18.9, -1.6, 20.3, 5]], "cesta": [[13.4, 3.4, [15.2, 3.6]], [18.4, 3.2, [19.8, 1.6]], [21.9, -3.3, [22.2, -.8]]] if Game.diff == 0 else [[13.2, 3.4, [15.0, 3.6]], [17.6, 3.4, [17.6, 1.4]], [17.6, -3.4, [19.2, -3.6]], [21.9, -3.3, [22.2, -.8]]]})
	kulisa("chaloupka_pernik", 22, -6.6, {"plocha": 2.0, "h": .05, "rot": 0, "meritko": .72}); dej(Srdicko, 22, 7.6); dej(Brana, 24.5, .5, {"kdyz": "bab"})
	nepritel("pichlous", 14, -7, {"od": 1, "trasa": [[13, -6.5], [15, -6.5]]}); nepritel("plivnik", 45, -1.6, {}); nepritel("kanka", 42, -21, {}); nepritel("letavka", 45, -20, {"od": 1})
	# dlaždice: jedním tahem na vyšší obtížnosti
	pl_ = dej(Policko, 29.5, -1.5, {"id": "dl", "jeden_tah": true, "mapa": ["S##", "###", "###"] if Game.diff == 0 else ["#S##", "#.##", "####", "####"]}); dej(Brana, 38.5, .5, {"kdyz": "dl"})
	dej(Kasna, 40.8, 1.8, {}); ka = dej(Kasna, 47.8, -26.8, {"dosah": 3.9})
	jb = dej(Npc, 43.6, -28, {"model": "jezibaba", "vyska": 1.3, "reci": ["jezibaba_1", "jezibaba_5", "jezibaba_2"], "samo": true, "id": "jezi", "rot": 0}); dej(Brana, 50.5, -23.5, {"kdyz": "jezi"})
	rada_kapek(1, 0, 9, 0, 5); rada_kapek(14, -6, 14, -8, 2); rada_kapek(22, 4, 22, 6.5, 3); rada_kapek(26.5, -3.6, 35, -3.6, 5); rada_kapek(43, -4, 43, -8.5, 3); kap([[41.5, -11.5], [44, -13.5]]); rada_kapek(45, -26.5, 49, -26.5, 3)
	dej(Pismeno, 13, -9.2, {"cislo": 0}); dej(Pismeno, 44.3, -13.5, {"cislo": 1, "znak": "U"}); dej(Truhla, 36.6, -3.8, {"obsah": "pismeno", "cislo": 2, "kdyz": "dl"}); dej(Srdicko, 48.6, -17.8)
	boss_ = BossKanka.new(); boss_.L = self; boss_.p = {"r": 8.4}; boss_.position = Vector3(60, 0, -23.5); enemies.append(boss_); dej(Srdicko, 60, -31.2); dej(Srdicko, 60, -15.8)
	dej(Brana, 69.8, -23.5, {"kdyz": "boss"}); dej(Cil, 103.2, -24, {"kdyz": "oslava"}); dvere_spolu(43, -6, [0, -1], {"sirka": 4.0}); dej(Stranka, 48, -13)
	dej(Predloha, 43.8, -21.2, {"k": "u13"}); dej(Utikac, 7, -2.2, {"mista": [[7, -2.3], [19.5, -6.2], [36.4, 3.6], [44.6, -5.4], [45.4, -29.6]]})
## Palouk s oslavou. Všechno se rozjede, jakmile je ježibaba volná.
func _slavnost() -> void:
	var A := func(druh: String, x: float, z: float, p := {}) -> void: p.model = druh; p.druh = druh; p.kdyz = "volna"; kulisa(druh, x, z, p, Atrakce)
	A.call("hostina", 101.0, -32.6, {"plocha": 4.2, "h": 0, "kol": [7.8, .84, 1.9]}); A.call("kolotoc", 85.0, -32.4, {}); A.call("balonky", 89.6, -36.6, {"plocha": 1.8, "h": .5}); A.call("balonky", 106.4, -28.4, {"plocha": 1.8, "h": .5}); A.call("hora_darku", 107.2, -20.2, {"plocha": 2.6, "h": .05})
	dej(Vlacek, 93, -24, {"y": 0.0, "kdyz": "volna", "stoji": 6.0, "body": [[87.6, -18.6], [87.6, -29.4], [98.4, -29.4], [98.4, -18.6]]}); _keep_r.append([Vector2(93, -24), 12.0])
	for q in [[80, -26.4], [83.4, -20.0], [94.6, -10.6], [80, -40.0]]: kulisa("vlajky", q[0], q[1], {"plocha": 1.0, "h": 0, "rot": -45})
	for i in 5: var a := deg_to_rad(108.0 + i * 72.0); dej(SvickaNaDort, DORT.x + cos(a) * 3.2, DORT.z + sin(a) * 3.2, {"y": 1.0, "b": "royb"[i] if i < 4 else "p", "kdyz": "volna"})
	dej(Kulisa, DORT.x, DORT.z, {"model": "dort_oslava", "y": 0.0})
	dej(SvickaNaDort, DORT.x, DORT.z, {"y": 2.0, "b": "g", "kdyz": "volna", "mer": 1.9})
	dej(Napoveda, 86.4, -23.5, {"veta": "party_2", "kdyz": "volna", "nez": "svicky", "r": 3.6, "vzdy": true}); dej(Kasna, 80.6, -21.8, {})
	vyhled(90.5, -23.6, 8.6, {"y": 0.0, "sklon": 24.0, "odstup": 37.0, "zdvih": 2.2, "volno": 0.0})
## Hosté: malý perníček u koberce, perníčci s dárkem čekají před zavřenou branou a pak všichni tančí na oslavě.
func _hoste() -> void:
	var k_dortu := [[50.2, -23.4], [60, -23.5], [68.0, -23.5], [71.4, -23.0], [80, -23.2], [85.4, -21.4]]      # po souboji všichni běží na palouk
	dej(Host, 27.6, 3.0, {"id": "h9", "druh": "pernicek", "mer": 1.15, "dela": "mava", "rec": "host_9", "az": "bab", "kdyz": "dl", "dik": "host_10", "cesta": [[36.6, 2.2], [38.4, .5], [43, .5], [43.0, -4.2], "sp430", [42.8, -8.4], [41.5, -11.5, 0, 1], [43.8, -13.5, 0, 1], [43.5, -17.4, 0, 1], [44.4, -21.6], [48.8, -21.9]],
		"dal": {"dela": "skace", "kdyz": "boss", "cesta": k_dortu + [[88.4, -19.1], [95.4, -19.0], [96.6, -20.6]], "zustane": true, "pak": "tanci"}})
	dej(Host, 47.4, -20.8, {"id": "h13", "druh": "pernicek", "mer": 1.35, "nese": "darecek", "dela": "stoji", "rec": "host_13", "slysi": 4.2, "kdyz": "boss", "cesta": k_dortu + [[90.0, -20.5]], "zustane": true, "pak": "tanci", "poloz": [91.4, -19.9]}); dej(Host, 46.2, -20.4, {"druh": "pernicek", "mer": 1.1, "dela": "zkousi", "kdyz": "boss", "cesta": k_dortu + [[85.4, -20.4]], "zustane": true, "pak": "tanci"})
	var i := 0
	for q in [["kachnatko", 90.2, -28.6, 1.1], ["pernicek", 95.4, -28.0, 1.2], ["kotatko", 97.4, -26.8, 1.2], ["kachnatko", 101.4, -21.6, .9], ["pernicek", 100.6, -27.4, 1.3]]: dej(Host, q[1], q[2], {"druh": q[0], "mer": q[3], "dela": "tanci", "kdy": "boss", "rot": i * 47.0}); i += 1
	for j in 3: dej(Muzikant, 88.4 + j * 1.9, -16.4 + [0.0, .8, .2][j], {"nastroj": ["buben", "trubka", "housle"][j], "hlas": j})      # kapela z 1-2 dorazila
	dej(Kapela, 90.3, -16.2, {"jen": true, "kdyz": "volna"})
	dej(Host, 88.8, -26.4, {"druh": "zajic", "mer": 1.0, "nese": "mrkev", "nese_mer": 1.0, "dela": "mava", "kdy": "boss", "rot": 40})      # mrkev, kterou v 1-1 slíbil
	tajne("sklep", 32, -30, 3.0); dej(Nora, 40.4, -28.6, {"kam": [33.6, -29.4]}); dej(Nora, 34.8, -31.6, {"kam": [41.8, -26.8]}); dej(Truhla, 30.4, -31.4, {}); dej(Srdicko, 32.2, -28.4); kap([[30.4, -29], [31.8, -30], [33, -31.6]]); kulisa("lampa", 29.8, -27.6)
	for q in [["dzban_polevy", 27.4, -31.0, 2.2, .7], ["mouka", 31.8, -32.6, 0, 1.2], ["mouka", 32.8, -32.4, 0, 1.0]]: kulisa(q[0], q[1], q[2], {"plocha": q[3], "h": -.5, "meritko": q[4]} if q[3] > 0 else {"meritko": q[4]})
## Vysvobozená ježibaba pospíchá ke svému dortu.
func _na_oslavu() -> void:
	while _sc > 0 or talking: await get_tree().process_frame
	await cekej(.4); if not is_instance_valid(jz): return
	jz.visible = false; jz.enabled = false; for c in jz.get_children(): if c is AnimatableBody3D: c.collision_layer = 0
	jh = pridej(Host, 72.8, -27.0, {"druh": "jezibaba", "cepice": "cep_kuchar", "dela": "mava", "kdyz": "volna", "dik": "party_1", "rychlost": 3.0, "cesta": [[73.0, -25.2], [74.6, -23.9], [78, -23.4], [86.2, -22.6], [88.5, -21.7]], "zustane": true})
## Všechny svíčky hoří: setmí se a nad dortem začne ohňostroj.
func _svicky() -> void:
	await get_tree().create_timer(.7, false).timeout; while talking: await get_tree().process_frame
	scena(DORT); zoom = 44.0; cam.naklon = -23.0; malba.splash(DORT, 40.0, 16.0); noc(true); Zvuk.music("vitezstvi"); var o := Ohnostroj.new(); o.L = self; o.stred = DORT + Vector3.UP * 2.0; add_child(o)
	if is_instance_valid(jh): jh.rig.pose = "jasa"; herci["jezibaba"] = jh.rig
	await cekej(1.4); await rekni("party_3"); await cekej(1.6); await rekni("party_4"); await cekej(1.0); herci.erase("jezibaba"); konec_sceny(); set_flag("oslava", true)      # cíl až po ohňostroji
func began() -> void:
	add_child(BalonkyLet.new(self, Rect2(20, -50, 90, 44)))
	priznak.connect(func(k: String): if k == "volna": _na_oslavu() elif k == "svicky": _svicky() elif k == "boss": _odesla())
## Po souboji už ježibaba u chaloupky nestojí, čeká na děti za branou.
func _odesla() -> void: jb.visible = false; jb.enabled = false; for c in jb.get_children(): if c is AnimatableBody3D: c.collision_layer = 0
func _process(dt: float) -> void:
	super(dt)
	if not _po and get_flag("boss") and not talking and hraci.any(func(h): return not h.dead and h.global_position.x > 70.4): _po = true; _scena()
	if boss_ and is_instance_valid(boss_) and not boss_.active and not boss_.dead and player and u(Vector3(60, 0, -23.5), 7.2): boss_.begin()
## Ježibaba přijde varovat, ale vypravěč ji pošle zpátky k troubě.
func _scena() -> void:
	scena(Vector3(72.8, .5, -24.8)); zoom = 23.0
	var r := objev("jezibaba", 73.6, -23.0, VOID, "jezibaba"); await cekej(.4); await rekni("s13_1"); r.play("mavnuti", .6); await rekni("s13_2"); Zvuk.play("nitka", .6); var n := Nitky.na(self, r, 3, 15.0, 1.2); r.set_meta("nitky", true); r.pose = "nitky"; cam.shake = .25; await cekej(.5); await rekni("s13_3")
	await dojdi(r, 72.8, -27.0, 1.5); n.queue_free(); r.queue_free(); herci.erase("jezibaba"); jz = pridej(Npc, 72.8, -27.0, {"model": "jezibaba", "vyska": 1.3, "nitky": 3, "dokresli": "u13", "cepice": "cep_kuchar", "rovnou": true, "pred": ["jezibaba_6"], "po": ["jezibaba_3"], "id": "volna", "stripek": "u13"}); await rekni("s13_4"); konec_sceny(); rada("visi_jiskra", "volna")
func solve(b: Bot) -> void:
	await b.go(10.8, .6); await sb.resit(b); await b.until(func(): return not talking, 20.0)
	await b.go(12.5, 2.6); await b.go(12.5, -3); await b.jump(13.4, -6.2); await b.go(13.1, -8.4); await b.go(13.4, -5.6); await b.go(13.4, -3.4); await b.go(13.4, 2.4); await b.go(18, 2.4); await b.go(22, .5)
	await b.go(23, .5); await b.go(27.6, .5); await b.go(27.6, -1.5)
	var pt := [[0, 0], [1, 0], [2, 0], [2, 1], [1, 1], [0, 1], [0, 2], [1, 2], [2, 2]] if Game.diff == 0 else [[0, 0], [0, 1], [0, 2], [0, 3], [1, 3], [1, 2], [2, 2], [2, 3], [3, 3], [3, 2], [3, 1], [2, 1], [2, 0], [3, 0]]
	if Game.diff > 0: pt = [[1, 0], [0, 0], [0, 1], [0, 2], [0, 3], [1, 3], [1, 2], [2, 2], [2, 3], [3, 3], [3, 2], [3, 1], [2, 1], [2, 0], [3, 0]]; await b.go(30.5, -3)
	for q in pt: await b.go(29.5 + q[0], -1.5 + q[1], .15)
	await b.flag("dl"); await b.go(35.4, -3); await b.use(36.6, -3.8); await b.wait(.8); await b.go(37, .5); await b.go(41, 0); await b.go(43, -3); await b.dvere(43, -6); await b.go(41.8, -8.6); await b.jump(41.5, -11.5, .35); await b.jump(43.7, -13.5, .35); if Game.diff == 0: await b.jump(43.1, -15.5, .35)
	await b.jump(43.5, -17.8); await b.go(44, -24.5); await b.go(43.8, -26); await b.flag("jezi"); await b.go(49, -23.5); await b.go(54, -23.5); await b.boss(boss_); await b.flag("boss"); await b.wait(1); await b.go(67, -23.5); await b.go(70.6, -23.5); await b.wait(.3); await b.until(func(): return jz != null and not talking, 60.0); await b.osvobod(jz); await b.until(func(): return jh != null and not talking, 40.0); await b.go(80, -23.5); await b.go(85.8, -23.5); await b.go(88.4, -24.0); await b.jump(90.6, -24.2); await _obejdi(b); await b.flag("svicky", 30.0); await b.until(func(): return not talking and get_flag("oslava"), 60.0); await b.go(98.8, -24); await b.go(102.6, -24, .8)
## Automat obejde svíčky dokola po spodním patře a pak vyskočí na horní.
func _obejdi(b: Bot) -> void:
	for i in 9: var a := deg_to_rad(180.0 + i * 45.0); await b.go(DORT.x + cos(a) * 2.45, DORT.z + sin(a) * 2.45, .5)
	await b.jump(DORT.x - .9, DORT.z); await b.wait(1.4); await b.until(func(): return not talking, 60.0); await b.jump(95.6, -24.0); await b.jump(98.2, -24.0)
func zk_bab() -> void: sb._rek = true; sb.zvuk(player.global_position)
func zk_bab2() -> void: sb._rek = true; sb._q = player.global_position + Vector3(-1.2, 0, -.6); sb.rig.rotation.y = .8; sb._stop = 99.0; sb.rig.global_position = sb._q
