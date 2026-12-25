extends Level
## Tajná stránka: Kaňkal už není poslední tečka. Dvě ztracené tečky spí na nebi a spolu z nich budou tři.
var ka: Rig; var t1: Vec; var t2: Vec; var sk := []; var pa: Vec; var _z := false; var _k := false
func build() -> void:
	title = "Tři tečky"
	pole(-4, -4, 16, 8, 0); pole(12, -1, 2, 3, 0); pole(14, -5, 12, 10, 0); pole(17, -5, 4, 3, 2.5); dira(26, -5, 13, 10); pole(39, -5, 10, 10, 0); pole(49, -1, 2, 3, 0); kruh(58, .5, 7.6, 0)
	cesta([[-3, 0], [25, .5]], 2); cesta([[39, .5], [58, .5]], 2); start(-1, 0)
	for q in [[58, -5.6], [62, -4.6], [54, -5]]: kulisa("houba_velka", q[0], q[1], {"plocha": 1.6})
	dej(Houba, 16.0, -1.4); t1 = dej(Nosit, 19, -4, {"model": "kanka", "id": "t1", "svetlo": true}); dej(Napoveda, 15, .5, {"veta": "tecky_2", "nez": "te0"})
	pa = dej(Hodiny, 24, 3.0); dej(Hodiny, 44.6, 3.4); for i in 5: dej(Dlazdice, 27.4 + i * 2.4, [.5, 1.2, .2, -.5, .5][i], {"kdyz": "noc"}); dej(Napoveda, 24.6, .5, {"veta": "tecky_3", "nez": "noc"})
	t2 = dej(Nosit, 44, -3.4, {"model": "kanka", "id": "t2", "svetlo": true}); dej(Kasna, 41, 3.0, {"dosah": 3.8}); for i in 2: sk.append(dej(Sokl, 58.0 + i * 1.9, .5 + i * 1.9, {"chce": "kanka", "id": "te%d" % i})); rada_kapek(1, 0, 11, 0, 6); rada_kapek(28, .5, 38, .5, 5, 1.0); rada_kapek(51, .5, 56, .5, 4); dej(Cil, 62.6, 0, {"kdyz": "tecky"})
	for q in [[22, -2], [46, 2], [52, 4], [60, 5]]: kulisa("kvetinac", q[0], q[1])
func _process(dt: float) -> void:
	super(dt); if player == null: return
	if ka == null: ka = objev("kankal_barevny", 5, -1.6, VOID, "kankal"); ka.pose = "jasa"
	if not _z and u(Vector3(4, 0, 0), 2.6) and not talking: _z = true; _uvod()
	if not _k and get_flag("te0") and get_flag("te1") and not talking: _k = true; _tri()
func _uvod() -> void: scena(Vector3(4.6, .8, -.8)); zoom = 22.0; await rekni("tecky_1"); await dojdi(ka, 11, 1.4, 1.2); zmiz(ka); konec_sceny(); ka = objev("kankal_barevny", 56.1, -1.4, VOID, "kankal"); ka.pose = "sedi"
func _tri() -> void:
	scena(Vector3(58, 1, .5)); zoom = 25.0; ka.pose = "jasa"; await rekni("tecky_4"); for q in [t1, t2]: burst(q.global_position + Vector3.UP * .4, Color(1, .8, .4), 18, "hvezda"); fountain(q.global_position)
	malba.splash(Vector3(58, 0, .5), 60.0, 24.0); Zvuk.play("promena"); Zvuk.play("potlesk"); await rekni("tecky_5"); await rekni("tecky_6"); set_flag("tecky", true); konec_sceny()
func solve(b: Bot) -> void:
	await b.go(3.4, 0); await b.wait(.3); await b.until(func(): return not talking, 30.0); await b.go(12, .5); await b.go(22, .5); await b.at(pa, -.2, -1.1); await b.wait(1.0); await b.go(18, 1.2)
	await b.bounce(16.0, -1.4, 18.2, -3.4); await b.go(18.9, -3.0, .3); await b.use(19, -4); await b.go(19, -.6); await b.go(25.2, .5, .4)
	for i in 5: await b.jump(27.4 + i * 2.4, [.5, 1.2, .2, -.5, .5][i], .4)
	await b.jump(39.8, .5); await b.go(48, .5); await b.go(55.4, 1.0); await b.go(57.0, 1.2, .3); await b.use(58, .5); await b.wait(.4); await b.flag("te0"); await b.go(55, .5); await b.go(48, .5); await b.carry(t2, [[48, .5], [55.4, 1.6], [58.6, 3.0]], sk[1], -.5, .9); await b.until(func(): return get_flag("tecky") and not talking, 60.0); await b.go(61.8, 1.4, .7); await b.go(62.4, .2, .7)
