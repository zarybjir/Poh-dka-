extends Level
## První kroky: krátká stránka před lesem. Jedna věc po druhé, každou předvede nakreslená postavička a dál se jde, až si ji dítě samo zkusí.
## Chůze, skok, vyšší skok, plazení, kaňka, barva, paleta, kaňka jako nářadí. Cesta stoupá, na konci je vidět les.
var n1: Vec; var n2: Vec
func lek(k: String, od: float, do_: float, pr: String, p: Dictionary) -> void: p.merge({"id": "l_" + k, "veta": "u01_" + k, "zac": od, "kon": do_, "kdyz": "l_" + pr if pr != "" else ""}); dej(Lekce, od, 0, p)
func vse(f: Callable) -> bool: return hraci.any(f)
## Došli všichni? Koho zrovna nese bublina, na toho se nečeká. Na opozdilce počká lekce nejvýš deset sekund.
var _prvni := {}
func za(x: float) -> bool:
	if not hraci.any(func(h): return h.is_on_floor() and h.global_position.x > x): return false
	if not _prvni.has(x): _prvni[x] = time
	return time - _prvni[x] > 10.0 or hraci.all(func(h): return h.dead or h.global_position.x > x)
func kanky() -> Array: return things.filter(func(q): return q is Kamarad)
func build() -> void:
	title = "První kroky"
	pole(-4, -3, 14, 6, 0); voda(10, -3, 2, 6); pole(12, -3, 6, 6, 0); pole(18, -3, 6, 6, 1); pole(24, -1, 3, 3, 1); pole(27, -3, 9, 6, 1); pole(36, -1, 2, 3, 1)
	pole(38, -3, 9, 6, 1); pole(47, -3, 10, 6, 3.5); pole(57, -3, 12, 6, 6); pole(69, -3, 10, 6, 8)
	cesta([[-3, 0], [36, .5], [47, 0]], 2); cesta([[47, 0], [57, 0]], 2); cesta([[57, 0], [69, 0]], 2); cesta([[69, 0], [78, 0]], 2)
	start(-1, 0); vyhled(73, 0, 4.0, {"klin": 30}); obr("brk_velky", 73, 0, -3.2, 24.0, -3.4, 4.9, 25)
	kulisa("chalupa", 1, -7.5, {"plocha": 4, "h": 0.5, "rot": 0}); kulisa("plot", 5.5, -2.6); kulisa("plot", 7.5, -2.6); kulisa("lampa", 14, -2.4); kulisa("lavicka", 30, -2.4); kulisa("studna", 42, -7, {"plocha": 2.5, "h": 1.0}); kulisa("domek_houba", 63, -7.5, {"plocha": 3.5, "h": 6.0, "rot": -10}); kulisa("cedule", 76.6, -2.2, {"rot": -45})
	rada_kapek(2, 0, 8, 0, 4); rada_kapek(10, 0, 12, 0, 3, 1.3); rada_kapek(14, 1, 17, 1, 3); rada_kapek(19, 0, 22, 0, 3); kap([[43.6, 0, 3], [43.6, 0, 4], [45, 0, 5]]); rada_kapek(70, 0, 75, 0, 4)
	dej(Tunel, 25.5, .5, {"delka": 2.6, "sirka": 3.0}); nepritel("kanka", 32, 0, {"id": "k1"}); dej(Brana, 36.5, .5, {"kdyz": "l_kanka"}); dej(Kasna, 29, 2.2, {})
	dej(Kalisek, 40, -1.9, {"barva": "r"}); n1 = dej(Nacrt, 44, 0, {"barva": "r", "id": "n1", "v": 12.2, "ukaz": true})
	dej(Kalisek, 48.6, -1.9, {"barva": "b"}); dej(Kalisek, 50.8, -1.9, {"barva": "y"}); n2 = dej(Nacrt, 52.4, 0, {"barva": "g", "id": "n2", "h": 2.5, "smer": [1, 0], "ukaz": true});
	dej(Kalisek, 59, -1.9, {"barva": "r"}); dej(Kankoviste, 64.4, -1.9); dej(Kasna, 58.4, 2.2, {}); dej(Cil, 77, 0)
	lek("chuze", -9, 9, "", {"akce": ["chuze"], "tx": "jít", "je": func(): return za(4.5), "kroky": [["jdi", .6, -1.6], ["jdi", 6.5, -1.6]]})
	lek("skok", 5, 12, "chuze", {"akce": ["skok"], "tx": "skočit", "je": func(): return za(12), "kroky": [["jdi", 7.4, -1.6], ["jdi", 9.4, -1.6], ["skok", 12.8, -1.6, 1.2], ["jdi", 14, -1.6]]})
	lek("vys", 12, 18, "skok", {"akce": ["skok"], "tx": "držet a skočit výš", "je": func(): return za(18.1), "kroky": [["jdi", 14.6, -1.6], ["jdi", 16.8, -1.6], ["skok", 18.9, -1.6, 1.3], ["jdi", 20, -1.6]]})
	lek("drep", 19, 27, "vys", {"akce": ["drep"], "tx": "držet a plazit se", "je": func(): return za(27), "kroky": [["jdi", 21.4, -.6], ["jdi", 23.4, .1], ["drep"], ["drepjdi", 27.6, .1], ["vstan"], ["jdi", 28.4, -.4]]})
	lek("kanka", 27, 36, "drep", {"akce": ["stetec"], "tx": "mávnout štětcem", "je": func(): return not enemies.any(func(e): return is_instance_valid(e) and not e.dead and e.global_position.x < 38), "kroky": [["jdi", 28.6, -1.8], ["jdi", 30.2, -1.8], ["mavni"], ["mavni"]]})
	lek("barva", 37, 47, "kanka", {"akce": ["stetec"], "tx": "namočit štětec", "je": func(): return get_flag("n1") or vse(func(h): return h.ma("r")), "kroky": [["jdi", 38.4, -.6], ["jdi", 39.6, -.9], ["mavni"], ["cekej", .4]]})
	lek("houba", 37, 47, "barva", {"akce": ["stetec"], "tx": "vybarvit", "je": func(): return get_flag("n1"), "kroky": [["jdi", 40.6, -.4], ["jdi", 42.7, -.2], ["mavni"], ["cekej", .4]]})
	lek("houba2", 37, 47, "houba", {"akce": ["skok"], "tx": "skočit na houbu", "je": func(): return za(47), "kroky": [["jdi", 41.4, -.2], ["jdi", 42.4, -.1], ["skok", 44, 0, 1.3], ["skok", 48.4, 0, 2.4]]})
	lek("paleta", 47, 57, "houba2", {"spolu": "u01_spolu", "akce": ["stetec"], "tx": "nabrat modrou a žlutou", "akce_spolu": ["stetec", "pouzit"], "je": func(): return get_flag("n2") or vse(func(h): return h.ma("g")), "kroky": [["jdi", 47.8, -.4], ["jdi", 48.4, -.9], ["mavni"], ["jdi", 50.6, -.9], ["mavni"], ["cekej", .4]]})
	lek("paleta2", 47, 57, "paleta", {"akce": ["paleta"], "tx": "otevřít paletu", "je": func(): return get_flag("n2") or vse(func(h): return h.color == "g"), "kroky": [["jdi", 49.4, 1.2], ["ukaz", "paleta", 1.6], ["cekej", .3]]})
	lek("schody", 47, 57, "paleta2", {"akce": ["stetec"], "tx": "vybarvit", "je": func(): return get_flag("n2"), "kroky": [["jdi", 49.6, .2], ["jdi", 51.2, .1], ["mavni"], ["cekej", .4]]})
	lek("obarvi", 57, 69, "schody", {"akce": ["stetec"], "tx": "obarvit kaňku", "je": func(): return za(69) or not kanky().is_empty(), "kroky": [["jdi", 57.8, -.6], ["jdi", 58.8, -.9], ["mavni"], ["jdi", 61, .4], ["mavni"], ["cekej", .3]]})
	lek("vezmi", 57, 69, "obarvi", {"akce": ["pouzit"], "tx": "vzít do náruče", "je": func(): return za(69) or vse(func(h): return h.held is Kamarad), "kroky": [["jdi", 62, 1.4], ["jdi", 63.4, 1.4], ["vezmi"], ["cekej", .5]]})
	lek("postav", 57, 69, "vezmi", {"akce": ["pouzit"], "tx": "postavit u skály", "je": func(): return za(69) or kanky().any(func(k): return not k.nese and k.global_position.x > 65.4), "kroky": [["jdi", 63, 1.4], ["vezmi"], ["jdi", 66.8, 1.4], ["poloz"], ["cekej", .5]]})
	lek("vyskoc", 57, 69, "postav", {"akce": ["skok"], "tx": "skočit na kaňku", "je": func(): return za(69), "kroky": [["jdi", 65, 1.4], ["skok", 67.4, 1.4, 1.3], ["skok", 70.6, 1.4, 2.2]]})
	lek("rada", 69, 79, "vyskoc", {"akce": ["napoveda"], "tx": "nápověda", "je": func(): return za(74.5)})
	for k in ["kan_poloz", "paleta_2", "paleta_spolu"]: set_flag("_r_" + k, true)      # tyhle rady tu řeknou lekce
func prvne() -> bool: return Barvicka.kolik() == 0 and not Game.save.hotovo.has("u13") and not Game.save.skola
func began() -> void: if prvne(): Pribeh.zacatek(self)
func kroky() -> Array: return []
## Nápověda zopakuje právě probíranou lekci.
func ask_hint() -> void: for q in things: if q is Lekce and q.bezi: q.rekni(); return
func finish() -> void:
	if finished: return
	if not talking: jiskra_say("u01_konec")
	finished = true; Game.save.skola = true; Game.store(); mraz(true); for h in hraci: h.velocity = Vector3.ZERO; h.rig.pose = "jasa"
	malba.splash(player.global_position, 90.0, 40.0); fountain(player.global_position + Vector3.UP * 2); Zvuk.play("vyreseno")
	if Game.test: return
	await get_tree().create_timer(3.2, false).timeout; Main.I.play("u10")
func solve(b: Bot) -> void:
	await b.until(func(): return not talking and time > .5, 90.0, "úvod"); await b.go(9.4, 0); await b.flag("l_chuze", 20.0); await b.jump(12.8, 0); await b.go(16.9, 0); await b.flag("l_skok", 20.0); await b.jump(19, 0); await b.go(23, .5); await b.flag("l_vys", 20.0);
	await b.crouch(true); await b.go(27.8, .5, .25, 20); await b.crouch(false); await b.go(32, 0); await b.flag("l_drep", 25.0); await b.flag("l_kanka", 25.0); await b.go(35, .5); await b.go(39, .4)
	await b.namichej("r"); await b.flag("l_barva"); await b.brush(44, 0); await b.flag("l_houba"); await b.bounce(44, 0, 48.4, 0); await b.go(51.8, 1.6); await b.flag("l_houba2", 25.0); await b.namichej("g"); await b.flag("l_paleta2"); await b.go(51.0, .2); await b.brush(52.4, 0); await b.flag("l_schody"); await b.wait(1.2); await b.climb(n2, 58, 0)
	await b.go(59, -.8); await b.brush(59, -1.9); await b.wait(.3); player.set_color("r")
	for i in 6:
		if not kanky().is_empty() or b.fail != "": break
		var e := nearest_enemy(player.global_position, 12.0); if e == null: await b.wait(1.5); continue
		player.zas = {"r": 3}; player.set_color("r"); await b.go(e.global_position.x - .8, e.global_position.z, .5, 3.0); if is_instance_valid(e): await b.brush(e.global_position.x, e.global_position.z)
		await b.wait(.6)
	await b.flag("l_obarvi"); if kanky().is_empty(): return
	var k: Kamarad = kanky()[0]; await b.wait(.6); for i in 5: if not k.nese: await b.go(k.global_position.x, k.global_position.z + .95, .3, 4.0); await b.use(k.global_position.x, k.global_position.z)
	if not k.nese: b.bad("nezvedl kaňku %s na %s" % [k.c, k.global_position])
	await b.flag("l_vezmi"); await b.go(66.4, 0); await b.face(70, 0); await b.tap("pouzit"); await b.flag("l_postav"); await b.wait(.5)
	await b.bounce(k.global_position.x, k.global_position.z, 70.6, 0); await b.go(74, 0); await b.flag("l_vyskoc", 25.0); await b.go(75, 0); await b.go(76.6, 0, .8)
## Zkouška vzhledu: --volej=zk_lekce --lekce=drep začne rovnou touto lekcí.
func zk_lekce() -> void:
	talking = false; malba.splash(player.global_position, 14.0, 60.0)
	for q in things:
		if not q is Lekce: continue
		if q.id == "l_" + str(Game.args.lekce): break
		q.hotovo = true; set_flag(q.id, true)
## Obrázky do přehledu Jak se hraje: --volej=zk_nav --lekce=skok|drep|stetec|barva|paleta|nese|rada
func zk_nav() -> void:
	talking = false; finished = true; malba.splash(player.global_position, 40.0, 90.0); mraz(true); var g := player.rig; g.rotation.y = 1.5; g.speed = 0.0
	match Game.args.lekce:
		"skok": player.global_position = Vector3(11, 1.25, 0); g.pose = "skok"
		"drep": player.global_position.x = 23.6; g.pose = "drep"
		"stetec": player.global_position = Vector3(30.7, 1, 0); g.play("mavnuti", 2.5)
		"barva": n1.live(true, "r"); g.play("mavnuti", 2.5)
		"paleta": player.zas = {"b": 3, "y": 3}; player.set_color("b"); mraz(false); player.frozen = false; finished = false; player.pal = .3; player._pal_o = true
		"nese": var k := Kamarad.novy(self, "kanka", "r", player.global_position + Vector3(1, 0, 0), player); k.set_process(false); k.set_physics_process(false); k.enabled = false; things.erase(k); k.rig.scale = Vector3.ONE; k.global_position = player.global_position + Vector3.UP * 1.12; g.pose = "nese"
func zk_pauza() -> void: talking = false; hud.pause()
func zk_navod() -> void: zk_pauza(); hud._swap(Navod.new(hud._pause_menu)); Ui.focus_first(hud.root)
