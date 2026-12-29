extends Node
## Přistání na vodě, stání, vzlet a přistání na dráze bez grafiky: --region=hallstatt
func _ready() -> void:
	var a := Game.args
	Game.save.plane = "p9"
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	var rid: String = a.get("region", "hallstatt")
	var c := Missions.free_flight(rid, a.get("weather", "polojasno"), 30.0, 200.0, 0)
	app.start(c)
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	var s: Sim = app.sim
	s.set_process(false)
	s.seats[0].bot = Klid.new()
	var q := s.seats[0]
	var p := q.player
	var g := p.gear as Plovaky
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://rybareni/dno/vody.json"))[rid][0]
	var at := Vector3(w.spot[0], 0, w.spot[1])
	# nejdelší volný směr
	var best := Vector3.FORWARD
	var bl := 0.0
	for i in 36:
		var d := Vector3(sin(i * TAU / 36.0), 0, -cos(i * TAU / 36.0))
		var l := 0.0
		while l < 4000.0 and g.voda.over(at + d * l): l += 20.0
		if l > bl:
			bl = l
			best = d
	print(w.name, " volno ", bl)
	at.y = g.voda.height(at)
	p.spawn(at - best * 250.0 + Vector3(0, 26, 0), best, 33.0)
	p.throttle = 0.12
	var t := 0.0
	var log := func(n: String, t: float) -> void: print("%5.1f s %-8s h %5.2f v %5.1f vy %5.2f sklon %5.1f skluz %.2f vztah %s kola %.1f" % [t, n, p.global_position.y - g.voda.height(p.global_position), p.speed, p.vel.y, rad_to_deg(asin(-p.global_transform.basis.z.y)), g.plane, "voda" if g.na_vode() else ("dráha" if g.field else "let"), g.ext])
	while t < 60.0 and not p.dead:
		var h := p.global_position.y - g.voda.height(p.global_position)
		if not g.na_vode():
			var want := -clampf((h - 2.4) * 0.16, 0.5, 2.6)
			p.in_pitch = clampf((want - p.vel.y) * 0.25, -0.5, 0.9)
			p.throttle = 0.25 if p.speed < 27.0 else 0.0
		else:
			p.in_pitch = 0.0
			p.throttle = 0.0
		s.advance(1.0 / 60.0)
		t += 1.0 / 60.0
		if fmod(t, 2.0) < 1.0 / 60.0: log.call("přist", t)
		if g.kotva: break
	log.call("stojí", t)
	print("kotva ", g.kotva, " ztráty ", q.respawns, " ", q.last_cause, " hodnocení ", g.last)
	for i in 600: s.advance(1.0 / 60.0)
	log.call("po 10 s", t)
	t = 0.0
	var p0 := p.global_position
	while t < 40.0 and not p.dead:
		p.throttle = 1.0
		p.in_pitch = 0.45 if p.speed > 22.0 else 0.0
		p.in_roll = clampf(-p.global_transform.basis.x.y * -2.0, -1, 1) if not g.na_vode() else 0.0
		s.advance(1.0 / 60.0)
		t += 1.0 / 60.0
		if fmod(t, 1.0) < 1.0 / 60.0: log.call("vzlet", t)
		if not g.na_vode() and p.global_position.y - p0.y > 12.0: break
	print("VODA ", rid, " vzlet ", not g.na_vode() and not p.dead, " po ", snappedf(t, 0.1), " s, ", int(p.global_position.distance_to(p0)), " m")
	get_tree().quit()

class Klid extends Bot:
	func control(_dt: float) -> void: pass
