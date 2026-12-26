class_name Ladeni
## Automatické běhy: --uroven=u11 --snimek=x.png [--x= --z= --cas= --barva=1 --odstup=] | --bot=u11 [--obtiznost=2] [--snimky=slozka] | --obrazovka=titul|kniha --snimek=
static func run(m: Main) -> void:
	if Game.args.has("bot"): seed(hash(Game.args.bot) + int(Game.args.get("seed", "0")))
	var id: String = Game.args.get("uroven", Game.args.get("bot", "u11")); var l := Main.make(id); var t0 := Time.get_ticks_msec(); l.prepare(); print("příprava ms ", Time.get_ticks_msec() - t0); m.swap(l); await m.get_tree().process_frame
	if Game.args.has("bot"): await _bot(m, l); return
	Game.test = not Game.args.has("sceny")
	if Game.args.has("barva"): l.malba.splash(l.start_p, 500, 9999.0, 400.0)
	if Game.args.has("karta"): Game.args.sceny = ""; l.hud.karta(Game.args.karta); l.hud.speak("st_" + Game.args.karta, 9.0, false)
	if Game.args.has("paleta"): for q: String in Game.args.paleta: l.player.zas[q] = 3 if q != "g" else 1; l.player.set_color(q)
	if Game.args.has("kolo"): m.get_tree().create_timer(1.0).timeout.connect(func(): l.player.set_physics_process(false); l.player.pal = .5)
	if Game.args.has("bez_hud"): l.hud.root.visible = false
	if Game.args.has("odstup"): l.cam.dist = float(Game.args.odstup); l.cam.odst = l.cam.dist
	for k: String in Game.args.get("priznaky", "").split(",", false):
		if k == "noc": l.noc(true)
		else: l.set_flag(k, true)
	var n := 0
	for s: String in Game.args.get("mista", "%s:%s" % [Game.args.get("x", str(l.start_p.x)), Game.args.get("z", str(l.start_p.z))]).split(","):
		var q := s.split(":"); var x := float(q[0]); var z := float(q[1]); l.player.global_position = Vector3(x, float(q[2]) if q.size() > 2 else maxf(l.floor_at(x, z), -3.0), z); l.player.inv = 99; l.player.frozen = true; l.player.set_physics_process(false); l.player.rig.visible = true; l.cam.jump_to(l.player.global_position); l.cam.target = l.player.global_position
		if Game.args.has("vez") and l.hraci.size() > 1: l.hraci[1].global_position = l.player.global_position; l.player.vezmi(l.hraci[1])
		if Game.args.has("bez_nepratel"): for en in l.enemies: en.queue_free()
		if Game.args.has("bez"): for qq in l.ter.get_children(): if (Game.args.bez == "porost") == (qq is MultiMeshInstance3D) and qq is GeometryInstance3D: qq.visible = false
		if Game.args.has("hadanka"): Game.test = false; l.hud.ask(Game.args.hadanka, Hadanky.H[Game.args.hadanka], 1.0)
		if Game.args.has("lampa") and not l.lamps.is_empty(): l.lamps[0].global_position = l.player.global_position + Vector3(.5, .4, 0)
		for i in 3: await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false; await m.get_tree().create_timer(float(Game.args.get("cas", ".7"))).timeout; RenderingServer.render_loop_enabled = true; for i in 3: await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(Game.args.snimek.replace(".png", "_%d.png" % n if n > 0 else ".png")); var zm := Time.get_ticks_msec(); for i in 6: await RenderingServer.frame_post_draw
		print("KRESLENI ", (Time.get_ticks_msec() - zm) / 6, " ms, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " volání, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, " tis. trojúhelníků, paměť ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, " MB"); n += 1
	# --chuze=x:z,x:z [--pouzij=x:z] --serie=počet --krok=s : hráč projde body a snímá se to
	if Game.args.has("chuze"):
		RenderingServer.render_loop_enabled = false; l.player.frozen = false; l.player.set_physics_process(true); var b := Bot.new(); b.L = l; l.add_child(b); _projdi(b); Game.args.volej = "began" if Game.args.has("serie") else ""
	# --volej=funkce --serie=počet --krok=s : spustí funkci úrovně a snímá její průběh
	if Game.args.has("volej"):
		var kdo: Object = l.get("boss_") if Game.args.has("boss") else l
		var fc: PackedStringArray = Game.args.volej.split("."); if fc.size() > 1: kdo = l.get(fc[0])
		if not Game.args.has("chuze"): kdo.callv(fc[-1], [null] if fc.size() > 1 else [])
		for i in int(Game.args.get("serie", "8")): RenderingServer.render_loop_enabled = false; await m.get_tree().create_timer(float(Game.args.get("krok", "1.5"))).timeout; RenderingServer.render_loop_enabled = true; await m.get_tree().process_frame; await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_png(Game.args.snimek.replace(".png", "_v%02d.png" % i))
	if Game.args.has("mereni"): print("res://mereni %s objekty=%d volani=%d trojuhelniky=%d" % [l.id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	m.get_tree().quit()
static func _projdi(b: Bot) -> void:
	await b.wait(.2); if Game.args.has("pouzij"): var u: PackedStringArray = Game.args.pouzij.split(":"); await b.use(float(u[0]), float(u[1]))
	for s: String in Game.args.chuze.split(","): var q := s.split(":"); await b.go(float(q[0]), float(q[1]))
static func _bot(m: Main, l: Level) -> void:
	var b := Bot.new(); b.L = l; l.add_child(b); if Game.args.has("snimky"): RenderingServer.render_loop_enabled = false
	await m.get_tree().create_timer(.3).timeout
	if Game.args.has("snimky"): _shots(m, l)
	if Game.args.has("udalosti"): l.priznak.connect(func(k): print("res://ud %.1f %.0f %s" % [l.time, l.player.global_position.x, k]))
	if Game.args.has("jen_boss"):      # zkouška samotného souboje
		var bo: Boss = l.get("boss_"); for h in l.hraci: h.global_position = l.floor_pos(bo.c + Vector3(-3.0, 0, h.por)) + Vector3.UP * .1; h.safe = h.global_position
		for q in ["r", "b", "y"]: l.player.zas[q] = 3
		b.boss(bo)
	else: l.useky.projdi(b)
	var t0 := Time.get_ticks_msec(); var lim := float(Game.args.get("limit", "900"))
	while not l.finished and b.fail == "" and l.time < lim: await m.get_tree().physics_frame
	b.release(); if l.has_node("stin"): print("VYSLEDEK hracu=%d bublin=%d preneseno=%d neseni=%d" % [l.hraci.size(), l.get_node("stin").bubliny, b.preneseno, l.get_node("stin").neseni])
	print("VYSLEDEK %s obtiznost=%d %s cas=%.0f s pady=%d zasahy=%d dobito=%d pismena=%d kapky=%d/%d skutecny=%.0f s %s" % [l.id, Game.diff, "OK" if l.finished else "CHYBA", l.time, l.player.falls, l.player.hits, b.dobito, l.letters.size(), l.drops_n, l.drops_all, (Time.get_ticks_msec() - t0) / 1000.0, b.fail]); m.get_tree().quit(0 if l.finished else 1)
static func _shots(m: Main, l: Level) -> void:
	var i := 0; var od := float(Game.args.get("od", "0")); var do_ := float(Game.args.get("do", "9999"))
	while is_instance_valid(l):
		RenderingServer.render_loop_enabled = false      # kreslí se jen těsně před snímkem
		await m.get_tree().create_timer(float(Game.args.get("krok", "8")) if l.time >= od else .05).timeout
		if not is_instance_valid(l) or l.time < od: continue
		if l.time > do_: m.get_tree().quit(); return
		RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [Game.args.snimky, l.id, i], .85); i += 1
## Zkouška dotyku s vloženými prsty: --mobil --obrazovka=dotyk. Projde výběr postavy, úroveň 1-1 a pauzu.
static func _dotyk(m: Main) -> void:
	var t := m.get_tree(); var kde := {}
	var over := func(co: String, ok: bool): print("res://dot ", "OK     " if ok else "CHYBA  ", co)
	var prst := func(i: int, p: Vector2, dolu: bool, tah := false):
		var w: Vector2 = m.get_viewport().get_screen_transform() * p; var e: InputEvent
		if tah: e = InputEventScreenDrag.new(); e.relative = w - kde.get(i, w)
		else: e = InputEventScreenTouch.new(); e.pressed = dolu
		e.index = i; e.position = w; kde[i] = w; Input.parse_input_event(e)
	var cekej := func(s: float): await t.create_timer(s).timeout
	var klep := func(p: Vector2): prst.call(0, p, true); await cekej.call(.08); prst.call(0, p, false); await cekej.call(.08)
	var tlac := func(n: Node, tx: String): for b: Button in n.find_children("*", "Button", true, false): if b.text.strip_edges() == tx and b.is_visible_in_tree(): await klep.call(b.get_global_rect().get_center()); return true
	var sn := func(co: String): if Game.args.has("snimek"): await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_png(Game.args.snimek.replace(".png", "_%s.png" % co))
	Game.save.vek = {}; var v := Vyber.new(); m.add_child(v); await cekej.call(.6); await sn.call("vyber"); over.call("výběr: hraje se dotykem", v.hr[0].d == "dotyk")
	for q in ["lucinka", "lucinka", "anicka"]: await klep.call((v._kar[q][0] as Control).get_global_rect().get_center())
	over.call("klepnutí vybere postavu", v.hr[0].h == "anicka"); over.call("druhé klepnutí změní obtížnost", v.hr.size() == 1); await tlac.call(v, "Hrát"); await cekej.call(.2); over.call("Hrát potvrdí jednoho hráče s čímkoli", Game.hraci.size() == 1 and Game.hraci[0].d == "vse" and Game.hraci[0].h == "anicka")
	Game.test = true; var l := Main.make("u11"); l.prepare(); m.swap(l); await cekej.call(1.0); while l.talking or not l.ready_: await cekej.call(.2)
	Game.test = false; await cekej.call(.3); print("res://dot okno ", DisplayServer.window_get_size(), " plocha ", m.get_viewport().get_visible_rect().size, " mluví ", l.talking, " pad ", Game.pad); var d: Dotyk = l.hud.find_children("*", "Dotyk", true, false)[0] if l.hud.find_children("*", "Dotyk", true, false).size() > 0 else l.hud.get_children().filter(func(q): return q is Dotyk)[0]
	var h: Hrac = l.player; var s: Vector2 = d._pl.size; var a := h.global_position; var pk := Vector2(s.x * .2, s.y * .6)
	prst.call(0, pk, true); prst.call(0, pk + Vector2(70, -70), true, true); await cekej.call(.5); var b := h.global_position; over.call("páčka vede postavu (%.1f m)" % a.distance_to(b), a.distance_to(b) > .8)
	prst.call(1, d._t.skok[0], true); await cekej.call(.12); over.call("druhým prstem skočí za chůze", h.velocity.y > 1.0 and Vector2(h.velocity.x, h.velocity.z).length() > 1.0); prst.call(1, d._t.skok[0], false); await cekej.call(.9)
	h.global_position = a; h.velocity = Vector3.ZERO; await cekej.call(.4); prst.call(1, d._t.drep[0], true); await cekej.call(.15); over.call("dřep", h.crouch); prst.call(1, d._t.skok[0], true, true); await cekej.call(.1); over.call("přejetím z dřepu na skok se skáče a dřep drží", Dotyk.drzene.skok and Dotyk.drzene.drep); prst.call(1, d._t.skok[0], false); await cekej.call(.05)
	over.call("po puštění nic nezůstalo stisknuté", not Dotyk.drzene.skok and not Dotyk.drzene.drep and not Input.is_action_pressed("skok")); prst.call(0, pk, false); await cekej.call(.5); var c := h.global_position; await cekej.call(.3); over.call("po puštění páčky stojí", c.distance_to(h.global_position) < .05)
	prst.call(0, d._t.pauza[0], true); await cekej.call(.1); prst.call(0, d._t.pauza[0], false); await cekej.call(.4); over.call("pauza", t.paused and l.hud._pause != null); await sn.call("pauza"); await tlac.call(l.hud._pause, "Nastavení"); await cekej.call(.3); await sn.call("nastaveni"); await tlac.call(l.hud._pause, "Hotovo"); await cekej.call(.3); await tlac.call(l.hud._pause, "Ovládání"); await cekej.call(.2); over.call("přehled dotykových tlačítek", l.hud._pod); await sn.call("ovladani"); await tlac.call(l.hud._pause, "Zpět"); await cekej.call(.2); await tlac.call(l.hud._pause, "Pokračovat"); await cekej.call(.3); over.call("klepnutí na Pokračovat", not t.paused)
	for q in ["r", "b", "y"]: h.zas[q] = 3
	if l.ma_paletu(): prst.call(1, d._t.paleta[0], true); await cekej.call(.35); over.call("podržení otevře paletu", h.pal > .12); prst.call(1, d._t.paleta[0], false); await cekej.call(.3)
	else: over.call("bez palety není tlačítko Barvy", not d._ma("paleta"))
	l.scena(); var hot := [false]; var rec := func(): await l.rekni("u11_skok"); hot[0] = true
	rec.call(); await cekej.call(.4); await klep.call(s * Vector2(.3, .4)); await cekej.call(.2); await klep.call(s * Vector2(.3, .4)); await cekej.call(.3); over.call("klepnutí posune rozhovor", hot[0]); l.konec_sceny()
	prst.call(0, pk, true); prst.call(0, pk + Vector2(90, 0), true, true); await cekej.call(.2); l.scena(); await cekej.call(.2); over.call("scéna pustí páčku až s prstem, postava stojí", h.velocity.length() < .3); prst.call(0, pk, false); l.konec_sceny()
	Game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await cekej.call(.5); over.call("gesto Zpět otevře pauzu", t.paused); Game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await cekej.call(.5); over.call("a znovu ji zavře", not t.paused)
	var k := Kniha.new(); k.start_ = "uvod"; m.swap(k); await cekej.call(1.0); var tk := k._tok; await klep.call(s * .5); await cekej.call(.3); over.call("klepnutí obrátí stránku příběhu", k._tok > tk)
	t.quit()
## Zkouška ovladačů s vloženými stisky: --obrazovka=ovladace
static func _ovladace(m: Main) -> void:
	Vstup.zkusebni = ["joy0", "joy1"]; var t := m.get_tree()
	var tl := func(j: int, b: int, n := true): var e := InputEventJoypadButton.new(); e.device = j; e.button_index = b; e.pressed = n; Input.parse_input_event(e); Input.flush_buffered_events()
	var over := func(co: String, ok: bool): print("res://ovl ", "OK     " if ok else "CHYBA  ", co)
	Game.posledni = "joy0"; Game.dej_rozlozeni(0, "x"); Game.dej_rozlozeni(1, "x"); var v := Vyber.new(); m.add_child(v); await t.create_timer(.5).timeout
	over.call("první hráč má ovladač 1", v.hr.size() == 1 and v.hr[0].d == "joy0")
	Game.posledni = "joy1"; tl.call(1, JOY_BUTTON_B); await t.create_timer(.1).timeout
	over.call("druhý se přidal pravým tlačítkem a má Nintendo", v.hr.size() == 2 and v.hr[1].d == "joy1" and Game.rozlozeni(1) == "n" and Game.rozlozeni(0) == "x")
	tl.call(1, JOY_BUTTON_B, false); await t.create_timer(.1).timeout; over.call("po puštění zůstal ve hře", v.hr.size() == 2)
	tl.call(0, JOY_BUTTON_Y); await t.create_timer(.1).timeout; tl.call(0, JOY_BUTTON_Y, false); await t.create_timer(.1).timeout
	over.call("první přepnul rozložení na Nintendo", Game.rozlozeni(0) == "n" and v.hr.size() == 2)
	tl.call(0, JOY_BUTTON_X); await t.create_timer(.1).timeout; tl.call(0, JOY_BUTTON_X, false); await t.create_timer(.1).timeout
	over.call("a zpátky na Xbox", Game.rozlozeni(0) == "x"); var u0: int = v.hr[1].u
	tl.call(1, JOY_BUTTON_DPAD_UP); await t.create_timer(.1).timeout; tl.call(1, JOY_BUTTON_DPAD_UP, false); await t.create_timer(.1).timeout
	over.call("druhý si zvýšil obtížnost jen sobě", v.hr[1].u == u0 + 1 and v.hr[0].u == Game.stupen(v.hr[0].h))
	tl.call(0, JOY_BUTTON_A); await t.create_timer(.2).timeout; tl.call(0, JOY_BUTTON_A, false); over.call("A na prvním ovladači spustí hru dvěma", Game.hraci.size() == 2 and not is_instance_valid(v))
	var a := Vstup.new("joy0"); var b := Vstup.new("joy1"); tl.call(0, JOY_BUTTON_A); tl.call(1, JOY_BUTTON_A); a.tick(); b.tick()
	over.call("dolní tlačítko: Xbox skáče, Nintendo dřepí", a.ted("skok") and not a.ted("drep") and b.ted("drep") and not b.ted("skok")); tl.call(0, JOY_BUTTON_A, false); tl.call(1, JOY_BUTTON_A, false)
	tl.call(1, JOY_BUTTON_Y); a.tick(); b.tick(); over.call("horní tlačítko: Nintendo mávne štětcem", b.ted("stetec") and not b.ted("pouzit")); tl.call(1, JOY_BUTTON_Y, false)
	tl.call(1, JOY_BUTTON_B); over.call("nabídky potvrzuje pravé A z ovladače Nintendo", Input.is_action_pressed("ui_accept") and Input.is_action_pressed("skok") and not Input.is_action_pressed("ui_cancel")); tl.call(1, JOY_BUTTON_B, false)
	tl.call(0, JOY_BUTTON_B); over.call("a na Xboxu totéž tlačítko znamená zpět", Input.is_action_pressed("ui_cancel") and not Input.is_action_pressed("skok")); tl.call(0, JOY_BUTTON_B, false)
	var o := Ovladani.new(func(): pass); m.add_child(o); await t.process_frame; Game.posledni = "joy1"; var d0: String = Game.hraci[0].d; var z: Array = Vstup.zarizeni(); var cil: String = z[(z.find(d0) + 1) % z.size()]; o._dalsi(0)
	over.call("výměna zařízení: %s → %s, nikdo nemá stejné" % [d0, Game.hraci[0].d], Game.hraci[0].d == cil and Game.hraci[0].d != Game.hraci[1].d); t.quit()
## Projde nabídky skutečnými stisky tlačítek ovladače a z každého kroku uloží snímek: --kroky=a,a,dolu,cekej3,...
static func _pruchod(m: Main) -> void:
	m.menu(); var i := 0; var B := {"a": JOY_BUTTON_A, "b": JOY_BUTTON_B, "x": JOY_BUTTON_X, "y": JOY_BUTTON_Y, "dolu": JOY_BUTTON_DPAD_DOWN, "nahoru": JOY_BUTTON_DPAD_UP, "vlevo": JOY_BUTTON_DPAD_LEFT, "vpravo": JOY_BUTTON_DPAD_RIGHT, "start": JOY_BUTTON_START, "lb": JOY_BUTTON_LEFT_SHOULDER}
	await m.get_tree().create_timer(2.5).timeout
	for k: String in Game.args.get("kroky", "").split(","):
		if k.begins_with("cekej"): await m.get_tree().create_timer(float(k.substr(5))).timeout
		elif k.begins_with("foto"): await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_jpg("%s/%02d.jpg" % [Game.args.vystup, i]); i += 1
		elif k == "uroven": while not (m.cur is Level and (m.cur as Level).time > .2): await m.get_tree().process_frame
		elif k.begins_with("vyhraj"): (m.cur as Level).finish()
		elif k.begins_with("hadanka"): (m.cur as Level).hud.ask(k.split(":")[1], Hadanky.H[k.split(":")[1]], 1.0)
		else:
			for on in [true, false]: var e := InputEventJoypadButton.new(); e.device = 1; e.button_index = B[k]; e.pressed = on; e.pressure = 1.0 if on else 0.0; Input.parse_input_event(e); await m.get_tree().create_timer(.12).timeout
			await m.get_tree().create_timer(.25).timeout
		var f := m.get_viewport().gui_get_focus_owner(); print("KROK ", k, "  fokus=", (f as Button).text if f is Button else str(f), "  scena=", m.cur.get_script().get_global_name() if m.cur else "")
	m.get_tree().quit()
## Všechny čepice na všech dětech (kontrola, jestli sedí na vlasech).
static func _cepice() -> Node:
	var o := Node3D.new(); var e := WorldEnvironment.new(); e.environment = Styly.environment(Styly.S.les); o.add_child(e); o.add_child(Styly.sun(Styly.S.les)); var c := Camera3D.new(); o.add_child(c); c.position = Vector3(8.0, 3.2, 30); c.fov = 10.6; c.current = true; var i := 0
	for h: String in Game.HATS.slice(1): for k in 3: var r := Rig.new(["anicka", "kubik", "lucinka"][k]); r.pose = "stoj"; o.add_child(r); r.hat(h); r.position = Vector3(1.4 * (i / 3), 1.0 + k * 1.7, 0); r.rotation.y = .4; i += 1
	return o
static func screen(m: Main) -> void:
	var k: Node
	match Game.args.obrazovka:
		"pruchod": _pruchod(m); return
		"ovladace": Game.test = true; _ovladace(m); return
		"dotyk": _dotyk(m); return
		"ikony": Fotograf.ikony(m); return
		"sceny": Fotograf.sceny(m); return
		"zaver": k = Kniha.new(); k.start_ = "zaver"
		"kniha": k = Kniha.new(); k.w = int(Game.args.get("svet", "0"))
		"kapitola": k = Kniha.new(); k.start_ = "kapitola"; k.w = int(Game.args.get("svet", "0")); for i in 3: Game.save.pismena["u%d%d" % [k.w + 1, i + 1]] = [0, 2]
		"cepice": k = _cepice()
		"satna": k = Kniha.new(); k.start_ = "satna"
		"album": k = Kniha.new(); k.start_ = "album"; Game.save.stranky = ["u11", "u12", "u21", "u23", "u31"]; Game.save.kapky = 340; Game.save.zapnuto = ["duha"]
		"stripky": k = Kniha.new(); k.start_ = "stripky"; Game.save.stripky = ["u11", "u12", "u13", "u21", "u22"]
		"ovladani": Vstup.zkusebni = ["joy0", "joy1"]; Game.hraci = [{"h": "anicka", "d": "joy0"}, {"h": "kubik", "d": "joy1"}, {"h": "lucinka", "d": "kb1"}]; Game.dej_rozlozeni(1, "n"); k = Titul.new(); var c := CanvasLayer.new(); c.layer = 50; m.add_child(c); var cc := Control.new(); cc.theme = Ui.theme(); Ui.full(cc); c.add_child(cc); Ui.center(cc, Ovladani.new(func(): return))
		"vyber":
			Game.hraci = [{"h": "anicka", "d": "kb1"}, {"h": "lucinka", "d": "kb2"}]; Game.save.vek = {"anicka": 1, "lucinka": -1}; k = Vyber.new()
			if Game.args.has("ovl"): Game.hraci = []; Vstup.zkusebni = ["joy0"]; Game.posledni = "joy0"
		"nastaveni": k = Titul.new(); var c := CanvasLayer.new(); c.layer = 50; m.add_child(c); c.add_child(Ui.settings(func(): return))
		"uvod": k = Kniha.new(); k.start_ = "uvod"
		_: Game.save.zaver = Game.args.has("zaver_po"); k = Titul.new()
	m.swap(k); await m.get_tree().create_timer(float(Game.args.get("cas", "1.5"))).timeout; await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_png(Game.args.snimek); m.get_tree().quit()
