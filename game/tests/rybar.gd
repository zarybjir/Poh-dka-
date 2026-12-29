extends Node
## Celý rybolov bez grafiky: --region= --vyb=prut:nastraha:technika --plan=prut|vlaceni --n=počet ryb --cas=sekund --voda=pořadí
func _ready() -> void:
	var a := Game.args
	Game.save.plane = "p9"
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	var rid: String = a.get("region", "hallstatt")
	app.start(Missions.free_flight(rid, a.get("weather", "polojasno"), float(a.get("slunce", "10")), 200.0, 0))
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	var s: Sim = app.sim
	s.set_process(false)
	var q := s.seats[0]
	var bot := RybarBot.new()
	bot.setup(q)
	q.bot = bot
	var r := s.rybar
	if r == null:
		print("RYBAR ", rid, " bez rybaření")
		get_tree().quit(1)
		return
	var g := q.player.gear as Plovaky
	var v: Dictionary = Dno.seznam(rid)[int(a.get("voda", "0"))]
	g.polozit(Vector3(v.spot[0], 0, v.spot[1]), Vector3(1, 0, 0.3))
	for i in 60: s.advance(1.0 / 60.0)
	print("proč ne: '", r.proc_ne(), "' v ", q.player.speed)
	r.nastup()
	for i in 60: await get_tree().process_frame
	if not r.active:
		print("CHYBA přestup se nepovedl ", r.proc_ne())
		get_tree().quit(1)
		return
	var st := Vybava.st()
	var vb: PackedStringArray = str(a.get("vyb", "cestovni:trpytka:privlac")).split(":")
	st.prut = vb[0]
	st.nastraha = vb[1]
	st.technika = vb[2]
	if vb.size() > 3: st.vlasec = vb[3]
	if vb.size() > 4: st.navijak = vb[4]
	if a.has("hloubka"): st.hloubka = float(a.hloubka)
	r.udice.obnov()
	var t := 0.0
	var byl := ""
	var krok := func(plan: String, sek: float, f := Callable()) -> void:
		bot.plan = plan
		var n := int(sek * 60.0)
		for i in n:
			s.advance(1.0 / 60.0)
			if i % 4 == 0: r.render(4.0 / 60.0)
			if f.is_valid() and f.call(): return
	# jízda: rozjezd, zatáčky, zastavení
	var p0 := r.clun.global_position
	await krok.call("jizda", 25.0)
	print("jízda: %.0f m, %.1f km/h, skluz %.2f, hloubka %.1f m, y nad hladinou %.2f" % [p0.distance_to(r.clun.global_position), r.clun.rychlost() * 3.6, r.clun.skluz, r.pod.h, r.clun.global_position.y - r.clun.hlad])
	r.vystup() # daleko od letounu nesmí vyjít
	var cil := int(a.get("n", "3"))
	var lim := float(a.get("cas", "900"))
	var plan: String = a.get("plan", "prut")
	var cas := [0.0]
	var log := [""]
	var zachyceno := [0.0]
	await krok.call(plan, lim, func() -> bool:
		cas[0] += 1.0 / 60.0
		if r.stav != log[0]:
			var e := ""
			if r.stav == "zaber": e = " %s čekání %.0f s, h %.1f z %.1f m" % [r.ryba.druh, r.cekani, r.h, r.hd]
			if r.stav == "boj": e = " %s %.2f kg na %.1f m" % [r.ryba.druh, r.ryba.kg, r.boj.L]
			if r.stav == "ulovek": e = " %s %.2f kg %.0f cm xp %d úkoly %d souboj %.0f s" % [r.ulovek.druh, r.ulovek.kg, r.ulovek.cm, r.ulovek.zapis.xp, r.ulovek.zapis.ukoly.size(), r.ulovek.cas]
			if r.stav == "voda": e = " %.0f m od člunu" % Vector2(r.p.x - r.clun.global_position.x, r.p.z - r.clun.global_position.z).length()
			if not a.has("ticho") or r.stav in ["boj", "ulovek"]: print("%6.1f s  %s%s" % [cas[0], r.stav, e])
			log[0] = r.stav
		return bot.chyceno >= cil and r.stav != "ulovek" and r.stav != "zaber")
	print("RYBAR %s %s: %d chyceno, %d ztraceno za %.0f s, úroveň %d, xp %d, kredity %d" % [rid, "/".join(vb), bot.chyceno, bot.ztraceno, cas[0], Vybava.uroven(), Vybava.st().xp, Game.save.credits])
	# zpět k letounu a do něj
	if r.stav == "jizda" and r.vlaci: r._stahni()
	r.clun.poloz(q.player.global_transform * Vector3(-3.0, 0, 0), 0.0)
	r.vystup()
	for i in 60: await get_tree().process_frame
	for i in 30: s.advance(1.0 / 60.0)
	print("zpět v letounu: ", not r.active, " motor ", q.player.running, " na vodě ", g.na_vode())
	get_tree().quit(0)
