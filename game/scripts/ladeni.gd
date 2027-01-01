class_name Ladeni
## Automatické běhy: --uroven=u11 --snimek=x.png [--x= --z= --cas= --barva=1 --odstup=] | --bot=u11 [--obtiznost=2] [--snimky=slozka] | --obrazovka=titul|kniha --snimek=
static func run(m: Main) -> void:
	if Game.args.has("bot"): seed(hash(Game.args.bot) + int(Game.args.get("seed", "0")))
	var id: String = Game.args.get("uroven", Game.args.get("bot", "u11")); var l := Main.make(id); var t0 := Time.get_ticks_msec(); l.prepare(); print("příprava ms ", Time.get_ticks_msec() - t0); m.swap(l); await m.get_tree().process_frame
	if Game.args.has("bot"): await _bot(m, l); return
	if Game.args.has("preklady"): await _preklady(m, l); return
	if Game.args.has("mapa"): _mapa(l, Game.args.mapa.split(":")); m.get_tree().quit(); return
	Game.test = not Game.args.has("sceny")
	if Game.args.has("barva"): l.malba.splash(l.start_p, 500, 9999.0, 400.0)
	if Game.args.has("vse"): RenderingServer.global_shader_parameter_set("g_malba_vse", 1.0)      # --vse=1: celý svět vybarvený
	if Game.args.has("karta"): Game.args.sceny = ""; l.hud.karta(Game.args.karta); l.hud.speak("st_" + Game.args.karta, 9.0, false)
	if Game.args.has("paleta"): for q: String in Game.args.paleta: l.player.zas[q] = 3 if q != "g" else 1; l.player.set_color(q)
	if Game.args.has("kolo"): m.get_tree().create_timer(1.0).timeout.connect(func(): l.player.set_physics_process(false); l.player.pal = .5)
	if Game.args.has("nacrty"): for q in l.things: if q is Nacrt: if q.done: q._undo()
	if Game.args.has("nacrty"): for q in l.things: if q is Nacrt: q.live(false)      # všechny náčrty rovnou obarvené
	if Game.args.has("nacrty"): for q in l.things: if q is KVybarveni: q.bar = q.p.barvy[l.things.filter(func(o): return o is KVybarveni).find(q) % q.p.barvy.size()]; q._vzhled()
	if Game.args.has("vynech"): for q in l.things.duplicate(): if q.get_script().get_global_name() == Game.args.vynech: l.things.erase(q); q.queue_free()      # --vynech=Hledac: bez věcí téhle třídy
	if Game.args.has("bez_hud"): l.hud.root.visible = false
	if Game.args.has("odstup"): l.cam.dist = float(Game.args.odstup); l.cam.odst = l.cam.dist
	for k: String in Game.args.get("priznaky", "").split(",", false):
		if k == "noc": l.noc(true)
		else: l.set_flag(k, true)
	if Game.args.has("soupis"):      # --soupis: které rozseté věci a sítě mají v úrovni nejvíc trojúhelníků
		var so := {}; for g: GeometryInstance3D in l.find_children("*", "GeometryInstance3D", true, false):
			var me: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null
			if me == null: continue
			var tr := 0; for i in me.get_surface_count(): var ix: int = me.surface_get_array_index_len(i) if me is ArrayMesh else 0; tr += (ix if ix > 0 else me.surface_get_array_len(i) if me is ArrayMesh else 0) / 3
			var ks: int = g.multimesh.instance_count if g is MultiMeshInstance3D else 1; var kl := ("R " if g is MultiMeshInstance3D else "S ") + (str(Mats._mm.find_key(me)) if Mats._mm.find_key(me) else me.resource_path.get_file() if me.resource_path != "" else str(g.get_parent().name)); var o: Array = so.get_or_add(kl, [0, 0, tr]); o[0] += tr * ks; o[1] += ks
		var kk := so.keys(); kk.sort_custom(func(a, b): return so[a][0] > so[b][0]); for k in kk.slice(0, 26): print("SOUPIS %s: %d tis. (%d ks po %d)" % [k, so[k][0] / 1000, so[k][1], so[k][2]])
	var n := 0
	for s: String in Game.args.get("mista", "%s:%s" % [Game.args.get("x", str(l.start_p.x)), Game.args.get("z", str(l.start_p.z))]).split(","):
		var q := s.split(":"); var x := float(q[0]); var z := float(q[1]); l.player.global_position = Vector3(x, float(q[2]) if q.size() > 2 else maxf(l.floor_at(x, z), -3.0), z); l.player.inv = 99; l.player.frozen = true; l.player.set_physics_process(false); l.player.rig.visible = true; l.cam.jump_to(l.player.global_position); l.cam.target = l.player.global_position
		RenderingServer.global_shader_parameter_set("g_hrac", Vector4(l.player.global_position.x, l.player.global_position.y, l.player.global_position.z, 4.2))
		if Game.args.has("vez") and l.hraci.size() > 1: l.hraci[1].global_position = l.player.global_position; l.player.vezmi(l.hraci[1])
		if Game.args.has("bez_nepratel"): for en in l.enemies: en.queue_free()
		if Game.args.has("bez"): for qq in l.ter.get_children(): if (Game.args.bez == "porost") == (qq is MultiMeshInstance3D) and qq is GeometryInstance3D: qq.visible = false
		if Game.args.has("hadanka"): Game.test = false; l.hud.ask(Game.args.hadanka, Hadanky.H[Game.args.hadanka], 1.0)
		if Game.args.has("lampa") and not l.lamps.is_empty(): l.lamps[0].global_position = l.player.global_position + Vector3(.5, .4, 0)
		for i in 3: await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false; await m.get_tree().create_timer(float(Game.args.get("cas", ".7"))).timeout; RenderingServer.render_loop_enabled = true; for i in 3: await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(Game.args.snimek.replace(".png", "_%d.png" % n if n > 0 else ".png")); n += 1; if not Game.args.has("mereni"): continue
		var zm := Time.get_ticks_msec(); for i in 6: await RenderingServer.frame_post_draw
		print("KRESLENI ", (Time.get_ticks_msec() - zm) / 6, " ms, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " volání, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, " tis. trojúhelníků, paměť ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, " MB")
	# --chuze=x:z,x:z [--pouzij=x:z] --serie=počet --krok=s : hráč projde body a snímá se to
	if Game.args.has("chuze"):
		RenderingServer.render_loop_enabled = false; l.player.frozen = false; l.player.set_physics_process(true); var b := Bot.new(); b.L = l; l.add_child(b); _projdi(b); Game.args.volej = "began" if Game.args.has("serie") else ""
	# --volej=funkce --serie=počet --krok=s : spustí funkci úrovně a snímá její průběh; --volej=set_flag --pak=příznak : co se stane po splnění úkolu
	if Game.args.has("volej"):
		var kdo: Object = l.get("boss_") if Game.args.has("boss") else l
		var fc: PackedStringArray = Game.args.volej.split("."); if fc.size() > 1: kdo = l.get(fc[0])
		if not Game.args.has("chuze"): kdo.callv(fc[-1], [Game.args.pak, true] if Game.args.has("pak") else [null] if fc.size() > 1 else [])
		for i in int(Game.args.get("serie", "8")): RenderingServer.render_loop_enabled = Game.args.has("plynule"); await m.get_tree().create_timer(float(Game.args.get("krok", "1.5"))).timeout; RenderingServer.render_loop_enabled = true; await m.get_tree().process_frame; await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_png(Game.args.snimek.replace(".png", "_v%02d.png" % i))
	if Game.args.has("mereni"): print("res://mereni %s objekty=%d volani=%d trojuhelniky=%d" % [l.id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	m.get_tree().quit()
## --mapa=od:do (rozsah x): výška podlahy po metrech a věci, které tam stojí. . = díra, # = kulisa nebo stěna.
static func _mapa(l: Level, r: PackedStringArray) -> void:
	var a := int(r[0]); var b := int(r[1]); var sp := l.get_world_3d().direct_space_state; var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = 1 | 8
	for z in range(-31, 13):
		var ra := ""; var je := false
		for x in range(a, b):
			if not l.is_floor(x + .5, z + .5): ra += " ."; continue
			je = true; var y := l.floor_at(x + .5, z + .5); q.from = Vector3(x + .5, y + 3.0, z + .5); q.to = Vector3(x + .5, y + .25, z + .5); ra += " #" if sp.intersect_ray(q) else " " + str(int(y))[-1]
		if je: print("res://M %4d %s" % [z, ra])
	for v in l.things: if v.global_position.x >= a and v.global_position.x < b and not v is BarvaKapka: print("res://V %.1f %.1f %s %s" % [v.global_position.x, v.global_position.z, v.get_script().get_global_name(), str(v.p.get("veta", v.p.get("model", v.id)))])
static func _projdi(b: Bot) -> void:
	await b.wait(.2); if Game.args.has("pouzij"): var u: PackedStringArray = Game.args.pouzij.split(":"); await b.use(float(u[0]), float(u[1]))
	for s: String in Game.args.chuze.split(","): var q := s.split(":"); await b.go(float(q[0]), float(q[1]))
static func _bot(m: Main, l: Level) -> void:
	var b := Bot.new(); b.L = l; l.add_child(b)
	var za: Zakryt = null; if Game.args.has("zakryt"): za = Zakryt.new(l); m.add_child(za)
	await m.get_tree().create_timer(.3).timeout
	if Game.args.has("snimky"):      # nejdřív se připraví shadery, na ty je potřeba kreslit
		while not l.ready_: await m.get_tree().process_frame
		_shots(m, l)
	if Game.args.has("udalosti"): l.priznak.connect(func(k): print("res://ud %.1f %.0f %s" % [l.time, l.player.global_position.x, k]))
	if Game.args.has("jen_boss"):      # zkouška samotného souboje
		var bo: Boss = l.get("boss_"); for h in l.hraci: h.global_position = l.floor_pos(bo.c + Vector3(-3.0, 0, h.por)) + Vector3.UP * .1; h.safe = h.global_position
		for q in ["r", "b", "y"]: l.player.zas[q] = 3
		b.boss(bo)
	else: l.useky.projdi(b)
	var t0 := Time.get_ticks_msec(); var lim := float(Game.args.get("limit", "900"))
	while not l.finished and b.fail == "" and l.time < lim: await m.get_tree().physics_frame
	if za: za.vypis()
	b.release(); if l.has_node("stin"): print("VYSLEDEK hracu=%d bublin=%d preneseno=%d neseni=%d" % [l.hraci.size(), l.get_node("stin").bubliny, b.preneseno, l.get_node("stin").neseni])
	print("VYSLEDEK %s obtiznost=%d %s cas=%.0f s pady=%d zasahy=%d dobito=%d pismena=%d kapky=%d/%d skutecny=%.0f s %s" % [l.id, Game.diff, "OK" if l.finished else "CHYBA", l.time, l.player.falls, l.player.hits, b.dobito, l.letters.size(), l.drops_n, l.drops_all, (Time.get_ticks_msec() - t0) / 1000.0, b.fail]); Game.konec(0 if l.finished else 1)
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
	Game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await cekej.call(.5); over.call("gesto Zpět otevře pauzu", t.paused); var od := Time.get_ticks_msec(); while Time.get_ticks_msec() - od < 600: await t.process_frame      # skutečný čas: zaseknutý snímek emulátoru by jinak spolkl prodlevu proti dvojímu stisku
	Game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await cekej.call(.5); over.call("a znovu ji zavře", not t.paused)
	var k := Kniha.new(); k.start_ = "uvod"; m.swap(k); await cekej.call(1.0); var tk := k._tok; await klep.call(s * .5); await cekej.call(.3); over.call("klepnutí obrátí stránku příběhu", k._tok > tk)
	t.quit()
## Zkouška nové hry: --obrazovka=skola. První stránka učí na místě, štítek úkolu ukazuje, co dělat, přestávka má přehled Jak se hraje.
static func _skola(m: Main) -> void:
	var t := m.get_tree(); var over := func(co: String, ok: bool): print("res://skola ", "OK     " if ok else "CHYBA  ", co)
	var stoji := func() -> Level:
		var od := Time.get_ticks_msec()
		while Time.get_ticks_msec() - od < 50000:
			await t.process_frame; for c in m.get_children(): if c is Level and c.ready_ and not m._bezi: return c
		return null
	Game.save.hotovo.erase("u11"); m.play("u11"); var l: Level = await stoji.call()
	for i in 900: if l.talking: l._preskoc = true; await t.process_frame
	over.call("po úvodu běží první lekce a je vidět její tlačítko", l.things.any(func(q): return q is Lekce and q.bezi and q.id == "l_chuze") and is_instance_valid(l.hud._lk))
	l.hud.pause(); var tl := l.hud._pause.find_children("*", "Button", true, false).map(func(b): return b.text); over.call("přestávka: %s" % [tl], "Jak se hraje" in tl and "Mapa" in tl and "Zpět do knihy" in tl)
	l.hud._swap(Navod.new(l.hud._pause_menu)); await t.create_timer(.2).timeout; over.call("přehled má sedm karet s obrázky", l.hud._pause.find_children("*", "TextureRect", true, false).filter(func(x): return x.texture != null and x.texture.resource_path.contains("nav_")).size() == 7); l.hud.resume()
	for u: String in Vodic.KROKY:
		if u.begins_with("u6"): continue
		for k: String in [""] + Vodic.KROKY[u]:
			var d := Ukoly.data(u, k); var chybi: Array = [] if d.is_empty() else Array(d[0].split(" ")).filter(func(n): return Ukoly.obr(n) == null)
			if d.is_empty() or not chybi.is_empty() or str(d[1]).length() > 44 or str(d[2]).length() > 62: over.call("úkol %s/%s: %s %s" % [u, k, d, chybi], false)
			var la := Ui.label(str(d[1]) if d else "", 36); var lb := Ui.label(str(d[2]) if d else "", 28); m.add_child(la); m.add_child(lb); var n := str(d[0]).split(" ").size() if d else 0; var w := maxf(la.get_minimum_size().x, lb.get_minimum_size().x) + 80.0 + n * 74.0 + (n - 1) * 34.0; la.free(); lb.free()
			if w > 1010.0: over.call("štítek %s/%s je moc široký: %d" % [u, k, w], false)      # vpravo nahoře jsou písmena
	over.call("úkoly všech stránek mají text i obrázky", true); t.quit()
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
## Zkouška dokreslování ve skutečné úrovni: --obrazovka=kresleni [--klic=u11] [--jen=volna]. Vybírá se tlačítky ovladače, obtahuje se páčkou a potom prstem.
static func _kresleni(m: Main) -> void:
	Game.test = true; Game.args.kresli = true; Game.pad = not Game.args.has("mobil"); var t := m.get_tree(); var cekej := func(s: float): await t.create_timer(s).timeout
	var over := func(co: String, ok: bool): print("res://krs ", "OK     " if ok else "CHYBA  ", co, "  [%.1f s]" % (Time.get_ticks_msec() / 1000.0))
	RenderingServer.render_loop_enabled = false      # kreslí se jen snímky
	var sn := func(co: String): if Game.args.has("snimek"): RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_png(Game.args.snimek.replace(".png", "_%s.png" % co)); RenderingServer.render_loop_enabled = false
	var tl := func(b: int): for on in [true, false]: var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = b; e.pressed = on; Input.parse_input_event(e); await t.create_timer(.1).timeout
	var osa := func(v: Vector2): for i in 2: var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y][i]; e.axis_value = v[i]; Input.parse_input_event(e)
	var prst := func(p: Vector2, dolu: Variant):
		var e: InputEventMouse = InputEventMouseMotion.new() if dolu == null else InputEventMouseButton.new(); e.position = m.get_viewport().get_screen_transform() * p; e.global_position = e.position
		if dolu == null: e.button_mask = MOUSE_BUTTON_MASK_LEFT
		else: e.button_index = MOUSE_BUTTON_LEFT; e.pressed = dolu
		Input.parse_input_event(e)
	var panel := func() -> Dokreslovani: var q := m.find_children("*", "Dokreslovani", true, false).filter(func(x): return not x.is_queued_for_deletion()); return q[0] if q.size() > 0 else null
	var k: String = Game.args.get("klic", "u11"); var l := Main.make(k if k != "u43" else "u11"); l.prepare(); m.swap(l); await cekej.call(.8); while l.talking or not l.ready_: await cekej.call(.1)
	if Game.args.get("jen", "") != "volna":
		var n: Npc = null; for q in l.things: if q is Npc and q.p.get("dokresli", "") == k: n = q
		if n == null: l.hud.dokresli(k)      # postava přijde až později, zkouší se jen papír
		else:
			var c := n.global_position + Vector3(1.4, .1, 1.2); l.player.global_position = c; l.cam.snap() if l.cam.has_method("snap") else null
			if k == "u11": l.player.pick(l.get("mrkev")); l.player.held = null; n.place(l.get("mrkev"))
			else: n.dokresli()
		for i in 40: if panel.call() == null: await cekej.call(.1)
		var d: Dokreslovani = panel.call(); over.call("%s: papír se otevřel" % k, d != null); await cekej.call(.8); over.call("předloha je zatím skrytá", not d.ma_predlohu); await sn.call("vyber")
		var spatna: Button = d._dole.get_children().filter(func(b): return b.get_meta("i") != 0)[0]; spatna.grab_focus(); await tl.call(JOY_BUTTON_A); over.call("špatná karta zešedne a výběr pokračuje", spatna.disabled and d._krok == "co")
		if n:
			await tl.call(JOY_BUTTON_B); await cekej.call(.6); over.call("odejít jde, hra pokračuje a postava čeká", panel.call() == null and not l.talking and n.ceka and not n._busy); await sn.call("ceka"); l.set_flag("pr_" + k, true); over.call("k postavě se dá vrátit", n.can_use(l.player)); n.use(l.player)
			for i in 40: if panel.call() == null: await cekej.call(.1)
			d = panel.call(); await cekej.call(.8); over.call("předloha je vidět", d.ma_predlohu); await sn.call("predloha")
		for kr in ["co", "barva"]:
			if d._krok != kr: continue
			if kr == "barva": await sn.call("barva")
			(d._dole.get_children().filter(func(b): return b.get_meta("i") == 0)[0] as Button).grab_focus(); await tl.call(JOY_BUTTON_A); await cekej.call(.5)
		over.call("obtahuje se", d._krok == "tah"); await cekej.call(.2); var t0 := d._z; var uz := false
		var pulka: float = d._t.reduce(func(o, q): return o + q.d, 0.0) * .5
		while is_instance_valid(d) and d._krok == "tah" and d._z - t0 < 25.0 and d._t.reduce(func(o, q): return o + q.s, 0.0) < pulka:
			var i := d._tah(0); if i < 0: break
			var q: Dictionary = d._t[i]; osa.call((d._bod(q, q.s + 16.0) - d._bod(q, q.s)).normalized()); await t.process_frame
		osa.call(Vector2.ZERO); over.call("páčkou nakreslil půlku za %.1f s" % (d._z - t0), d._z - t0 < 25.0); await sn.call("tah"); t0 = d._z
		while is_instance_valid(d) and d._krok == "tah" and d._z - t0 < 25.0:
			var i := d._tah(0); if i < 0: break
			var q: Dictionary = d._t[i]; var o := d._pap.get_global_position(); if not uz: uz = true; prst.call(o + d._bod(q, q.s), true)
			prst.call(o + d._bod(q, q.s + 40.0) + Vector2(12, -9), null); await t.process_frame
		prst.call(Vector2.ZERO, false); over.call("prstem dokončil zbytek", d._krok == "konec"); await cekej.call(1.2); await sn.call("hotovo"); await cekej.call(1.0); over.call("papír se zavřel", panel.call() == null)
		if n: await cekej.call(1.0); await sn.call("ve_hre"); for i in 60: if not n.done and not l.hud.find_child("Hadanka*", true, false): await cekej.call(.1)
		if n: over.call("postava je volná nebo dává hádanku", n.hotova and not n.ceka)
	if k == "u11":
		await cekej.call(1.5); var ok := [null]; var otevri := func(): ok[0] = await l.hud.volna_stranka()
		otevri.call(); await cekej.call(1.0); var d: Dokreslovani = panel.call(); over.call("prázdná stránka", d != null and d.volne); var o := d._pap.get_global_position()
		for q in [[Vector2(300, 560), 0], [Vector2(720, 330), 1]]:
			d._pc = [0, 3][q[1]]; prst.call(o + q[0] + Vector2(120, 0), true); for i in 60: prst.call(o + q[0] + Vector2.from_angle(i * TAU / 58.0) * 120.0, null); await t.process_frame
			prst.call(o + q[0], false); await cekej.call(.1)
		over.call("prstem dva tahy", d._tahy.size() == 2)
		if not Game.args.has("mobil"): var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = JOY_BUTTON_A; e.pressed = true; Input.parse_input_event(e); osa.call(Vector2(1, .4)); await cekej.call(.5); osa.call(Vector2.ZERO); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await cekej.call(.1); over.call("ovladačem třetí", d._tahy.size() == 3 and d._tahy[2].get_point_count() > 5); await tl.call(JOY_BUTTON_B); over.call("dá se vzít zpět", d._tahy.size() == 2)
		await sn.call("volna"); RenderingServer.render_loop_enabled = true; d._uloz(); await cekej.call(1.0); over.call("uložená kresba jde načíst", ok[0] == true and (Pribeh.vlastni() != null or DisplayServer.get_name() == "headless"))
	t.quit()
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
## Postavy s tím, co jim děti dokreslily.
static func _dary() -> Node:
	var o := Node3D.new(); var e := WorldEnvironment.new(); e.environment = Styly.environment(Styly.S.les); o.add_child(e); o.add_child(Styly.sun(Styly.S.les)); var c := Camera3D.new(); o.add_child(c); c.position = Vector3(4.2, 2.6, 24); c.look_at_from_position(c.position, Vector3(4.2, .95, 0)); c.fov = 8.6; c.current = true; var i := 0
	for k: Array in [["zajic", .5, ""], ["sova", 1.7, ""], ["jezibaba", 3.3, "cep_kuchar"], ["snehulak", 5.0, ""], ["rampouch", 7.2, ""]]: var r := Rig.new(k[0]); r.pose = "stoj"; o.add_child(r); r.position.x = k[1]; r.rotation.y = .3; if k[2] != "": r.hat(k[2])
	return o
static func screen(m: Main) -> void:
	var k: Node
	match Game.args.obrazovka:
		"pruchod": _pruchod(m); return
		"kresleni": _kresleni(m); return
		"ovladace": Game.test = true; _ovladace(m); return
		"skola": _skola(m); return
		"dotyk": _dotyk(m); return
		"kamera": _kamera(m); return
		"dite": _dite(m); return
		"zachrana": _zachrana(m); return
		"ikony": Fotograf.ikony(m); return
		"sceny": Fotograf.sceny(m); return
		"zaver": k = Kniha.new(); k.start_ = "zaver"
		"kniha": k = Kniha.new(); k.w = int(Game.args.get("svet", "0"))
		"kapitola": k = Kniha.new(); k.start_ = "kapitola"; k.w = int(Game.args.get("svet", "0")); for i in 3: Game.save.pismena["u%d%d" % [k.w + 1, i + 1]] = [0, 2]
		"cepice": k = _cepice()
		"dary": k = _dary()
		"satna": k = Kniha.new(); k.start_ = "satna"
		"album": k = Kniha.new(); k.start_ = "album"; Game.save.stranky = ["u11", "u12", "u21", "u23", "u31"]
		"kramek": k = Kniha.new(); k.start_ = "kramek"; Game.save.kapky = 130; Game.save.bonusy = ["kotatko", "duha", "hlavy"]; Game.save.zapnuto = ["kotatko", "duha"]
		"stripky": k = Kniha.new(); k.start_ = "stripky"; Game.save.stripky = ["u11", "u12", "u13", "u21", "u22"]
		"slova": k = Kniha.new(); k.start_ = "slova"; Game.save.preklepy = ["HOST", "VOSA", "KAVA", "LET"]; for q in ["u11", "u12", "u22", "u43"]: Game.save.pismena[q] = [0, 1, 2]
		"ovladani": Vstup.zkusebni = ["joy0", "joy1"]; Game.hraci = [{"h": "anicka", "d": "joy0"}, {"h": "kubik", "d": "joy1"}, {"h": "lucinka", "d": "kb1"}]; Game.dej_rozlozeni(1, "n"); k = Titul.new(); var c := CanvasLayer.new(); c.layer = 50; m.add_child(c); var cc := Control.new(); cc.theme = Ui.theme(); Ui.full(cc); c.add_child(cc); Ui.center(cc, Ovladani.new(func(): return))
		"vyber":
			Game.hraci = [{"h": "anicka", "d": "kb1"}, {"h": "lucinka", "d": "kb2"}]; Game.save.vek = {"anicka": 1, "lucinka": -1}; k = Vyber.new()
			if Game.args.has("ovl"): Game.hraci = []; Vstup.zkusebni = ["joy0"]; Game.posledni = "joy0"
		"nastaveni": k = Titul.new(); var c := CanvasLayer.new(); c.layer = 50; m.add_child(c); c.add_child(Ui.settings(func(): return))
		"uvod": k = Kniha.new(); k.start_ = "uvod"
		_: Game.save.zaver = Game.args.has("zaver_po"); k = Titul.new()
	m.swap(k); await m.get_tree().create_timer(float(Game.args.get("cas", "1.5"))).timeout; await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_png(Game.args.snimek); Game.konec()
## Kamera: ukázka brány nesmí přerušit rozhovor, páčka mimo střed nesmí obraz držet stranou.
## Co se dřív dalo zaseknout nebo ztratit: věc puštěná do propasti, scéna uprostřed skoku, výběr po pauze, poškozený postup.
static func _zachrana(m: Main) -> void:
	Game.test = true; m.play("u11"); var t := m.get_tree()
	while Hra.L == null or not Hra.L.ready_ or Hra.L.time < 1.5: await t.process_frame
	var L: Level = Hra.L; var h := L.player; var over := func(n: String, ok: bool) -> void: print("res://zch ", "OK     " if ok else "CHYBA  ", n)
	var cekej := func(s: float) -> void: await t.create_timer(s, false).timeout
	h.global_position = Vector3(43, 1.6, 1); await cekej.call(.5); var pm: Nosit = L.get("pm"); h.pick(pm); await cekej.call(.4); over.call("písmeno je v ruce", h.held == pm)
	h.global_position = Vector3(47.5, .6, 5.5); h.velocity = Vector3(0, -3, 0); h.drop(false); await cekej.call(.5); over.call("puštěné do propasti se vrátí na zem", pm.global_position.y > 1.0 and L.is_floor(pm.global_position.x, pm.global_position.z)); await cekej.call(2.5)
	h.global_position = Vector3(40, 1.52, 0); await cekej.call(.4); h.velocity = Vector3(4, 8, 0); await t.physics_frame; await t.physics_frame; L.scena(); await cekej.call(.3); over.call("kdo při scéně skáče, doletí", h.velocity.x > 3.0); await cekej.call(1.0); L.konec_sceny()
	Game.test = false; L.hud.ask("had_tecka", Hadanky.H["had_tecka"], .2); await cekej.call(1.6); Game.test = true; var f := m.get_viewport().gui_get_focus_owner(); L.hud.pause(); await t.create_timer(.5).timeout; L.hud.resume(); await cekej.call(.3); over.call("po pauze je pořád co vybrat", f != null and m.get_viewport().gui_get_focus_owner() == f)
	# poškozený soubor s postupem: načte se záloha (skutečný soubor se předtím odloží)
	var c := func(a: String, b: String) -> void: if FileAccess.file_exists(a): DirAccess.copy_absolute(ProjectSettings.globalize_path(a), ProjectSettings.globalize_path(b))
	for q in ["", ".bak"]: c.call(Game.SAVE + q, Game.SAVE + q + ".odloz")
	Game.test = false; Game.save.kapky = 340; Game.store(); Game.store(); var s := FileAccess.get_file_as_string(Game.SAVE); var w := FileAccess.open(Game.SAVE, FileAccess.WRITE); w.store_string(s.left(s.length() / 2)); w.close(); Game.save.kapky = 0; Game.load_all(); Game.test = true; over.call("z poškozeného postupu zbyde záloha", Game.save.kapky == 340)
	for q in ["", ".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.SAVE + q)); c.call(Game.SAVE + q + ".odloz", Game.SAVE + q); DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.SAVE + q + ".odloz"))
	t.quit()
## Starší hráč a dítě na stupni Nejmenší: obraz jde se starším, dítě přenese bublina, úkoly pro dva nejsou. Zkouší se i pořadí, kdy je dítě první hráč.
static func _dite(m: Main) -> void:
	Game.test = true; var t := m.get_tree(); var over := func(n: String, ok: bool) -> void: print("res://dite ", "OK     " if ok else "CHYBA  ", n)
	var cekej := func(s: float) -> void: await t.create_timer(s, false).timeout
	var byla := 0
	for k in 2:
		Game.hraci = [{"h": "anicka", "d": "kb1"}, {"h": "kubik", "d": "kb2"}]; Game.save.vek = {"anicka": 1 if k == 0 else -1, "kubik": -1 if k == 0 else 1}; m.play("u11")
		while Hra.L == null or not is_instance_valid(Hra.L) or Hra.L.get_instance_id() == byla or not Hra.L.ready_ or Hra.L.time < 1.5: await t.process_frame
		var L: Level = Hra.L; byla = L.get_instance_id(); var s: Hrac = L.hraci[k]; var d: Hrac = L.hraci[1 - k]; var n := "dítě je %d. hráč: " % (2 - k); L.talking = false; L.mraz(false)
		over.call(n + "hlavní je starší", L.player == s and d.maly() and not s.maly())
		over.call(n + "dveře pro dva nejsou", not L.things.any(func(q): return q is Brana and q.has_meta("spolu")))
		s.pridej("y"); s.pridej("b"); over.call(n + "starší si barvy namíchá sám", s.ma("g"))
		d.global_position = L.floor_pos(s.global_position + Vector3(2.0, 0, 0)); await cekej.call(1.2); var c: Vector3 = L.cam.target; d.global_position = L.floor_pos(s.global_position + Vector3(-2.0, 0, 0)); await cekej.call(1.2)
		over.call(n + "pohyb dítěte obrazem nehne", L.cam.target.distance_to(c) < .1 and not d.dead)
		s.global_position = L.floor_pos(Vector3(22, 0, 0)) + Vector3.UP * .1; var let := false; var tt := 0.0
		while tt < 5.0: await t.process_frame; tt += t.root.get_process_delta_time(); let = let or d.dead
		over.call(n + "obraz šel se starším", Vector2(L.cam.target.x - s.global_position.x, L.cam.target.z - s.global_position.z).length() < 1.5)
		over.call(n + "dítě přenesla bublina", let and not d.dead and d.global_position.distance_to(s.global_position) < 2.5 and L.zat.is_empty())
		d.global_position = L.floor_pos(Vector3(48, 0, 0)) + Vector3.UP * .1; await cekej.call(4.0); over.call(n + "vrátí se, i když uteče napřed", not d.dead and d.global_position.distance_to(s.global_position) < 2.5)
	var L2: Level = Hra.L; var packa := func(j: int, x: float) -> void: var e := InputEventJoypadMotion.new(); e.device = j; e.axis = JOY_AXIS_RIGHT_X; e.axis_value = x; Input.parse_input_event(e)
	Game.pad = true; L2.hraci[0].vst.d = "joy0"; L2.hraci[1].vst.d = "joy1"; var hl := 0 if L2.player == L2.hraci[0] else 1      # druhý ovladač kamerou neuhne
	packa.call(1 - hl, 1.0); await cekej.call(.4); over.call("páčka druhého hráče kamerou nehne", L2.cam.look.length() < .01); packa.call(1 - hl, 0.0)
	packa.call(hl, 1.0); await cekej.call(.4); over.call("hlavní hráč se rozhlédne", L2.cam.look.x > .5); packa.call(hl, 0.0); await cekej.call(.3)
	Game.save.vek = {"anicka": 1, "kubik": 0}; over.call("dva starší spolupracují dál", Game.spoluprace() and not Game.s_malym())
	Game.save.vek = {"anicka": -1, "kubik": -1}; over.call("dvě malé děti: úkoly pro dva nejsou, obraz drží oba", not Game.spoluprace() and not Game.s_malym())
	t.quit()
static func _kamera(m: Main) -> void:
	Game.test = true; m.play("u11"); var t := m.get_tree()
	while Hra.L == null or not Hra.L.ready_ or Hra.L.time < 1.5: await t.process_frame
	var L: Level = Hra.L; var over := func(n: String, ok: bool) -> void: print("res://kmr ", "OK     " if ok else "CHYBA  ", n)
	var cekej := func(s: float) -> void: await t.create_timer(s, false).timeout
	var a := L.player.global_position; var b := a + Vector3(14, 0, 0)
	L._ukaz(b); await cekej.call(.5); over.call("ukázka míří na bránu", L.cam.focus == b and L.player.frozen)
	await cekej.call(1.8); over.call("po ukázce se kamera vrátí", L.cam.focus == null and not L.player.frozen)
	L._ukaz(b); await cekej.call(.6); var c := a + Vector3(1, 0, 0); L.scena(c); await cekej.call(1.8); over.call("rozhovor během ukázky si kameru nechá", L.cam.focus == c and L.player.frozen)
	L.konec_sceny(); over.call("po rozhovoru je volno", L.cam.focus == null and not L.player.frozen)
	L._ukaz(b); await cekej.call(1.0); L._ukaz(c); await cekej.call(1.3); over.call("druhou ukázku neutne první", L.cam.focus == c); await cekej.call(1.0); over.call("i druhá skončí", L.cam.focus == null)
	var packa := func(x: float) -> void: var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = JOY_AXIS_RIGHT_X; e.axis_value = x; Input.parse_input_event(e)
	Game.pad = true; packa.call(.35); await cekej.call(3.2); over.call("páčka mimo střed kameru nedrží", L.cam.look.length() < .01)
	packa.call(1.0); await cekej.call(.3); over.call("rozhlédnutí dál funguje", L.cam.look.x > .5)
	packa.call(0.0); await cekej.call(3.0); over.call("po puštění je kamera na středu", L.cam.look.length() < .01 and absf((L.cam._p - L.player.global_position).dot(Kamera.right())) < 1.3)
	var v: Array = [L.player.global_position, 6.0, 6.0, 30.0, 4.0]; L.cam.stale = false; L.cam.vyhledy = [v]; await cekej.call(1.6); over.call("vyhlídka: záběr zešikma, postava počká", L.cam.pitch < 15.0 and L.player.frozen)
	await cekej.call(1.0); over.call("po chvíli jde hrát", not L.player.frozen); await cekej.call(5.0); over.call("kamera se vrátí sama, i když postava stojí", L.cam.pitch > 37.0)
	await cekej.call(1.0); over.call("podruhé se neukáže", L.cam.pitch > 37.0)
	L.cam.vyhledy = [v.slice(0, 5)]; await cekej.call(.6); L.scena(c); await cekej.call(2.6); over.call("rozhovor záběr přeruší", L.cam.pitch > 36.0 and L.player.frozen)
	L.konec_sceny(); await cekej.call(1.6); over.call("a po něm se záběr dokončí", L.cam.pitch < 15.0); await cekej.call(7.0); over.call("pak je volno", L.cam.pitch > 37.0 and not L.player.frozen)
	if Game.mobil: packa.call(1.0); await cekej.call(.2); Game.pad = false; await cekej.call(.2); over.call("při dotyku se páčka neposlouchá", L.cam.look == Vector2.ZERO)
	t.quit()

## --preklady: kamera obletí úroveň a vypíše, kolik shaderů se překládá až při prvním zobrazení (každý překlad je cuknutí). Pak ukáže věci, které vznikají za hry.
static func _preklady(m: Main, l: Level) -> void:
	var M := {"kresleni": Performance.PIPELINE_COMPILATIONS_DRAW, "povrch": Performance.PIPELINE_COMPILATIONS_SURFACE, "sit": Performance.PIPELINE_COMPILATIONS_MESH, "spec": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION}
	var po := {}; var stav := func(co: String) -> void:
		var r := {}; for k in M: var w := int(Performance.get_monitor(M[k])); if w > po.get(k, 0): r[k] = w - po.get(k, 0); po[k] = w
		if r.has("kresleni") or r.has("povrch") or r.has("sit"): print("PREKL %s %s" % [co, r])
	Game.test = false; l.talking = false; l.mraz(true); var ti := Time.get_ticks_msec(); if not Game.args.has("bez_zahrati"): await Zahrati.spust(l)
	for i in 6: await RenderingServer.frame_post_draw
	stav.call("za papírem (%d ms)" % (Time.get_ticks_msec() - ti)); var b := l.ter.bounds; var x := b.position.x + 3.0; var c := Vector3.ZERO
	while x < b.end.x:
		for z in [b.position.y + b.size.y * .3, b.position.y + b.size.y * .7]: c = Vector3(x, l.ter.any_height(x, z), z); l.cam.jump_to(c); for i in 2: await RenderingServer.frame_post_draw
		stav.call("x=%d" % int(x)); x += 9.0
	for t in l.things: if is_instance_valid(t) and t is Node3D: t.visible = true
	var p := l.start_p; l.cam.jump_to(p); for i in 2: await RenderingServer.frame_post_draw
	stav.call("zpět na začátek")
	for q in ["kapka", "hvezda", "prach", "snih", "list", "para"]: l.burst(p + Vector3.UP, Color.WHITE, 8, q); for i in 2: await RenderingServer.frame_post_draw; stav.call("efekt " + q)
	for q in ["zajic", "sova", "zaba", "mysak", "permonik", "snehulak", "jezek", "princezna"]: Pruvodce.prijmi(l, q, p); for i in 2: await RenderingServer.frame_post_draw; stav.call("průvodce " + q)
	for q in ["sova", "jiskra"]: l.bubble_icon(l.player, "!", 1.5); l.toast_color("g", "b", "y"); for i in 2: await RenderingServer.frame_post_draw; stav.call("hlášky")
	print("PREKL hotovo ", po); m.get_tree().quit()
