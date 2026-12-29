extends Node
## Vlny bez grafiky: výška podle počasí, útlum u břehu, člun a letoun na vodě. --region= --weather=
func _ready() -> void:
	var a := Game.args
	Game.save.plane = "p9"
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	var rid: String = a.get("region", "geiranger")
	app.start(Missions.free_flight(rid, a.get("weather", "bouře"), 30.0, 200.0, 0))
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	var s: Sim = app.sim
	s.set_process(false)
	var q := s.seats[0]
	var bot := RybarBot.new()
	bot.setup(q)
	q.bot = bot
	var w := s.world
	var V := w.region.vlny
	var chyb := 0
	var v: Dictionary = Dno.seznam(rid)[0]
	var c := Vector3(v.spot[0], 0, v.spot[1])
	# rozložení výšek na otevřené vodě
	var S := 0.0
	var S2 := 0.0
	var hi := -9.0
	var lo := 9.0
	var n := 0
	var sk := 0.0
	var m := V.misto(c.x, c.z)
	var t0 := Time.get_ticks_usec()
	for i in 6000:
		var x := c.x + randf_range(-60, 60)
		var z := c.z + randf_range(-60, 60)
		var h := V.h(x, z, randf() * 300.0)
		S += h
		S2 += h * h
		hi = maxf(hi, h)
		lo = minf(lo, h)
		n += 1
	print("h() %.1f µs" % [(Time.get_ticks_usec() - t0) / 6000.0])
	for i in 2000: sk = maxf(sk, absf(V.h(c.x + i * 0.2 + 0.1, c.z) - V.h(c.x + i * 0.2, c.z)) * 10.0)
	print("vlny %s: plná výška %.2f m, místo %.2f, střed %.3f, 4σ %.2f, hřeben %.2f, údolí %.2f, největší sklon %.0f°" % [a.get("weather", "bouře"), V.vyska, m, S / n, 4.0 * sqrt(S2 / n - pow(S / n, 2)), hi, lo, rad_to_deg(atan(sk))])
	if absf(S / n) > 0.12 * V.vyska: chyb += 1; print("CHYBA hladina je v průměru posunutá")
	# souš a břeh; maska břehu je přesná asi na metr, proto malá tolerance
	for i in 4000:
		var x := randf_range(-11000, 11000)
		var z := randf_range(-11000, 11000)
		if not w.region.is_water(x, z) and absf(V.h(x, z)) > 0.06 * V.vyska + 0.001: chyb += 1; print("CHYBA vlna na souši ", x, " ", z, " ", V.h(x, z)); break
	# návrat času po hodině
	w.wtime = 3599.99
	var h0 := V.h(c.x, c.z)
	if absf(V.h(c.x, c.z, 0.02) - h0) > 0.08: chyb += 1; print("CHYBA skok po hodině")
	w.wtime = 30.0
	# kotvící letoun
	var g := q.player.gear as Plovaky
	g.polozit(c, Vector3(1, 0, 0.3))
	var p := q.player
	var rozd := 0.0
	var skl := 0.0
	for i in 900:
		w.wtime += 1.0 / 60.0
		s.advance(1.0 / 60.0)
		if i < 60: continue
		rozd = maxf(rozd, absf(p.global_position.y - Plovaky.STUPEN + Plovaky.PONOR - g.voda.vyska(p.global_position.x, p.global_position.z)))
		skl = maxf(skl, absf(rad_to_deg(asin(-p.global_transform.basis.z.y))))
	print("letoun kotví: odchylka od hladiny do %.2f m, sklon do %.1f°, celý %s" % [rozd, skl, not p.dead])
	if p.dead or rozd > 0.9: chyb += 1; print("CHYBA letoun na vlnách")
	var r := s.rybar
	r.nastup()
	for i in 60: await get_tree().process_frame
	if not r.active: chyb += 1; print("CHYBA přestup ", r.proc_ne())
	else:
		for plan: String in ["klid", "jizda"]:
			bot.plan = plan
			var pod := 0.0
			var zv := Vector2(9, -9)
			var dop := 0
			var nak := 0.0
			for i in 1500:
				w.wtime += 1.0 / 60.0
				s.advance(1.0 / 60.0)
				var cl := r.clun
				var y := cl.global_position.y - cl.hlad
				zv = Vector2(minf(zv.x, y), maxf(zv.y, y))
				if cl.dopad > 1.6: dop += 1
				nak = maxf(nak, rad_to_deg(acos(clampf(cl.global_basis.y.y, -1, 1))))
				pod = maxf(pod, V.h(cl.global_position.x, cl.global_position.z) + cl.hlad - cl.global_position.y)
			print("člun %s: zdvih %.2f až %.2f m, náklon do %.0f°, podlaha pod vodou nejvýš %.2f m, dopadů %d, rychlost %.1f" % [plan, zv.x, zv.y, nak, pod, dop, r.clun.rychlost()])
			if pod > 0.06 or nak > 45.0: chyb += 1; print("CHYBA člun na vlnách")
	print("VLNY ", rid, " chyb ", chyb)
	get_tree().quit(1 if chyb else 0)
