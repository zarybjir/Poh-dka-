class_name Sim
extends Node3D
## Průběh letu: hráč, protivníci, kamera, body a výsledek.

signal over(result: Dictionary)

var world: World
var cfg := {}
var player: Aircraft
var pilots: Array[Pilot] = []
var enemies: Array[Node3D] = []
var allies: Array[Node3D] = []
var rings: Rings
var combat: Combat
var fx: Fx
var tricks: Tricks
var hud: Hud
var cam: Camera3D
var mission: Mission
var score := 0
var time := 0.0
var kills := 0
var state := "intro" # intro, play, end, photo, pause
var end_t := 0.0
var shake := 0.0
var lock_target: Node3D
var lock_t := 0.0
var locked := false
var _gun_i := 0
var _gun_acc := 0.0
var _firing := false
var _cam_rot := Quaternion.IDENTITY
var _cam_pos := Vector3.ZERO
var _look := Vector2.ZERO
var rush := 0.0 # 0..1, rychlý let blízko země nebo stěny
var _clr := 999.0
var _pass_cd := 0.0
var cam_mode := 0
var gauges: Gauges
var cam_dist := 1.0
var bot: Bot
var missiles_max := 4
var missiles_left := 4
var flares_left := 6
var missile_cd := 0.0
var muzzle: Array[MeshInstance3D] = []
var _missile_t := -99.0
var black := 0.0
var red := 0.0
var respawns := 0
var checkpoint := {}
var heat := 0.0
var overheat := false
var pull_up := false
var ghost: Ghost
var intro_t := 0.0
var _warn_t := 0.0
var therm := 0.0
var slow := 1.0
var weapons := true
var last_cause := ""
var rivals: Array[Aircraft] = []

func setup(w: World, c: Dictionary) -> void:
	world = w
	cfg = c
	cam = Camera3D.new()
	cam.near = 0.35
	cam.far = 72000.0
	cam.fov = 62.0
	add_child(cam)
	cam.make_current()
	fx = Fx.new()
	add_child(fx)
	fx.setup(self)
	combat = Combat.new()
	add_child(combat)
	combat.setup(self)
	var st := Planes.stats(cfg.get("plane", Game.save.plane), cfg.get("upgrades", {}))
	player = Aircraft.new()
	player.is_player = true
	add_child(player)
	player.setup(self, st)
	player.assist = Game.opt.assist
	Planes.apply_paint(player, cfg.get("plane", Game.save.plane))
	gauges = Gauges.new()
	player.model.add_child(gauges)
	gauges.setup(self, player)
	missiles_max = st.get("missiles", 4)
	missiles_left = missiles_max
	flares_left = st.get("flares", 6)
	for g in player.guns:
		var m := fx.muzzle_node()
		g.add_child(m)
		muzzle.append(m)
	tricks = Tricks.new()
	tricks.setup(player, self)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	tricks.done.connect(func(n: String, p: int, m: int) -> void:
		hud.trick(n, p, m)
		Sfx.play("trick_ok", 0.0, 1.0 + 0.06 * m)
		if m == 3 or m == 6: Sfx.say("aerobatics")
		mission.on_trick(n))
	tricks.ended.connect(func(t: int) -> void: hud.trick_end(t))
	player.damaged.connect(_on_damage)
	player.destroyed.connect(func(_a: Aircraft) -> void:
		mission.on_player_down())
	mission = Mission.new()
	mission.setup(self, cfg)
	if cfg.has("bot") or Game.args.has("bot"):
		bot = Bot.new()
		bot.setup(self)
	_cam_rot = player.global_transform.basis.get_rotation_quaternion()
	_cam_pos = player.global_position
	world.update(player.global_position, 0.0)
	gauges.update(0.0) # ciferníky se vykreslí už při načítání

func team_targets(t: int) -> Array[Node3D]:
	return allies if t == 0 else enemies

func nearest_target(t: int, p: Vector3, maxd: float) -> Node3D:
	var best: Node3D = null
	var bd := maxd
	for n in team_targets(t):
		if n.dead: continue
		var d := n.global_position.distance_to(p)
		if d < bd:
			bd = d
			best = n
	return best

func add_enemy(n: Node3D) -> void:
	enemies.append(n)

func spawn_plane(type: String, p: Vector3, dir: Vector3, team: int, skill: float, tgt: Node3D = null) -> Aircraft:
	var a := Aircraft.new()
	add_child(a)
	a.setup(self, Planes.enemy(type))
	a.team = team
	a.spawn(p, dir, float(a.stats.vmax) * 0.75)
	a.worth = a.stats.get("worth", 200)
	var pl := Pilot.new()
	pl.setup(a, self, skill)
	pl.target = tgt
	pilots.append(pl)
	a.set_meta("pilot", pl)
	(enemies if team == 1 else allies).append(a)
	a.destroyed.connect(func(x: Aircraft) -> void: on_kill(x, x.last_hit_by))
	return a

func spawn_target(k: String, p: Vector3, skill := 0.5) -> Target:
	var t := Target.new()
	add_child(t)
	t.setup(self, k, p)
	t.skill = skill
	enemies.append(t)
	return t

func spawn_capital(type: String, p: Vector3, dir: Vector3, team: int, route: Array[Vector3], skill := 0.5) -> Capital:
	var c := Capital.new()
	add_child(c)
	c.team = team
	var st := Planes.capital(type)
	c.setup(self, st.kind, st)
	c.global_position = p
	c.look_at(p + dir, Vector3.UP)
	c.vel = dir.normalized() * c.speed
	c.route = route
	c.skill = skill
	(enemies if team == 1 else allies).append(c)
	return c

func updraft(p: Vector3) -> float:
	return _slopes(p) + world.mrak.draft(p)

func _slopes(p: Vector3) -> float:
	if maxf(absf(p.x), absf(p.z)) > 12000.0: return 0.0
	var agl := p.y - world.region.ground(p.x, p.z)
	if agl > 900.0 or agl < 0.0: return 0.0
	var n := world.region.normal(p.x, p.z)
	# závětří a návětří hřebenů
	var ridge := -(world.wind.x * n.x + world.wind.z * n.z) * 1.6
	# osluněné svahy
	var th: float = maxf(n.dot(world.sun_dir) - 0.6, 0.0) * 9.0 * (1.0 - world.winter) * (1.0 - world.weather.over)
	return clampf((ridge + th) * smoothstep(900.0, 150.0, agl), -7.0, 9.0)

func add_score(n: int) -> void:
	score += n
	if hud: hud.score_pop = 1.0

func add_shake(s: float) -> void:
	shake = minf(shake + s, 1.6)

func can_fire(_a: Aircraft) -> bool:
	return state == "play"

func can_missile() -> bool:
	if state != "play" or time - _missile_t < 5.0: return false
	_missile_t = time
	return true

func gun_sound(a: Aircraft) -> void:
	Sfx.gun3d(a)

func on_player_hit(_t: Node3D) -> void:
	hud.hit_mark = 1.0
	Sfx.play("ui_move", -14.0, 1.7)

func on_kill(t: Node3D, by: Node) -> void:
	if t.team != 1:
		mission.on_ally_down(t)
		return
	if by == player or by == null and player.last_hit_t >= -98.0:
		kills += 1
		var c := maxi(1, tricks.combo)
		add_score(int(t.worth) * c)
		hud.kill(t.label, int(t.worth) * c)
		if t.kind == "air": Sfx.say("target_destroyed")
	mission.on_kill(t)

func on_part_down(c: Capital, alive: int) -> void:
	hud.message("Slabé místo zničeno. Zbývá: %d" % alive if alive > 0 else c.label + " padá")
	if c.kind == "airship":
		if alive == 2: Sfx.say("boss", true, 3)
		elif alive == 0: Sfx.say("boss", true, 4)

func _on_damage(_a: Aircraft, d: float) -> void:
	hud.hurt = minf(hud.hurt + d * 0.03, 1.0)
	add_shake(minf(d * 0.02, 0.5))
	Game.rumble(0.3, minf(0.2 + d * 0.02, 1.0), 0.18)
	Sfx.play("bullet_hit_metal", -3.0)
	if player.last_hit_by and player.last_hit_by is Node3D: hud.hit_from((player.last_hit_by as Node3D).global_position)
	var f := player.hp / player.max_hp
	if f < 0.25: Sfx.say("critical_damage")
	elif f < 0.55: Sfx.say("engine_damaged")

func _process(dt: float) -> void:
	if state == "pause" or state == "photo": return
	dt = _even(minf(dt, 0.05))
	advance(dt)
	render(dt)

## Vyrovná drobné kolísání času mezi snímky, aby pohyb neposkakoval. Součet času zůstává přesný.
var _ev := 0.0
var _ev_e := 0.0
func _even(dt: float) -> float:
	if _ev <= 0.0 or dt > 0.045 or dt > _ev * 2.2:
		if _ev <= 0.0: _ev = dt
		return dt
	_ev = lerpf(_ev, dt, 0.08)
	var out := _ev + clampf((_ev_e + dt - _ev) * 0.1, -0.1 * _ev, 0.1 * _ev)
	_ev_e += dt - out
	return maxf(out, 0.001)

func advance(dt: float) -> void:
	var sdt := dt * slow
	if state == "intro":
		var t0 := intro_t
		intro_t += dt
		if not mission.rivals.is_empty() or cfg.get("time_attack", false):
			for k in 3:
				if t0 < 0.3 + k and intro_t >= 0.3 + k: Sfx.play("countdown_beep")
			hud.count = 3 - int(clampf(intro_t - 0.3, 0.0, 2.99))
	if state in ["play", "end", "intro"]:
		if state == "play":
			time += sdt
			if bot: bot.control(sdt)
			else: _input_player(sdt)
		elif state == "intro":
			player.throttle = 0.75
			player.in_pitch = 0.0
			player.in_roll = 0.0
			player.in_yaw = 0.0
		var n := maxi(1, ceili(sdt * 60.0 - 0.01))
		for i in n: _tick(sdt / n)

func _tick(h: float) -> void:
	var p0 := player.global_position
	player.step(h)
	for p in pilots: p.think(h) if state != "intro" else null
	for e in enemies + allies:
		if e != player and not e.gone and not e in rivals: e.step(h)
	combat.step(h)
	if not player.dead:
		if rings and state == "play": rings.step(p0, player.global_position)
		if state == "play":
			tricks.step(h)
			_player_env(h)
			_lock(h)
		_collide()
	if state == "play": mission.step(h)
	elif state == "end":
		end_t += h
	# úklid
	for arr: Array[Node3D] in [enemies, allies]:
		var i := arr.size() - 1
		while i >= 0:
			var e: Node3D = arr[i]
			if e.gone and e != player:
				if e is Aircraft: (e as Aircraft).free_fx()
				arr.remove_at(i)
				for k in range(pilots.size() - 1, -1, -1):
					if pilots[k].a == e: pilots.remove_at(k)
				e.queue_free()
			i -= 1

func _input_player(dt: float) -> void:
	var i := Game.read_flight()
	player.in_pitch = i.pitch
	player.in_roll = i.roll
	player.in_yaw = i.yaw
	player.throttle = clampf(player.throttle + i.throttle * dt * 0.8, 0.0, 1.0)
	player.in_boost = i.boost
	player.in_brake = i.brake
	player.smoke_on = i.smoke != player.smoke_on
	_look = _look.lerp(i.look, 1.0 - exp(-dt * 9.0))
	if i.camera: cam_mode = (cam_mode + 1) % 3
	fire_guns(i.fire and weapons, dt)
	if i.missile: launch()
	if i.flare: flare()
	if i.target: cycle_target()

func fire_guns(on: bool, dt: float) -> void:
	missile_cd -= dt
	heat = maxf(heat - dt * 0.28, 0.0)
	if heat < 0.35: overheat = false
	if overheat or player.dead: on = false
	for m in muzzle: m.visible = false
	Sfx.player_gun(on, player.stats.get("cannon", false))
	_firing = on
	if not on: return
	heat += dt * (0.28 + float(player.stats.get("heat", 0.20)))
	if heat >= 1.0:
		overheat = true
		Sfx.play("ui_error")
	_gun_acc += float(player.stats.rof) * dt
	var bv: float = player.stats.bullet_v
	while _gun_acc >= 1.0:
		_gun_acc -= 1.0
		var g := player.guns.size()
		var o := player.global_transform * Vector3(2.0 if _gun_i % 2 else -2.0, -0.3, -2.0)
		if g > 0:
			_gun_i = (_gun_i + 1) % g
			o = player.guns[_gun_i].global_position
			if _gun_i < muzzle.size():
				muzzle[_gun_i].visible = true
				muzzle[_gun_i].rotation.z = randf() * TAU
		else: _gun_i += 1
		# sbíhavost 500 m a jemná pomoc při míření
		var aim := player.global_position + player.fwd() * 500.0
		var dir := (aim - o).normalized()
		var t := aim_target()
		if t:
			var want := (lead_point(t) - o).normalized()
			var ang := dir.angle_to(want)
			var cone := deg_to_rad([0.0, 2.2, 3.6][Game.opt.aim])
			if ang < cone and cone > 0.0: dir = dir.slerp(want, 0.85)
		dir = (dir + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 0.0018).normalized()
		combat.fire(o, player.vel + dir * bv, 0, player.stats.dmg, player)
	Game.rumble(0.12, 0.25, 0.06)
	shake = maxf(shake, 0.06)

func aim_target() -> Node3D:
	var best: Node3D = null
	var ba := deg_to_rad(6.0)
	for e in all_targets():
		var d := e.global_position - player.global_position
		if d.length() > 1500.0: continue
		var a := (lead_point(e) - player.global_position).angle_to(player.fwd())
		if a < ba:
			ba = a
			best = e
	return best

func all_targets() -> Array[Node3D]:
	var o: Array[Node3D] = []
	for e in enemies:
		if e.dead: continue
		if e is Capital and not (e as Capital).parts.is_empty():
			for p in (e as Capital).parts:
				if not p.dead: o.append(p)
		else: o.append(e)
	return o

func lead_point(t: Node3D) -> Vector3:
	var bv: float = player.stats.bullet_v
	var tv: Vector3 = t.vel
	var d := t.global_position - player.global_position
	var rel := tv - player.vel
	var eta := d.length() / bv
	for i in 2: eta = (d + rel * eta).length() / bv
	return t.global_position + rel * eta + Vector3(0, 4.9 * eta * eta, 0)

var _see := true
var _see_t := 0.0
func _lock(dt: float) -> void:
	if lock_target and (not is_instance_valid(lock_target) or lock_target.dead):
		lock_target = null
		lock_t = 0.0
		locked = false
	if lock_target == null: cycle_target(true)
	if lock_target == null or missiles_left <= 0 or not weapons:
		locked = false
		lock_t = 0.0
		Sfx.lock_tone(0)
		return
	var d := lock_target.global_position - player.global_position
	var ang := d.angle_to(player.fwd())
	var rng: float = player.stats.get("lock_range", 2400.0)
	_see_t -= dt
	if _see_t <= 0.0:
		_see_t = 0.2
		_see = sees(player.global_position, lock_target.global_position)
	if ang < deg_to_rad(16.0) and d.length() < rng and _see:
		lock_t += dt / float(player.stats.get("lock_time", 1.6))
	else: lock_t -= dt * 1.5
	lock_t = clampf(lock_t, 0.0, 1.0)
	locked = lock_t >= 1.0
	Sfx.lock_tone(2 if locked else (1 if lock_t > 0.05 else 0))

func cycle_target(auto := false) -> void:
	var l := all_targets()
	if l.is_empty():
		lock_target = null
		return
	var f := player.fwd()
	var p := player.global_position
	l.sort_custom(func(x: Node3D, y: Node3D) -> bool:
		var dx := x.global_position - p
		var dy := y.global_position - p
		return dx.length() * (1.4 - f.dot(dx.normalized())) < dy.length() * (1.4 - f.dot(dy.normalized())))
	if auto or lock_target == null: lock_target = l[0]
	else: lock_target = l[0] if l[0] != lock_target else l[1 % l.size()]
	lock_t = 0.0
	locked = false

func launch() -> void:
	if player.dead: return
	if lock_target != null and not is_instance_valid(lock_target): lock_target = null; locked = false
	if missiles_left <= 0 or missile_cd > 0.0 or not weapons: 
		Sfx.play("ui_error")
		return
	if not locked:
		hud.message("Cíl není zaměřen")
		Sfx.play("ui_error")
		return
	missiles_left -= 1
	missile_cd = 0.9
	var s := 1.0 if missiles_left % 2 else -1.0
	combat.fire_missile(player.global_transform * Vector3(3.0 * s, -0.9, 0), player.vel + player.fwd() * 40.0, lock_target, player, 0, float(player.stats.get("missile_dmg", 80.0)), 2.1, 330.0)
	add_shake(0.25)
	Game.rumble(0.5, 0.4, 0.25)

func flare() -> void:
	if player.dead: return
	if flares_left <= 0:
		Sfx.play("ui_error")
		return
	flares_left -= 1
	for i in 3:
		get_tree().create_timer(i * 0.12).timeout.connect(func() -> void:
			if is_instance_valid(player): combat.drop_flare(player.global_position + player.global_transform.basis.z * 5.0, player.vel * 0.75 + player.global_transform.basis * Vector3((i - 1) * 16.0, -14.0, 6.0)))

func _player_env(dt: float) -> void:
	var p := player.global_position
	var agl := p.y - world.region.surface(p.x, p.z)
	# varování před terénem
	var sp := maxf(player.speed, 20.0)
	var ahead := p + player.vel * 2.6
	pull_up = p.y > world.region.obstacle(p.x, p.z) and ahead.y < world.region.obstacle(ahead.x, ahead.z) + 8.0 and player.vel.y < -sp * 0.10 or world.region.raycast(p, player.vel / sp, sp * 2.4) > 0.0
	_warn_t -= dt
	if pull_up and _warn_t < 0.0:
		_warn_t = 0.8
		Sfx.play("warning_pullup", -4.0)
		if agl < 60.0: Sfx.say("low_altitude")
	if player.stalled and player.speed < float(player.stats.vstall) * 1.2: Sfx.say("stall")
	# přetížení
	if Game.opt.gforce:
		black = clampf(black + (maxf(player.g_load - 6.8, 0.0) * 0.20 - 0.35) * dt, 0.0, 0.85)
		red = clampf(red + (maxf(-player.g_load - 2.4, 0.0) * 0.35 - 0.5) * dt, 0.0, 0.7)
	if player.updraft > 3.0:
		therm += dt
		if therm > 2.5:
			therm = -40.0
			Sfx.say("thermal")
	# hranice oblasti
	var m := maxf(absf(p.x), absf(p.z))
	if m > 11300.0: hud.border = clampf((m - 11300.0) / 700.0, 0.0, 1.0)
	else: hud.border = 0.0
	if m > 12050.0:
		var c := Vector3(-p.x, 0, -p.z).normalized()
		var np := p + c * 200.0
		for k in 10: np.y = maxf(np.y, world.region.obstacle(np.x + c.x * k * 120.0, np.z + c.z * k * 120.0) + 120.0 - k * 6.0)
		player.spawn(np, c, player.speed)
		_cam_rot = player.global_transform.basis.get_rotation_quaternion()
	for ms in combat.missiles:
		if ms.target == player:
			Sfx.say("missile_warning")
			break

var _tree_t := 0.0
func _collide() -> void:
	var p := player.global_position
	var reg := world.region
	var h := reg.obstacle(p.x, p.z)
	var b := player.global_transform.basis
	var lowest := h
	for q: Vector3 in [p + b.x * 4.0, p - b.x * 4.0, p - b.z * 3.5]:
		lowest = maxf(lowest, reg.obstacle(q.x, q.z) - (q.y - p.y))
	if p.y < lowest + 1.3:
		var n := reg.normal(p.x, p.z) if not reg.is_water(p.x, p.z) else Vector3.UP
		var into := -player.vel.dot(n)
		if player.god:
			player.global_position.y = lowest + 3.0
			player.vel += n * maxf(into, 0.0) * 1.2
			return
		if into > 16.0 or b.y.dot(n) < 0.55 or cfg.get("hard", false):
			player.global_position.y = lowest + 1.3
			last_cause = "terén"
			crash()
		else:
			# otření o zem
			player.global_position.y = lowest + 1.8
			player.vel += n * (maxf(into, 0.0) * 1.25 + 2.0)
			player.vel *= 0.985
			player.hit(4.0 + into * 0.8, p, null)
			fx.ground_hit(p, reg.is_water(p.x, p.z))
			add_shake(0.6)
		return
	# koruny stromů
	if p.y < h + 14.0:
		var m := reg.mask(p.x, p.z)
		if m.r > 0.55 and p.y < h + 4.0 + 13.0 * m.r and time - _tree_t > 0.066:
			_tree_t = time
			player.hit(3.0, p, null)
			player.vel *= 0.985
			add_shake(0.35)
	if world.buildings and world.buildings.has_method("hit_test") and world.buildings.hit_test(p): crash()
	for e in enemies + allies:
		if e == player or e.gone or e.dead or e in rivals: continue
		var r: float = e.radius * 0.6 + 3.0
		if e is Capital:
			if (e as Capital).test_hit(p):
				last_cause = "srážka"
				crash()
		elif e.global_position.distance_squared_to(p) < r * r:
			e.hit(60.0, p, player)
			player.hit(45.0, p, null)

func crash() -> void:
	if player.dead: return
	player.dead = true
	player.gone = true
	player.hp = 0.0
	player.visible = false
	fx.explosion(player.global_position, 2.4, true)
	Sfx.play("crash")
	Game.rumble(1.0, 1.0, 0.7)
	player.destroyed.emit(player)

func respawn(p: Vector3, dir: Vector3) -> void:
	respawns += 1
	player.dead = false
	player.gone = false
	player.visible = true
	player.on_fire = false
	for b in player.burners: b.queue_free()
	player.burners.clear()
	player.hp = player.max_hp
	player.boost = 1.0
	player.throttle = 0.8
	for m in player.mats: m.set_shader_parameter("soot", 0.0)
	player.spawn(p, dir, float(player.stats.vmax) * 0.7)
	missiles_left = maxi(missiles_left, missiles_max / 2)
	flares_left = maxi(flares_left, 3)
	tricks.reset()
	black = 0.0
	_cam_rot = player.global_transform.basis.get_rotation_quaternion()

func finish(win: bool, extra := {}) -> void:
	if state == "end": return
	state = "end"
	end_t = 0.0
	Sfx.player_gun(false, false)
	Sfx.lock_stop()
	for m in muzzle: m.visible = false
	var r := {win = win, score = score, time = time, kills = kills, tricks = tricks.total, counts = tricks.counts, shots = combat.shots, hits = combat.hits, respawns = respawns}
	if rings: r.merge({rings = rings.n_pass, rings_total = rings.data.size()})
	if not mission.rivals.is_empty(): r.place = mission.place
	r.merge(extra)
	player.in_pitch = 0.0
	player.in_roll = 0.0
	player.in_yaw = 0.0
	player.god = win
	over.emit(r)

func render(dt: float) -> void:
	for e in enemies + allies:
		if e is Aircraft and not e.gone: (e as Aircraft).visual(dt)
	combat.draw_tracers()
	_camera(dt)
	_in_cloud(dt)
	world.update(cam.global_position, dt)
	shake = maxf(shake - dt * 1.7, 0.0)
	_near_ground(dt)
	Sfx.engine(player, dt, self)

## Mrak kolem kamery: mlha mezi kamerou a letadlem, stín letadla na mracích a hlášení
var _cl_said := 0
func _in_cloud(_dt: float) -> void:
	var c := world.clouds
	if c == null: return
	var b := player.global_transform.basis.orthonormalized()
	var L: float = player.stats.get("length", 9.0)
	var W: float = player.stats.get("span", L * 1.05)
	var on := not player.gone
	c.planes[0] = Vector4(player.global_position.x, player.global_position.y, player.global_position.z, W * 0.5 if on else 0.0)
	c.planes[1] = Vector4(b.x.x, b.x.y, b.x.z, 0.0)
	c.planes[2] = Vector4(b.z.x, b.z.y, b.z.z, L * 0.5)
	c.kind.y = 0.22 if cam_mode != 1 else 1.0
	c.kind.z = cam.global_position.distance_to(player.global_position) if cam_mode != 1 else 2.0
	c.kind.w = 1.0 if world.in_cloud(cam.global_position) > 0.0 else 0.0
	if state != "play": return
	if player.ice > 0.35 and _cl_said == 0:
		_cl_said = 1
		hud.message("Na křídlech roste námraza, v teplejším vzduchu odpadne", Style.BLU)
	elif player.ice < 0.05: _cl_said = 0

## Vidí jedno letadlo druhé, nebo je mezi nimi mrak?
func sees(a: Vector3, b: Vector3) -> bool: return world.mrak.between(a, b) < 3.0

## Blízkost země a stěn: řídí záběr kamery, zvuk větru, prach a tříšť
func _near_ground(dt: float) -> void:
	var reg := world.region
	var p := player.global_position
	var side := player.vel.cross(Vector3.UP).normalized() * 55.0
	var agl := p.y - reg.obstacle(p.x, p.z)
	var c := agl
	for s: float in [-1.0, 1.0]:
		# stěna po straně: čím výš nad letadlo sahá, tím je blíž
		var over_ := reg.obstacle(p.x + side.x * s, p.z + side.z * s) - p.y
		c = minf(c, 55.0 + clampf(-over_, 0.0, 400.0) * 0.8)
	var on := not player.gone and state in ["play", "end"]
	var sp := smoothstep(0.42, 0.95, player.speed / float(player.stats.vmax))
	var tgt := (1.0 - smoothstep(20.0, 230.0, c)) * sp if on else 0.0
	rush = lerpf(rush, tgt, 1.0 - exp(-dt * 2.6))
	if world.precip: world.precip.rush = rush
	# svist při minutí hřebene, stěny nebo stromu v nejbližším bodě
	_pass_cd -= dt
	if on and _pass_cd <= 0.0 and c > _clr + 0.2 and _clr < 48.0 and sp > 0.3:
		_pass_cd = 0.7
		Sfx.play("near_pass", lerpf(-3.0, -15.0, clampf(_clr / 48.0, 0.0, 1.0)), randf_range(0.85, 1.2))
	_clr = c
	fx.wash(player, agl, reg.is_water(p.x, p.z), on)

func _camera(dt: float) -> void:
	var t := player.global_transform
	if player.gone:
		cam.global_position += Vector3(0, 6.0, 0) * dt
		cam.look_at(player.global_position, Vector3.UP)
		return
	var target := t.basis.orthonormalized().get_rotation_quaternion()
	# kamera drží část náklonu, aby horizont nebyl tak divoký
	var k := 1.0 - exp(-dt * 5.2)
	_cam_rot = _cam_rot.slerp(target, k)
	var b := Basis(_cam_rot)
	var L: float = player.stats.get("length", 9.0)
	var sp := clampf(player.speed / float(player.stats.vmax), 0.0, 1.6)
	var fov: float = Game.opt.fov + 10.0 * smoothstep(0.5, 1.3, sp) + (6.0 if player.in_boost and player.boost > 0.0 else 0.0) + 12.0 * rush
	cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-dt * 4.0))
	var sh := shake * shake
	var turb := smoothstep(0.8, 1.4, sp) * 0.006 + (0.03 if player.stalled else 0.0)
	var nz := Vector3(sin(time * 61.0) + sin(time * 37.0), sin(time * 53.0) + sin(time * 71.0), sin(time * 47.0)) * (sh * 0.13 + turb) * float(Game.opt.shake)
	# turbulence u země: pomalé pohupování, ne chvění obrazu
	var bf := rush * float(Game.opt.shake)
	nz += Vector3(sin(time * 8.3) + sin(time * 5.1 + 1.0), sin(time * 9.7 + 2.0) + sin(time * 6.4), 0.0) * 0.022 * bf
	b = b * Basis(Vector3.FORWARD, (sin(time * 6.9) + sin(time * 4.3 + 0.7)) * 0.0035 * bf)
	var look := Basis(Vector3.UP, -_look.x * 2.6) * Basis(Vector3.RIGHT, -_look.y * 1.2)
	if state == "intro":
		# nájezd kamery kolem letadla
		var f := clampf(intro_t / 3.2, 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, f)
		var ang := lerpf(2.5, 0.0, e)
		var off := Basis(Vector3.UP, ang) * Vector3(0, lerpf(0.6, L * 0.30, e), lerpf(L * 0.95, L * 1.55, e))
		var cb := t.basis.orthonormalized()
		cam.global_position = t.origin + cb * off
		var fw := t.origin + cb * Vector3(0, lerpf(0.0, L * 0.12, e), lerpf(0.0, -L * 2.0, e))
		cam.look_at(fw, cb.y)
		_cam_rot = target
		return
	cam.near = 0.06 if cam_mode == 1 else 0.35
	gauges.cockpit(cam_mode == 1)
	if cam_mode == 1:
		var cp := t.origin + t.basis * Vector3(0, 1.1, -0.4)
		var cc := player.model.find_child("CockpitCam", true, false) as Node3D
		if cc: cp = cc.global_position + t.basis * (player.stats.get("eye", Vector3.ZERO) as Vector3)
		# pohled mírně dolů, aby byla vidět palubní deska
		cam.global_transform = Transform3D(t.basis.orthonormalized() * look * Basis(Vector3.RIGHT, -deg_to_rad(float(player.stats.get("tilt", 4.0)))), cp + t.basis * nz * 0.4)
		gauges.update(dt)
	else:
		var dist := L * (1.62 if cam_mode == 0 else 2.5) * (1.0 + 0.10 * sp) * (1.0 - 0.12 * rush)
		var o := b * look * Vector3(0, L * 0.30, dist)
		cam.global_position = t.origin + o + b * nz
		cam.global_transform.basis = b * look * Basis(Vector3.RIGHT, -0.055)
	var gy := world.region.obstacle(cam.global_position.x, cam.global_position.z) + 1.5
	if cam.global_position.y < gy: cam.global_position.y = gy

func cleanup() -> void:
	Sfx.stop_flight()
