class_name Plovaky
extends Gear
## Obojživelný podvozek: plováky s kolem v každém z nich. Nad drahou se kola vysunou, nad vodou zůstávají zatažená.

const STUPEN := 2.40 # kýl plováku pod počátkem letadla
const PONOR := 0.46  # ponor v klidu
const HRB := 9.5     # rychlost, při které plováky vystupují na skluz

var voda: Hladina
var plane := 0.0     # 0 = pluje jako loď, 1 = klouže po stupni
var kotva := false   # letoun stojí a nedrží ho motor
var motor := true
var flap := 0.0
var stani := 0.0     # jak dlouho stojí na vodě
var _y := 0.0        # výška nad klidovou polohou
var _vy := 0.0
var _bank := 0.0
var _vl := 0.0       # zdvih vlny pod plováky
var _said_b := false
var _kola: Array = []   # [uzel, základ, příďové]
var _klapky: Array = []
var _spray: Array[GPUParticles3D] = []
var _hit_t := 0.0
var drzi := false # posádka je v člunu, letoun se nehýbe

func setup(ac: Aircraft, s: Seat) -> void:
	super(ac, s)
	voda = Hladina.new_for(ac.sim.world.region)
	for e: Array in [["KolaPL", true], ["KolaPR", true], ["KolaZL", false], ["KolaZR", false]]:
		var n := a.model.find_child(e[0], true, false) as Node3D
		if n: _kola.append([n, n.transform, e[1]])
	for e: String in ["FlapL", "FlapR"]:
		var n := a.model.find_child(e, true, false) as Node3D
		if n: _klapky.append([n, n.transform.basis])
	if DisplayServer.get_name() == "headless": return
	for i in 4:
		# vějíře tříště od obou plováků a bílá brázda za nimi
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := a.sim.fx.puffs(a.sim.fx.m_water, 130 if i < 2 else 90, 0.85 if i < 2 else 1.3, 0.16, 1.7 if i < 2 else 1.3, 5.5 if i < 2 else 1.4,
			{one = false, expl = 0.0, dir = Vector3(side * (0.9 if i < 2 else 0.2), 0.75, 0.35), spread = 16.0 if i < 2 else 40.0, grav = Vector3(0, -8.5, 0), alpha = 0.42 if i < 2 else 0.30, er = 0.3, inh = 0.55 if i < 2 else 0.12, damp = 1.0, fin = 0.08, box = 120.0})
		p.emitting = false
		_spray.append(p)

func _build() -> void: pass

func na_vode() -> bool: return field != null and field == voda

## Letoun na hladině: začátek z vody nebo rybaření
func polozit(at: Vector3, dir: Vector3) -> void:
	reset()
	field = voda
	near = null
	ext = 0.0
	want = false
	plane = 0.0
	_y = 0.0
	_vy = 0.0
	pitch = deg_to_rad(1.0)
	a.vel = Vector3.ZERO
	a.speed = 0.0
	a.omega = Vector3.ZERO
	a.throttle = 0.0
	served = true
	kotva = true
	_vl = a.sim.world.region.vlna(at.x, at.z)
	var b := Basis.looking_at(Vector3(dir.x, 0, dir.z).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, pitch)
	a.global_transform = Transform3D(b, Vector3(at.x, voda.height(at) + _vl + STUPEN - PONOR, at.z))

func reset() -> void:
	super()
	plane = 0.0
	kotva = false
	stani = 0.0
	motor = true

func step(dt: float) -> void:
	if na_vode():
		want = false
		ext = move_toward(ext, 0.0, dt / 1.7)
		return
	super(dt)
	# klapky jdou ven při pomalém letu
	flap = move_toward(flap, 1.0 if a.speed < float(a.stats.vstall) * 1.75 and a.throttle < 0.85 else 0.0, dt / 1.4)
	var p := a.global_position
	if want and field == null and near and dist > near.length and voda.over(p) and p.y - voda.height(p) < 60.0: want = false

func touch(dt: float) -> void:
	if near and dist < near.length + 200.0 and near.over(a.global_position):
		super(dt)
		return
	_air += dt
	var p := a.global_position
	if not voda.over(p): return
	var b := a.global_transform.basis
	var h := p.y - voda.vyska(p.x, p.z)
	if h > 14.0: return
	if a.vel.y < 0.0 and b.y.y > 0.7: # přízemní polštář nad hladinou
		a.vel.y += -a.vel.y * smoothstep(12.0, STUPEN, h) * (1.4 if a.assist > 0 else 0.6) * dt
	var low := 0.0
	for q: Vector3 in [Vector3(-1.5, -STUPEN, 0), Vector3(1.5, -STUPEN, 0), Vector3(0, -2.0, -2.95), Vector3(0, -1.8, 3.5)]: low = minf(low, (b * q).y)
	if h + low > 0.0: return
	var sink := -a.vel.y
	if _air < 0.5 and sink < 0.3: return # právě se odlepil
	# náraz do přicházející vlny tvrdost dosednutí zčásti zvýší
	var pr := p + a.vel * 0.1
	sink += clampf((a.sim.world.region.vlny.h(pr.x, pr.z, 0.1) - a.sim.world.region.vlna(p.x, p.z)) * 10.0, 0.0, 8.0) * 0.3
	var ap := asin(clampf(-b.z.y, -1.0, 1.0))
	var bank := absf(atan2(-b.x.y, b.y.y))
	if b.y.y < 0.4 or bank > 0.42 or sink > 8.0 or ap < -0.20 or ap > 0.5:
		seat.last_cause = "tvrdé dosednutí na vodu"
		seat.crash()
		return
	if sink < -0.3: return
	var v := Vector2(a.vel.x, a.vel.z).length()
	cakl(p, clampf(sink * 0.35 + v * 0.012, 0.3, 2.2))
	if sink > 4.0:
		a.hit(a.max_hp * 0.06 * (sink - 3.0), p, null)
		seat.add_shake(0.8)
	if sink > 1.7 and v > float(a.stats.vstall) * 1.05:
		# odskok od hladiny
		a.global_position.y = voda.vyska(p.x, p.z) - low + 0.05
		a.vel.y = sink * 0.34
		a.vel.x *= 0.95
		a.vel.z *= 0.95
		seat.add_shake(0.25)
		_air = 0.0
		return
	_dosednuti(sink, bank)
	field = voda
	landed = true
	served = false
	kotva = false
	motor = true
	stani = 0.0
	pitch = ap
	plane = clampf(v / HRB - 0.6, 0.0, 1.0)
	_vl = a.sim.world.region.vlna(p.x, p.z)
	_y = h - _klid()
	_vy = -sink * 0.6
	a.vel.y = 0.0
	a.stalled = false
	seat.add_shake(clampf(sink * 0.08, 0.06, 0.4))

var _t_air := 0.0
func _dosednuti(sink: float, bank: float) -> void:
	if a.sim.time - _t_air < 4.0: return
	_t_air = a.sim.time
	var q := clampf(100.0 - maxf(sink - 0.6, 0.0) * 22.0 - rad_to_deg(bank) * 1.6, 0.0, 100.0)
	var g := "výborné" if q >= 85.0 else ("dobré" if q >= 65.0 else ("dostatečné" if q >= 40.0 else "tvrdé"))
	last = {points = int(q), sink = sink, side = 0.0, grade = g, field = "voda", deck = false}
	seat.hud.message("Dosednutí na vodu: %s,  %.1f m/s" % [g, sink], Style.GRN if q >= 65.0 else Style.INK, 4.0)

## Klidová výška počátku letadla nad hladinou podle toho, jak vysoko plováky klouzají
func _klid() -> float: return STUPEN - lerpf(PONOR, 0.10, plane)

func cakl(p: Vector3, k: float) -> void:
	Sfx.play("dosednuti_voda", linear_to_db(clampf(k * 0.6, 0.15, 1.0)), randf_range(0.92, 1.06))
	if DisplayServer.get_name() == "headless" or a.sim.near_cam(p) > 1600.0: return
	for s: float in [-1.5, 1.5]:
		var q := a.sim.fx.puffs(a.sim.fx.m_water, int(14 + 14 * k), 1.1, 0.4, 2.2 + k, 3.5 + 2.6 * k, {dir = Vector3.UP, spread = 48.0, grav = Vector3(0, -8.5, 0), alpha = 0.55, damp = 1.0, box = 40.0})
		var w := a.global_transform * Vector3(s, 0, 0.4)
		q.global_position = Vector3(w.x, voda.vyska(w.x, w.z) + 0.1, w.z)
		q.emitting = true

func roll(dt: float) -> void:
	if not na_vode():
		super(dt)
		return
	var st := a.stats
	var b := a.global_transform.basis
	var f := Vector3(-b.z.x, 0, -b.z.z).normalized()
	var r := f.cross(Vector3.UP)
	var v := a.vel.dot(f)
	var side := a.vel.dot(r)
	var vs: float = st.vstall
	var vmax: float = st.vmax
	var A: float = st.accel
	var p := a.global_position
	a.use_boost(dt)
	if a.throttle > 0.02 or a.boosting:
		if kotva and not drzi: seat.hud.message("Kotva vytažena", Style.INK, 1.6)
		kotva = false
		motor = true
	var thr := (a.throttle * a.throttle * 0.25 + a.throttle * 0.75) * (1.0 + (float(st.get("boost_k", 0.75)) if a.boosting else 0.0)) * (0.55 + 0.45 * clampf(a.hp / a.max_hp * 1.6, 0.0, 1.0))
	var av := absf(v)
	plane = lerpf(plane, smoothstep(HRB * 0.75, HRB * 1.65, av), 1.0 - exp(-dt * 2.2))
	# odpor: vlastní vlna plováků vrcholí těsně před skluzem
	var drag := av * av * 0.030 * (1.0 - plane) + 3.2 * exp(-pow((av - HRB) / 4.0, 2.0)) + plane * (0.9 + 0.022 * av) + minf(av, 1.0) * 0.25
	drag += A * 0.85 * v * v / (vmax * vmax) + absf(a.in_roll) * plane * 0.6
	if a.in_pitch < -0.4: drag += 2.0 * plane # příď tlačená do vody brzdí
	if a.in_brake: drag += 3.4 * smoothstep(0.0, 4.0, av)
	if kotva: drag += 1.2 * minf(av, 1.0)
	v += A * thr * 1.05 * (1.35 - 0.5 * minf(av / vmax, 2.0)) * dt
	v = move_toward(v, 0.0, drag * dt)
	side *= exp(-dt * lerpf(1.6, 3.4, plane))
	# vodní kormidla a směrovka
	var inp := clampf(a.in_yaw + a.in_roll * 0.8, -1.0, 1.0)
	var go := clampf(av / 2.0 + a.throttle * 1.4, 0.0, 1.0)
	var rate := inp * go * lerpf(0.52, lerpf(0.36, 0.14, smoothstep(15.0, 40.0, av)), plane)
	if drzi or kotva: rate = 0.0
	f = f.rotated(Vector3.UP, -rate * dt)
	# vlny podle větru
	var w := a.sim.world.region.vlny.plave(p, Vector2(f.x, f.z), 5.6, 3.0)
	var goal := deg_to_rad(1.0) + deg_to_rad(7.5) * exp(-pow((av - HRB) / 4.5, 2.0)) * clampf(thr * 1.6, 0.25, 1.0) + deg_to_rad(2.6) * plane + clampf(a.in_pitch, -0.3, 1.0) * deg_to_rad(8.0) * smoothstep(5.0, vs * 0.8, av)
	goal += clampf(w.y, -0.35, 0.35) * (1.0 - plane * 0.55)
	pitch = lerpf(pitch, goal, 1.0 - exp(-dt * 3.4))
	_vl = lerpf(_vl, w.x * (1.0 - plane * 0.35), 1.0 - exp(-dt * 7.0))
	_vy += (-_y * 26.0 - _vy * 5.5) * dt
	_y += _vy * dt
	var bk := -rate * av * 0.030 * plane - rate * 0.05 + clampf(w.z, -0.3, 0.3) * (1.0 - plane * 0.5) + 0.008 * sin(a._t * 1.35)
	_bank = lerpf(_bank, bk, 1.0 - exp(-dt * 2.4))
	a.vel = f * v + f.cross(Vector3.UP) * side
	if kotva and av < 0.4: a.vel = a.vel * exp(-dt * 2.0)
	var np := p + a.vel * dt
	# břeh: plováky se opřou o dno
	_hit_t -= dt
	for q: Vector3 in [f * 3.4 * signf(v + 0.001), f.cross(Vector3.UP) * 2.0, f.cross(Vector3.UP) * -2.0, f * -3.6]:
		var at := np + q
		if voda.shore(at.x, at.z) > 0.6: continue
		if av > 21.0:
			seat.last_cause = "náraz do břehu"
			seat.crash()
			return
		if av > 7.0 and _hit_t <= 0.0:
			_hit_t = 1.0
			a.hit(a.max_hp * 0.02 * (av - 5.0), at, null)
			seat.add_shake(0.6)
		var back := Vector3(_sklon(at).x, 0, _sklon(at).y)
		a.vel = a.vel * 0.3 + back * 0.6
		np = p + back * dt * 0.8
		v = a.vel.dot(f)
		break
	# za hranici oblasti se neplave
	if maxf(absf(np.x), absf(np.z)) > 12000.0:
		np = p
		a.vel = Vector3.ZERO
	p = np
	a.speed = absf(v)
	a.g_load = lerpf(a.g_load, 1.0 + _vy * 0.15, 0.2)
	a.aoa = pitch
	a.beta = 0.0
	a.stalled = false
	a.updraft = 0.0
	a.omega = Vector3.ZERO
	p.y = voda.height(p) + _klid() + _y + _vl
	a.global_transform = Transform3D((Basis.looking_at(f, Vector3.UP) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.FORWARD, _bank)).orthonormalized(), p)
	flap = move_toward(flap, 1.0 if a.throttle > 0.3 else 0.0, dt / 1.4)
	var vr := v / vs
	var up := vr * vr * (0.32 + pitch / deg_to_rad(16.0))
	if vr > 0.8 and (up > 1.02 and (a.in_pitch > 0.12 or up > 1.7)):
		field = null
		_air = 0.0
		landed = false
		a.vel.y = 1.3
		cakl(p, 0.4)
		return
	_stoji(av, dt)

func _sklon(p: Vector3) -> Vector2:
	return Vector2(voda.shore(p.x + 8.0, p.z) - voda.shore(p.x - 8.0, p.z), voda.shore(p.x, p.z + 8.0) - voda.shore(p.x, p.z - 8.0)).normalized()

func _stoji(av: float, dt: float) -> void:
	if av > 0.8 or a.throttle > 0.02:
		stani = 0.0
		return
	stani += dt
	if stani < 0.6: return
	if landed:
		landed = false
		if not last.is_empty(): a.sim.mission.on_landing(seat, last)
	if not kotva:
		kotva = true
		if not drzi: seat.hud.message("Letoun kotví", Style.INK, 2.0)

func visual() -> void:
	var e := smoothstep(0.0, 1.0, ext)
	for k: Array in _kola:
		var n: Node3D = k[0]
		var t0: Transform3D = k[1]
		if k[2]: n.transform = Transform3D(t0.basis * Basis(Vector3.RIGHT, (1.0 - e) * deg_to_rad(165.0)), t0.origin)
		else: n.transform = Transform3D(t0.basis, t0.origin + Vector3(0, 0.47 * (1.0 - e), 0))
	for k: Array in _klapky: (k[0] as Node3D).transform.basis = (k[1] as Basis) * Basis(Vector3.RIGHT, flap * 0.5)
	if _spray.is_empty(): return
	var m := a.sim.world.terrain.mat as ShaderMaterial
	var f := a.fwd()
	var fl := Vector2(f.x, f.z).normalized()
	m.set_shader_parameter("plov_on", 1.0 - 0.5 * plane if na_vode() and not a.gone else 0.0)
	m.set_shader_parameter("plov_a", Vector4(a.global_position.x, a.global_position.z, fl.x, fl.y))
	var on := na_vode() and a.speed > 2.5 and not a.gone and a.sim.state != "pause"
	var amt := smoothstep(2.5, 14.0, a.speed) * (1.0 - 0.45 * smoothstep(18.0, 34.0, a.speed))
	for i in 4:
		var p := _spray[i]
		p.emitting = on
		if not on: continue
		var s := -1.5 if i % 2 == 0 else 1.5
		var at := a.global_transform * Vector3(s + signf(s) * 0.3, 0, lerpf(-2.2, -0.2, plane) if i < 2 else 3.2)
		p.global_transform = Transform3D(Basis.looking_at(Vector3(a.fwd().x, 0, a.fwd().z).normalized(), Vector3.UP), Vector3(at.x, voda.vyska(at.x, at.z) + 0.08, at.z))
		p.amount_ratio = clampf(amt * (1.0 if i < 2 else 0.8), 0.05, 1.0)
