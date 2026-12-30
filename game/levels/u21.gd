extends Level
## 2-1 Tichá tůň: Vypravěč vezme žabkám hlasy, ty spadnou do vody a plavou po proudu. Lekníny, gejzír (modrá), stonek (zelená = modrá + žlutá), ozubená kola mlýna.
## Závěr stránky (Useky.zaby): kaňky žabí hlasy spolkly. Hudba se vrátí až s nimi.
var kb: Vec; var ky: Vec; var gz: Vec; var st: Vec; var k := []; var h := []; var ryb: Vec; var zab: Vec; var hv: Vec; var lek := []; var po: Vec; var _sk := false; var sbor: Array[Rig] = []; var _kv := .4
const G := "k1&k2&k3"
func build() -> void:
	title = "Tichá tůň"; music = "ticho"; styl.vlneni = .3
	pole(-4, -3, 12, 6, 0); voda(8, -4, 14, 8, -.6); pole(22, -4, 10, 8, 0); pole(32, -4, 8, 8, 3); pole(40, -4, 6, 8, 6); pole(46, -4, 1, 8, 5.0); pole(47, -4, 2, 8, 4.0); pole(49, -4, 12, 8, 3)
	voda(51, 4, 10, 4, 2.4); pole(56, 8, 4, 3, 3); voda(61, -4, 6, 8, 2.2); pole(67, -4, 11, 8, 3)
	cesta([[-3, 0], [7.5, 0]], 2); cesta([[22, 0], [31, .5]], 2); cesta([[33, 0], [59, 0]], 2); cesta([[67, 0], [75, 0]], 2); start(-1, 0)
	# tajné místo: obrázek ve skrýši 1-2 napoví, že poupě u žabky má být zelené
	voda(24, 4, 6, 3, -.6); pole(25, 7, 3, 3, 2.4); po = dej(Poupe, 26.5, 2.9, {"id": "pou", "h": 2.4, "smer": [0, 1], "delka": 3.0, "osa": "z"}); dej(Truhla, 26.6, 9.2, {}); tajne("poupe", 26.5, 8.6)
	kulisa("mlyn", 56, -9.5, {"plocha": 5, "h": 3.25, "toci": "kolo", "kdyz": G, "osa_toc": Vector3.BACK}); kulisa("lampa", 4, -2.4); _hrad(); kulisa("lavicka", 27.5, -3.4); kulisa("plot", 70, -3.5); kulisa("plot", 72, -3.5); kulisa("sud", 50, 3.2); kulisa("sud", 50.9, 3.4)
	dej(Napoveda, 6.2, 0, {"veta": "u21_lekniny", "kdyz": "ticho", "r": 2.4}); dej(Napoveda, 27, 0, {"veta": "u21_gejzir", "nez": "gz"}); dej(Napoveda, 35, 0, {"veta": "u21_zelena", "nez": "st"}); dej(Napoveda, 42, 0, {"veta": "u21_obruc", "nez": "k1"}); dej(Napoveda, 53, 0, {"veta": "u21_kola", "nez": G})
	for q in [[9.7, 0], [12.5, .5], [15.3, .2], [18.0, .5], [20.6, 0]]: lek.append(dej(Plosina, q[0], q[1], {"model": "lekin", "meritko": 1.4}))      # velké a blízko u sebe, stačí obyčejný skok
	dej(Plosina, 13.4, -2.4, {"model": "lekin", "meritko": 1.25})
	dej(Hlasky, 15, 0, {"body": [[8.8, 2.6], [12.6, 2.9], [17.0, 2.7], [21.4, 2.2]], "n": 6, "kdyz": "ticho"}); dej(Hlasky, 56, 6, {"body": [[51.6, 6.4], [55.6, 5.2], [60.4, 5.8]], "y": 2.5, "n": 3, "kdyz": "ticho"}); dej(Hlasky, 64, 0, {"body": [[61.6, -3.4], [64.2, -1.6], [66.2, 3.2]], "y": 2.3, "n": 3, "kdyz": "ticho"})
	zab = dej(Npc, 26, -2.9, {"model": "zaba", "vyska": .8, "barva": "g", "id": "zaba"}); dej(Kalisek, 24.4, 2.8, {"barva": "y"}); dej(Napoveda, 26.4, 1.0, {"veta": "u21_zaba", "nez": "zaba", "r": 3.4})
	dej(Plosina, 64, 2.9, {"model": "lekin", "y": 3.0}); dej(Stranka, 64, 2.9, {"y": 3.0})
	kb = dej(Kalisek, 28.6, 2.8, {"barva": "b"}); gz = dej(Nacrt, 30.6, 0, {"barva": "b", "h": 3.0, "id": "gz"})
	if Game.hraci.size() > 1: dej(Kalisek, 34.4, 2.8, {"barva": "b"})      # ve dvou má každý jen jednu barvu, nahoře musí být obě
	ky = dej(Kalisek, 34.4, -2.8, {"barva": "y"}); st = dej(Nacrt, 34.8, 0, {"barva": "g", "h": 3.0, "id": "st"})
	# Kola mají 24, 16 a 10 stejných zubů. Hřídele jsou na součet roztečných poloměrů (r * .925), takže do sebe zapadají.
	var P := [["ozubene_kolo_l", 51.5, 1.2], ["ozubene_kolo_m", 53.35, .8], ["ozubene_kolo_s", 54.552, .5]]; var where := [[44, -3], [58, 9.6], [47.4, 2.8]]
	for i in 3:
		h.append(dej(Sokl, P[i][1], -3.3, {"model": "hridel", "vyska": 1.3, "chce": P[i][0], "id": "k%d" % (i + 1), "toci": G, "rychlost": [.7, -1.05, 1.68][i], "faze": [0.0, PI / 16, PI / 10][i], "malba": 8.0})); k.append(dej(Nosit, where[i][0], where[i][1], {"model": P[i][0], "dy": P[i][2]}) if i else dej(Obruc, 43.4, -2.4, {"model": P[0][0], "r": 1.2, "sokl": h[0], "zona": [41.0, -3.1, 60.0, 2.7], "schody": [45.9, 49.7]}))
	dej(Plosina, 57.8, 6.0, {"model": "lekin", "y": 3.0, "meritko": 2.1})
	dej(Kasna, 24.4, -2.6, {}); dej(Kasna, 50.8, -.2 + 2.3, {}); dej(Most, 61, 0, {"delka": 6.0, "kdyz": G})
	nepritel("kanka", 26, 2, {"od": 1}); nepritel("letavka", 29, -1, {"od": 1}); nepritel("kanka", 43, 1); nepritel("plivnik", 45, -3, {"od": 1}); nepritel("letavka", 55, 1.5); nepritel("pichlous", 58, 2, {"od": 2, "trasa": [[53, 2.4], [60, 2.4]]}); nepritel("kanka", 70, 1.5); nepritel("kanka", 72, -1.5, {"od": 1})
	rada_kapek(1, 0, 6, 0, 4); kap([[9.7, 0], [12.5, .5], [15.3, .2], [18.0, .5], [20.6, 0], [13.4, -2.4]]); rada_kapek(23, 0, 28, 0, 4); kap([[30.6, 0, 1.4], [30.6, 0, 2.6]]); rada_kapek(33, 1.8, 36, 1.8, 3); kap([[36.9, 0, 3.7], [38.5, 1, 4.9], [39.1, 0, 5.5]]); rada_kapek(41, 0, 45, 0, 4); rada_kapek(57, 8.6, 59, 8.6, 3); rada_kapek(62, 0, 66, 0, 4); rada_kapek(69, 0, 73, 0, 3)
	dej(Pismeno, 13.4, -2.4, {"cislo": 1}); hv = dej(Truhla, 76.8, -2.4, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 59.2, 10, {}); dej(Cil, 75, .6)
	# hravé slovo: nic neřeší, ale každé písmeno s ním udělá něco jiného
	dej(Slovo, 2.2, -2.3, {"slovo": "LOUKA", "cil": "LOUKA", "id": "hrave", "pis": [0, 2.3, 0], "tajne": {"M": ["MOUKA", Taj.mouka.bind(self)], "T": ["LOUTKA", Taj.loutka.bind(self, 4.6, .4)]}}); dej(Nosit, 0.4, 1.8, {"model": "pismeno_M", "odstin": "ff7a4d"}); dej(Nosit, 4.6, 1.9, {"model": "pismeno_T", "odstin": "ff7a4d"}); dej(Napoveda, 2.2, -0.8999999999999999, {"veta": "hrave_1", "nez": "_hrave", "r": 2.6})
## Hrad je jen ve vodě: nejdřív v tůni u leknínů, potom v jezeře pod vyhlídkou při západu slunce.
func _hrad() -> void:
	dej(Dokresli, 15, 0, {"dosah": 9.5, "body": [[0, 0, 8.5], [6, 1, 6.0]]}); dej(Dokresli, 44, 0, {"dosah": 5.0}); dej(HradVeVode, 17.4, -2.4, {"y": -.6, "meritko": .84}); kulisa("cedule_dolu", 7.1, -2.3, {"y": 0.0, "rot": -45, "vzdy": true}); dej(Lodicky, 15, 0, {"y": -.6, "mista": [[10.6, 2.7, .5], [20.4, -2.4, .7], [19.4, 2.9, .5], [16.6, 3.1, .3]]})
	var lu := Vector4(-.150, .012, .052, 1.0); _keep_r.append([Vector2(36, -7), 5.0]); vyhled(44, 0, 5.6, {"sklon": 6.5, "odstup": 30.0, "zdvih": 3.6, "volno": 15.0, "od": 3, "dno": -5.0, "amp": .35, "luna": lu, "luna_barva": Color(1, .78, .42)}); HradVeVode.jezero(self, 44, 0, -12.6, 50.0, 1.6, 1.28, lu)
func began() -> void:
	for q in things: if q is Plosina and q.p.model == "lekin": for n: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false): n.layers = Odraz.BEZ   # ať nezakrývají hrad
	for i in 3: var r := Rig.new("zaba"); add_child(r); r.global_position = Vector3(lek[i].global_position.x + .3, .02, lek[i].global_position.z - .3); r.rotation.y = -1.3; r.scale = Vector3.ONE * [.95, .8, 1.05][i]; sbor.append(r)
	priznak.connect(func(k: String): if k == "zaba": _zelena())
func _process(dt: float) -> void:
	super(dt); _kv -= dt
	if _kv <= 0.0 and not get_flag("ticho") and not _sk and sbor and near_x(24.0): _kv = randf_range(.35, .8); Hlas.ozvi(sbor.pick_random(), "kvak", self, randf_range(.9, 1.3))
	if not _sk and player and u(Vector3(5.6, 0, 0), 1.7) and not talking: _sk = true; _ticho()
func near_x(d: float) -> bool: return player != null and absf(player.global_position.x - 12.0) < d
## Žabky zpívají. Vypravěč napíše, že žádný hlas nemají, a tak jim vypadne do vody a ony tiše odskáčou. Teprve nad prázdnou tůní spokojeně řekne, že tu bylo ticho,
## a tuhle větu mu Kaňkal škrtne deštěm žab. Jenže i ty jsou němé.
func _ticho() -> void:
	scena(Vector3(11.4, .6, .3)); zoom = 24.0; for i in 3: Hlas.ozvi(sbor[i], "kvak", self, [1.2, 1.35, 1.05][i]); await cekej(.32)
	await rekni("t21_0"); Zvuk.play("skrt", .8)
	for i in 3: var r := sbor[i]; r.pose = "smutny"; var h := Hlas.na(self, r.global_position + Vector3.UP * .5, Color(["ff9a5a", "ffd84a", "6fc8ff"][i])); _plop(h, r.global_position + Vector3(.5, -.5, 1.6)); await cekej(.3)
	await cekej(.7); set_flag("ticho", true); for r in sbor: r.squash(.3)
	await rekni("t21_1"); for i in 3: _skoky(sbor[i], i)
	while _pryc < 3: await get_tree().process_frame
	await cekej(.5); await rekni("sk21_1"); await cekej(.4); var ka := objev("kankal", 7.0, 1.6, 0.0, "kankal"); await cekej(.35); ka.play("mavnuti", .5); await rekni("sk21_2"); await hud.skrtni(); _dest(); await cekej(2.4); ka.pose = "smutny"; await rekni("t21_2"); zmiz(ka); herci.erase("kankal"); await cekej(.25); konec_sceny()
var _pryc := 0
func _plop(h: Hlas, kam: Vector3) -> void: await h.let(kam, .8, 1.4); burst(kam, Color(.6, .9, 1), 14); Zvuk.play("kapka", .8); h.queue_free()
## Žabky odskáčou po leknínech napřed a ukážou dětem cestu.
func _skoky(r: Rig, i: int) -> void:
	await get_tree().create_timer(dl(.15 + .3 * (2 - i)), false).timeout
	for j in range(i + 1, 6):
		if not is_instance_valid(r): _pryc += 1; return
		var g: Vector3 = (lek[j].global_position if j < 5 else Vector3(23.6, 0, -.6)) + Vector3(.2, .02, -.3 + i * .2); await dojdi(r, g.x, g.z, .42, 1.0); await get_tree().create_timer(dl(.12), false).timeout
	_pryc += 1; if is_instance_valid(r): zmiz(r)
func _dest() -> void: Zvuk.play("promena"); for i in 7: _zaba(Vector3(6.5 + randf() * 9.0, 0, randf_range(-3.0, 3.0)), i * .12)
## Na břeh a na leknín žába dopadne, ve vodě s cáknutím zmizí.
func _zaba(q: Vector3, c: float) -> void:
	var voda := not is_floor(q.x, q.z) and not lek.any(func(l: Vec): return Vector2(l.global_position.x - q.x, l.global_position.z - q.z).length() < 1.0)
	var z := Rig.new("zaba"); add_child(z); z.pose = "pad"; z.global_position = q + Vector3.UP * 12.0; z.rotation.y = randf() * TAU; var tw := z.create_tween(); tw.tween_interval(dl(c)); if voda: tw.tween_property(z, "global_position:y", -1.6, dl(.7)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(func(): burst(Vector3(q.x, -.5, q.z), Color(.6, .9, 1), 18); Zvuk.play("namoceni", randf_range(1.0, 1.3), -8); z.queue_free()); return
	tw.tween_property(z, "global_position:y", 0.0, dl(.6)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(func(): z.squash(-.45); Zvuk.play("dopad", randf_range(1.3, 1.7), -8); z.pose = "stoj"); tw.tween_property(z, "global_position:y", 1.6, dl(.3)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); tw.tween_property(z, "global_position:y", 0.0, dl(.3)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_interval(1.2); tw.tween_property(z, "scale", Vector3.ONE * .03, .2); tw.tween_callback(z.queue_free)
## Zelená žába je pořád němá, tak běží za svým hlasem napřed.
func _zelena() -> void:
	while _sc > 0 or talking: await get_tree().process_frame
	jiskra_pak("t21_3"); await get_tree().create_timer(1.2, false).timeout; zab.visible = false; zab.enabled = false; for c in zab.get_children(): if c is AnimatableBody3D: c.collision_layer = 0
	pridej(Host, zab.global_position.x, zab.global_position.z, {"druh": "zaba", "mer": 1.0, "chce": "dusicka", "chce_y": 1.3, "dela": "mava", "kdyz": "zaba", "cesta": [[27.6, -1.4], [29.4, -1.8], [31.4, -3.2]]})
func solve(b: Bot) -> void:
	await b.go(5.6, 0); await b.wait(.3); await b.until(func(): return not talking, 60.0); await b.go(7.4, 0); await _tun(b)
	await b.go(25.4, -.8); await b.wait(.5); await b.until(func(): return not talking, 30.0); await b.osvobod(zab)
	if Game.args.has("tajna"): var z := player.zas; player.zas = {"g": 1}; player.set_color("g"); await b.go(26.5, 1.2); await b.brush(26.5, 2.9); await b.flag("pou_g"); await b.wait(1.2); await b.climb(po, 26.5, 8.2); await b.until(func(): return "poupe" in nalezena(), 3.0, "tajné místo"); await b.go(26.5, 6.4); await b.go(26.5, 1.4); player.zas = z; player.set_color("")
	await b.go(28.6, 1.7); await b.at(kb, 0, -1.1, true); await b.go(28.6, 0); await b.brush(30.6, 0); await b.wait(.6); await b.lift(gz, 33.4, 0)
	await b.at(ky, 0, 1.1, true); await b.go(33.4, 0); await b.brush(34.8, 0); await b.wait(1.2); await b.climb(st, 41, -.9)
	await k[0].resit(b, [[45.6, -.6], [50.4, -.4]]); await b.go(50, -.5); await b.go(49.5, .8); await b.jump(47.8, 1.0)
	await b.carry(k[2], [[49.6, 2.6], [50.5, 0]], h[2])
	for i in 6: if not get_flag("k2"): await _ostrov(b)
	await b.flag("k1&k2&k3"); await b.wait(1.5)
	await b.go(60, 0); await b.go(68, 0); await b.at(hv, -.4, 1.2); await b.wait(1); await b.go(74, .4, .8)
func _tun(b: Bot) -> void: for q in [[9.7, 0], [12.5, .5], [13.4, -2.2], [12.5, .5], [15.3, .2], [18.0, .5], [20.6, 0], [23.4, 0]]: await b.jump(q[0], q[1], .5)
func _ostrov(b: Bot) -> void:
	b.vzdej = true; await _cesta_tam(b); b.vzdej = false
func _cesta_tam(b: Bot) -> void:
	var pryc := func() -> bool: return player.global_position.x < 55.0 or player.global_position.z < 4.0
	if k[1].global_position.z >= 4.0:
		await b.go(58, 0); await b.go(58, 3.3); await b.jump(58, 5.2, .4); if pryc.call(): return
		if k[1].global_position.z > 7.6:
			await b.jump(57.6, 6.85, .4); if pryc.call(): return
			await b.jump(57.6, 8.6, .5); if pryc.call(): return
			await b.go(57.6, 9.6); if pryc.call(): return
			await b.go(57.4, 9.3); if pryc.call(): return
			var q: Vector3 = k[1].global_position; await b.use(q.x, q.z); await b.go(57.6, 8.5); if pryc.call(): return
			await b.jump(57.6, 6.85, .4); if pryc.call(): return
			await b.jump(58, 5.2, .4); if pryc.call(): return
		if player.held == null: var q: Vector3 = k[1].global_position; await b.use(q.x, q.z)
		await b.jump(58, 3)
	if player.held == null and k[1].global_position.z < 4 and not k[1].used: await b.carry(k[1], [], h[1]); return
	await b.go(57, 0); await b.at(h[1], 0, 1.1); await b.wait(.4)
## Zkouška vzhledu: kolo v pohybu.
func zk_ob() -> void: k[0]._zen(Vector3(1, 0, .2), 4.0); k[0]._lez = 0.0
