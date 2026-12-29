extends Node
## Vystoupení z člunu a chůze bez grafiky: --region=hallstatt --x= --z= (místo na souši poblíž vody)
var chyb := 0
func ov(ok: bool, co: String) -> void:
	print("  ", "ok   " if ok else "CHYBA ", co)
	if not ok: chyb += 1

func _ready() -> void:
	var a := Game.args
	Game.save.plane = "p9"
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	var rid: String = a.get("region", "hallstatt")
	app.start(Missions.free_flight(rid, "polojasno", 35.0, 200.0, 0))
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	var s: Sim = app.sim
	s.set_process(false)
	var q := s.seats[0]
	var bot := RybarBot.new() # nic nedělá, vstupy se plní ručně
	bot.setup(q)
	bot.plan = "nic"
	q.bot = bot
	var r := s.rybar
	var c := r.chodec
	var reg := s.world.region
	# výška pod nohama odpovídá terénu
	var od := 0.0
	for i in 400:
		var x := -9000.0 + (i * 7919) % 18000
		var z := -9000.0 + (i * 6271) % 18000
		od = maxf(od, absf(reg.zem_hladka(x, z) - reg.ground(x, z)))
	print("největší rozdíl hladké a lineární výšky %.2f m" % od)
	var v: Dictionary = Dno.seznam(rid)[int(a.get("voda", "0"))]
	(q.player.gear as Plovaky).polozit(Vector3(v.spot[0], 0, v.spot[1]), Vector3(1, 0, 0.3))
	for i in 30: s.advance(1.0 / 60.0)
	r.nastup()
	for i in 60: await get_tree().process_frame
	ov(r.active, "přestup do člunu")
	# vyhledá pobřeží: od místa kotvení na všechny strany až k mírnému břehu
	var krok := func(dt: float, vst: Dictionary) -> void:
		r._in.merge(vst, true)
		r.step(dt)
	var nal := 0
	var zk := 0
	var c0 := Vector2(v.spot[0], v.spot[1])
	for i in 48:
		var d := Vector2.from_angle(TAU * i / 48.0)
		var p := c0
		for j in 1400:
			if r.clun.voda.shore(p.x + d.x * 3.0, p.y + d.y * 3.0) < 1.0: break
			p += d * 3.0
		if r.clun.voda.shore(p.x, p.y) > 8.0: continue
		zk += 1
		r.clun.poloz(Vector3(p.x, 0, p.y), atan2(d.x, -d.y))
		r._stav("jizda")
		r.clun.kotvit(false)
		r._breh_t = 0.0
		for k in 30: krok.call(1.0 / 60.0, {x = 0.0, y = 0.0})
		if not r.u_brehu: continue
		nal += 1
		var w := r._vystup
		ov(c.kmen(w.x, w.z, 0.3).is_empty() and c.hloubka(w.x, w.z) < 0.3 and w.y - r.clun.hlad > -0.4 and w.y - r.clun.hlad < 2.3, "místo %d: %.1f m od člunu, %.2f m nad hladinou" % [i, w.distance_to(r.clun.global_position), w.y - r.clun.hlad]) if nal < 8 or nal % 8 == 0 else null
	print("vystoupit jde na %d z %d směrů" % [nal, zk])
	ov(nal >= zk / (12 if rid == "geiranger" else 3), "břeh je většinou přístupný") # stěny fjordu padají rovnou do vody
	r.clun.poloz(Vector3(c0.x, 0, c0.y), 0.0)
	r.pristav = Vector3.INF
	var tt := Time.get_ticks_usec()
	for k in 600: r._hledej_pristav()
	print("hledání břehu: %d µs na krok, nejblíž %s" % [(Time.get_ticks_usec() - tt) / 600, "%d m" % int(Vector2(r.pristav.x - c0.x, r.pristav.z - c0.y).length()) if r.pristav.is_finite() else "nic"])
	ov(r.pristav.is_finite(), "nejbližší přístupný břeh se najde")
	# chůze z posledního místa: 5 směrů, rovně 60 s
	var A := Vector3(float(a.get("x", "3440")), 0, float(a.get("z", "-2786")))
	for i in 6:
		r._stav("breh")
		c.postav(A, TAU * i / 6.0)
		var y0 := c.p.y
		var mx := 0.0
		var ko := 0
		var pr := 0
		var hl := 0.0
		var po := 0.0
		var t0 := Time.get_ticks_usec()
		for k in 3600:
			var p0 := c.p
			c.krok(1.0 / 60.0, Vector2(0, 1), k % 400 == 200)
			mx = maxf(mx, absf(c.p.y - p0.y))
			if c.krok_ted: ko += 1
			if not c.kmen(c.p.x, c.p.z, Chodec.TELO - 0.03).is_empty(): pr += 1
			hl = maxf(hl, c.hloubka(c.p.x, c.p.z))
			if reg.is_water(c.p.x, c.p.z): po = maxf(po, reg.water_level(c.p.x, c.p.z) - c.p.y)
		var us := (Time.get_ticks_usec() - t0) / 3600.0
		print("směr %d: ušel %.0f m, převýšení %.1f m, kroků %d, největší skok výšky %.2f m, %s, výpočet %.0f µs" % [i, Vector2(c.p.x - A.x, c.p.z - A.z).length(), c.p.y - y0, ko, mx, c.povrch, us])
		ov(pr == 0, "neprojde stromem")
		ov(hl <= Chodec.BROD + 0.1, "nezajde do hluboké vody (%.2f m)" % hl)
		ov(po < 1.2, "oči zůstanou nad hladinou (nohy %.2f m pod ní)" % po)
		ov(mx < 0.35, "plynulá výška")
		ov(absf(c.p.y - c.zem(c.p.x, c.p.z)) < 0.6, "stojí na zemi")
	# běh a únava
	c.postav(A, 0.6)
	c.bezi = true
	var t := 0.0
	while c.bezi and t < 60.0:
		c.krok(1.0 / 60.0, Vector2(0, 1), false)
		t += 1.0 / 60.0
	ov(t > 20.0 and t < 40.0, "dech na běh vydrží %.0f s" % t)
	# zpět do člunu
	r.clun.poloz(Vector3(c.p.x + 5.0, 0, c.p.z), 0.0)
	r.do_clunu()
	for i in 60: await get_tree().process_frame
	ov(r.stav == "jizda", "zpět do člunu")
	print("VÝSLEDEK chyb ", chyb)
	get_tree().quit(1 if chyb > 0 else 0)
