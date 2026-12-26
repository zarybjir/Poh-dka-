extends Level
## 4-2: ledové bedny kloužou až k překážce, kluziště s dírami, stonek, melodie zvonků.
var bd := []; var ky: Vec; var kb: Vec; var st: Vec; var zv: Vec; var tr: Vec; var jz: Vec; var ja := []; var ob1: Obrys; var ob2: Obrys; var dk := []; var b9: Vec; var _sk := false
func build() -> void:
	title = "Klouzavý labyrint"
	pole(-4, -3, 10, 6, 0); pole(6, -5, 11, 10, 0, 1); pole(17, -1, 2, 3, 0); pole(19, -5, 11, 10, 0, 1); pole(30, -1, 2, 3, 0)
	pole(32, -4, 6, 8, 0); pole(38, -6, 18, 12, 0, 1); pole(56, -4, 9, 8, 0); pole(65, -4, 9, 8, 3); pole(74, -1, 1, 3, 3); pole(75, -4, 9, 8, 3); pole(84, -1, 2, 3, 3); pole(86, -4, 12, 8, 3); pole(98, -1, 1, 3, 3); pole(99, -5, 14, 10, 3); pole(103, -5, 4, 3, 4.0); pole(113, -1, 1, 3, 3); pole(114, -4, 9, 8, 3)
	for q in [[41, -6, 2, 6], [45, 0, 2, 6], [49, -6, 2, 7], [53, 1, 1, 5]]: dira(q[0], q[1], q[2], q[3])
	if Game.diff > 0: dira(43, 3, 2, 2)
	cesta([[-3, .5], [6, .5]], 2, 2); cesta([[17, .5], [19, .5]], 2, 2); cesta([[30, .5], [38, .5]], 2, 2); cesta([[56, .5], [65, .5]], 2, 2); cesta([[65, .5], [121, .5]], 2, 2); start(-1, .5)
	styl.mlha_y = -8.0; styl.okoli_blizko = 2; VelrybiOcas.more(self, -2.7)
	# dominanta: velryba pod ledem; ocas se vynoří ze zamrzlého moře hned na začátku
	vyhled(-.5, .5, 5.6, {"sklon": 7, "odstup": 34, "zdvih": 4.4, "volno": 12, "klin": 32, "amp": .7, "hory_od": 1}); VelrybiOcas.new(self, obr("ocas_velryby", -.5, .5, 1.0, 20.0, -2.8, 1.25), obr("ledove_kry", -.5, .5, 1.0, 20.0, -2.7, 1.3)); Svetla.polarni(self, Svetla.bod(-.5, 2.0, .5, 8, 80), 90.0, 20.0, Color(.15, .9, .8), Color(.35, .3, 1.0), .7)
	var lo := Mats.model("lod_papirova", true); ter.add_child(lo); lo.position = Vector3(9.6, -2.75, -10.4); lo.rotation = Vector3(.10, .5, -.20); lo.scale = Vector3.ONE * 1.5; var lk := Mats.model("ledove_kry", true); ter.add_child(lk); lk.position = Vector3(9.6, -2.8, -10.4); lk.scale = Vector3(.62, .4, .62)   # papírová loď zamrzlá v moři
	kulisa("rybar_kout", 4.0, 2.4, {"rot": 160}); kulisa("rybar_kout", 34.4, -3.0, {"rot": 0})
	kulisa("vezicka_led", 25, -9.5, {"plocha": 3}); kulisa("lampa", 33, -3.4); kulisa("lampa", 57, -3.4); kulisa("palac_led", 70, -10, {"plocha": 5, "h": 3.25})
	dej(Napoveda, 5, .5, {"veta": "u42_bedna", "nez": "d1"}); dej(Napoveda, 19, .5, {"veta": "u42_bedna2", "nez": "d2"}); dej(Napoveda, 37, .5, {"veta": "u42_kluziste"}); dej(Napoveda, 59, .5, {"veta": "u42_stonek", "nez": "st"}); dej(Napoveda, 67, .5, {"veta": "u42_zvonky", "nez": "mel"})
	# 1. místnost: jeden náraz do kamene
	bd.append(dej(Bedna, 8.5, -1.5, {"druh": "led"})); _kamen(14.5, -1.5); dej(Deska, 13.5, -1.5, {"id": "d1", "jen_bedna": true}); dej(Paka, 7, 4.3, {"reset": true, "dosah": 14.0}); dej(Brana, 17.6, .5, {"kdyz": "d1" if Game.diff == 0 else "d1&d1b"})
	if Game.diff > 0: bd.append(dej(Bedna, 15.5, 2.5, {"druh": "led"})); _kamen(8.5, 2.5); dej(Deska, 9.5, 2.5, {"id": "d1b", "jen_bedna": true})
	# 2. místnost: dva nárazy, okraj místnosti bednu zastaví
	bd.append(dej(Bedna, 21.5, -2.5, {"druh": "led", "id": "b2"})); _kamen(27.5, -2.5); _kamen(26.5, 3.5); dej(Deska, 26.5, 2.5, {"id": "d2", "jen_bedna": true}); dej(Paka, 20, 4.3, {"reset": true, "dosah": 10.0}); dej(Brana, 30.6, .5, {"kdyz": "d2"})
	if Game.diff > 0: _kamen(22.5, 1.5); _kamen(24.5, -.5)
	dej(Kasna, 34, 2.6, {}); dej(Kasna, 58.4, 2.6, {})
	jz = dej(Npc, 63, -3.0, {"model": "jezek", "vyska": .6, "samo": true, "reci": ["jezek_1", "jezek_2"], "az": "jb_r&jb_y&jb_g", "po": ["jezek_3"], "da": "pismeno", "cislo": 1, "id": "jez", "stripek": "u42"})
	for q in [[61.0, -1.6], [62.4, -1.2], [64.0, -1.4]]: ja.append(dej(KVybarveni, q[0], q[1], {"model": "jablko", "sada": "jb", "barvy": ["r", "y", "g"]}))
	dej(Kalisek, 60.8, 3.2, {"barva": "r"}); dej(Napoveda, 60.4, .2, {"veta": "u42_jezek", "nez": "jez", "r": 2.4}); dvere_spolu(77.5, .5)
	ky = dej(Kalisek, 57.4, -2.6, {"barva": "y"}); kb = dej(Kalisek, 59.6, -2.4, {"barva": "b"}); st = dej(Nacrt, 62.8, 1.2, {"barva": "g", "h": 3.0, "id": "st"})
	zv = dej(Melodie, 70, -3, {"model": "snehulak", "skupina": "z", "id": "mel", "tony": [[0, 1, 2], [2, 0, 1, 3], [1, 3, 0, 2, 0]]}); for i in Hra.diff(3, 4, 4): dej(Zvonek, 67.4 + i * 1.8, 2.4, {"ton": i, "skupina": "z", "model": "zvonek"})
	dej(Brana, 74.5, .5, {"kdyz": "mel"})
	nepritel("letavka", 12, 1); nepritel("kanka", 35, -1); nepritel("letavka", 46, -2, {"od": 1}); nepritel("letavka", 48, 3); nepritel("kanka", 60, 2.6, {"od": 1}); nepritel("kalamarnik", 69, 0, {"od": 1}); nepritel("kanka", 78, 2); nepritel("pichlous", 79, -1.5, {"od": 1, "trasa": [[76, -2], [81, -2]]}); nepritel("plivnik", 54.5, -4.6, {"od": 2})
	rada_kapek(0, .5, 5, .5, 3); rada_kapek(33, .5, 37, .5, 3); kap([[39.5, 0], [40, 2.4], [42, 2.4], [44, 1.2], [44, -2], [46, -2], [48, -2], [48, 2.4], [50, 2.6], [52, 1.4], [52.4, -1.4], [54.6, -.6]]); rada_kapek(57, .5, 61, .5, 3); rada_kapek(67, .5, 73, .5, 4); rada_kapek(76, .5, 80, .5, 3)
	dej(Pismeno, 44, -5, {"cislo": 0}); tr = dej(Truhla, 82.6, -2.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 29, -4.2, {}); dej(Cil, 121, .6); dej(Kasna, 88, 2.6, {"dosah": 3.0}); dej(Stranka, 116, -3.4, {"kdyz": "g3"}); dej(Napoveda, 86.6, .5, {"veta": "obrys_1", "nez": "ob1", "vzdy": true})
	ob1 = dej(Obrys, 89.4, 1.6, {"id": "ob1"}); dk.append(dej(Deska, 94.4, -2.4, {"id": "g1", "odstin": "b9b0ff"})); dej(Brana, 98.5, .5, {"kdyz": "g1", "natrvalo": false})
	ob2 = dej(Obrys, 101.4, 2.4, {"id": "ob2"}); dk.append(dej(Deska, 105, -3.6, {"id": "g2", "odstin": "b9b0ff"})); dej(Brana, 113.5, .5, {"kdyz": "g2" if Game.diff == 0 else "g2&g3", "natrvalo": false}); dej(Deska, 110.5, 2.5, {"id": "g3", "jen_bedna": Game.diff > 0, "drzi": Game.diff == 0}); b9 = dej(Bedna, 106.5, 2.5, {"od": 1}); rada_kapek(87, .5, 97, .5, 5); rada_kapek(100, .5, 112, .5, 5); dej(Srdicko, 112, -4)
	dej(Vitr, 47, .5, {"w": 18.0, "d": 12.0, "sila": [0, 0.8], "strida": [2.0, 2.6], "kdyz": "vanice"}); dej(Vitr, 100, .5, {"w": 26.0, "d": 9.0, "sila": [0, .8], "strida": [2.0, 3.0], "kdyz": "vanice"})
func _kamen(x: float, z: float) -> void: dej(Kulisa, x, z, {"model": "skala_snih", "kol": [.96, 1.2, .96], "meritko": .62})
func _process(dt: float) -> void:
	super(dt)
	if not _sk and player and u(Vector3(36, 0, .5), 1.5) and not talking: _sk = true; Pribeh.prepis(self, Vector3(44, .5, 0), Vector3(39.5, 0, -1.6), "sk42_1", "sk42_2", _vanice)
func _vanice() -> void:
	set_flag("vanice", true); Zvuk.play("lavina", 1.3); cam.shake = .5; create_tween().tween_property(_slunce, "light_energy", _slunce.light_energy * .45, dl(1.6)); var e := _env.environment; create_tween().tween_property(e, "fog_density", maxf(e.fog_density, .004) * 1.8, dl(1.6))
	var q := CPUParticles3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(.13, .13); qm.material = Fx.pmat("snih"); q.mesh = qm; q.amount = 260; q.lifetime = 2.4; q.preprocess = 2.0; q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; q.emission_box_extents = Vector3(11, 1, 10); q.direction = Vector3(-.5, -1, .8); q.spread = 12; q.initial_velocity_min = 5; q.initial_velocity_max = 8; q.gravity = Vector3.ZERO; q.position = Vector3(3, 9, -4); player.add_child(q); q.local_coords = false
func solve(b: Bot) -> void:
	await b.go(6, .5, .5); await b.push(bd[0], 1, 0, 1); await b.flag("d1")
	if Game.diff > 0: await b.go(14.6, .5, .5); await b.go(16.4, 1.4, .5); await b.push(bd[1], -1, 0, 1); await b.flag("d1b")
	await b.go(16.4, .5, .5); await b.wait(1); await b.go(19.6, .5, .5); await b.go(20.2, -2.5, .3); var q: Vec = bd[-1]; await b.push(q, 1, 0, 1); await b.wait(.4); await b.go(25.2, -3.8, .5); await b.push(q, 0, 1, 1); await b.flag("d2")
	await b.go(28.2, .5, .5); await b.wait(1); await b.go(33, .5); await b.go(35.6, .5); await b.wait(.3); await b.until(func(): return not talking, 60.0); await b.go(37, .5); await b.go(39.4, 1, .4); await b.go(39.6, 3.6, .4)
	await b.go(40, 2.4, .4); await b.go(42.4, 2.0, .4); await b.go(44, .8, .4); await b.go(44, -2.4, .4); await b.go(44, -4.4, .4); await b.go(44, -1.6, .4); await b.go(47.6, -1.6, .4); await b.go(48, 2.6, .4); await b.go(51.6, 2.6, .4); await b.go(51.8, -1.2, .4); await b.go(55, -1.2, .4); await b.go(57.4, .5, .4); await b.go(60, .5, .4);
	for i in 9:
		var jb: Vec = ja[i % 3]; var c: String = "ryg"[i % 3]
		if jb.bar != c: await b.namichej(c); await b.go(jb.global_position.x, 0.0); await b.brush(jb.global_position.x, jb.global_position.z)
	await b.flag("jez", 40); await b.until(func(): return not talking, 40.0); await b.go(60, .5); await b.mix("g", {"y": ky, "b": kb}); await b.go(60.6, 1.2); await b.brush(62.8, 1.2); await b.wait(1.2); await b.climb(st, 66, .4)
	await b.melody(zv); await b.flag("mel"); await b.go(73, .5); await b.wait(1); await b.go(74.6, .5); await b.dvere(77.5, .5); await b.go(82, -1.4); await b.at(tr, -.5, 1.2); await b.wait(1); await b.go(83, .5); await b.go(89.4, .4)
	for i in 4: if player.global_position.x < 98.0: await _obkresli(b, ob1, [[92, .5], [94.4, -2.4]], "g1", [[95.6, .4], [100, .5]])
	if Game.diff > 0: await b.go(105.2, 1.2); await b.push(b9, 1, 0, 4); await b.flag("g3")
	for i in 4: if player.global_position.x < 113.0: await _obkresli(b, ob2, [[101.6, .4], [101.8, -2.6], [103.9, -3.4, 1], [105, -3.6]], "g2", [[106, -1.0], [110.6, .5], [115.4, .5]])
	await b.go(120, .6, .8)
func _obkresli(b: Bot, o: Obrys, tam: Array, f: String, ven: Array) -> void:
	await b.at(o, 0, .4); await b.wait(.2)
	for q in tam: if q.size() > 2: await b.jump(q[0], q[1], .5)
	else: await b.go(q[0], q[1], .3)
	b.stop(); await b.until(func(): return o._r != null, 20.0, "obrys"); if Game.diff == 2: await b.go(ven[0][0], ven[0][1], .3); await b.until(func(): return o.stopa().y > -100.0, 25.0, "obrys došel")
	for q in ven: await b.go(q[0], q[1], .5, 5.0)
