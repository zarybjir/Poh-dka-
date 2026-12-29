class_name Replay
extends CanvasLayer
## Přehrávání záznamu letu z filmových kamer. Hra mezitím stojí a po skončení se vrátí do stejného stavu.

signal closed

var sim: Sim
var rec: Recorder
var t := 0.0
var t0 := 0.0
var t1 := 0.0
var speed := 1.0
var brief := false     # jen poslední sestřel před výsledkem
var manual := false    # pohled řízený pravou páčkou
var quiet := false     # skrytý popis
var slow := false
var cam: Camera3D
var _state := ""
var _ei := 0
var _wi := 0
var _puppet := {}      # střely
var _trail := {}
var _seen := {}        # poslední poloha účastníka, kvůli skokům
var _shot := {}
var _last := ""
var _yaw := 0.0
var _pit := -0.12
var _gun: Array[float] = [-9.0, -9.0]
var _bar: Control
var _help: Label
var _title: Label
var _done := false
var _black: ColorRect
var _hidden: Array[Node3D] = []

func setup(s: Sim, from := -1.0, to := -1.0, brief_ := false) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	sim = s
	rec = s.rec
	brief = brief_
	rec.sample() # stav, do kterého se hra vrátí
	rec.on = false
	_state = sim.state
	sim.state = "replay"
	sim.set_process(false)
	sim.combat.ghost = true
	sim.combat.clear()
	for q in sim.seats:
		q.hud.hidden_ = true
		q.gauges.cockpit(false)
	if sim.split: sim.split.solo(true)
	cam = sim.cam
	cam.near = 0.35
	t0 = rec.begin_t() if from < 0.0 else maxf(from, rec.begin_t())
	t1 = rec.clock if to < 0.0 else minf(to, rec.clock)
	for n: Node3D in sim.fx._wrecks + sim.fx._marks:
		if is_instance_valid(n):
			n.visible = false
			_hidden.append(n)
	_ui()
	seek(t0)

func _ui() -> void:
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 1)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_title = Style.label("", 30, Style.ACC, 600)
	_title.position = Vector2(60, 50)
	add_child(_title)
	_help = Style.label("", 26)
	_help.position = Vector2(60, 1130)
	add_child(_help)
	for l: Label in [_title, _help]: l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_bar = Control.new()
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	_bar.draw.connect(func() -> void:
		var w := _bar.size.x - 120.0
		var y := _bar.size.y - 88.0
		_help.position.y = _bar.size.y - 70.0
		_bar.draw_rect(Rect2(60, y, w, 4), Color(1, 1, 1, 0.22))
		_bar.draw_rect(Rect2(60, y, w * (t - t0) / maxf(t1 - t0, 0.01), 4), Style.ACC)
		for k in rec.kills: if k.t > t0 and k.t < t1: _bar.draw_rect(Rect2(58 + w * (k.t - t0) / (t1 - t0), y - 5, 4, 14), Style.RED))

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if _done: return
	if brief:
		if Input.is_action_just_pressed("accept") or Input.is_action_just_pressed("back") or Input.is_action_just_pressed("pause"): return finish()
	else:
		if Input.is_action_just_pressed("back") or Input.is_action_just_pressed("pause"): return finish()
		if Input.is_action_just_pressed("accept"):
			manual = false
			_shot = {}
		if Input.is_action_just_pressed("target"): slow = not slow
		if Input.is_action_just_pressed("smoke"): quiet = not quiet
		var j := int(Input.is_action_just_pressed("yaw_right")) - int(Input.is_action_just_pressed("yaw_left"))
		if j != 0: seek(clampf(t + j * 10.0, t0, t1 - 0.5))
		var l := Vector2(Game._curve(Input.get_axis("look_left", "look_right")), Game._curve(Input.get_axis("look_up", "look_down")))
		if l.length() > 0.05:
			if not manual:
				manual = true
				_yaw = cam.global_transform.basis.get_euler().y
			_yaw -= l.x * dt * 2.2
			_pit = clampf(_pit - l.y * dt * 1.5, -1.4, 1.2)
	var want := 0.3 if slow else 1.0
	if _shot.get("kind", "") == "kill" and not manual and t > _shot.k - 0.55 and t < _shot.k + 1.1: want = 0.26
	speed = move_toward(speed, want, dt * 3.5)
	sim.fx.set_rate(speed)
	advance(dt * speed)
	_black.color.a = maxf(_black.color.a - dt * 4.0, 0.0)
	_title.text = "Poslední sestřel" if brief else ("Záznam letu   %s / %s" % [Style.time(t - t0), Style.time(t1 - t0)] + ("   zpomaleně" if slow else ""))
	_help.visible = not quiet
	_title.visible = not quiet
	_bar.visible = not quiet and not brief
	_bar.queue_redraw()
	if brief: _help.text = "[%s] Přeskočit" % Game.glyph("accept")
	else: _help.text = "[%s] Další záběr   [%s] Otáčení pohledu   [%s] Posun o 10 s   [%s] Zpomalení   [%s] Skrýt popis   [%s] Konec" % [Game.glyph("accept"), Game.glyph("look"), Game.glyph("yaw"), Game.glyph("target"), Game.glyph("smoke"), Game.glyph("back")]
	if t >= t1:
		if brief: finish()
		else: seek(t0)

## Posun přehrávání o dt sekund záznamu
func advance(dt: float) -> void:
	t = minf(t + dt, t1)
	_events()
	_actors(dt)
	sim.combat.step(dt)
	sim.fx.step(dt)
	if sim.provoz: sim.provoz.step(dt)
	sim.combat.draw_tracers()
	_camera(dt)
	for q in sim.seats:
		var fire: bool = t - _gun[q.idx] < 0.12 and not q.player.dead
		for i in q.muzzle.size(): q.muzzle[i].visible = fire and (int(t * 40.0) + i) % 2 == 0
		Sfx.player_gun(fire, q.player.stats.get("cannon", false), q.idx, q.player.stats.get("laser", false))
		Sfx.engine(q.player, dt, q)
	sim.seats[0]._in_cloud(dt)
	sim.world.update(cam.global_position, dt)

func seek(x: float) -> void:
	t = x
	_seen.clear()
	_shot = {}
	sim.combat.clear()
	for k: int in _puppet.keys(): _drop(k)
	sim.fx.wipe()
	_ei = 0
	while _ei < rec.events.size() and rec.events[_ei][0] < t: _ei += 1
	# trosky a spáleniště z dřívějška
	for n in _hidden: if is_instance_valid(n): n.visible = false
	for i in _ei:
		var e: Array = rec.events[i]
		if e[1] == "show" and is_instance_valid(e[2][0]): e[2][0].visible = true
	for a in rec.actors: if a.kind != "missile" and is_instance_valid(a.node) and a.node.get("skody") != null: a.node.skody.reset()
	_wi = 0
	while _wi < rec.wounds.size() and rec.wounds[_wi][0] < t:
		_wound(rec.wounds[_wi], false)
		_wi += 1
	sim.world.region.rany.until(t)
	_actors(0.0)
	if _black: _black.color.a = 1.0

func _wound(e: Array, fly: bool) -> void:
	var a: Array = e[2]
	if not is_instance_valid(a[0]) or a[0].get("skody") == null: return
	var s: Skody = a[0].skody
	match e[1]:
		"hole": s._hole(a[1], a[2])
		"lose": s.lose(a[1], fly)
		"repair": s.reset()
		"patch": s.patch(a[1])

func _events() -> void:
	sim.world.region.rany.until(t)
	while _wi < rec.wounds.size() and rec.wounds[_wi][0] <= t:
		_wound(rec.wounds[_wi], true)
		_wi += 1
	while _ei < rec.events.size() and rec.events[_ei][0] <= t:
		var e: Array = rec.events[_ei]
		var a: Array = e[2]
		_ei += 1
		match e[1]:
			"shot":
				sim.combat.fire(a[0], a[1], a[2], 0.0, null, a[3], a.size() > 5 and a[5])
				if a[4] >= 0: _gun[a[4]] = e[0]
			"flare": sim.combat.drop_flare(a[0], a[1], a[2])
			"boom": sim.fx.explosion(a[0], a[1], a[2])
			"flak": sim.fx.flak(a[0])
			"spark": sim.fx.spark(a[0])
			"tyre": sim.fx.tyre(a[0], a[1])
			"show": if is_instance_valid(a[0]): a[0].visible = true

func _actors(dt: float) -> void:
	for i in rec.actors.size():
		var a := rec.actors[i]
		if a.kind == "missile":
			_missile(i, dt)
			continue
		if not is_instance_valid(a.node): continue
		apply(a, rec.at(i, t), dt)

## Nastaví letadlo podle zapsaného stavu
func apply(a: Recorder.Track, s: PackedFloat32Array, dt: float) -> void:
	var n: Node3D = a.node
	if s.is_empty():
		n.visible = false
		return
	var f := int(s[16])
	var p := Vector3(s[0], s[1], s[2])
	n.global_transform = Transform3D(Basis(Quaternion(s[3], s[4], s[5], s[6]).normalized()), p)
	n.visible = f & 1 == 1
	if n.get("vel") != null: n.vel = Vector3(s[7], s[8], s[9])
	n.dead = f & 2 != 0
	n.gone = f & 1 == 0
	if a.kind != "air":
		if n is Capital: (n as Capital).spin_props(dt)
		return
	var c := n as Aircraft
	c.speed = c.vel.length()
	c.in_pitch = s[10]
	c.in_roll = s[11]
	c.in_yaw = s[12]
	c.throttle = s[13]
	c.g_load = s[14]
	c.in_boost = f & 4 != 0
	c.boost = 1.0 if c.in_boost else c.boost
	c.smoke_on = f & 8 != 0
	c.in_brake = f & 512 != 0
	c.vis = f & 1024 != 0
	c.model.visible = true
	var hp := s[15] * c.max_hp
	if absf(hp - c.hp) > 0.01:
		c.hp = hp
		for m in c.mats: m.set_shader_parameter("soot", clampf(1.0 - s[15], 0.0, 1.0) * 0.85)
	var fire := f & 16 != 0
	if not fire and not c.burners.is_empty() or s[15] > 0.65 and not c._thin.is_empty():
		for b in c.burners + c._thin: if is_instance_valid(b): b.queue_free()
		c.burners.clear()
		c._thin.clear()
	c.on_fire = fire
	if c.gear:
		c.gear.ext = float(f / 32 & 15) / 15.0
		if c.gear.ext > 0.9: c.gear.wheel = fposmod(c.gear.wheel + c.speed / 0.38 * dt * float(p.y - sim.world.region.ground(p.x, p.z) < 4.0), TAU)
	var key := c.get_instance_id()
	if c.gone or not _seen.has(key) or (_seen[key] as Vector3).distance_to(p) > 60.0: c.free_fx()
	_seen[key] = p
	if dt > 0.0: c.visual(dt)

func _missile(i: int, dt: float) -> void:
	var s := rec.at(i, t)
	if s.is_empty():
		if _puppet.has(i): _drop(i)
		return
	if not _puppet.has(i):
		var pu: bool = rec.actors[i].puma
		var n := sim.fx.bomb_node() if pu else sim.fx.missile_node()
		add_child(n)
		_puppet[i] = n
		if pu: return
		var r := Trail.new()
		add_child(r)
		r.setup(sim.world, Color(0.93, 0.93, 0.95, 0.55), 0.2, 1.5, 2.6)
		_trail[i] = r
	var p := Vector3(s[0], s[1], s[2])
	(_puppet[i] as Node3D).global_transform = Transform3D(Basis(Quaternion(s[3], s[4], s[5], s[6]).normalized()), p)
	if _trail.has(i): (_trail[i] as Trail).feed(p, true, dt)

func _drop(i: int) -> void:
	(_puppet[i] as Node).queue_free()
	if _trail.has(i): (_trail[i] as Trail).finish()
	_puppet.erase(i)
	_trail.erase(i)

# ---------- kamery ----------
func _p(x: float) -> Vector3: return rec.pos(_shot.who, clampf(x, t0, t1))

## Vybere další záběr podle toho, co se bude dít
func _pick() -> void:
	var who := rec.index(sim.seats[0].player)
	var me := rec.pos(who, t)
	var next: Dictionary = {}
	for k in rec.kills:
		if k.t > t - 0.2 and k.t < t + 7.0 and (next.is_empty() or k.t < next.t):
			var vp := rec.pos(k.who, k.t)
			if vp.is_finite() and (k.by == who or vp.distance_to(rec.pos(who, k.t)) < 1800.0): next = k
	if not next.is_empty() and next.t - t < 2.6:
		var vp := rec.pos(next.who, next.t)
		var vv := (vp - rec.pos(next.who, next.t - 0.4)) / 0.4
		var shooter := rec.pos(next.by, next.t) if next.by >= 0 else me
		var side := vv.cross(Vector3.UP).normalized()
		if randf() < 0.5: side = -side
		var back := (shooter - vp).normalized() if shooter.is_finite() and shooter.distance_to(vp) > 1.0 else -vv.normalized()
		# z boku a mírně před cílem, útočník je v pozadí
		_shot = {kind = "kill", who = next.who, k = next.t, end = next.t + 2.0, at = vp + side * 34.0 - back * 26.0 + Vector3(0, 7.0, 0), vel = vv * 0.80, fov = 46.0}
		_last = "kill"
		return
	var len_ := randf_range(4.5, 7.0)
	if not next.is_empty(): len_ = clampf(next.t - 2.2 - t, 1.2, len_)
	var opts := ["orbit", "wing", "side", "tail"]
	var fut := rec.pos(who, minf(t + 2.6, t1))
	var reg := sim.world.region
	var moving := fut.distance_to(me) > 60.0
	if moving:
		opts.append_array(["flyby", "flyby"])
		if fut.y - reg.obstacle(fut.x, fut.z) < 260.0: opts.append_array(["ground", "ground"])
	opts.erase(_last)
	var kind: String = opts[randi() % opts.size()]
	_last = kind
	var s := 1.0 if randf() < 0.5 else -1.0
	_shot = {kind = kind, who = who, end = t + len_, s = s, from = t, fov = 50.0, a = randf() * TAU}
	if kind == "flyby" or kind == "ground":
		var d := (fut - me).normalized()
		var r := d.cross(Vector3.UP).normalized() * s
		var at := fut + r * randf_range(14.0, 30.0) + Vector3(0, randf_range(-7.0, 5.0), 0)
		if kind == "ground":
			at = fut + r * randf_range(30.0, 60.0)
			at.y = -1e9
		at.y = maxf(at.y, reg.obstacle(at.x, at.z) + 2.4)
		_shot.at = at
		_shot.end = minf(t + 5.0, _shot.end if len_ < 4.0 else 1e9)

func _camera(dt: float) -> void:
	if manual:
		_shot = {who = rec.index(sim.seats[0].player), kind = "manual"}
		var c := _p(t)
		var b := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pit)
		_place(Transform3D(b, c + b * Vector3(0, 0, 20.0)), 55.0)
		return
	if _shot.is_empty() or t >= _shot.end or not _p(t).is_finite(): _pick()
	var p := _p(t)
	if not p.is_finite(): return
	var st := rec.at(_shot.who, t)
	var b := Basis(Quaternion(st[3], st[4], st[5], st[6]).normalized())
	var v := Vector3(st[7], st[8], st[9])
	var x: float = t - _shot.get("from", t)
	var L := 9.0
	match _shot.kind:
		"kill":
			var at: Vector3 = _shot.at + _shot.vel * (t - _shot.k)
			_look(at, p + v * 0.05, lerpf(44.0, 34.0, smoothstep(-2.0, 1.5, t - _shot.k)))
		"flyby", "ground":
			var d: float = (_shot.at as Vector3).distance_to(p)
			_look(_shot.at, p, clampf(rad_to_deg(2.0 * atan(26.0 / maxf(d, 1.0))), 9.0, 74.0))
		"orbit":
			var a: float = _shot.a + x * 0.22 * _shot.s
			_look(p + Vector3(cos(a), 0.10 + 0.22 * sin(a * 0.7), sin(a)) * L * 2.3, p, 46.0)
		"side":
			# souběžný let s dlouhým ohniskem, krajina ubíhá v pozadí
			var f := Vector3(v.x, 0, v.z).normalized()
			_look(p + f.cross(Vector3.UP) * 52.0 * _shot.s + f * lerpf(-9.0, 9.0, x / 6.0) + Vector3(0, 3.0, 0), p, 19.0)
		"wing":
			var q := p + b * Vector3(4.6 * _shot.s, 1.0, 3.4)
			_place(Transform3D(b * Basis(Vector3.UP, 0.42 * _shot.s) * Basis(Vector3.RIGHT, -0.06), q), 68.0)
		"tail": _place(Transform3D(b * Basis(Vector3.RIGHT, -0.10), p + b * Vector3(0, 2.7, 9.5)), 62.0)

func _look(at: Vector3, to: Vector3, fov: float) -> void:
	at.y = maxf(at.y, sim.world.region.obstacle(at.x, at.z) + 2.0)
	if at.distance_to(to) < 0.5: return
	_place(Transform3D(Basis.looking_at((to - at).normalized(), Vector3.UP if absf((to - at).normalized().y) < 0.995 else Vector3.RIGHT), at), fov)

func _place(x: Transform3D, fov: float) -> void:
	x.origin.y = maxf(x.origin.y, sim.world.region.obstacle(x.origin.x, x.origin.z) + 1.5)
	cam.global_transform = x
	cam.fov = fov

## Konec: vše zpět do stavu před přehráváním
func finish() -> void:
	if _done: return
	_done = true
	set_process(false)
	for k: int in _puppet.keys(): _drop(k)
	for n in _hidden: if is_instance_valid(n): n.visible = true
	while _wi < rec.wounds.size():
		_wound(rec.wounds[_wi], false)
		_wi += 1
	t = rec.clock
	sim.world.region.rany.until(INF)
	for i in rec.actors.size():
		var a := rec.actors[i]
		if a.kind == "missile" or not is_instance_valid(a.node): continue
		var n: Node3D = a.node
		apply(a, rec.at(i, t), 0.0)
		if not (sim.is_seat(n) or n in sim.enemies or n in sim.allies): n.visible = false
	sim.combat.clear()
	sim.combat.ghost = false
	sim.fx.wipe()
	sim.fx.set_rate(1.0)
	for q in sim.seats:
		for m in q.muzzle: m.visible = false
		Sfx.player_gun(false, false, q.idx)
		q.hud.hidden_ = false
		q.snap_cam()
	if sim.split: sim.split.solo(false)
	rec.on = true
	sim.state = _state
	sim.set_process(true)
	closed.emit()
