extends Level
## 5-3: hradby, tři pečeti (melodie, dlaždice, tvar), finále s Kaňkalem a jeho vybarvení.
var ml: Vec; var pt: Vec; var ko: Vec; var so: Vec; var boss_: Boss; var tr: Vec; var _konec := false
func build() -> void:
	title = "Inkoustový trůn"
	pole(-4, -3, 12, 6, 0); pole(8, -6, 18, 12, 0); pole(26, -1, 2, 3, 0); pole(28, -4, 6, 8, 0); dira(34, -4, 6, 8); pole(40, -4, 6, 8, 0); pole(46, -1, 2, 3, 0)
	kruh(58, .5, 10.6, 0); pole(14, 6, 3, 2, 0)
	cesta([[-3, .5], [34, .5]], 2); cesta([[40, .5], [58, .5]], 2); for c in ter.cells: if Vector2(c.x + .5 - 58, c.y + .5 - .5).length() < 3.0: ter.cells[c][1] = 1
	start(-1, .5)
	for q in [[1, -5.2], [5, -5.2]]: kulisa("zamek_zed", q[0], q[1], {"plocha": 1.8, "h": .25})
	kulisa("zamek_vez", 12, -10, {"plocha": 2.6, "h": .5}); kulisa("zamek_vez", 22, -10, {"plocha": 2.6, "h": .5}); kulisa("okno_vitraz", 17, -7.4, {"plocha": 1.4, "h": .25}); kulisa("trun", 66.4, .5, {"rot": -90}); kulisa("brk_velky", 60, -13, {"plocha": 2.5, "h": .5}); kulisa("okno_vitraz", 55, -12, {"plocha": 1.6, "h": .25}); kulisa("okno_vitraz", 64.6, -10.4, {"plocha": 1.6, "h": .25}); kulisa("svicen", 9, -5.2); kulisa("svicen", 25, -5.2); kulisa("svicen", 41, -3.4); kulisa("svicen", 45, -3.4); kulisa("svicen", 41, 3.4); kulisa("svicen", 45, 3.4)
	dej(Napoveda, 10, .5, {"veta": "u53_pecete", "nez": "mel&dl&ko"}); dej(Napoveda, 31, .5, {"veta": "u53_most", "nez": "p1"}); dej(Napoveda, 48.4, .5, {"veta": "u53_boss", "vzdy": true, "r": 2.6, "nez": "boss"})
	ml = dej(Melodie, 11, -4.6, {"model": "sova", "skupina": "z", "id": "mel", "tony": [[2, 1, 0], [0, 3, 1, 2], [0, 2, 3, 1, 0, 3]]}); for i in Hra.diff(3, 4, 4): dej(Zvonek, 9.6 + i * 1.7, -2.4, {"ton": i, "skupina": "z", "model": "zvonek"})
	pt = dej(Policko, 19.5, -4.5, {"id": "dl", "jeden_tah": true, "mapa": ["S##", "###"] if Game.diff == 0 else ["S###", "####", "#.##"]})
	ko = dej(Nosit, 15.5, 7.2, {"model": "koruna"}); so = dej(Sokl, 22, 3.8, {"chce": "koruna", "id": "ko"}); dej(Brana, 26.6, .5, {"kdyz": "mel&dl&ko"})
	dej(Kalisek, 29.6, -2.8, {"barva": "r"}); dej(Kalisek, 31.4, -2.8, {"barva": "y"}); dej(Kalisek, 33, -2.8, {"barva": "b"}); dej(Vedro, 29.6, 3.0); dej(Nacrt, 33.6, .5, {"barva": "y", "delka": 6.8, "id": "p1"})
	dej(Kasna, 43, -2.0, {"dosah": 3.6}); tr = dej(Truhla, 30.8, 3.2, {"obsah": "pismeno", "cislo": 2})
	nepritel("kanka", 13, 2); nepritel("letavka", 18, 1); nepritel("kalamarnik", 17, 4, {"od": 1}); nepritel("kanka", 20, 2, {"od": 1}); nepritel("tlustokanka", 23, 0, {"od": 2}); nepritel("letavka", 31, 1, {"od": 1}); nepritel("kanka", 42, 1.4); nepritel("pichlous", 44, 2, {"od": 1, "trasa": [[41, 2], [45, 2]]})
	rada_kapek(0, .5, 7, .5, 4); rada_kapek(10, .5, 24, .5, 6); rada_kapek(35, .5, 39, .5, 3); rada_kapek(41, .5, 45, .5, 3)
	dej(Pismeno, 14.6, 6.6, {"cislo": 0}); dej(Pismeno, 24.8, 5.0, {"cislo": 1}); for a in 3: dej(Srdicko, 58 + cos(a * TAU / 3 + 1.0) * 8.6, .5 + sin(a * TAU / 3 + 1.0) * 8.6)
	for q in [["r", 0.0], ["b", 1.0], ["y", 2.0], ["r", 3.0], ["b", 4.0], ["y", 5.0]]: var a: float = q[1] * TAU / 6 + PI / 6; dej(Kalisek, 58 + cos(a) * 7.0, .5 + sin(a) * 7.0, {"barva": q[0]})
	dej(Vedro, 49.6, 3.8); boss_ = BossKankal.new(); boss_.L = self; boss_.p = {"r": 9.8, "stred": [58, .5], "hudba": "kankal"}; boss_.position = Vector3(60, 0, .5); enemies.append(boss_); dej(Cil, 63.4, .5, {"kdyz": "konec"})
func _process(dt: float) -> void:
	super(dt)
	if boss_ == null or not is_instance_valid(boss_): return
	if not boss_.active and not boss_.dead and player and player.global_position.distance_to(Vector3(58, 0, .5)) < 8.2: boss_.begin()
	if boss_.dead and get_flag("boss") and not _konec: _konec = true; _vybarvi()
func _vybarvi() -> void:
	player.frozen = true; await get_tree().create_timer(.6).timeout; await talk(["kankal_1", "kankal_2"]); await talk(["jiskra_kankal"]); player.frozen = true; boss_.colorize(); malba.splash(boss_.global_position, 60.0, 20.0); Zvuk.play("rozliti"); Zvuk.music("zaver"); await get_tree().create_timer(1.6).timeout; await talk(["kankal_3", "kankal_4"]); set_flag("konec", true); fountain(Vector3(63.4, 1, .5))
func solve(b: Bot) -> void:
	await b.go(9.4, -1); await b.melody(ml); await b.go(16.6, -.5); await b.go(18.2, -4.4)
	var cs := [[0, 0], [1, 0], [2, 0], [2, 1], [1, 1], [0, 1]] if Game.diff == 0 else [[0, 0], [0, 1], [0, 2]]
	if Game.diff > 0: cs = [[0, 2], [0, 1], [0, 0], [1, 0], [1, 1], [2, 1], [2, 0], [3, 0], [3, 1], [3, 2], [2, 2]]; await b.go(18.2, -2.4)
	for q in cs: await b.go(19.5 + q[0], -4.5 + q[1], .15)
	await b.flag("dl"); await b.go(17, 1); await b.go(15.5, 3); await b.carry(ko, [[15.5, 4], [19, 3]], so, -1.1, 0.0); await b.flag("ko"); await b.go(20.8, 2.2); await b.go(24.4, 2.4); await b.go(24.8, 4.8); await b.go(25, .5); await b.wait(1); await b.go(30.8, .5); await b.at(tr, 0, -1.2); await b.go(31.4, 0); await b.brush(31.4, -2.8); await b.go(32.2, .5); await b.brush(33.6, .5); await b.flag("p1"); await b.wait(1)
	await b.go(41.6, .5); await b.go(45, .5); await b.go(50.6, .5); await b.boss(boss_, 300.0); await b.flag("konec", 60); await b.go(58, .5, 1.0); await b.go(62.2, .5, .8)
