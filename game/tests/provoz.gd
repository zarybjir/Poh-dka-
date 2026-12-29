extends Node
## Letecký provoz ve volném letu nanečisto: --oblasti=hallstatt,eiger --minut=8
## Hlídá výšku nad terénem, okruhy u letiště, setkání s hráčem a dobu výpočtu.
func _ready() -> void:
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	for i in 4: await get_tree().process_frame
	for r: String in String(Game.args.get("oblasti", "hallstatt")).split(","):
		app.start(Missions.free_flight(r, "polojasno", 40.0, 200.0, 0))
		while app.sim == null or app.loading != null: await get_tree().process_frame
		var s: Sim = app.sim
		s.set_process(false)
		s.state = "play"
		var pr := s.provoz
		var reg := s.world.region
		var h := s.player
		h.gear.field = null
		pr._rng.seed = 7
		var stat := {}
		var dt := 1.0 / 30.0
		var us := 0
		var nej := 0
		var kroku := int(float(Game.args.get("minut", 8.0)) * 60.0 / dt)
		var smer := 0.0
		var p := h.global_position
		var bylo := {}
		var hluboko := 0
		for i in kroku:
			# hráč krouží krajinou, drží se nad terénem
			var c := Vector3(-p.x, 0, -p.z)
			smer = lerp_angle(smer, atan2(c.x, -c.z), 0.002) if c.length() > 6000.0 else smer + sin(i * 0.002) * 0.003
			var v := Vector3(sin(smer), 0, -cos(smer)) * 100.0
			var n := p + v * dt
			var chce := 0.0
			for k in 4: chce = maxf(chce, reg.obstacle(n.x + v.x * k * 2.0, n.z + v.z * k * 2.0) + 220.0)
			n.y = move_toward(p.y, chce, 25.0 * dt)
			h.vel = (n - p) / dt
			h.speed = h.vel.length()
			p = n
			h.global_position = p
			s.cam.global_position = p
			var t0 := Time.get_ticks_usec()
			pr.step(dt)
			t0 = Time.get_ticks_usec() - t0
			us += t0
			nej = maxi(nej, t0)
			for j in pr.stroje.size():
				var x := pr.stroje[j]
				if x.stav == "ceka": continue
				var k := "%s%d" % [x.role, j]
				if not stat.has(k): stat[k] = {agl = 1e9, dotyku = 0, spolu = 0, vypusteno = 0, blizko = 1e9, skok = 0.0, okruhu = 0}
				var q: Dictionary = stat[k]
				if bylo.get(k, "") != x.stav:
					if x.stav == "draha": q.dotyku += 1
					if x.stav == "spolu": q.spolu += 1
					if x.stav == "odlet": q.vypusteno += 1
					if x.stav == "finale": q.okruhu += 1
				elif x.has_meta("p") and x.role == "okruh" and (x.position - (x.get_meta("p") as Vector3)).length() / dt > 75.0 and Game.args.has("stopa"):
					print("skok ", k, " ", x.stav, " t ", snappedf(x.t, 0.1), " o ", x.position - (x.get_meta("p") as Vector3), " v ", x.v, " místní ", pr.letiste.local(x.position))
				elif x.has_meta("p"): q.skok = maxf(q.skok, (x.position - (x.get_meta("p") as Vector3)).length() / dt)
				bylo[k] = x.stav
				x.set_meta("p", x.position)
				if x.stav == "spolu" and x.t > 6.0 and x.mava < 0.0:
					var up := x.quaternion * Vector3.UP
					q.naklon = maxf(q.get("naklon", 0.0), rad_to_deg(acos(clampf(up.y, -1.0, 1.0))))
					q.odchylka = maxf(q.get("odchylka", 0.0), x.position.distance_to(p))
				q.blizko = minf(q.blizko, x.position.distance_to(p))
				if x.stav in ["draha", "finale"] or (x.role == "okruh" and x.t < 25.0): continue
				var a := x.position.y - reg.obstacle(x.position.x, x.position.z)
				if a < 10.0:
					hluboko += 1
					if Game.args.has("stopa") and hluboko % 20 == 1: print("nízko ", k, " ", x.stav, " t ", snappedf(x.t, 0.1), " bod ", x.i, " uhyb ", x.uhyb, " stoupej ", x.stoupej, " sklon ", x.sklon, " místní ", pr.letiste.local(x.position) if pr.letiste else Vector3.ZERO)
				q.agl = minf(q.agl, a)
		print("== ", r, " okruh ", "ano" if pr.letiste else "ne", "  výpočet ", snappedf(us / 1000.0 / kroku, 0.01), " ms, nejvýš ", snappedf(nej / 1000.0, 0.1), " ms, příliš nízko ", snappedf(hluboko * dt, 0.1), " s")
		for k: String in stat: print("   ", k, " ", stat[k])
		await app.quit_flight() if app.has_method("quit_flight") else null
	print("HOTOVO")
	get_tree().quit()
