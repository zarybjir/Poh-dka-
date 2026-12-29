class_name Sim
extends Node3D
## Průběh letu: svět, letadla, boj a výsledek. Co patří jednomu hráči, drží Seat.

signal over(result: Dictionary)

var world: World
var cfg := {}
var pilots: Array[Pilot] = []
var enemies: Array[Node3D] = []
var allies: Array[Node3D] = []
var combat: Combat
var fx: Fx
var mission: Mission
var rec: Recorder # záznam letu
var time := 0.0
var state := "intro" # intro, play, end, photo, pause
var end_t := 0.0
var _missile_t := -99.0
var intro_t := 0.0
var slow := 1.0
var weapons := true
var rivals: Array[Aircraft] = []

var seats: Array[Seat] = []
var ghost: Ghost
var provoz: Provoz # ostatní letadla ve volném letu
var split: SplitView # rozdělená obrazovka
var rybar: Rybar # člun a rybaření, jen s obojživelným letounem

# Mise, nabídky a zkoušky pracují s prvním hráčem.
var player: Aircraft:
	get: return seats[0].player
	set(v): seats[0].player = v
var rings: Rings:
	get: return seats[0].rings
	set(v): seats[0].rings = v
var tricks: Tricks:
	get: return seats[0].tricks
	set(v): seats[0].tricks = v
var hud: Hud:
	get: return seats[0].hud
	set(v): seats[0].hud = v
var cam: Camera3D:
	get: return seats[0].cam
	set(v): seats[0].cam = v
var score: int:
	get: return seats[0].score
	set(v): seats[0].score = v
var kills: int:
	get: return seats[0].kills
	set(v): seats[0].kills = v
var shake: float:
	get: return seats[0].shake
	set(v): seats[0].shake = v
var gauges: Gauges:
	get: return seats[0].gauges
	set(v): seats[0].gauges = v
var bot: Bot:
	get: return seats[0].bot
	set(v): seats[0].bot = v
var missiles_max: int:
	get: return seats[0].missiles_max
	set(v): seats[0].missiles_max = v
var missiles_left: int:
	get: return seats[0].missiles_left
	set(v): seats[0].missiles_left = v
var flares_left: int:
	get: return seats[0].flares_left
	set(v): seats[0].flares_left = v
var missile_cd: float:
	get: return seats[0].missile_cd
	set(v): seats[0].missile_cd = v
var muzzle: Array[MeshInstance3D]:
	get: return seats[0].muzzle
	set(v): seats[0].muzzle = v
var respawns: int:
	get: return seats[0].respawns
	set(v): seats[0].respawns = v
var checkpoint: Dictionary:
	get: return seats[0].checkpoint
	set(v): seats[0].checkpoint = v
var cam_mode: int:
	get: return seats[0].cam_mode
	set(v): seats[0].cam_mode = v
var _cam_rot: Quaternion:
	get: return seats[0]._cam_rot
	set(v): seats[0]._cam_rot = v
var _cam_pos: Vector3:
	get: return seats[0]._cam_pos
	set(v): seats[0]._cam_pos = v
var rush: float:
	get: return seats[0].rush
	set(v): seats[0].rush = v
var heat: float:
	get: return seats[0].heat
	set(v): seats[0].heat = v
var black: float:
	get: return seats[0].black
	set(v): seats[0].black = v
var red: float:
	get: return seats[0].red
	set(v): seats[0].red = v
var lock_target: Node3D:
	get: return seats[0].lock_target
	set(v): seats[0].lock_target = v
var locked: bool:
	get: return seats[0].locked
	set(v): seats[0].locked = v
var last_cause: String:
	get: return seats[0].last_cause
	set(v): seats[0].last_cause = v

func setup(w: World, c: Dictionary) -> void:
	world = w
	cfg = c
	rec = Recorder.new()
	world.region.rany.clear()
	rec.setup(self)
	var defs: Array = cfg.get("seats", [{}])
	for i in defs.size():
		var s := Seat.new()
		s.sim = self
		s.idx = i
		s.def = defs[i]
		seats.append(s)
	if defs.size() > 1:
		split = SplitView.new()
		split.setup(self)
	var cams: Array[Camera3D] = []
	for s in seats:
		add_child(s)
		s.make_cam()
		cams.append(s.cam)
	if cams.size() > 1: world.split(cams)
	fx = Fx.new()
	add_child(fx)
	fx.setup(self)
	combat = Combat.new()
	add_child(combat)
	combat.setup(self)
	for s in seats: s.setup()
	mission = Battle.new() if cfg.has("battle") else Mission.new()
	mission.setup(self, cfg)
	for s in seats: s.begin()
	if world.birds: world.birds.proud = updraft
	if Provoz.ma_smysl(cfg):
		provoz = Provoz.new()
		add_child(provoz)
		provoz.setup(self)
	if Rybar.ma_smysl(self):
		rybar = Rybar.new()
		add_child(rybar)
		rybar.setup(self)
	world.update(player.global_position, 0.0, seats[1].player.global_position if seats.size() > 1 else Vector3.INF)

func seat_of(n: Variant) -> Seat:
	if n == null or not is_instance_valid(n): return null
	for s in seats: if s.player == n: return s
	return null

func is_seat(n: Node) -> bool: return n is Aircraft and (n as Aircraft).is_player

func player_down(s: Seat) -> void:
	if mission is Battle: (mission as Battle).seat_down(s)
	else: mission.on_player_down(s)

## Odměna za splněný úkol se ve dvou dělí
func add_score(n: int) -> void:
	for q in seats: q.add_score(n / seats.size())
func respawn(p: Vector3, d: Vector3) -> void: seats[0].respawn(p, d)
## Otřes z výbuchu slábne se vzdáleností od každého hráče zvlášť
func shake_at(at: Vector3, s: float, reach: float) -> void:
	for q in seats: q.add_shake(clampf(s * (1.0 - q.cam.global_position.distance_to(at) / reach), 0.0, 1.2))
func near_cam(at: Vector3) -> float:
	var d := 1e9
	for q in seats: d = minf(d, q.cam.global_position.distance_to(at))
	return d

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
	return spawn_ai(Planes.enemy(type), p, dir, team, skill, tgt)

## Koho mají protivníci v misi napadnout: při letu ve dvou bližšího hráče
func prey(at: Vector3) -> Aircraft:
	var b := seats[0].player
	for q in seats:
		if q.team != 0 or q.player.dead: continue
		if b.dead or q.player.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at): b = q.player
	return b

func spawn_ai(st: Dictionary, p: Vector3, dir: Vector3, team: int, skill: float, tgt: Node3D = null) -> Aircraft:
	var a := Aircraft.new()
	add_child(a)
	a.setup(self, st)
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

func spawn_target(k: String, p: Vector3, skill := 0.5, team := 1) -> Target:
	var t := Target.new()
	add_child(t)
	t.setup(self, k, p)
	t.skill = skill
	t.team = team
	(enemies if team == 1 else allies).append(t)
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

func can_fire(_a: Aircraft) -> bool:
	return state == "play"

func can_missile() -> bool:
	if state != "play" or time - _missile_t < 5.0: return false
	_missile_t = time
	return true

func gun_sound(a: Aircraft) -> void:
	Sfx.gun3d(a)

func on_player_hit(_t: Node3D, s: Seat) -> void:
	s.hits += 1
	s.hud.hit_mark = 1.0
	Sfx.play("ui_move", -14.0, 1.7)

func on_kill(t: Node3D, by: Node) -> void:
	rec.kill(t, by)
	if mission is Battle:
		(mission as Battle).killed(t, by)
		return
	if t.team != 1:
		mission.on_ally_down(t)
		return
	var q := seat_of(by)
	if q == null and by == null and player.last_hit_t >= -98.0: q = seats[0]
	var w := wing_of(by)
	if w:
		# sestřel křídelníka se počítá veliteli, ale bez násobku za akrobacii
		w.kills += 1
		var n := int(t.worth)
		w.s.add_score(n)
		w.s.hud.kill("Křídelník: " + t.label, n)
	if q:
		q.kills += 1
		var c := maxi(1, q.tricks.combo)
		q.add_score(int(t.worth) * c)
		q.hud.kill(t.label, int(t.worth) * c)
		if t.kind == "air": Sfx.say("target_destroyed")
	mission.on_kill(t)

func wing_of(n: Variant) -> Wingman:
	if n == null or not is_instance_valid(n): return null
	for q in seats: if q.wing and q.wing.a == n: return q.wing
	return null

func on_part_down(c: Capital, alive: int) -> void:
	mission.tell("Slabé místo zničeno. Zbývá: %d" % alive if alive > 0 else c.label + " padá")
	if c.kind == "airship":
		if alive == 2: Sfx.say("boss", true, 3)
		elif alive == 0: Sfx.say("boss", true, 4)

func _process(dt: float) -> void:
	if state in ["pause", "photo", "replay"]: return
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
		if not mission.rivals.is_empty() or cfg.get("time_attack", false) or cfg.has("battle"):
			for k in 3:
				if t0 < 0.3 + k and intro_t >= 0.3 + k: Sfx.play("countdown_beep")
			for q in seats: q.hud.count = 3 - int(clampf(intro_t - 0.3, 0.0, 2.99))
	if state in ["play", "end", "intro"]:
		if state == "play":
			time += sdt
			for q in seats: q.control(sdt)
		elif state == "intro":
			for q in seats:
				q.player.throttle = 0.75 if q.player.gear.field == null else 0.0
				q.player.in_pitch = 0.0
				q.player.in_roll = 0.0
				q.player.in_yaw = 0.0
		var n := maxi(1, ceili(sdt * 60.0 - 0.01))
		for i in n: _tick(sdt / n)

func _tick(h: float) -> void:
	var p0: Array[Vector3] = []
	for q in seats:
		p0.append(q.player.global_position)
		q.player.step(h)
	if state == "play": for q in seats: if q.wing: q.wing.step(h)
	for p in pilots: p.think(h) if state != "intro" else null
	for e in enemies + allies:
		if not is_seat(e) and not e.gone and not e in rivals: e.step(h)
	if provoz: provoz.step(h)
	if rybar and state == "play": rybar.step(h)
	combat.step(h)
	fx.step(h)
	for q in seats: q.tick(h, p0[q.idx])
	if state == "play" and not rec.started:
		rec.started = true
		rec.on = true
	if state == "play" or state == "end" and end_t < 3.0: rec.step(h)
	if state == "play": mission.step(h)
	elif state == "end":
		end_t += h
	# úklid
	for arr: Array[Node3D] in [enemies, allies]:
		var i := arr.size() - 1
		while i >= 0:
			var e: Node3D = arr[i]
			if e.gone and not is_seat(e):
				if e is Aircraft: (e as Aircraft).free_fx()
				arr.remove_at(i)
				for k in range(pilots.size() - 1, -1, -1):
					if pilots[k].a == e: pilots.remove_at(k)
				if rec == null or not rec.keep(e): e.queue_free()
			i -= 1

func finish(win: bool, extra := {}) -> void:
	if state == "end": return
	state = "end"
	end_t = 0.0
	for q in seats:
		Sfx.player_gun(false, false, q.idx, q.player.stats.get("laser", false))
		for m in q.muzzle: m.visible = false
		q.player.in_pitch = 0.0
		q.player.in_roll = 0.0
		q.player.in_yaw = 0.0
	Sfx.lock_stop()
	var r := {win = win, score = 0, time = time, kills = 0, tricks = tricks.total, counts = tricks.counts, shots = combat.shots, hits = combat.hits, respawns = 0}
	for q in seats:
		r.score += q.score
		r.kills += q.kills
		r.respawns += q.respawns
	if seats.size() > 1: r.rows = seats.map(func(q: Seat) -> Dictionary: return {name = q.player.label, score = q.score, kills = q.kills, lost = q.respawns})
	if rings: r.merge({rings = rings.n_pass, rings_total = rings.data.size()})
	if not mission.rivals.is_empty(): r.place = mission.place
	r.merge(extra)
	for q in seats: q.player.god = win or seats.size() > 1
	over.emit(r)

func render(dt: float) -> void:
	for e in enemies + allies:
		if e is Aircraft and not e.gone: (e as Aircraft).visual(dt)
	combat.draw_tracers()
	for q in seats: q.render(dt)
	world.update(cam.global_position, dt, seats[1].cam.global_position if seats.size() > 1 else Vector3.INF)
	for q in seats:
		q._near_ground(dt)
		Sfx.engine(q.player, dt, q)

## Vidí jedno letadlo druhé, nebo je mezi nimi mrak?
func sees(a: Vector3, b: Vector3) -> bool: return world.mrak.between(a, b) < 3.0

func cleanup() -> void:
	Sfx.stop_flight()
