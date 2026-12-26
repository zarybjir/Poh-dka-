class_name Rival
extends RefCounted
## Soupeř v závodě: letí po trati, rychlost přizpůsobuje zatáčkám a odstupu od hráče.

var a: Aircraft
var sim: Sim
var s := 0.0
var v := 80.0
var pace := 0.85
var side := 0.0
var up := 0.0
var fin := -1.0
var label := ""
var _bank := 0.0
var _t := 0.0

func setup(sm: Sim, i: int, type: String, pc: float) -> void:
	sim = sm
	pace = pc
	label = ["Novotná", "Berger", "Haugen", "Leitner"][i % 4]
	a = Aircraft.new()
	sim.add_child(a)
	a.setup(sim, Planes.enemy(type) if type in Planes.ENEMY else Planes.stats(type, {}))
	Planes.paint_mats(a.mats, [2, 4, 1, 6][i % 4])
	a.team = 0
	a.god = true
	a.label = label
	side = [-26.0, 24.0, -6.0, 9.0][i % 4]
	up = [4.0, 9.0, 18.0, -3.0][i % 4]
	_t = i * 2.1
	s = 60.0 + 55.0 * i
	a.spawn(at(s), Vector3.FORWARD, 80.0)
	v = 80.0
	place(0.0)

func at(x: float) -> Vector3:
	var c := sim.rings.curve
	var L := c.get_baked_length()
	return c.sample_baked(fposmod(x, L) if sim.rings.closed else clampf(x, 0.0, L), true)

func place(dt: float) -> void:
	var p0 := at(s)
	var p1 := at(s + 30.0)
	var p2 := at(s + 90.0)
	var d := (p1 - p0).normalized()
	if d.length() < 0.5: d = a.fwd()
	var d2 := (p2 - p1).normalized()
	if d2.length() < 0.5: d2 = d
	var r := d.cross(Vector3.UP).normalized()
	# u kruhu se dráha stáhne ke středu
	var near := 1e9
	for q in sim.rings.data:
		if q.s > s - 30.0:
			near = minf(near, absf(q.s - s))
			if q.s > s + 400.0: break
	var w := lerpf(0.32, 1.0, smoothstep(60.0, 260.0, near))
	var want := p0 + r * (side + sin(_t * 0.6) * 5.0) * w + Vector3.UP * (up + sin(_t * 0.83) * 3.0) * w
	want.y = maxf(want.y, sim.world.region.obstacle(want.x, want.z) + 14.0)
	var turn := d.signed_angle_to(d2, Vector3.UP) / maxf(p1.distance_to(p2), 1.0) * v * v
	_bank = lerpf(_bank, atan2(clampf(turn, -80.0, 80.0), 9.81), minf(dt * 3.0, 1.0)) if dt > 0.0 else 0.0
	var prev := a.global_position
	a.global_position = want
	var dir := d.slerp(d2, 0.3)
	var b := Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.BACK, _bank)
	a.global_transform.basis = Basis(a.global_transform.basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), minf(dt * 5.0, 1.0))) if dt > 0.0 else b
	a.vel = (want - prev) / dt if dt > 0.0 else dir * v
	a.speed = v
	a.throttle = 0.9
	a.g_load = 1.0 + absf(turn) / 9.81

func step(dt: float, player_s: float) -> void:
	_t += dt
	var p1 := at(s + 40.0)
	var p2 := at(s + 140.0)
	var p3 := at(s + 240.0)
	var k := (p2 - p1).normalized().angle_to((p3 - p2).normalized()) / 100.0
	var vm: float = minf(float(sim.player.stats.vmax), 230.0) * pace
	# odstup od hráče: vepředu mírně zpomalí, vzadu zrychlí
	var gap := s - player_s
	vm *= 1.0 - 0.13 * smoothstep(150.0, 1300.0, gap) + 0.10 * smoothstep(100.0, 1100.0, -gap)
	var tgt := minf(vm, sqrt(52.0 / maxf(k, 0.0005)))
	tgt *= 1.0 - 0.10 * signf(p2.y - p1.y) * minf(absf(p2.y - p1.y) / 40.0, 1.0)
	v = move_toward(v, tgt, dt * (9.0 if tgt > v else 16.0))
	s += v * dt
	place(dt)
