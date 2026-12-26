class_name Bot
extends RefCounted
## Automatický pilot pro testy: prolétá kruhy, útočí a plní akrobacii.

var sim: Seat
var p: Pilot
var t := 0.0
var _trick_t := 0.0

func setup(s: Seat) -> void:
	sim = s
	p = Pilot.new()
	p.setup(s.player, s.sim, 0.95)
	p.min_agl = 55.0

func control(dt: float) -> void:
	t += dt
	var a := sim.player
	if a.dead: return
	a.in_brake = false
	a.in_boost = false
	a.in_yaw = 0.0
	var fire := false
	var m := sim.mission
	var ph: String = m.ph.get("t", "")
	if m is Battle:
		var bt := m as Battle
		ph = "rings" if bt.mode == "race" else "kill"
		if bt.mode == "zones":
			# bez soupeře poblízku letí obsadit oblast
			var z := bt.zone_for(a.global_position, sim.team, sim.idx * 64)
			var near := sim.sim.nearest_target(1 - sim.team, a.global_position, 1500.0)
			if near == null and not z.is_empty():
				p.steer(p.avoid((z.pos + Vector3(sin(t * 0.4) * 300.0, 330.0, cos(t * 0.4) * 300.0) - a.global_position).normalized()))
				a.throttle = 0.8
				sim.fire_guns(false, dt)
				return
	if ph == "tutorial": ph = {"rings": "rings", "guns": "kill", "missile": "kill", "trick": "tricks"}.get(Mission.TUT[m.tut_i].c, "wiggle")
	if ph == "rings" and sim.rings and sim.rings.next < sim.rings.data.size():
		var d := sim.rings.current()
		var o: Vector3 = a.global_position - d.pos
		var along: float = -o.dot(d.dir)
		var ap: Vector3 = d.pos - d.dir * clampf(along * 0.42, 0.0, 700.0)
		if along < 60.0: ap = d.pos + d.dir * 60.0
		var dir := (ap - a.global_position).normalized()
		# spojnice vede svahem: let podél osy trati
		if along > 150.0 and sim.world.region.raycast(a.global_position, dir, (ap - a.global_position).length()) > 0.0:
			var off := sim.rings.curve.get_closest_offset(a.global_position)
			var f := sim.rings.path_at(off + a.speed * 2.6)
			f.y = maxf(f.y, sim.world.region.obstacle(f.x, f.z) + 60.0)
			dir = (f - a.global_position).normalized()
		# korekce boční rychlosti
		dir = (dir - (a.vel.normalized() - dir) * 0.6).normalized()
		var hz := sim.world.region.raycast(a.global_position, a.vel.normalized(), a.speed * 3.2)
		if hz > 0.0 and hz < along + 40.0: dir = p.avoid(dir)
		p.steer(dir, 1.35)
		var ang := dir.angle_to(a.fwd())
		a.throttle = 1.0 if ang < 0.25 else 0.55
		a.in_brake = ang > 0.7 and a.speed > 90.0
		a.in_boost = ang < 0.08 and along > 700.0
	elif ph in ["kill", "boss", "escort", "endless"]:
		var tg: Node3D = null
		var best := 1e9
		for e in sim.all_targets():
			var dd: float = e.global_position.distance_to(a.global_position)
			if m.ph.has("guard") and e is Capital: dd *= 0.2
			if dd < best:
				best = dd
				tg = e
		if tg:
			p.target = tg
			p.mode = "attack"
			p.a.team = sim.team
			var sp := a.stats.duplicate()
			p.think(dt)
			a.stats = sp
			p._burst = 0.0
			fire = (sim.lead_point(tg) - a.global_position).angle_to(a.fwd()) < 0.05 and best < 1100.0
			sim.lock_target = tg
			if sim.locked and best < 1800.0 and sim.missile_cd <= 0.0 and int(t) % 3 == 0 and sim.missiles_left > 0: sim.launch()
		else:
			p.mode = "route"
			p.route = [Vector3(0, a.global_position.y, 0), Vector3(3000, a.global_position.y, 3000)] as Array[Vector3]
			p.think(dt)
		if sim.combat.threat_to(a) < 700.0 and int(t * 10.0) % 12 == 0 and sim.flares_left > 0: sim.flare()
	elif ph == "tricks":
		_tricks(dt, a)
	elif ph == "wiggle":
		a.in_pitch = sin(t) * 0.4
		a.in_roll = sin(t * 0.7) * 0.5
		a.in_yaw = sin(t * 0.9)
		a.in_boost = true
		a.in_brake = fmod(t, 6.0) > 4.0
		if fmod(t, 5.0) < dt and Mission.TUT[m.tut_i].c == "flare": sim.flare()
		if a.global_position.y - sim.world.region.obstacle(a.global_position.x, a.global_position.z) < 260.0 or a.fwd().y < -0.3: p.steer(p.avoid(Vector3(a.fwd().x, 0.4, a.fwd().z).normalized()))
	else:
		p.mode = "route"
		p.think(dt)
	sim.fire_guns(fire and sim.weapons, dt)

var _tphase := ""
var _tacc := 0.0
func _tricks(dt: float, a: Aircraft) -> void:
	var agl := a.global_position.y - sim.world.region.obstacle(a.global_position.x, a.global_position.z)
	var b := a.global_transform.basis
	a.assist = 1
	var need: Array = sim.mission.trick_need.keys()
	match _tphase:
		"":
			# srovnat, nastoupat, nabrat rychlost
			var h := Vector3(a.fwd().x, 0, a.fwd().z).normalized()
			var pp := a.global_position
			if maxf(absf(pp.x), absf(pp.z)) > 8500.0: h = Vector3(-pp.x, 0, -pp.z).normalized()
			p.steer(p.avoid((h + Vector3(0, 0.25 if agl < 750.0 else 0.0, 0)).normalized()))
			a.throttle = 1.0
			_trick_t += dt
			if agl > 600.0 and _trick_t > 2.0 and b.y.y > 0.96 and absf(a.fwd().y) < 0.12 and a.speed > float(a.stats.vstall) * 2.6:
				_trick_t = 0.0
				_tacc = 0.0
				_tphase = need[0] if need.size() > 0 else ["loop", "roll", "immel"][randi() % 3]
				if not _tphase in ["loop", "roll", "immel", "knife", "inverted", "splits", "hammer", "barrel"]: _tphase = "loop"
		"loop":
			a.in_boost = true
			a.in_roll = 0.0
			a.in_pitch = 1.0
			_tacc += a.omega.x * dt
			if _tacc > TAU * 1.0: _tphase = ""
		"immel":
			a.in_boost = true
			if _tacc < PI * 0.97:
				a.in_pitch = 1.0
				a.in_roll = 0.0
				_tacc += a.omega.x * dt
			else:
				a.in_pitch = 0.0
				a.in_roll = 1.0
				if b.y.y > 0.9: _tphase = ""
		"splits":
			if _tacc == 0.0:
				a.in_pitch = 0.0
				a.in_roll = 1.0
				if b.y.y < -0.93: _tacc = 0.01
			else:
				a.in_roll = 0.0
				a.in_pitch = 1.0
				a.throttle = 0.5
				_tacc += a.omega.x * dt
				if _tacc > PI: _tphase = ""
		"roll", "barrel":
			a.in_roll = 1.0
			a.in_pitch = 0.5 if _tphase == "barrel" else 0.0
			_tacc += absf(a.omega.z) * dt
			if _tacc > TAU * 1.05: _tphase = ""
		"knife", "inverted":
			var tgt := deg_to_rad(85.0) if _tphase == "knife" else PI
			var bank := atan2(-b.x.y, b.y.y)
			a.in_roll = clampf(angle_difference(bank, tgt) * 2.0, -1.0, 1.0)
			a.in_pitch = 0.0 if _tphase == "knife" else (-0.25 if a.fwd().y < 0.05 else 0.0)
			a.in_yaw = -0.6 if _tphase == "knife" and a.fwd().y < 0.05 else 0.0
			_tacc += dt
			if _tacc > 5.0 or agl < 300.0: _tphase = ""
		"hammer":
			_tacc += dt
			if a.speed > float(a.stats.vstall) * 1.25 and a.fwd().y > -0.2:
				a.in_pitch = clampf((0.99 - a.fwd().y) * 3.0, 0.0, 1.0)
				a.throttle = 0.25
			else: a.in_yaw = 1.0
			if _tacc > 14.0 or a.fwd().y < -0.75: _tphase = ""
