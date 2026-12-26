class_name Sroubek
extends Node3D
## Opravárenský robot. Při poškození vyleze ze šachty na hřbetě, dojde po trupu k průstřelu, zavaří ho a vrátí se.
## Nohy počítá inverzní kinematika, krok je trojnožkový: vždy stojí aspoň tři nohy.

const SC := 1.2           # měřítko modelu
const FEM := 0.24
const TIB := 0.31
const ARM := [0.18, 0.19]
const VYSKA := 0.15       # výška těla nad povrchem v jednotkách modelu
const DOUPE := Vector3(0, 0.49, -0.12)
const HP_RATE := 0.045    # podíl celkového stavu za sekundu
const HOLE_RATE := 0.14   # o kolik metrů za sekundu se zmenší průstřel

static var _map := {}

var r: Rorys
var st := "doupe"         # doupe, ven, chuze, prace, domu, dovnitr
var pos := DOUPE
var up := Vector3.UP
var yaw := 0.0
var t := 0.0
var _goal := Vector2.ZERO
var _way: Array[Vector2] = []
var _hole := -1
var _side := 1.0
var _legs: Array[Dictionary] = []
var _rameno: Node3D
var _predlokti: Node3D
var _arm := Vector3(0.05, 0.16, -0.30)
var _vel := 0.0
var _sq := 0.0            # přikrčení
var _spark: GPUParticles3D
var _glare: MeshInstance3D
var _lamp: OmniLight3D
var _snd: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()

func setup(o: Rorys, w: World) -> void:
	r = o
	_rng.seed = 11
	if _map.is_empty(): _map = JSON.parse_string(FileAccess.get_file_as_string("res://models/aircraft/rorys_hrbet.json"))
	var p := "res://models/aircraft/sroubek.glb"
	if not ResourceLoader.exists(p): return
	var x := (load(p) as PackedScene).instantiate() as Node3D
	var ms := Mats.convert(x, w)
	for m in ms:
		if w == null:
			# hangár nemá hory: plné osvětlení
			m.set_shader_parameter("t_noise", World.noise_tex())
		m.set_shader_parameter("emission", (m.get_shader_parameter("emission") as Vector3) * (minf(1.0, 0.45 / w.base_exposure) if w else 0.6) if m.get_shader_parameter("emission") is Vector3 else Vector3.ZERO)
	mats = ms
	var part := {}
	for n in ["Telo", "Stehno", "Holen", "Rameno", "Predlokti"]: part[n] = x.find_child(n, true, false)
	add_child(x)
	scale = Vector3.ONE * SC
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var hz: float = [-0.185, 0.0, 0.185][i]
			var hx: float = [0.155, 0.180, 0.155][i]
			var a := (part.Stehno as Node3D).duplicate() as Node3D
			var b := (part.Holen as Node3D).duplicate() as Node3D
			add_child(a)
			add_child(b)
			_legs.append({a = a, b = b, hip = Vector3(hx * s, 0, hz), rest = Vector3((hx + 0.25) * s, -VYSKA, hz * 1.95), den = Vector3((hx + 0.05) * s, -0.06, hz * 1.12), foot = Vector3.ZERO, from = Vector3.ZERO, to = Vector3.ZERO, t = 1.0, g = (i + (0 if s > 0.0 else 1)) % 2})
	(part.Stehno as Node3D).visible = false
	(part.Holen as Node3D).visible = false
	_rameno = part.Rameno
	_predlokti = part.Predlokti
	if r.a and DisplayServer.get_name() != "headless": _weld_fx()
	home()

var mats: Array[ShaderMaterial] = []

## Jiskry letí s letadlem a proud vzduchu je sráží dozadu
func _weld_fx() -> void:
	_spark = GPUParticles3D.new()
	_spark.amount = 70
	_spark.lifetime = 0.45
	_spark.local_coords = true
	_spark.fixed_fps = 0
	_spark.randomness = 0.6
	_spark.emitting = false
	_spark.visibility_aabb = AABB(Vector3.ONE * -8.0, Vector3.ONE * 16.0)
	_spark.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 1, 0.3)
	m.spread = 70.0
	m.initial_velocity_min = 1.0
	m.initial_velocity_max = 5.0
	m.gravity = Vector3(0, -3.0, 26.0)
	m.scale_min = 0.4
	m.scale_max = 1.0
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	_spark.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.22)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(12, 7, 2.4)
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = sm
	_spark.draw_pass_1 = q
	r.add_child(_spark)
	_glare = r.a.sim.fx._glow(Color(9, 13, 18), 0.8, Vector3.ZERO)
	_glare.visible = false
	r.add_child(_glare)
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 5.0
	_lamp.light_color = Color(0.70, 0.86, 1.0)
	_lamp.visible = false
	r.add_child(_lamp)

# ---------- povrch hřbetu ----------
static func h(x: float, z: float) -> float:
	var fx := (x - float(_map.x0)) / float(_map.krok)
	var fz := (z - float(_map.z0)) / float(_map.krok)
	var nx := int(_map.nx)
	var ix := clampi(int(floorf(fx)), 0, nx - 2)
	var iz := clampi(int(floorf(fz)), 0, int(_map.nz) - 2)
	var u := clampf(fx - ix, 0.0, 1.0)
	var v := clampf(fz - iz, 0.0, 1.0)
	var H: Array = _map.h
	var o := iz * nx + ix
	var q := [float(H[o]), float(H[o + 1]), float(H[o + nx]), float(H[o + nx + 1])]
	var best: float = q.max()
	if best < -5.0: return -0.1
	for i in 4: if q[i] < -5.0: q[i] = best
	return lerpf(lerpf(q[0], q[1], u), lerpf(q[2], q[3], u), v)

static func normal(x: float, z: float) -> Vector3:
	var d := 0.14
	return Vector3(h(x - d, z) - h(x + d, z), 2.0 * d, h(x, z - d) - h(x, z + d)).normalized()

## Kam robot smí: mimo překryt kabiny, šachtu a prstenec motoru
static func allowed(p: Vector2) -> Vector2:
	var s := 1.0 if p.x >= 0.0 else -1.0
	p.y = clampf(p.y, -3.0, 2.85)
	if p.y < 0.65: p.x = s * clampf(absf(p.x), 0.62, 0.92 if p.y < -1.0 else 1.75)
	else: p.x = clampf(p.x, -1.6, 1.6)
	return p

func _route(to: Vector2) -> void:
	_way.clear()
	var from := Vector2(pos.x, pos.z)
	# přes hřbet jen za šachtou
	if from.x * to.x < 0.0 and (from.y < 0.65 or to.y < 0.65):
		if from.y < 0.75: _way.append(Vector2(signf(from.x) * 0.66, 0.85))
		_way.append(Vector2(signf(to.x) * 0.66, 0.85))
	_way.append(to)

# ---------- chování ----------
func text() -> String: return {"doupe": "připraven", "prace": "opravuje"}.get(st, "na trupu")

func busy() -> bool: return st == "prace"

func home() -> void:
	st = "doupe"
	pos = DOUPE
	up = Vector3.UP
	yaw = 0.0
	t = 0.0
	_hole = -1
	for l in _legs:
		l.foot = _model(l.den)
		l.t = 1.0
	_pose(0.0)
	_weld(false)

func _model(v: Vector3) -> Vector3: return transform * v

func _basis() -> Basis:
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	f = (f - up * f.dot(up)).normalized()
	return Basis(f.cross(up), up, -f)

func _need() -> bool:
	if r.a == null: return true
	return not r.a.dead and (r.a.hp < r.a.max_hp * 0.985 or not r.a.skody.holes.is_empty())

func _next() -> void:
	_hole = -1
	var here := Vector2(pos.x, pos.z)
	if r.a:
		var hs := r.a.skody.holes
		var best := 1e9
		for i in hs.size():
			var g := allowed(Vector2(hs[i].x, hs[i].z))
			var d := g.distance_to(here)
			if d < best:
				best = d
				_hole = i
				_goal = g
	if _hole < 0: _goal = allowed(Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-2.4, 2.7)))
	else:
		# postaví se kousek vedle, aby na místo dosáhl ramenem
		var c := Vector2(r.a.skody.holes[_hole].x, r.a.skody.holes[_hole].z)
		var back := (here - c).normalized() if here.distance_to(c) > 0.2 else Vector2(0, 1)
		_goal = allowed(c + back * 0.42)
	_route(_goal)
	st = "chuze"
	t = 0.0

func _say(k: String) -> void:
	if r.a and r.a.is_player and r.a.sim.state == "play": Sfx.play(k)

func step(dt: float) -> void:
	if _legs.is_empty(): return
	dt = minf(dt, 0.05)
	t += dt
	var live := r.a == null or not r.a.dead
	var strain := 0.0
	if r.a: strain = maxf(1.0 if r.a.in_boost and r.a.boost > 0.0 else 0.0, smoothstep(7.0, 14.0, absf(r.a.g_load)))
	_sq = lerpf(_sq, strain, 1.0 - exp(-dt * 6.0))
	_vel = 0.0
	var welding := false
	match st:
		"doupe":
			if live and _need() and t > (0.7 if r.a else 6.0):
				st = "ven"
				t = 0.0
				_side = 1.0 if _rng.randf() < 0.5 else -1.0
				if r.a and not r.a.skody.holes.is_empty(): _side = 1.0 if r.a.skody.holes[0].x >= 0.0 else -1.0
				_say("robot_talk")
		"ven", "dovnitr":
			var k := clampf(t / 1.1, 0.0, 1.0)
			if st == "dovnitr": k = 1.0 - k
			var out := Vector3(0.72 * _side, h(0.72 * _side, -0.12), -0.12)
			var e := smoothstep(0.0, 1.0, k)
			pos = DOUPE.lerp(out, smoothstep(0.15, 1.0, e)) + Vector3(0, sin(PI * e) * 0.34, 0)
			up = Vector3.UP.slerp(normal(out.x, out.z), e)
			yaw = lerp_angle(yaw, 0.0 if st == "dovnitr" else -PI * 0.5 * _side, 1.0 - exp(-dt * 5.0))
			for l in _legs:
				l.foot = l.foot.lerp(_model((l.den as Vector3).lerp(l.rest, k)), 1.0 - exp(-dt * 14.0))
				l.t = 1.0
			if t > 1.1:
				if st == "ven": _next()
				else:
					home()
					return
		"chuze", "domu":
			_walk(dt)
			if _way.is_empty():
				t = 0.0
				if st == "domu":
					_side = 1.0 if pos.x >= 0.0 else -1.0
					st = "dovnitr"
				else: st = "prace"
			elif not live: _way.clear()
		"prace":
			var done := t > (3.0 if r.a else 2.2)
			var real: bool = r.a != null and r.a.sim.state != "replay"
			if r.a:
				welding = live and t > 0.35
				var hs := r.a.skody.holes
				if _hole >= hs.size(): _hole = -1
				if _hole >= 0:
					done = false
					var c := hs[_hole]
					var d := Vector2(c.x - pos.x, c.z - pos.z)
					if d.length() > 0.1: yaw = lerp_angle(yaw, atan2(-d.x, -d.y), 1.0 - exp(-dt * 6.0))
					if real and welding: done = r.a.skody.mend(_hole, HOLE_RATE * dt * (0.6 if strain > 0.5 else 1.0))
					elif not real: done = t > 2.5
				if real and welding: r.a.mend(r.a.max_hp * HP_RATE * dt)
			if done or not live:
				if live and _need() and (r.a or _rng.randf() < 0.75): _next()
				else:
					if r.a: _say("robot_done")
					st = "domu"
					_route(Vector2((1.0 if pos.x >= 0.0 else -1.0) * 0.72, -0.12))
	_pose(dt)
	_weld(welding)

func _walk(dt: float) -> void:
	if _way.is_empty(): return
	var here := Vector2(pos.x, pos.z)
	var d := _way[0] - here
	if d.length() < 0.06:
		_way.pop_front()
		return
	var want := atan2(-d.x, -d.y)
	var off := absf(angle_difference(yaw, want))
	yaw = lerp_angle(yaw, want, 1.0 - exp(-dt * 6.5))
	_vel = (1.5 if r.a else 0.55) * clampf(1.2 - off, 0.15, 1.0) * lerpf(1.0, 0.45, _sq) * smoothstep(0.0, 0.25, d.length() + 0.08)
	here += d.normalized() * minf(_vel * dt, d.length())
	pos = Vector3(here.x, lerpf(pos.y, h(here.x, here.y), 1.0 - exp(-dt * 12.0)), here.y)
	up = up.slerp(normal(here.x, here.y), 1.0 - exp(-dt * 8.0)).normalized()

# ---------- klouby ----------
func _pose(dt: float) -> void:
	var inside := st == "doupe"
	var lift := 0.06 if inside else VYSKA * lerpf(1.0, 0.62, _sq)
	if st in ["ven", "dovnitr"]: lift = VYSKA * 0.8
	var bob := sin(t * 21.0) * 0.006 * signf(_vel)
	transform = Transform3D(_basis().scaled_local(Vector3.ONE * SC), pos + up * (lift + bob) * SC)
	var inv := transform.affine_inverse()
	var moving := st in ["chuze", "domu", "prace"]
	for l in _legs:
		if moving:
			var w := _model(l.rest)
			var ahead := -transform.basis.z.normalized() * _vel * 0.09
			w = Vector3(w.x + ahead.x, 0, w.z + ahead.z)
			w.y = h(w.x, w.z)
			if l.t >= 1.0:
				if (l.foot as Vector3).distance_to(w) > 0.15 and not _other(l.g):
					l.from = l.foot
					l.t = 0.0
			if l.t < 1.0:
				l.t = minf(l.t + dt / (0.10 if _vel > 0.8 else 0.16), 1.0)
				l.foot = (l.from as Vector3).lerp(w, smoothstep(0.0, 1.0, l.t)) + up * sin(PI * float(l.t)) * 0.09
		var f: Vector3 = inv * (l.foot as Vector3)
		var hip: Vector3 = l.hip
		var d := f - hip
		var th := atan2(-d.z, d.x)
		var rr := Vector2(d.x, d.z).length()
		var L := clampf(Vector2(rr, d.y).length(), 0.09, FEM + TIB - 0.004)
		var p := atan2(d.y, rr) + acos(clampf((FEM * FEM + L * L - TIB * TIB) / (2.0 * FEM * L), -1.0, 1.0))
		var b := Basis(Vector3.UP, th)
		var knee := Vector2(cos(p), sin(p)) * FEM
		(l.a as Node3D).transform = Transform3D(b * Basis(Vector3.BACK, p), hip)
		(l.b as Node3D).transform = Transform3D(b * Basis(Vector3.BACK, atan2(d.y - knee.y, rr - knee.x)), hip + b * Vector3(knee.x, knee.y, 0))
	# rameno
	var base := Vector3(0.075, 0.125, -0.185)
	var goal := Vector3(0.075, 0.20, -0.06)
	if st == "prace":
		goal = Vector3(0.02, -0.10, -0.42)
		if r.a and _hole >= 0 and _hole < r.a.skody.holes.size():
			var c := r.a.skody.holes[_hole]
			var hx := c.x + cos(t * 5.0) * c.w * 0.6
			var hz := c.z + sin(t * 5.0) * c.w * 0.6
			goal = inv * Vector3(hx, h(hx, hz) + 0.02, hz)
		else: goal += Vector3(sin(t * 2.6) * 0.09, 0.03 * sin(t * 4.1), 0.05 * cos(t * 2.1))
	_arm = _arm.lerp(goal, 1.0 - exp(-dt * 9.0)) if dt > 0.0 else goal
	var q := _arm - base
	var th2 := atan2(-q.x, -q.z)
	var r2 := Vector2(q.x, q.z).length()
	var L2 := clampf(Vector2(r2, q.y).length(), 0.05, ARM[0] + ARM[1] - 0.003)
	var p2 := atan2(q.y, r2) + acos(clampf((ARM[0] * ARM[0] + L2 * L2 - ARM[1] * ARM[1]) / (2.0 * ARM[0] * L2), -1.0, 1.0))
	var b2 := Basis(Vector3.UP, th2)
	var el := Vector2(cos(p2), sin(p2)) * ARM[0]
	_rameno.transform = Transform3D(b2 * Basis(Vector3.RIGHT, p2), base)
	var qa := atan2(q.y - el.y, r2 - el.x)
	_predlokti.transform = Transform3D(b2 * Basis(Vector3.RIGHT, qa), base + b2 * Vector3(0, el.y, -el.x))
	_tip = _model(_predlokti.transform * Vector3(0, 0, -ARM[1]))
var _tip := Vector3.ZERO

func _other(g: int) -> bool:
	for l in _legs: if l.g != g and l.t < 1.0: return true
	return false

func _weld(on: bool) -> void:
	if _spark == null: return
	_spark.emitting = on
	_spark.position = _tip
	var k := randf()
	_glare.visible = on and k > 0.25
	_glare.position = _tip + up * 0.03
	_glare.scale = Vector3.ONE * (0.6 + k * 0.9)
	_lamp.visible = on
	_lamp.position = _tip + up * 0.25
	_lamp.light_energy = (1.0 + 5.0 * k) * r._jas
	if r.a.is_player: Sfx.weld(on and r.a.sim.state in ["play", "replay"], r.a.sim.seat_of(r.a))
