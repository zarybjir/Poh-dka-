class_name Seat
extends Node3D
## Místo jednoho hráče: letadlo, kamera, ukazatele, zbraně a ovladač. Společný svět a protivníky drží Sim.

var sim: Sim
var idx := 0
var team := 0
var dev := -1        # -1 jakékoli ovládání, -2 klávesnice, jinak číslo gamepadu
var prefs := {}      # vlastní volby hráče: invert, nintendo
var view: SubViewport # výřez obrazovky při hře dvou
var def := {} # letadlo, tým, ovladač a volby
var player: Aircraft
var rings: Rings
var tricks: Tricks
var hud: Hud
var cam: Camera3D
var score := 0
var kills := 0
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
var _v0 := 0.0   # rychlost v minulém snímku kvůli odstupu kamery
var _pull := 0.0
var _pass_cd := 0.0
var cam_mode := 0
var gauges: Gauges
var cam_dist := 1.0
var bot: Bot
var wing: Wingman # křídelník, kterému tento hráč velí
var missiles_max := 4
var missiles_left := 4
var flares_left := 6
var missile_cd := 0.0
var bombs_max := 0
var _bomb_t := 0.0
var bombs_left := 0
var bomb_at: Array = []   # předpokládaný dopad pumy: [bod, čas]
var bomb_ok := false     # tlačítko raket teď shodí pumu
var muzzle: Array[MeshInstance3D] = []
var black := 0.0
var red := 0.0
var respawns := 0
var checkpoint := {}
var heat := 0.0
var overheat := false
var pull_up := false
var ghost: Ghost
var _warn_t := 0.0
var therm := 0.0
var last_cause := ""
var _see := true
var _see_t := 0.0
var _tree_t := 0.0
## Mrak kolem kamery: mlha mezi kamerou a letadlem, stín letadla na mracích a hlášení
var _cl_said := 0
var shots := 0
var hits := 0
var _held := {} # stisknutá tlačítka z minulého snímku

# --- společné věci, na které se ptají ukazatele, budíky a zvuk ---
var world: World:
	get: return sim.world
var mission: Mission:
	get: return sim.mission
var combat: Combat:
	get: return sim.combat
var fx: Fx:
	get: return sim.fx
var state: String:
	get: return sim.state
var time: float:
	get: return sim.time
var cfg: Dictionary:
	get: return sim.cfg
var intro_t: float:
	get: return sim.intro_t
var weapons: bool:
	get: return sim.weapons
var pilots: Array[Pilot]:
	get: return sim.pilots
var rivals: Array[Aircraft]:
	get: return sim.rivals
var racing := false # v závodě jsou všichni v jednom seznamu a nikdo není cíl
static var NOBODY: Array[Node3D] = []
var enemies: Array[Node3D]: # protivníci z pohledu tohoto hráče
	get: return NOBODY if racing else (sim.enemies if team == 0 else sim.allies)
var allies: Array[Node3D]:
	get: return sim.allies if team == 0 or racing else sim.enemies

func make_cam() -> void:
	cam = Camera3D.new()
	cam.near = 0.35
	cam.far = 72000.0
	cam.fov = _fit(62.0)
	(view if view else self as Node).add_child(cam)
	cam.make_current()

func setup() -> void:
	team = def.get("team", 0)
	dev = def.get("dev", -1)
	prefs = def.get("prefs", {})
	var id: String = def.get("plane", cfg.get("plane", Game.save.plane))
	var st := Planes.stats(id, def.get("upgrades", cfg.get("upgrades", {})))
	player = Aircraft.new()
	player.is_player = true
	sim.add_child(player)
	player.setup(sim, st)
	player.team = team
	player.assist = prefs.get("assist", Game.opt.assist)
	Planes.apply_paint(player, id, def.get("paint", -1))
	player.gear = Plovaky.new() if st.get("plovaky", false) else Gear.new()
	player.gear.setup(player, self)
	gauges = Gauges.new()
	player.model.add_child(gauges)
	gauges.setup(self, player)
	missiles_max = st.get("missiles", 4)
	missiles_max += int(sim.cfg.get("extra_missiles", 0))
	missiles_left = missiles_max
	bombs_max = st.get("bombs", 0)
	bombs_left = bombs_max
	flares_left = st.get("flares", 6)
	for g in player.guns:
		var m := fx.muzzle_node(st.get("laser", false))
		g.add_child(m)
		muzzle.append(m)
	tricks = Tricks.new()
	tricks.setup(player, self)
	hud = Hud.new()
	(view if view else self as Node).add_child(hud)
	hud.setup(self)
	tricks.done.connect(func(n: String, p: int, m: int) -> void:
		hud.trick(n, p, m)
		Sfx.play("trick_ok", 0.0, 1.0 + 0.06 * m)
		if m == 3 or m == 6: Sfx.say("aerobatics")
		if idx == 0: mission.on_trick(n))
	tricks.ended.connect(func(t: int) -> void: hud.trick_end(t))
	player.damaged.connect(_on_damage)
	player.destroyed.connect(func(_a: Aircraft) -> void: sim.player_down(self))

## Po rozmístění letadel
func begin() -> void:
	if def.get("bot", cfg.has("bot") or Game.args.has("bot")):
		bot = Bot.new()
		bot.setup(self)
	_cam_rot = player.global_transform.basis.get_rotation_quaternion()
	_cam_pos = player.global_position
	gauges.update(0.0) # ciferníky se vykreslí už při načítání

func control(dt: float) -> void:
	if sim.rybar and sim.rybar.active:
		sim.rybar.control(dt)
		return
	if bot:
		bot.control(dt)
		if float(player.stats.vmax) > 260.0: # autopilot neumí trať tak vysokou rychlostí
			player.in_boost = false
			var lim := 105.0 if world.region.city else 135.0
			if player.speed > lim: player.throttle = 0.0
			player.in_brake = player.in_brake or player.speed > lim * 1.2
	else: _input_player(dt)

func tick(h: float, p0: Vector3) -> void:
	if player.dead or sim.rybar and sim.rybar.active: return
	if rings and state == "play": rings.step(p0, player.global_position)
	if state == "play":
		tricks.step(h)
		_player_env(h)
		_lock(h)
		_bomb_t -= h
		if _bomb_t <= 0.0:
			_bomb_t = 0.033
			_bombs()
	_collide()

func render(dt: float) -> void:
	if sim.rybar and sim.rybar.active:
		sim.rybar.render(dt)
		return
	_camera(dt)
	_in_cloud(dt)
	shake = maxf(shake - dt * 1.7, 0.0)

func _input_player(dt: float) -> void:
	var i := Game.read_flight(dev, prefs, _held)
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
	if i.missile:
		if sim.rybar and sim.rybar.proc_ne() == "": sim.rybar.nastup()
		else: launch()
	if i.flare: flare()
	if i.target: cycle_target()
	if wing and not player.dead:
		if i.order >= 0: wing.give(i.order)
		else: wing.button(i.wing, dt)

var _vis_n := 0
## Přechod do visu a zpět
func on_hover(on: bool) -> void:
	if on:
		_vis_n += 1
		hud.message("Vis: páka stoupá, klesá a posouvá do stran" if _vis_n <= 3 else "Vis", Style.INK, 5.0 if _vis_n <= 3 else 2.0)
		if _vis_n <= 3: hud.message("Tah nebo posílení přejde do letu", Style.INK, 5.0)
	else: hud.message("Přechod do letu", Style.INK, 1.6)

func fire_guns(on: bool, dt: float) -> void:
	missile_cd -= dt
	heat = maxf(heat - dt * 0.28, 0.0)
	if heat < 0.35: overheat = false
	if overheat or player.dead: on = false
	for m in muzzle: m.visible = false
	Sfx.player_gun(on, player.stats.get("cannon", false), idx, player.stats.get("laser", false))
	_firing = on
	if not on: return
	heat += dt * (0.28 + float(player.stats.get("heat", 0.20)))
	if heat >= 1.0:
		overheat = true
		Sfx.play("ui_error")
	_gun_acc += float(player.stats.rof) * dt
	var bv: float = player.stats.bullet_v
	var laser: bool = player.stats.get("laser", false)
	while _gun_acc >= (2.0 if laser and _gun_i % 2 == 0 else 1.0): # lasery střílejí v páru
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
			var gim := float(player.stats.get("gimbal", 0.0)) # otočná hlaveň dosáhne dál
			var cone := deg_to_rad(([0.0, 2.2, 3.6] if gim <= 0.0 else [0.0, gim * 0.8, gim])[Game.opt.aim])
			if ang < cone and cone > 0.0: dir = dir.slerp(want, 0.85 if gim <= 0.0 else 0.98)
		dir = (dir + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * (0.0005 if laser else 0.0018)).normalized()
		combat.fire(o, player.vel + dir * bv, team, player.stats.dmg, player, 1.6, laser)
		if laser and _gun_i % 2 == 0: Sfx.laser(idx)
	_buzz(0.12, 0.25, 0.06)
	shake = maxf(shake, 0.06)

func aim_target() -> Node3D:
	var best: Node3D = null
	var ba := deg_to_rad(maxf(6.0, float(player.stats.get("gimbal", 0.0))))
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
	return t.global_position + rel * eta + Vector3(0, 0.0 if player.stats.get("laser", false) else 4.9 * eta * eta, 0)

func _lock(dt: float) -> void:
	if lock_target and (not is_instance_valid(lock_target) or lock_target.dead):
		lock_target = null
		lock_t = 0.0
		locked = false
	if lock_target == null: cycle_target(true)
	if lock_target == null or missiles_left <= 0 or not weapons:
		locked = false
		lock_t = 0.0
		Sfx.lock_tone(0, idx)
		return
	var d := lock_target.global_position - player.global_position
	var ang := d.angle_to(player.fwd())
	var rng: float = player.stats.get("lock_range", 2400.0)
	_see_t -= dt
	if _see_t <= 0.0:
		_see_t = 0.2
		_see = sim.sees(player.global_position, lock_target.global_position)
	if ang < deg_to_rad(16.0) and d.length() < rng and _see:
		lock_t += dt / float(player.stats.get("lock_time", 1.6))
	else: lock_t -= dt * 1.5
	lock_t = clampf(lock_t, 0.0, 1.0)
	locked = lock_t >= 1.0
	Sfx.lock_tone(2 if locked else (1 if lock_t > 0.05 else 0), idx)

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
	if bomb_ok:
		bomb()
		return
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
	combat.fire_missile(player.global_transform * Vector3(3.0 * s, -0.9, 0), player.vel + player.fwd() * 40.0, lock_target, player, team, float(player.stats.get("missile_dmg", 80.0)), 2.1, 330.0)
	add_shake(0.25)
	_buzz(0.5, 0.4, 0.25)

## Kam by puma dopadla a jestli ji tlačítko raket shodí. Zaměřený letoun má přednost před pumou,
## pozemní cíl jen tehdy, když na něj puma nesedí.
func _bombs() -> void:
	bomb_ok = false
	bomb_at = []
	if bombs_left <= 0 or not weapons or player.dead or player.gear.field != null: return
	bomb_at = combat.bomb_point(player.global_position + Vector3(0, -1.5, 0), player.vel + Vector3(0, -4, 0))
	if bomb_at.is_empty(): return
	var p: Vector3 = bomb_at[0]
	if missiles_left > 0 and locked and is_instance_valid(lock_target):
		bomb_ok = lock_target is Target and lock_target.kind != "balloon" and lock_target.global_position.distance_to(p) < lock_target.radius + 30.0
		return
	# bez zaměřeného cíle jen tam, kam je vidět
	bomb_ok = not cam.is_position_behind(p) and Rect2(Vector2.ZERO, cam.get_viewport().get_visible_rect().size).has_point(cam.unproject_position(p))

func bomb() -> void:
	if bombs_left <= 0 or missile_cd > 0.0 or not weapons or player.dead:
		Sfx.play("ui_error")
		return
	bombs_left -= 1
	missile_cd = 0.35
	combat.drop_bomb(player.global_position + Vector3(0, -1.5, 0), player.vel + Vector3(0, -4, 0), player, team, 260.0)
	Sfx.play("ui_move", -4.0, 0.6)
	_buzz(0.35, 0.2, 0.12)

func flare() -> void:
	if player.dead: return
	if flares_left <= 0:
		Sfx.play("ui_error")
		return
	flares_left -= 1
	for i in 3:
		get_tree().create_timer(i * 0.12).timeout.connect(func() -> void:
			if is_instance_valid(player): combat.drop_flare(player.global_position + player.global_transform.basis.z * 5.0, player.vel * 0.75 + player.global_transform.basis * Vector3((i - 1) * 16.0, -14.0, 6.0), team))

func _player_env(dt: float) -> void:
	var p := player.global_position
	var agl := p.y - world.region.surface(p.x, p.z)
	# varování před terénem
	var sp := maxf(player.speed, 20.0)
	var la := minf(1.0, 270.0 / sp) # při velké rychlosti by varování v údolí znělo pořád
	var ahead := p + player.vel * 2.6 * la
	var landing: bool = player.gear.field != null or (player.gear.ext > 0.5 and player.gear.near and player.gear.dist < 2600.0 and not player.gear.k.get("fixed", false)) or (player.gear.near and player.gear.dist < 1500.0 and player.throttle < 0.6)
	pull_up = not landing and p.y > world.region.obstacle(p.x, p.z) and ahead.y < world.region.obstacle(ahead.x, ahead.z) + 8.0 and player.vel.y < -sp * 0.10 or world.region.raycast(p, player.vel / sp, sp * 2.4 * la) > 0.0
	_warn_t -= dt
	if player.gear is Plovaky and player.speed < 62.0 and world.region.is_water(p.x, p.z) and world.region.raycast(p, player.vel / sp, sp * 1.6) < 0.0: pull_up = false # klesání k hladině je přistání
	if pull_up and _warn_t < 0.0:
		_warn_t = 0.8
		Sfx.play("warning_pullup", -4.0)
		if agl < 60.0: Sfx.say("low_altitude")
	if player.stalled and not player.gear.field and player.speed < float(player.stats.vstall) * 1.2: Sfx.say("stall")
	# přetížení
	var gs: float = player.stats.get("gsuit", 1.0)
	if Game.opt.gforce:
		black = clampf(black + (maxf(player.g_load / gs - 6.8, 0.0) * 0.20 - 0.35) * dt, 0.0, 0.85)
		red = clampf(red + (maxf(-player.g_load / gs - 2.4, 0.0) * 0.35 - 0.5) * dt, 0.0, 0.7)
	if player.updraft > 3.0:
		therm += dt
		if therm > 2.5:
			therm = -40.0
			Sfx.say("thermal")
	# hranice oblasti
	var m := maxf(absf(p.x), absf(p.z))
	# rychlý letoun se o hranici dozví dřív
	var outv := player.vel.x * signf(p.x) if absf(p.x) > absf(p.z) else player.vel.z * signf(p.z)
	var mb := m + maxf(outv - 225.0, 0.0) * 4.5
	if mb > 11300.0: hud.border = clampf((mb - 11300.0) / 700.0, 0.0, 1.0)
	else: hud.border = 0.0
	_turn_back(m, dt)
	if m > 15500.0: # pojistka, kdyby oblouk nestačil
		var c := Vector3(-p.x, 0, -p.z).normalized()
		var np := p + c * 200.0
		for k in 10: np.y = maxf(np.y, world.region.obstacle(np.x + c.x * k * 120.0, np.z + c.z * k * 120.0) + 120.0 - k * 6.0)
		player.spawn(np, c, player.speed)
		_cam_rot = player.global_transform.basis.get_rotation_quaternion()
	for ms in combat.missiles:
		if ms.target == player:
			Sfx.say("missile_warning")
			break

## Na hranici oblasti letoun sám plynule obloukem zamíří zpět; nad vyšším terénem přitom stoupá
var _back := false
var _back_s := 1.0
func _turn_back(m: float, dt: float) -> void:
	var a := player
	if a.gear.field != null or a.vis or a.speed < 5.0: 
		_back = false
		return
	var p := a.global_position
	var c := Vector3(-p.x, 0, -p.z).normalized()
	var d := a.vel / a.speed
	var flat := Vector3(d.x, 0, d.z)
	var ang := flat.signed_angle_to(c, Vector3.UP) if flat.length() > 0.05 else 0.0 # + doleva
	if not _back:
		if m < 12050.0 or absf(ang) < 1.0: return
		_back = true
		_back_s = signf(ang) if ang != 0.0 else 1.0
	if absf(ang) < 0.35 or m < 11300.0:
		_back = false
		return
	hud.border = 1.0
	var w := clampf(absf(ang) * 1.6, 0.35, 1.25) * minf(1.0, 420.0 / a.speed + 0.35)
	var side := signf(ang) if absf(ang) < 2.6 else _back_s
	var up := 0.0
	for k in 6:
		var q := p + (d * (k + 1) * 0.5 + c * k * 0.25) * a.speed
		up = maxf(up, (world.region.obstacle(q.x, q.z) + 160.0 - p.y) / (a.speed * (k + 1) * 0.5))
	var ty := clampf(maxf(up, 0.0), 0.0, 0.8) if up > d.y else lerpf(d.y, clampf(d.y, -0.05, 0.2), 0.5)
	var nd := d.rotated(Vector3.UP, side * w * dt)
	nd.y = move_toward(nd.y, ty, 0.9 * dt)
	nd = nd.normalized()
	# náklon do zatáčky, ke konci oblouku zpět do roviny
	var bank := (Vector3.UP + nd.cross(Vector3.UP).normalized() * -side * 1.3 * smoothstep(0.35, 1.2, absf(ang))).normalized()
	var want := Basis.looking_at(nd, bank)
	var b := a.global_transform.basis.orthonormalized()
	a.global_transform.basis = Basis(b.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), 1.0 - exp(-dt * 3.0)))
	a.vel = nd * a.speed
	a.omega = a.omega.lerp(Vector3.ZERO, 1.0 - exp(-dt * 6.0))

func _collide() -> void:
	var p := player.global_position
	var reg := world.region
	for f in world.fields:
		if f.deck and f.blocks(p):
			last_cause = "srážka"
			crash()
			return
	var gr := player.gear
	if gr.field or (gr.near and gr.near.over(p) and p.y > gr.near.height(p)): return # podvozek řeší dotyk sám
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
		if e == player or e.gone or e.dead or e in rivals or (wing and e == wing.a): continue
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
	fx.explosion(player.global_position, 2.4, true)
	fx.wreck(player)
	player.visible = false
	Sfx.play("crash")
	_buzz(1.0, 1.0, 0.7)
	player.destroyed.emit(player)

func respawn(p: Vector3, dir: Vector3) -> void:
	respawns += 1
	player.dead = false
	player.gone = false
	player.visible = true
	player.repair()
	player.boost = 1.0
	player.throttle = 0.8
	player.gear.reset()
	player.spawn(p, dir, Planes.cruise(player.stats))
	missiles_left = maxi(missiles_left, missiles_max / 2)
	bombs_left = maxi(bombs_left, bombs_max / 2)
	flares_left = maxi(flares_left, 3)
	tricks.reset()
	black = 0.0
	_cam_rot = player.global_transform.basis.get_rotation_quaternion()

func _in_cloud(_dt: float) -> void:
	var c := world.eyes[idx].clouds
	if c == null: return
	# vlastní letadlo je první, druhé patří spoluhráči
	for i in sim.seats.size():
		var p := sim.seats[posmod(idx + i, sim.seats.size())].player
		var b := p.global_transform.basis.orthonormalized()
		var L: float = p.stats.get("length", 9.0)
		var W: float = p.stats.get("span", L * 1.05)
		c.planes[i * 3] = Vector4(p.global_position.x, p.global_position.y, p.global_position.z, W * 0.5 if not p.gone else 0.0)
		c.planes[i * 3 + 1] = Vector4(b.x.x, b.x.y, b.x.z, 0.0)
		c.planes[i * 3 + 2] = Vector4(b.z.x, b.z.y, b.z.z, L * 0.5)
	c.kind.y = 0.22 if cam_mode != 1 else 1.0
	c.kind.z = 3.5
	if cam_mode != 1: c.kind.z = cam.global_position.distance_to(player.global_position) + 0.6 * maxf(float(player.stats.get("length", 9.0)), float(player.stats.get("span", 9.0)))
	c.kind.w = 1.0 if world.in_cloud(cam.global_position) > 0.0 else 0.0
	if state != "play": return
	if player.ice > 0.35 and _cl_said == 0:
		_cl_said = 1
		hud.message("Na křídlech roste námraza, v teplejším vzduchu odpadne", Style.BLU)
	elif player.ice < 0.05: _cl_said = 0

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
	var sp := smoothstep(0.42, 0.95, player.speed / minf(float(player.stats.vmax), 300.0))
	var tgt := (1.0 - smoothstep(20.0, 230.0, c)) * sp if on else 0.0
	rush = lerpf(rush, tgt, 1.0 - exp(-dt * 2.6))
	if world.eyes[idx].precip:
		world.eyes[idx].precip.rush = rush
		world.eyes[idx].precip.fast = smoothstep(170.0, 620.0, player.speed) if on else 0.0
	# svist při minutí hřebene, stěny nebo stromu v nejbližším bodě
	_pass_cd -= dt
	if on and _pass_cd <= 0.0 and c > _clr + 0.2 and _clr < 48.0 and sp > 0.3:
		_pass_cd = 0.7
		Sfx.play("near_pass", lerpf(-3.0, -15.0, clampf(_clr / 48.0, 0.0, 1.0)), randf_range(0.85, 1.2))
	_clr = c
	fx.wash(player, agl, reg.is_water(p.x, p.z), on and player.gear.field == null, idx)

## Svislý úhel záběru podle tvaru výřezu, aby široký pruh nebyl roztažený a úzký výřez neukazoval málo
func _fit(f: float) -> float:
	if view == null: return f
	var a := float(view.size.x) / maxf(view.size.y, 1.0)
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(f) * 0.5) * pow(1.6 / a, 0.62 if a > 1.6 else 0.4)))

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
	var bo := player.boosting
	var hs := smoothstep(230.0, 700.0, player.speed)
	# zrychlení kameru na okamžik odsune, brzdění ji přitáhne
	var acc := (player.speed - _v0) / maxf(dt, 0.001) if dt > 0.0 else 0.0
	_v0 = player.speed
	_pull = lerpf(_pull, clampf(acc / 42.0, -0.7, 1.0), 1.0 - exp(-dt * 3.2))
	var fov: float = Game.opt.fov + 10.0 * smoothstep(0.5, 1.3, sp) + (6.0 if bo else 0.0) + 16.0 * rush + 12.0 * hs
	cam.fov = lerpf(cam.fov, _fit(fov), 1.0 - exp(-dt * 4.0))
	var sh := shake * shake
	var turb := smoothstep(0.8, 1.4, sp) * 0.006 + hs * 0.012 + (0.03 if player.stalled else 0.0)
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
		var dist := L * float(player.stats.get("cam", 1.0)) * (1.62 if cam_mode == 0 else 2.5) * (1.0 + 0.10 * sp) * (1.0 - 0.20 * rush) * (1.0 - 0.16 * hs) * (1.0 + 0.30 * _pull)
		var o := b * look * Vector3(0, L * float(player.stats.get("cam_h", 0.30)) * (1.0 - 0.22 * maxf(rush, hs * 0.6)), dist)
		cam.global_position = t.origin + o + b * nz
		cam.global_transform.basis = b * look * Basis(Vector3.RIGHT, -0.055 if player.extra == null else -0.10)
	var gy := world.region.obstacle(cam.global_position.x, cam.global_position.z) + 1.5
	for f in world.fields: if f.deck and cam_mode != 1 and f.over(cam.global_position): gy = maxf(gy, f.pos.y + 1.5)
	gy += maxf(world.region.vlna(cam.global_position.x, cam.global_position.z) - 0.6, 0.0)
	if cam.global_position.y < gy: cam.global_position.y = gy

## Kamera hned za letadlem, bez dojíždění
func snap_cam() -> void: _cam_rot = player.global_transform.basis.get_rotation_quaternion()

func _on_damage(_a: Aircraft, d: float) -> void:
	hud.hurt = minf(hud.hurt + d * 0.03, 1.0)
	add_shake(minf(d * 0.02, 0.5))
	_buzz(0.3, minf(0.2 + d * 0.02, 1.0), 0.18)
	Sfx.play("bullet_hit_metal", -3.0)
	if player.last_hit_by and player.last_hit_by is Node3D: hud.hit_from((player.last_hit_by as Node3D).global_position)
	var f := player.hp / player.max_hp
	if f < 0.25: Sfx.say("critical_damage")
	elif f < 0.55: Sfx.say("engine_damaged")

func _buzz(weak: float, strong: float, t: float) -> void: Game.rumble(weak, strong, t, dev)

func add_score(n: int) -> void:
	score += n
	if hud: hud.score_pop = 1.0

func add_shake(s: float) -> void:
	shake = minf(shake + s, 1.6)
