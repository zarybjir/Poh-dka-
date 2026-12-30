extends Level
## 5-3: hradby, tři pečeti (melodie, loutkové divadlo, koruna), finále s Kaňkalem a jeho vybarvení.
var ml: Vec; var lt: Loutka; var ko: Vec; var so: Vec; var boss_: Boss; var tr: Vec; var _konec := false; var kon: Konec; var pis := []; var sok := []; var kal := []; var hon_: Vec
func build() -> void:
	title = "Inkoustový trůn"
	pole(-4, -3, 12, 6, 0); pole(8, -6, 18, 12, 0); pole(26, -1, 2, 3, 0); pole(28, -4, 6, 8, 0); dira(34, -4, 6, 8); pole(40, -4, 6, 8, 0); pole(46, -1, 2, 3, 0)
	kruh(58, .5, 10.6, 0); pole(14, 6, 3, 2, 0)
	cesta([[-3, .5], [34, .5]], 2); cesta([[40, .5], [58, .5]], 2); for c in ter.cells: if Vector2(c.x + .5 - 58, c.y + .5 - .5).length() < 3.0: ter.cells[c][1] = 1
	# předehra: Vypravěč vygumoval most, cestu si hráč kreslí a guma ji za ním maže
	pole(-33, -3, 7, 7, 0); dira(-26, -7, 9, 14); pole(-17, -1, 3, 3, 0); dira(-14, -7, 10, 14); cesta([[-32, .5], [-26, .5]], 2)
	start(-31, .5); kal = [dej(Kalamar, -27.2, -1.6, {"naznak": [[-26, .5], [-17, .5]], "metry": 11.0, "id": "kal1"}), dej(Kalamar, -15.4, -.4, {"naznak": [[-14, .5], [-4, .5]], "metry": 12.0, "id": "kal2", "mer": .34})]
	dej(Napoveda, -28.4, .5, {"veta": "kalamar", "nez": "kal1", "r": 2.4}); dej(Napoveda, -15.6, .5, {"veta": "kalamar", "nez": "kal2", "r": 2.4, "tise": true}); hon_ = dej(Hon, -33, .5, {"druh": "guma", "trasa": [[-33, .5], [-16, .5], [-3, .5]], "start": [-24.6, .5, 1.6], "rychlost": 3.5, "id": "guma"})
	for i in 5: kap([[-25 + i * 1.8, .5 + sin(i * 1.4) * 1.1, 0.0], [-13 + i * 1.9, .5 - sin(i * 1.4) * 1.1, 0.0]])
	dej(Kasna, -1.4, -1.8, {"dosah": 3.2}); kulisa("svicen", -31, -2.4); kulisa("knihy_stoh", -29.4, -2.4) if Mats.has("knihy_stoh") else null
	_stul(); kulisa("trun", 67.2, 4.4, {"rot": -90}); kulisa("svicen", 9, -5.2); kulisa("svicen", 16.4, -5.2); kulisa("svicen", 41, -3.4); kulisa("svicen", 45, -3.4); kulisa("svicen", 41, 3.4); kulisa("svicen", 45, 3.4)
	dej(Napoveda, 10, .5, {"veta": "u53_pecete", "nez": "mel&dl&ko"}); dej(Napoveda, 31, .5, {"veta": "u53_most", "nez": "p1", "vzdy": true}); dej(Napoveda, 48.4, .5, {"veta": "u53_boss", "vzdy": true, "r": 2.6, "nez": "boss"})
	ml = dej(Melodie, 11, -4.6, {"model": "zaba", "skupina": "z", "id": "mel", "tony": [[0, 1, 2], [0, 2, 1, 3], [0, 2, 3, 1, 0, 3]]}); for i in Hra.diff(3, 4, 4): dej(Zvonek, 9.6 + i * 1.7, -2.4, {"ton": i, "skupina": "z", "model": "zvonek"})
	_keep_r.append([Vector2(19.4, -4), 3.2]); _keep_r.append([Vector2(22.6, -4), 3.2]); lt = dej(Loutka, 21, -4, {"id": "dl", "zona": [8, -2, 26, 6], "jeviste": [17.4, -5.7, 24.4, -2.5], "start": [18.2, -4.0], "hvezda": [23.7, -4.0], "zrcadlo": Game.diff == 2, "ploty": [[20.0, -5.7, 20.35, -2.5]] if Game.diff < 2 else [[19.6, -5.7, 19.95, -2.5], [22.2, -5.7, 22.5, -2.5]], "kaluze": [[21.6, -5.7, 22.4, -4.3]] if Game.diff == 0 else [[21.5, -5.7, 22.3, -2.5]] if Game.diff == 1 else [[20.6, -5.7, 21.4, -2.5]]})
	ko = dej(Nosit, 15.5, 7.2, {"model": "koruna"}); so = dej(Sokl, 22, 3.8, {"chce": "koruna", "id": "ko"}); dej(Brana, 26.6, .5, {"kdyz": "mel&dl&ko"})
	dej(Kalisek, 29.6, -2.8, {"barva": "r"}); dej(Kalisek, 31.4, -2.8, {"barva": "y"}); dej(Kalisek, 33, -2.8, {"barva": "b"}); dej(Nacrt, 33.6, .5, {"barva": "y", "delka": 6.8, "id": "p1"})
	dvere_spolu(43.5, .5); dej(Kasna, 42.0, -2.0, {"dosah": 3.6}); tr = dej(Truhla, 30.8, 3.2, {"obsah": "pismeno", "cislo": 2})
	nepritel("kanka", 13, 2); nepritel("letavka", 18, 1); nepritel("kalamarnik", 17, 4, {"od": 1}); nepritel("kanka", 10, 4, {"od": 1}); nepritel("letavka", 31, 1, {"od": 1}); nepritel("kanka", 42, 1.4); nepritel("pichlous", 44, 2, {"od": 1, "trasa": [[41, 2], [45, 2]]})
	rada_kapek(0, .5, 7, .5, 4); rada_kapek(10, .5, 24, .5, 6); rada_kapek(35, .5, 39, .5, 3); rada_kapek(41, .5, 45, .5, 3)
	dej(Pismeno, 14.6, 6.6, {"cislo": 0}); dej(Pismeno, 24.8, 5.0, {"cislo": 1}); for a in 3: dej(Srdicko, 58 + cos(a * TAU / 3 + 1.0) * 8.6, .5 + sin(a * TAU / 3 + 1.0) * 8.6)
	for q in [["r", 0.0], ["b", 1.0], ["y", 2.0], ["r", 3.0], ["b", 4.0], ["y", 5.0]]: var a: float = q[1] * TAU / 6 + PI / 6; dej(Kalisek, 58 + cos(a) * 7.0, .5 + sin(a) * 7.0, {"barva": q[0]})
	boss_ = BossKankal.new(); boss_.L = self; boss_.p = {"r": 9.8, "stred": [58, .5], "hudba": "kankal", "nitky": false}; boss_.position = Vector3(60, 0, .5); enemies.append(boss_); dej(Cil, 60, 4.6, {"kdyz": "konec"}); kon = dej(Konec, 63.4, -5.4, {"stred": [58, .5], "r": 9.6}); dej(Stranka, 41, 3.0); dej(Napoveda, 41.4, .5, {"veta": "s53_13"})
	# hravé slovo: nic neřeší, ale každé písmeno s ním udělá něco jiného
	dej(Slovo, 3.2, -2.4, {"slovo": "KONEC", "cil": "KONEC", "id": "hrave", "pis": [0, 2.3, 0], "tajne": {"V": ["KONEV", Taj.konev.bind(self, 4.0, .2)]}}); dej(Nosit, 5.6, 1.9, {"model": "pismeno_V", "odstin": "ff7a4d"}); dej(Napoveda, 3.2, -1.0, {"veta": "hrave_1", "nez": "_hrave", "r": 2.6})
## Vyhlídka na začátku a po závěru: stůl, u kterého se kniha píše. Trůn stojí uprostřed moře inkoustu.
func _stul() -> void:
	for q in [[25.4, 7.6, 1.1], [39.8, 5.4, 1.1], [38.5, -10.5, 1.3], [47.2, 4.6, 1.0], [-6.5, -5.5, 1.3]]: Zar.lodka(self, q[0], q[1], Psaci.MORE, q[2], q[0])
	styl.mlha = Color(.055, .03, .12); styl.mlha_y = -6.2; ps = Psaci.new(self); ps.hladina(Rect2(-90, -130, 270, 220)); ps.vyjev(.5, 0, 1.0, 32.0)
	vyhled(1.5, .5, 5.5, {"sklon": 3.0, "zdvih": 4.4, "hory": 0, "volno": 36.0}); ter.vyhledy.append([Vector2(58, .5), 30.0, 0.0])
var ps: Psaci
func began() -> void: Zar.nalad(self, 0, {"mlhy": Color(.10, .05, .20), "nahore": Color(.03, .02, .12), "dole": Color(.36, .16, .36), "mrak": Color(.22, .10, .28), "druh": 4.0})
func _process(dt: float) -> void:
	super(dt)
	if not _lou and player and hraci.any(func(h): return h.global_position.x > 46.4) and not talking: _lou = true; _loutky()
	if boss_ == null or not is_instance_valid(boss_): return
	if not boss_.active and not boss_.dead and get_flag("lou") and not _chyt and player and u(Vector3(58, 0, .5), 8.2) and not talking: _chyt = true; _chyceny()
	if boss_.dead and get_flag("boss") and not _konec: _konec = true; _vybarvi()
## Zvrat: Vypravěč pověsí na nitky i hrdinu. Ovladač neposlouchá, postava jde sama. Škubáním se nitky napínají, přestřihne je ale Kaňkal, stejně jako na úplném začátku.
var _lou := false
var _chyt := false
## Kaňkal pomohl dětem z nitek, a tak na nich teď visí sám. Souboj je jeho vysvobozování: každý zásah jednu nitku přestřihne.
func _chyceny() -> void:
	var k: Rig = boss_.rig; herci["kankal"] = k; scena(boss_.global_position + Vector3.UP * .8); zoom = 23.0; await rekni("bo_1"); boss_.privaz(); Zvuk.play("nitka", .5); cam.shake = .4
	var y := k.position.y; var tw := create_tween(); tw.tween_property(k, "position:y", y + 1.1, dl(.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(k, "position:y", y, dl(.45)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); await tw.finished; await rekni("s53_1"); konec_sceny(); herci.erase("kankal"); boss_.begin()
func _loutky() -> void:
	scena(Vector3(47.6, 1, .5)); zoom = 23.0; Zvuk.music("ticho"); await rekni("lo_1"); var n := []; Zvuk.play("nitka", .5); cam.shake = .4
	for h in hraci: n.append(Nitky.na(self, h.rig, 3, 15.0, 1.1)); h.rig.set_meta("nitky", true); h.rig.squash(.35)
	await cekej(.6); hud.speak("lo_2", Zvuk.say("lo_2") if not rychle() else 0.0, false)
	for k in 3:
		for h in hraci: var a: Vector3 = h.global_position; var tw := create_tween(); tw.tween_method(func(q: float): h.global_position = Vector3(a.x + .55 * q, a.y + sin(q * PI) * .22, a.z), 0.0, 1.0, dl(.5))
		Zvuk.play("krok_kamen"); await cekej(.85)
	await cekej(1.6); await rekni("lo_3"); await Pribeh.skubej(self, Hra.diff(6, 8, 10), 9.0)
	var x := player.global_position; for h in hraci: if h.global_position.x > x.x: x = h.global_position
	var k := objev("kankal", x.x + 1.3, x.z + .9, VOID, "kankal"); k.play("mavnuti", .5); await rekni("lo_4"); await hud.skrtni()
	for i in hraci.size(): n[i].strihni(9); hraci[i].rig.set_meta("nitky", false); hraci[i].rig.squash(-.4)
	await cekej(.6); await rekni("lo_5"); await rekni("lo_6"); await dojdi(k, x.x + 3.4, .5, .5, 1.0); zmiz(k); herci.erase("kankal"); for q in n: q.queue_free()
	await rekni("lo_7"); konec_sceny(); Zvuk.music("zamek"); set_flag("lou", true)
## Vybarvený Kaňkal prozradí, kdo je, a vypravěč se ukáže: je to slovo KONEC.
func _vybarvi() -> void:
	boss_._sh.visible = false; if is_instance_valid(boss_._ic): boss_._ic.visible = false
	var k := boss_.rig; herci["kankal"] = k; scena(boss_.global_position + Vector3.UP * .6); zoom = 23.0; await cekej(.4); await rekni("kankal_1"); boss_.colorize(); k = boss_.rig; herci["kankal"] = k; k.pose = "stoj"; malba.splash(boss_.global_position, 60.0, 20.0); Zvuk.play("rozliti"); await cekej(1.0); await rekni("kankal_2"); await rekni("kankal_3"); cam.focus = Vector3(58, 1, .5); zoom = 0.0; await rekni("s53_3")
	Zvuk.music("ticho"); create_tween().tween_property(_slunce, "light_energy", .5, dl(2.0)); create_tween().tween_property(_env.environment, "ambient_light_energy", .45, dl(2.0)); await rekni("s53_4"); cam.focus = Vector3(60.6, 1.5, -2.6); zoom = 34.0; await kon.vstan(); await rekni("s53_5"); var n := Nitky.na(self, k, 3, 15.0, 1.2); k.set_meta("nitky", true); k.pose = "nitky"; Zvuk.play("nitka", .6); await cekej(.5)
	var tw := create_tween(); tw.tween_property(k, "global_position", Vector3(68.4, 2.2, -1.0), dl(1.2)).set_trans(Tween.TRANS_BACK); await tw.finished; konec_sceny(); set_meta("ka_nit", n); kon.zacni(); jiskra_say("s53_6"); rada("s53_6", "ruce"); for h in hraci: h.hearts = h.max_hearts
	hud.refresh(); await _az("ruce"); await cekej(1.0); await _pismena()
func _az(f: String) -> void: while not get_flag(f): await get_tree().physics_frame
## Vysvobozené postavy: kdo řekl svůj střípek, ten přijde pomoct.
const VOLNI := {"u22": "mysak", "u13": "jezibaba", "u11": "zajic", "u21": "zaba", "u31": "permonik", "u41": "snehulak", "u42": "jezek", "u43": "princezna", "u23": "brcal", "u33": "rak"}
var pra := []
func _volni() -> void:
	var i := 0; cam.focus = Vector3(52.6, .8, -3.4); zoom = 26.0
	for u in VOLNI:
		if not Game.save.stripky.has(u) and not Game.args.has("uroven"): continue
		var a := PI + .15 + i * .23; var r := objev(VOLNI[u], 58 + cos(a) * 8.6, .5 + sin(a) * 8.6, VOID, VOLNI[u] if VOLNI[u] in ["mysak", "jezibaba"] else ""); r.rotation.y = PI * .5; r.pose = "jasa"; pra.append(r); i += 1; await cekej(.18)
	if i > 0: await rekni("volni_1"); await rekni("volni_2")
	herci.erase("mysak"); herci.erase("jezibaba")
	for r in pra: r.pose = "stoj"
## Kamarádi přinesou N a E.
func _pismena() -> void:
	scena(Vector3(61.6, 2, -3.4)); zoom = 33.0; await rekni("s53_7"); await _volni(); cam.focus = Vector3(51.0, .5, 6.4); zoom = 24.0; var j := jini(); var r := []
	for i in 2:
		var g := objev(j[i], 50.6 + i * 1.6, 4.4 + i * 1.6, VOID, j[i]); g.rotation.y = .6; r.append(g); await cekej(.3); await rekni("d3_" + j[i]); g.play("hod", .5); pis.append(pridej(Nosit, 53.6 + i * 2.0, 4.6 + i * 1.0, {"model": "pismeno_" + ["N", "E"][i], "odstin": "ff7a4d", "svetlo": true})); burst(pis[-1].global_position + Vector3.UP * .5, Color(1, .8, .4), 16, "hvezda"); Zvuk.play("hod")
	cam.focus = Vector3(58, 1, -2.0); zoom = 33.0; for i in 2: sok.append(pridej(Sokl, 54.6 + i * 1.7, -2.2 - i * 1.7, {"chce": "pismeno_" + ["N", "E"][i], "id": "ne%d" % i}))
	await rekni("s53_8"); konec_sceny(); jiskra_say("s53_12"); rada("s53_12", "ne0&ne1"); await _az("ne0"); await _az("ne1"); await _nekonec(r)
func _nekonec(r: Array) -> void:
	scena(Vector3(61.4, 2.0, -3.0)); zoom = 40.0; await cekej(.5); for q in sok + pis: q.visible = false
	await kon.nekonec(); Zvuk.music("zaver"); malba.splash(Vector3(58, 0, 0), 80.0, 26.0); create_tween().tween_property(_slunce, "light_energy", 2.6, dl(2.5)); create_tween().tween_property(_slunce, "light_color", Color(1, .84, .66), dl(2.5)); create_tween().tween_property(_env.environment, "ambient_light_energy", 1.0, dl(2.5)); await rekni("s53_9"); await rekni("s53_10")
	# druhý zvrat: Jiskra je začátek, protějšek slova konec
	cam.focus = jiskra.global_position; zoom = 11.0; create_tween().tween_property(jiskra, "scale", Vector3.ONE * 1.7, dl(1.2)).set_trans(Tween.TRANS_BACK); Zvuk.play("promena"); burst(jiskra.global_position, Color(1, .9, .5), 40, "hvezda"); await rekni("ji_1"); await rekni("ji_2"); cam.focus = Vector3(61.4, 2.0, -3.0); zoom = 36.0; await rekni("ji_3"); await rekni("ji_4"); await rekni("ji_5"); await rekni("ji_6")
	var k: Rig = herci.get("kankal"); var n: Nitky = get_meta("ka_nit"); if is_instance_valid(n): n.strihni(9)
	if is_instance_valid(k): k.set_meta("nitky", false); await dojdi(k, 62.4, 2.0, .7, .6); cam.focus = Vector3(60, 1.5, 0); zoom = 27.0; await rekni("kankal_4"); await stripek("u53", k); k.pose = "jasa"; await _posledni_stranka()
	for g in r + pra: if is_instance_valid(g): g.pose = "jasa"
	for i in 3: fountain(Vector3(56 + i * 3, 1.5, 1)); await cekej(.3)
	_usvit(); _velryba(); set_flag("konec", true); konec_sceny(); get_tree().create_timer(22.0, false).timeout.connect(func(): if not finished: finish())      # k cíli se dá dojít, ale není to nutné
## V knize zbyla prázdná stránka. Co na ní bude, vymyslí děti.
func _posledni_stranka() -> void:
	await rekni("stranka_1"); if not await hud.volna_stranka(): return
	hud.karta("vlastni"); await rekni("stranka_2"); hud.karta(""); await cekej(.3)
## Velryba na nikoho nezapomněla: přepluje za trůnem a skočí si.
func _velryba() -> void:
	if not Game.save.stripky.has("u42") and not Game.args.has("uroven"): return
	await get_tree().create_timer(dl(3.5), false).timeout; var v := Mats.model("velryba", true); add_child(v); v.scale = Vector3.ONE * 1.3; var a := Vector3(70, -9, -20); var b := Vector3(50, -9, -24); v.rotation.y = PI
	for i in 2:
		if i > 0: await get_tree().create_timer(dl(5.0), false).timeout
		Zvuk.play("rozliti", .6, -6); var t := v.create_tween(); t.tween_method(func(k: float): var q := a.lerp(b, k); q.y += sin(k * PI) * 12.0; v.global_position = q; v.rotation = Vector3(0, PI, lerpf(.8, -.8, k)), 0.0, 1.0, dl(2.6)); await t.finished; burst(b + Vector3.UP * 4.0, Color(.8, .95, 1), 24)
	v.queue_free()
## Po závěru kamera klesne: NEKONEC proti rozsvícenému stolu, inkoust se rozpíjí do barev.
func _usvit() -> void:
	ps.zaver(58, .5); var v := {"x": 58.0, "y": 0.0, "z": .5, "hory": 0}; add_child(Obzor.new(self, v)); cam.vyhledy.append([Vector3(58, 0, .5), 15.0, 3.0, 40.0, 4.8])
	for i in 2: Zar.nalad(self, i, {"mlhy": Color(.62, .34, .50), "nahore": Color(.16, .14, .46), "dole": Color(1.0, .62, .44), "mrak": Color(1.0, .66, .56), "druh": 1.0}, 0.0 if i else .01)
func solve(b: Bot) -> void:
	await b.go(-28.2, -1.2); await b.use(-27.2, -1.6); await b.go(-26.6, .5); await b.go(-16.4, .5); await b.use(-15.4, -.4); await b.go(-14.4, .5); await b.go(-3, .5)
	await b.go(9.4, -1); await b.melody(ml); await b.go(22.0 if Game.diff == 2 else 10.6, .9); await lt.resit(b)
	await b.flag("dl"); await b.go(17, 1); await b.go(15.5, 3); await b.carry(ko, [[15.5, 4], [19, 3]], so, -1.1, 0.0); await b.flag("ko"); await b.go(20.8, 2.2); await b.go(24.4, 2.4); await b.go(24.8, 4.8); await b.go(25, .5); await b.wait(1); await b.go(30.8, .5); await b.at(tr, 0, -1.2); await b.go(31.4, 0); await b.brush(31.4, -2.8); await b.go(32.2, .5); await b.brush(33.6, .5); await b.flag("p1"); await b.wait(1)
	await b.go(41.6, .5); await b.dvere(43.5, .5); await b.go(45.6, .5); await b.go(47, .5); await b.wait(.3); await b.until(func(): return get_flag("lou") and not talking, 60.0); await b.go(50.6, .5); await b.boss(boss_, 300.0); await b.until(func(): return kon.bezi, 60.0, "začátek finále"); await b.ruce(kon); await b.until(func(): return sok.size() == 2 and not talking, 60.0, "písmena"); await b.carry(pis[0], [[53, 2.0]], sok[0], -.4, 1.1); await b.carry(pis[1], [[55.4, 1.6]], sok[1], -.4, 1.1); await b.flag("konec", 60); await b.until(func(): return not talking, 30.0); await b.go(58, 2, 1.0); await b.go(59, 4.6, .8)
## Zkouška závěru: přeskočí souboj a sama položí obě písmena.
func zk_konec() -> void:
	boss_._sh.visible = false; boss_.colorize(); herci["kankal"] = boss_.rig; boss_.rig.global_position = Vector3(68.4, 2.2, -1.0); set_meta("ka_nit", Nitky.na(self, boss_.rig, 3, 15.0, 1.2)); kon.visible = true; kon.enabled = false; cam.odst = 35.0; _pismena(); while sok.size() < 2 or talking: await get_tree().physics_frame
	zk_poloz()
func zk_poloz() -> void: for i in 2: sok[i].place(pis[i])
## Zkouška obrazu: souboj s rukama slova KONEC.
func zk_ruce() -> void: boss_._sh.visible = false; boss_.colorize(); boss_.dead = true; _konec = true; kon.visible = true; kon.zacni()
func zk_lou() -> void: lt._rek = true; lt._rekl = true; lt._q.x = 19.4
