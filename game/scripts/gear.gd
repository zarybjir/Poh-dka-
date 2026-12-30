class_name Gear
extends RefCounted
## Podvozek hráčova letadla: vysouvání, dotyk, pojíždění, vzlet, brzdicí lana, katapult a obsluha na zemi.

## Rozložení podvozku podle letadla: hlavní kola [x, závěs y, z], spodek kol, třetí kolo [závěs y, z, 1 = příďové], pevný
const KIND := {
	"p1": {bottom = 1.16, z = -0.95, main = [], third = [-0.46, 4.0, 0], rest = 8.0, fixed = true},
	"p2": {bottom = 1.95, z = 0.55, main = [1.95, -0.45, 0.55], third = [-0.62, -2.35, 1], rest = 0.0},
	"p3": {bottom = 1.80, z = -0.85, main = [1.55, -0.35, -0.85], third = [-0.12, 4.25, 0], rest = 10.5, back = true},
	"p4": {bottom = 1.95, z = -0.85, main = [2.45, -0.30, -0.85], third = [-0.35, 4.35, 0], rest = 10.5},
	"p5": {bottom = 1.75, z = 0.75, main = [1.55, -0.33, 0.75], third = [-0.55, -3.9, 1], rest = 0.0},
	"p7": {bottom = 1.95, z = 0.95, main = [0.62, -0.42, 0.95], third = [-0.50, -2.75, 1], rest = 0.0},
	"p8": {bottom = 2.18, z = 1.50, main = [1.55, -0.62, 1.50], third = [-0.72, -4.45, 1], rest = 0.0},
	"p9": {bottom = 2.82, z = 0.17, main = [1.51, -2.5, 0.17], third = [-1.81, -3.28, 1], rest = -2.8},
	"p6": {bottom = 2.20, z = 0.85, main = [1.45, -0.16, 0.85], third = [-0.52, -3.5, 1], rest = 0.0},
}

var a: Aircraft
var seat: Seat
var k := {}
var ext := 0.0      # vysunutí 0..1
var want := false
var field: Field    # plocha, po které letadlo jede
var near: Field     # nejbližší místo k přistání
var dist := 1e9     # vzdálenost od jeho středu
var pitch := 0.0    # podélný sklon na zemi
var parts: Array[Dictionary] = []
var wheel := 0.0    # natočení kol
var squat := 0.0    # stlačení vzpěr
var _sq_v := 0.0
var _air := 0.0
var hooked := false
var shot := -1.0    # probíhající start katapultem
var on_cat := false
var stop_t := 0.0
var served := false
var last := {}      # hodnocení posledního dosednutí
var landed := false # po dosednutí ještě nestálo
var _near_t := 0.0
var _said := 0.0

func setup(ac: Aircraft, s: Seat) -> void:
	a = ac
	seat = s
	k = KIND.get(a.stats.id, KIND.p2)
	ext = 1.0 if k.get("fixed", false) else 0.0
	want = ext > 0.5
	if DisplayServer.get_name() != "headless": _build()

func _build() -> void:
	if k.get("fixed", false) or not ResourceLoader.exists("res://models/env/gear_main.glb"): return
	var m: Array = k.main
	for s: float in [-1.0, 1.0]: _leg("gear_main", Vector3(m[0] * s, m[1], m[2]), k.bottom + float(m[1]), 1.7, 0.38, s, not k.get("back", false))
	var t: Array = k.third
	var bottom: float = k.bottom
	if t[2] == 0:
		var r := deg_to_rad(float(k.rest))
		bottom = k.bottom * cos(r) + (k.z - float(t[1])) * sin(r) # záď sedí níž
	_leg("gear_nose" if t[2] == 1 else "gear_tail", Vector3(0, t[0], t[1]), bottom + float(t[0]), 1.6 if t[2] == 1 else 0.55, 0.30 if t[2] == 1 else 0.16, 1.0, false)

func _leg(n: String, at: Vector3, reach: float, axle: float, r: float, side: float, inward: bool) -> void:
	var d := leg(a.model, a.sim.world, n, at, reach, axle, r, side)
	if d.is_empty(): return
	d.n.visible = false
	d.inward = inward
	parts.append(d)

## Noha se zmenší nebo zvětší tak, aby kolo dosáhlo na zem
static func leg(model: Node3D, w: World, n: String, at: Vector3, reach: float, axle: float, r: float, side: float) -> Dictionary:
	var f := "res://models/env/%s.glb" % n
	if not ResourceLoader.exists(f): return {}
	var x := (load(f) as PackedScene).instantiate() as Node3D
	var pv := Node3D.new()
	model.add_child(pv)
	pv.position = at
	pv.add_child(x)
	Mats.convert(x, w, {matny = true})
	var sc := maxf(reach, 0.2) / (axle + r)
	x.scale = Vector3(sc * side, sc, sc)
	return {n = pv, wheel = x.find_child("Wheel", true, false), side = side, r = r * sc, nose = n == "gear_nose"}

## Výška počátku letadla nad zemí při daném sklonu
func stand(p: float) -> float: return k.bottom * cos(p) + k.z * sin(p)

func place(f: Field, i := 0) -> void:
	var s := f.start(i)
	field = f
	near = f
	ext = 1.0
	want = true
	on_cat = f.deck
	shot = -1.0
	hooked = false
	landed = false
	served = true
	pitch = deg_to_rad(float(k.rest))
	a.vel = Vector3.ZERO
	a.speed = 0.0
	a.omega = Vector3.ZERO
	a.throttle = 0.0
	var b := Basis.looking_at(s[1], Vector3.UP) * Basis(Vector3.RIGHT, pitch)
	a.global_transform = Transform3D(b, s[0] + Vector3(0, stand(pitch), 0))
	a.global_position.y = f.height(a.global_position) + stand(pitch)

func reset() -> void:
	field = null
	hooked = false
	on_cat = false
	shot = -1.0
	landed = false

func step(dt: float) -> void:
	_near_t -= dt
	if _near_t <= 0.0:
		_near_t = 0.3
		near = null
		dist = 1e9
		for f in a.sim.world.fields:
			var d := Vector2(f.pos.x - a.global_position.x, f.pos.z - a.global_position.z).length()
			if d < dist:
				dist = d
				near = f
	if near == null: return
	if field == null and not k.get("fixed", false):
		var up := a.global_position.y - near.pos.y
		if want: want = not (dist > 3000.0 or up > 420.0 or (up > 25.0 and a.vel.y > 3.0 and a.throttle > 0.7) or a.in_boost and up > 12.0)
		elif dist < 2600.0 and up < 330.0 and a.vel.y < 1.5 and a.speed < minf(float(a.stats.vmax) * 0.80, 180.0) and a.throttle < 0.72:
			# jen když letoun míří k dráze
			var to := near.pos - a.global_position
			want = dist < near.length * 0.6 or Vector2(a.vel.x, a.vel.z).normalized().dot(Vector2(to.x, to.z).normalized()) > 0.86
		if a.vis: want = up < (70.0 if want else 45.0) and (dist < 220.0 if near.deck else near.over(a.global_position, 260.0))
	var e0 := ext
	ext = move_toward(ext, 1.0 if want or field else 0.0, dt / 1.7)
	if e0 == 0.0 and ext > 0.0 or e0 == 1.0 and ext < 1.0: Sfx.play("ui_move", -6.0, 0.6)

## Dosednutí: volá se po posunu letadla ve vzduchu
func touch(dt: float) -> void:
	_air += dt
	if near == null or dist > near.length + 200.0: return
	var p := a.global_position
	if not near.over(p): return
	if _air < 0.8 and a.vel.y > -2.0 and p.y > near.height(p): return # právě se odlepil
	var h := p.y - near.height(p)
	var b := a.global_transform.basis
	var ap := asin(clampf(-b.z.y, -1.0, 1.0))
	var need := stand(ap)
	if ext > 0.9 and h < 14.0 and a.vel.y < 0.0 and b.y.y > 0.7 and not a.vis:
		# přízemní polštář: nízko nad dráhou křídla nesou lépe
		a.vel.y += (-a.vel.y) * smoothstep(12.0, need, h) * (1.5 if a.assist > 0 else 0.7) * dt
	if h > need or h < -6.0: return
	var sink := -a.vel.y
	var bank := absf(atan2(-b.x.y, b.y.y))
	if b.y.y < 0.3 or bank > 0.55 or sink > 9.0 or absf(ap) > 0.6:
		seat.last_cause = "tvrdé přistání"
		seat.crash()
		return
	if ext < 0.9:
		# břichem o dráhu
		a.global_position.y = near.height(p) + 1.1
		a.vel.y = 2.0
		a.vel *= 0.93
		a.hit(a.max_hp * 0.16, p, null)
		a.sim.fx.sparks(p, 24, 22.0)
		seat.add_shake(0.8)
		return
	if sink < -0.5: return # letoun už stoupá
	if sink > 5.0:
		a.hit(a.max_hp * 0.05 * (sink - 4.0), p, null)
		seat.add_shake(0.9)
	_judge(sink)
	a.vis = false
	field = near
	_sq_v = -sink * 0.5
	landed = true
	served = false
	hooked = false
	on_cat = false
	stop_t = 0.0
	pitch = ap
	a.vel.y = 0.0
	a.stalled = false
	seat.add_shake(clampf(sink * 0.09, 0.08, 0.5))
	Sfx.play("ui_move", 0.0, 0.45)
	for s: float in [-1.0, 1.0]: a.sim.fx.tyre(a.global_transform * Vector3(float((k.main + [1.2])[0]) * s, -k.bottom, k.z), a.vel)

func _judge(sink: float) -> void:
	if _air < 4.0: return # odskok
	var l := near.local(a.global_position)
	var ang := rad_to_deg(Vector2(a.fwd().x, a.fwd().z).angle_to(Vector2(near.dir.x, near.dir.z)))
	var opposite := absf(ang) > 90.0
	if opposite:
		ang = 180.0 - absf(ang)
		l.x = near.length - l.x
	var off := absf(l.x - near.aim() - (0.0 if near.deck else 40.0))
	var q := 100.0 - maxf(sink - 1.2, 0.0) * 14.0 - absf(l.z) * (4.0 if near.deck else 3.0) - absf(ang) * 1.5 - maxf(off - (12.0 if near.deck else 70.0), 0.0) * (0.8 if near.deck else 0.12)
	if opposite and near.deck: q -= 40.0
	if a.vis: q = 100.0 - maxf(sink - 1.8, 0.0) * 14.0 - absf(l.z) * 2.0 # svisle se dosedá kdekoli na ose
	q = clampf(q, 0.0, 100.0)
	var g := "výborné" if q >= 85.0 else ("dobré" if q >= 65.0 else ("dostatečné" if q >= 40.0 else "tvrdé"))
	last = {points = int(q), sink = sink, side = absf(l.z), grade = g, field = near.name, deck = near.deck}
	_air = 0.0
	seat.hud.message("Dosednutí: %s,  %.1f m/s,  od osy %.1f m" % [g, sink, absf(l.z)], Style.GRN if q >= 65.0 else Style.INK, 5.0)

func bounce_clear() -> void: _air = 0.0

## Jízda po dráze místo letu
func roll(dt: float) -> void:
	var st: Dictionary = a.stats
	var b := a.global_transform.basis
	var f := Vector3(-b.z.x, 0, -b.z.z).normalized()
	var r := f.cross(Vector3.UP)
	var v := a.vel.dot(f)
	var side := a.vel.dot(r)
	var vs: float = st.vstall
	var vmax: float = st.vmax
	var A: float = st.accel
	var p := a.global_position
	var vr := v / vs
	if a.sto and v < 2.0 and a.in_brake and a.sto.open > 0.95 and a.in_pitch > 0.35:
		# svislý start
		field = null
		_air = 0.0
		hooked = false
		on_cat = false
		shot = -1.0
		landed = false
		a.vis = true
		a.throttle = 0.0
		a.vel = Vector3(0, 1.5, 0)
		seat.on_hover(true)
		return
	a.use_boost(dt)
	var boosting := a.boosting
	var thr := (a.throttle * a.throttle * 0.25 + a.throttle * 0.75) * (1.0 + (float(st.get("boost_k", 0.75)) if boosting else 0.0)) * (0.55 + 0.45 * clampf(a.hp / a.max_hp * 1.6, 0.0, 1.0))
	var acc := A * thr * 1.05 * (1.35 - 0.5 * minf(v / vmax, 2.0)) - A * 0.85 * v * v / (vmax * vmax) * 1.15
	var grass := not field.deck and absf(field.local(p).z) > field.width * 0.5
	var fr := (2.4 if grass else 0.32) + (7.5 if a.in_brake or (a.throttle < 0.05 and v < vs) else 0.0) + (3.0 if a.throttle < 0.05 and not on_cat else 0.0)
	if on_cat and shot < 0.0:
		acc = 0.0
		v = 0.0
		if a.throttle > 0.92 or a.in_boost:
			shot = 0.0
			seat.hud.message("Katapult", Style.ACC)
			Sfx.play("explosion_ground", -9.0, 1.7)
	if shot >= 0.0:
		var L := 78.0
		acc = pow(vs * 1.75, 2.0) / (2.0 * L)
		fr = 0.0
		shot += v * dt
		a.throttle = 1.0
		seat.add_shake(0.9 * dt)
		if shot > L: shot = -2.0; on_cat = false
	if field.deck and landed and not hooked and v > 12.0:
		var l := field.local(p + f * -4.0)
		if l.x > float(field.wires[0]) and l.x < float(field.wires[-1]) + 6.0 and f.dot(field.dir) > 0.9:
			hooked = true
			seat.hud.message("Zachyceno %d. lanem" % clampi(1 + field.wires.filter(func(w: float) -> bool: return w < l.x).size(), 1, field.wires.size()), Style.GRN)
			seat.add_shake(0.7)
			Sfx.play("bullet_hit_metal", 0.0, 0.5)
	if hooked: fr = maxf(fr, 27.0 + v * 0.12)
	v += acc * dt
	var dv := fr * dt
	v = maxf(v - dv, 0.0) if v > 0.0 else 0.0
	if hooked and v < 1.0:
		hooked = false
		a.throttle = 0.0
	side *= exp(-dt * (3.0 if grass else 7.0))
	# řízení příďovým nebo záďovým kolem a směrovkou
	var steer := clampf(a.in_yaw + a.in_roll * 0.8, -1.0, 1.0) * clampf(v / 5.0, 0.0, 1.0) * lerpf(0.75, 0.10, smoothstep(6.0, 55.0, v))
	if on_cat or shot >= 0.0 or hooked: steer = 0.0
	f = f.rotated(Vector3.UP, -steer * dt)
	# sklon: záďové kolo se zvedne samo, příď jde nahoru jen přitažením
	var rest := deg_to_rad(float(k.rest))
	var lift := smoothstep(0.45, 0.85, vr)
	var goal := lerpf(rest, 0.0, lift) + clampf(a.in_pitch, -0.2, 1.0) * deg_to_rad(11.0) * lift
	if shot >= 0.0: goal = deg_to_rad(4.0)
	pitch = lerpf(pitch, goal, 1.0 - exp(-dt * 3.2))
	_sq_v += (-squat * 160.0 - _sq_v * 11.0) * dt
	squat = clampf(squat + _sq_v * dt, -0.22, 0.10)
	wheel = fposmod(wheel + v / 0.38 * dt, TAU)
	a.vel = f * v + f.cross(Vector3.UP) * side
	p += a.vel * dt
	a.speed = v
	a.g_load = 1.0 + squat * -3.0
	a.aoa = pitch
	a.beta = 0.0
	a.stalled = false
	a.updraft = 0.0
	a.omega = Vector3.ZERO
	var on := field.over(p, 60.0 if not field.deck else 0.0)
	var up := pow(vr, 2.0) * (0.30 + pitch / deg_to_rad(16.0))
	p.y = field.height(p) + stand(pitch) + squat
	var nb := Basis.looking_at(f, Vector3.UP) * Basis(Vector3.RIGHT, pitch)
	if grass and v > 6.0: nb = nb * Basis(Vector3.FORWARD, sin(a._t * 17.0) * 0.006 * minf(v / 20.0, 1.0))
	a.global_transform = Transform3D(nb.orthonormalized(), p)
	if not on or shot == -2.0 or (up > 1.02 and (a.in_pitch > 0.12 or up > 1.7)):
		# odlepení od země
		field = null
		_air = 0.0
		hooked = false
		if on: a.vel.y = maxf(a.vel.y, 1.2 if shot != -2.0 else 2.5)
		if shot == -2.0: a.vel += f * 0.0
		shot = -1.0
		if landed and near and near.deck and not served: seat.hud.message("Lana minuta, přistání je potřeba opakovat", Style.RED, 4.0)
		landed = false
		return
	_service(v, dt)

## Oprava, rakety a světlice při stání
func _service(v: float, dt: float) -> void:
	if v > 1.2 or on_cat:
		stop_t = 0.0
		return
	stop_t += dt
	if landed and stop_t > 0.6:
		landed = false
		var m := a.sim.mission
		if not last.is_empty(): m.on_landing(seat, last)
	if served or stop_t < 0.8 or a.sim.state != "play": return
	var full := true
	if a.hp < a.max_hp:
		a.hp = minf(a.hp + a.max_hp * 0.22 * dt, a.max_hp)
		full = false
	_said += dt
	if _said > 0.55:
		_said = 0.0
		if seat.weapons and seat.missiles_left < seat.missiles_max:
			seat.missiles_left += 1
			Sfx.play("ui_move", -8.0, 0.8)
			full = false
		elif seat.weapons and seat.bombs_left < seat.bombs_max:
			seat.bombs_left += 1
			Sfx.play("ui_move", -8.0, 0.7)
			full = false
		elif seat.flares_left < int(a.stats.get("flares", 6)):
			seat.flares_left += 1
			full = false
	else: full = false
	if not full:
		seat.hud.message("Oprava a doplnění", Style.INK, 0.6)
		return
	served = true
	a.repair()
	seat.heat = 0.0
	if field.deck:
		# obsluha přetáhne letoun na katapult
		seat.black = 1.0
		place(field, seat.idx)
		seat.snap_cam()
	seat.hud.message("Letoun je připraven, vzlet plným tahem", Style.GRN, 5.0)
	if a.sto: seat.hud.message("Svislý start: podržet brzdu a přitáhnout páku", Style.INK, 5.0)
	Sfx.play("checkpoint", -4.0)

func visual() -> void:
	for q in parts:
		var n: Node3D = q.n
		n.visible = ext > 0.02
		if not n.visible: continue
		var fold := (1.0 - smoothstep(0.0, 1.0, ext)) * deg_to_rad(92.0)
		n.basis = Basis(Vector3.FORWARD, fold * float(q.side)) if q.inward else Basis(Vector3.RIGHT, -fold if q.nose else fold)
		if q.wheel: (q.wheel as Node3D).rotation.x = -wheel * 0.38 / float(q.r)
