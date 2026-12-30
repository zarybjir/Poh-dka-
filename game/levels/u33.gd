extends Level
## 3-3: drak nestraší, bojí se tmy. Vrchol: děti seškrábnou tmu ze skal a složí draka ze samého světla (DuhovyDrak).
## Ohniště (oranžová), hádanka permoníka, plazení, souboj s drakem Škvárkem.
var kr: Vec; var ky: Vec; var o := []; var pm: Vec; var boss_: Boss; var tr: Vec; var b1: Vec; var kn: KamenNuzky; var _kb := false; var du: DuhovyDrak
func build() -> void:
	title = "Škvárkovo hnízdo"
	pole(-4, -3, 10, 6, 0); pole(6, -6, 16, 12, 0); pole(22, -1, 1, 3, 0); pole(23, -3, 5, 6, 0); pole(28, -1, 3, 3, 0); pole(31, -4, 13, 8, 0); pole(34, -8, 3, 4, 0); pole(44, -1, 2, 3, 0)
	kruh(56, .5, 10.4, 0); for i in range(44, 69): for j in range(-13, 15): if Vector2(i + .5 - 56, j).length() < 13 and not ter.cells.has(Vector2i(i, j)): dira(i, j, 1, 1, -.8)
	pole(44, -1, 3, 3, 0); pole(66, -1, 4, 3, 0); pole(70, -4, 10, 8, 0)
	cesta([[-3, .5], [46, .5]], 2); cesta([[66, .5], [78, .5]], 2); start(-1, .5)
	# dominanta: hrudník z obřích žeber, uvnitř poklad z knoflíků a za ním lávopád
	vyhled(75, .3, 8.6, {"sklon": 7, "odstup": 34, "zdvih": 4.2, "volno": 16, "klin": 30, "amp": .8, "hory_od": 1, "nebe": {"nahore": Color(.10, .03, .16), "dole": Color(.50, .11, .20), "mrak": Color(.75, .20, .18), "druh": 2}})
	for i in 6: obr("zebro_oblouk", 75, .3, 0, 9.0 + i * 5.0, -3.6, 1.25 - i * .02)
	var zl := obr("poklad", 75, .3, 0, 15.5, -2.6, 1.15); Svetla.lesk(zl, 1.25); Mats.glow(zl, .22); Svetla.trpyt(self, Svetla.bod(75, .8, .3, 0, 12.0), Vector3(6, 1.8, .5), Color(1, .95, .7), 26, .55); Svetla.zare(self, Svetla.bod(75, 4.5, .3, 0, 37.0), 15.0, Color(1.0, .50, .14), .9, .25)
	Svetla.lavopad(self, Svetla.bod(75, 19, .3, 0, 38.0), 7.0, 25.0); Svetla.lavopad(self, Svetla.bod(75, 19, .3, -17, 50), 4.0, 24.0, .25, Color(.5, .11, .2)); Svetla.lavopad(self, Svetla.bod(75, 19, .3, 16, 50), 5.5, 24.0, .25, Color(.5, .11, .2))
	for s in [-1, 1]: Svetla.proud(self, Svetla.bod(75, -3.2, .3, 4.0 * s, 38), Svetla.bod(75, -3.2, .3, 8.0 * s, 8), 5.0)
	for x in [1.6, 4.4, 24.6, 27.0, 67.2, 69.2]: kulisa("zebro_pul", x, .5, {"y": 0.0})
	kulisa("lampa", 43, -3.4); kulisa("lampa", 71, -3.4); kulisa("krystal_velky", 10, -9, {"plocha": 2, "meritko": 1.3})
	dej(Napoveda, 7, .5, {"veta": "u33_ohen", "nez": "o1&o2" if Game.diff == 0 else "o1&o2&o3"}); dej(Napoveda, 26, .5, {"veta": "u33_tunel"}); dej(Napoveda, 47, .5, {"veta": "u33_boss", "vzdy": true, "r": 2.6, "nez": "boss"})
	kr = dej(Kalisek, 8.4, -4.6, {"barva": "r"}); ky = dej(Kalisek, 8.4, 4.6, {"barva": "y"}); 
	var O := [[13, -4], [19, 3.6], [19.6, -4.4]]
	for i in Hra.diff(2, 3, 3): o.append(dej(Nacrt, O[i][0], O[i][1], {"barva": "o", "id": "o%d" % (i + 1), "ikona_y": 1.5}))
	dej(Brana, 22.5, .5, {"kdyz": "o1&o2" if Game.diff == 0 else "o1&o2&o3"}); dej(Tunel, 29.5, .5, {"delka": 2.6, "sirka": 3.0, "model": "skala_tunel"})
	dej(Kasna, 33, -2.6, {}); pm = dej(Npc, 38.2, -2.9, {"model": "permonik", "vyska": 1.0, "reci": ["permonik_u33"], "samo": true, "id": "pm"}); kn = KamenNuzky.postav(self, 40.6, -2.9, {"kdyz": "pm", "id": "had", "zona": [35, -4, 44, 4], "stoly": [[38.9, -.7], [40.1, .5], [41.3, 1.7]]}); kn.npc = pm; dej(Brana, 44.5, .5, {"kdyz": "had"})
	nepritel("kanka", 12, 1); nepritel("kanka", 16, -2, {"od": 1}); nepritel("letavka", 17, 1); nepritel("pichlous", 11, 3, {"od": 1, "trasa": [[10, 2.6], [17, 2.6]]}); nepritel("letavka", 36, 1, {"od": 1}); nepritel("tlustokanka", 38, 1.5, {"od": 1}); nepritel("kanka", 37, 2, {"do": 0}); nepritel("kalamarnik", 35, -6, {"od": 2})
	rada_kapek(1, .5, 5, .5, 3); rada_kapek(10, .5, 21, .5, 6); rada_kapek(24, .5, 27, .5, 2); rada_kapek(35.5, -7, 35.5, -4, 3); rada_kapek(34, 1.5, 42, 1.5, 4); rada_kapek(68, .5, 73, .5, 4)
	dej(Pismeno, 35.5, -7.2, {"cislo": 0}); dej(Pismeno, 20.8, 5, {"cislo": 1}); tr = dej(Truhla, 78.6, -2.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 24.6, -2.2); dej(Srdicko, 56, 9); dej(Srdicko, 56, -8.6); dej(Srdicko, 63, 5)
	boss_ = BossDrak.new(); boss_.L = self; boss_.p = {"r": 9.6, "stred": [56, .5]}; boss_.position = Vector3(58, 0, .5); enemies.append(boss_); dej(Brana, 67.4, .5, {"kdyz": "duha"}); du = dej(DuhovyDrak, 56, .5, {"id": "duha"})
	var j := 0; for q in [[50.6, 2.6], [51.4, -3.4], [59.6, 5.4], [60.8, -2.6]]: dej(Host, q[0], q[1], {"druh": "permonik", "mer": .85, "nese": "lucerna", "nese_y": .9, "nese_mer": .8, "dela": "tanci", "kdy": "lampicky", "rot": j * 80.0}); j += 1
	; dej(Cil, 76.4, .8); dej(Plosina, 56, 12.4, {"model": "plosina_kamen", "meritko": 1.0}); dej(Stranka, 56, 12.4)
func _process(dt: float) -> void:
	super(dt)
	if get_flag("had") and not _kb and not talking: _kb = true; talk(["permonik_u33b"], pm)
	if boss_ and is_instance_valid(boss_) and not boss_.active and not boss_.dead and player and u(Vector3(56, 0, .5), 8.4): boss_.begin()
func began() -> void: priznak.connect(func(k: String): if k == "boss": _svetlo())
## Rak si dojde doprostřed hnízda a požádá o světlo.
func _svetlo() -> void:
	while talking or _sc > 0: await get_tree().process_frame
	var r: Rig = get_meta("rak", null); if not is_instance_valid(r): r = objev("rak", 56, .5, VOID)
	else: dojdi(r, 56, .5, 1.2)
	du.zacni(r)
func solve(b: Bot) -> void:
	for q in o:
		await b.namichej("o")
		await b.go(10, .5); await b.go(q.global_position.x - 1.3, .5); await b.go(q.global_position.x - 1.2, q.global_position.z); await b.brush(q.global_position.x, q.global_position.z)
	await b.flag("o1&o2"); await b.go(18, .5); await b.go(21.4, .5); await b.wait(1); await b.go(27, .5); await b.crouch(true); await b.go(32, .5, .3, 20); await b.crouch(false); await b.go(35.5, -2.4); await b.go(35.5, -6.8); await b.go(35.5, -2.4); await b.go(37.4, -1.4); await b.flag("pm", 20.0); await kn.resit(b); await b.until(func(): return not talking, 20.0); await b.go(37.6, 2.6); await b.go(42.8, 3.0); await b.go(43, .5); await b.wait(1); await b.go(49, .5); await b.boss(boss_); await b.until(func(): return has_meta("slovo_rak") and not talking, 90.0); await b.wait(.3); await b.at(get_meta("slovo_rak"), 0, 1.7, true); await b.flag("boss"); await du.resit(b); await b.go(64.4, .5); await b.go(72, .5); await b.at(tr, -.5, 1.2); await b.wait(1); await b.go(75.2, .8, .8)
func zk_knp() -> void: set_flag("pm", true); kn._rek = true
