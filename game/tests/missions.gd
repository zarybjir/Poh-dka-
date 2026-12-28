extends Node3D
## Automatický průlet misí bez grafiky: -- --ids a,b,c | all ; --idle 1 = bez pilota (mise musí jít prohrát)
func _ready() -> void:
	var a: Dictionary = Game.args
	var ids: Array = []
	if a.get("ids", "all") == "all":
		ids.append("vycvik")
		for m: Dictionary in Missions.CAMPAIGN: ids.append(m.id)
		for m: Dictionary in Missions.CITIES: ids.append(m.id)
		for m: Dictionary in Missions.GRANITE: ids.append(m.id)
		for m: Dictionary in Missions.RACES: ids.append(m.id)
	else: ids = Array(str(a.ids).split(","))
	Game.opt.assist = 1
	for id: String in ids:
		var cfg := Missions.by_id(id)
		if not a.has("idle"): cfg.bot = true
		cfg.plane = a.get("plane", cfg.plane if cfg.get("stock", false) else "p2")
		cfg.upgrades = {}
		var w := World.new()
		add_child(w)
		await w.build(cfg)
		var s := Sim.new()
		add_child(s)
		s.setup(w, cfg)
		var res := {}
		s.over.connect(func(r: Dictionary) -> void: res.merge(r))
		s.player.destroyed.connect(func(x: Aircraft) -> void: if a.has("v"): print("   ztráta t=%.0f fáze %d hp=%.0f v=%.0f pos=%s cíl=%s příčina=%s" % [s.time, s.mission.pi, x.hp, x.speed, x.global_position.round(), s.mission.progress.replace("\n", ","), s.last_cause]))
		if s.rings and a.has("v"):
			var mg := 1e9
			for d in s.rings.data: mg = minf(mg, d.pos.y - w.region.surface(d.pos.x, d.pos.z))
			print("   trať ", int(s.rings.curve.get_baked_length()), " m, nejnižší kruh ", int(mg), " m nad zemí")
		s.set_process(false)
		s.mission.begin()
		var lim := float(a.get("tmax", "700"))
		var next := 0.0
		while s.state != "end" and s.time < lim:
			s.advance(1.0 / 60.0)
			if a.has("v") and s.time > next:
				next += float(a.v)
				print("   t=%.0f fáze %d v=%.0f hp=%.0f body=%d %s" % [s.time, s.mission.pi, s.player.speed, s.player.hp, s.score, s.mission.progress.replace("\n", ", ")])
			if Engine.get_process_frames() % 1 == 0 and int(s.time * 60.0) % 120 == 0: await get_tree().process_frame
		if res.is_empty(): print("%-14s NEDOKONČENO t=%.0f %s" % [id, s.time, s.mission.progress.replace("\n", ", ")])
		else: print("%-14s %s t=%.0f pt=%.0f body=%d medaile=%d kruhy=%s ztráty=%d sestřely=%d %s %s" % [id, "SPLNĚNO " if res.win else "PROHRA  ", res.time, s.mission.splits[-1] if s.mission.splits.size() > 0 else 0.0, res.score, s.mission.medal(res), "%d/%d" % [res.get("rings", 0), res.get("rings_total", 0)], res.respawns, res.kills, res.get("reason", ""), res.get("place", "")])
		s.cleanup()
		s.queue_free()
		w.queue_free()
		await get_tree().process_frame
	get_tree().quit()
