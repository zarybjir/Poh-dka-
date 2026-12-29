extends Node3D
## Plynulost řízení a kamery: kmitání při plném přitažení, poloha letounu v obraze při nestejně dlouhých snímcích, hranice oblasti.
## Bez grafiky. --plane=p6 omezí na jeden letoun
var s: Sim
var bad := 0
const H := 1.0 / 60.0

func ok(c: bool, t: String) -> void:
	print("  " if c else "CHYBA ", t)
	if not c: bad += 1

## Hranice oblasti: oblouk místo skoku, i při plné rychlosti a šikmém příletu
func _edge(hi: float) -> void:
	for c: Array in [["p2", 0.0], ["p6", 0.0], ["p6", 0.7], ["p6", -1.2], ["p8", 0.5]]:
		var p := s.player
		p.stats = Planes.stats(c[0], {})
		p.assist = 1
		p.hp = p.max_hp
		p.spawn(Vector3(10500, hi, 2000), Vector3(cos(c[1]), 0, sin(c[1])), float(p.stats.vmax))
		var jump := 0.0
		var rot := 0.0
		var far := 0.0
		var inside := -1.0
		for i in 60 * 40:
			p.in_pitch = 0.0
			p.in_roll = 0.0
			p.throttle = 1.0
			var a := p.global_position
			var b := p.global_transform.basis.get_rotation_quaternion()
			s._tick(H)
			jump = maxf(jump, (p.global_position - a).length() - p.speed * H)
			rot = maxf(rot, b.angle_to(p.global_transform.basis.get_rotation_quaternion()))
			far = maxf(far, maxf(absf(p.global_position.x), absf(p.global_position.z)))
			if far > 12050.0 and inside < 0.0 and maxf(absf(p.global_position.x), absf(p.global_position.z)) < 11500.0: inside = i * H
		ok(jump < 3.0 and rot < 0.12 and far < 15400.0 and inside > 0.0 and not p.dead, "hranice %s %.1f: největší skok %.1f m, otočení za krok %.3f rad, nejdál %d m, zpět za %.0f s" % [c[0], c[1], jump, rot, int(far), inside])

## Letoun v obraze při nestejně dlouhých snímcích: kamera ho nesmí nechat poskakovat
func _cam(hi: float) -> void:
	var p := s.player
	seed(5)
	for c: Array in [["p2", 0.0, 0.0], ["p6", 0.0, 0.0], ["p6", 0.5, 0.4], ["p8", 0.6, 0.0], ["p7", 0.5, 0.5]]:
		p.stats = Planes.stats(c[0], {})
		p.spawn(Vector3(0, hi, 0), Vector3.RIGHT, float(p.stats.vmax) * 0.95)
		s.seats[0].snap_cam()
		s.shake = 0.0
		var o: Array[Vector2] = []
		var q := s.seats[0]
		for i in 200:
			var dt := s._even(1.0 / 60.0 + randf_range(-0.0025, 0.0025) + (0.012 if i % 47 == 46 else 0.0))
			p.in_pitch = c[1]
			p.in_roll = c[2]
			p.throttle = 1.0
			for k in maxi(1, ceili(dt * 60.0 - 0.01)): p.step(dt / maxi(1, ceili(dt * 60.0 - 0.01)))
			s.time += dt
			q._camera(dt)
			var l := q.cam.global_transform.affine_inverse() * p.global_position
			o.append(Vector2(l.x, l.y) / -l.z / tan(deg_to_rad(q.cam.fov) * 0.5) * 400.0)
		var j := 0.0
		for i in range(30, 199): j = maxf(j, (o[i + 1] - o[i] * 2.0 + o[i - 1]).length())
		ok(j < 1.6, "kamera %s %.1f/%.1f: největší trhnutí letounu v obraze %.2f bodu z 800" % [c[0], c[1], c[2], j])

func _ready() -> void:
	var a: Dictionary = Game.args
	Game.args.erase("bot")
	var w := World.new()
	add_child(w)
	var cfg: Dictionary = {region = a.get("region", "hallstatt"), weather = "jasno", sun_elev = 38.0, sun_az = 215.0, start = [0, 0, 1500, 20], plane = "p2", phases = [{t = "free", text = ""}]}
	await w.build(cfg)
	s = Sim.new()
	add_child(s)
	s.setup(w, cfg)
	s.set_process(false)
	s.mission.begin()
	while s.state != "play": s.advance(H)
	s.seats[0].dev = -9
	var hi: float = w.region.h_min + w.region.h_rng + 900.0
	for id: String in ["p1", "p2", "p3", "p4", "p5", "p6", "p7", "p8", "p9"]:
		if a.has("plane") and a.plane != id: continue
		var p := s.player
		p.stats = Planes.stats(id, {})
		p.sto = null
		for as_: int in [0, 1, 2]:
			p.assist = as_
			for m: Array in [["tah", 1.0, 0.0], ["tah+klon", 1.0, 0.5], ["tlak", -1.0, 0.0], ["zatáčka", 0.4, 1.0]]:
				for vk: float in [0.5, 1.0]:
					p.spawn(Vector3(0, hi, 0), Vector3.RIGHT, float(p.stats.vmax) * vk)
					p.throttle = 1.0
					p.in_yaw = 0.0
					var pr := 0.0
					var pd := 0.0
					var turn := 0
					var amp := 0.0
					var big := 0.0
					for i in 240:
						p.in_pitch = m[1]
						p.in_roll = m[2]
						p.step(H)
						if i > 40:
							var d := p.omega.x - pr
							big = maxf(big, absf(d))
							if d * pd < 0.0 and absf(d) > 0.002:
								turn += 1
								amp = maxf(amp, absf(d))
							if absf(d) > 0.002: pd = d
						pr = p.omega.x
					if turn > 14 or big > 0.12: ok(false, "%s asistence %d %s %d %%: obratů %d, skok %.3f rad/s, největší %.3f" % [id, as_, m[0], int(vk * 100), turn, amp, big])
	_edge(hi)
	_cam(hi)
	print("VÝSLEDEK chyb ", bad)
	get_tree().quit(1 if bad else 0)
