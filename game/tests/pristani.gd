extends Node
## Vzlet a přistání bez grafiky s botem (--mission=pr_obertraun --bot, volitelně --plane=p1 a --stopa)
func _ready() -> void:
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	var s: Sim = app.sim
	s.set_process(false)
	var q := s.seats[0]
	var p := q.player
	var t := 0.0
	var trace: bool = Game.args.has("stopa")
	while t < 420.0 and s.state == "play" and s.mission.failed == "":
		s.advance(1.0 / 60.0)
		t += 1.0 / 60.0
		if trace and fmod(t, 3.0 if s.mission._land_field() == null or absf(s.mission._land_field().aim() - s.mission._land_field().local(p.global_position).x) > 260.0 else 0.5) < 1.0 / 60.0:
			var g := p.gear
			var f: Field = s.mission._land_field()
			var l := f.local(p.global_position)
			print("%5.0f s  %s  do bodu %6.0f  výška %6.1f  od osy %6.1f  v %4.0f  vy %5.1f  tah %.2f  podv %.1f  noha %d%s%s" % [t, s.mission.ph.get("t", ""), f.aim() - l.x, p.global_position.y - f.pos.y, l.z, p.speed, p.vel.y, p.throttle, g.ext, q.bot._leg, "  ZEM" if g.field else "", "  LANO" if g.hooked else ""])
	print(Game.args.get("mission", ""), " ", p.stats.id, ": ", s.state, " po ", int(t), " s, přistání ", s.mission.landings, " ztráty ", s.respawns if "respawns" in s else "?", " příčina ", q.last_cause, " neúspěch ", s.mission.failed)
	get_tree().quit()
