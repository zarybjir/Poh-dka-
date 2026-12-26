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
	if ph == "land" or ph == "takeoff" or a.gear.field:
		_field(dt, a, ph)
		sim.fire_guns(false, dt)
		return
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

## Vzlet, přiblížení a dosednutí
var _leg := 0
func _field(dt: float, a: Aircraft, ph: String) -> void:
	var g := a.gear
	var vs: float = a.stats.vstall
	if g.field:
		_leg = 0
		a.in_roll = 0.0
		var to := -g.field.local(a.global_position).z * 0.04 + rad_to_deg(Vector2(a.fwd().x, a.fwd().z).angle_to(Vector2(g.field.dir.x, g.field.dir.z))) * 0.10
		if ph == "land":
			a.throttle = 0.0 if not g.field.deck or g.hooked or a.speed < 20.0 or not g.landed else 1.0
			a.in_brake = not g.field.deck
			a.in_pitch = 0.0
			a.in_yaw = clampf(to, -1.0, 1.0)
		elif g.served:
			a.throttle = 1.0
			a.in_pitch = 0.6 if a.speed > vs * 1.12 else 0.0
			a.in_yaw = clampf(to, -1.0, 1.0) if not g.field.deck else 0.0
		return
	if ph == "takeoff":
		a.throttle = 1.0
		p.steer(p.avoid((a.vel.normalized() * Vector3(1, 0, 1) + Vector3(0, 0.22 if a.speed > vs * 1.4 else 0.06, 0)).normalized()))
		return
	var f: Field = sim.mission._land_field()
	var l := f.local(a.global_position)
	var ahead := f.aim() - l.x # metry do bodu dotyku
	var gp := a.global_position
	if _leg == 0:
		# odlet na začátek přiblížení, na místě vyhovuje rovnou
		var far := f.path(4200.0) + Vector3(0, 90, 0)
		if ahead > 700.0 and gp.distance_to(f.path(clampf(ahead, 0.0, 4500.0))) < maxf(ahead * 0.13, 200.0) and a.vel.dot(f.dir) > 0.0 or Vector2(gp.x - far.x, gp.z - far.z).length() < 450.0: _leg = 1
		p.steer(p.avoid((far - gp).normalized()))
		a.throttle = 0.7
		return
	var h := gp.y - f.pos.y - g.stand(0.0)
	var v0 := vs * (1.35 if ahead > 1300.0 else 1.2)
	a.throttle = clampf(0.38 + (v0 - a.speed) * 0.09, 0.0, 1.0)
	a.in_brake = a.speed > v0 * 1.25
	var look := ahead - 170.0
	var tp := f.path(look)
	if look < 0.0: tp += f.dir * -look
	tp.y += g.stand(0.0) * 0.5
	if f.deck:
		# na loď se drží sestupová rovina až nad palubu, před zádí není kam klesnout
		look = ahead - maxf(110.0, a.speed * 2.4)
		tp = f.path(maxf(look, 0.0)) + f.dir * maxf(-look, 0.0)
		tp.y = f.path(maxf(look, 0.0)).y + g.stand(0.0) + clampf((f.path(maxf(ahead, 0.0)).y + g.stand(0.0) - gp.y) * 4.0, -16.0, 24.0)
	elif ahead > 250.0: tp.y += clampf((f.path(ahead).y - gp.y) * 1.2, -40.0, 40.0)
	var want := tp - gp
	if h < (2.0 if f.deck else 6.0) and ahead < (40.0 if f.deck else 400.0):
		want = Vector3(f.dir.x, -0.010 - h * 0.008, f.dir.z) - f.right * l.z * 0.01
		if not f.deck: a.throttle = 0.0
	want = want.normalized()
	want += (want - a.vel.normalized()) * 1.5
	p.steer(want.normalized(), 1.0)
	if ahead < 320.0 and ahead > -200.0:
		# těsně před dosednutím jen drobné náklony
		var b := a.global_transform.basis
		var tilt := clampf(-(l.z * 0.02 + a.vel.dot(f.right) * 0.05), -0.16, 0.16)
		a.in_roll = clampf((tilt - atan2(-b.x.y, b.y.y)) * 2.5, -1.0, 1.0)
	if ahead < -500.0 or (f.deck and ahead < -90.0): _leg = 0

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
