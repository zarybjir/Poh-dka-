class_name Pilot
extends RefCounted
## Umělý pilot: hlídka, útok, únik, vyhýbání terénu.

var a: Aircraft
var sim: Sim
var target: Node3D
var skill := 0.5 # 0..1
var mode := "attack"
var route: Array[Vector3] = []
var ri := 0
var loop_route := true
var t := 0.0
var _evade := 0.0
var _evdir := Vector3.UP
var _burst := 0.0
var _cool := 0.0
var _gun := 0
var _mcool := 12.0
var _flare_cd := 0.0
var _ext := 0.0
var passive := false
var leader: Aircraft
var assist_fire: Node3D # cíl, na který se ve formaci střílí společně s velitelem
var form_off := Vector3.ZERO
var speed_want := 0.0
var min_agl := 90.0
var _see := true
var _see_t := 0.0
var _last_p := Vector3.ZERO
var _last_v := Vector3.ZERO

func setup(ac: Aircraft, s: Sim, sk: float) -> void:
	a = ac
	sim = s
	skill = sk
	t = randf() * 10.0
	_mcool = randf_range(10.0, 20.0)
	a.assist = 1

## Natočení k požadovanému směru ve světě. Vrací odchylku v radiánech.
func steer(dir: Vector3, gain := 1.0) -> float:
	var b := a.global_transform.basis
	var l := b.inverse() * dir.normalized()
	var ang := acos(clampf(-l.z, -1.0, 1.0))
	var side := Vector2(l.x, l.y)
	if ang < 0.10:
		# jemné zaměření bez velkého náklonu
		a.in_pitch = clampf(l.y * 9.0 * gain, -1.0, 1.0)
		a.in_yaw = clampf(l.x * 5.0 * gain, -0.8, 0.8)
		var bank := atan2(-b.x.y, b.y.y)
		a.in_roll = clampf(l.x * 6.0 - bank * 0.35, -0.7, 0.7)
	else:
		var roll_err := atan2(side.x, side.y)
		if ang < 0.5 and l.y < 0.0 and absf(roll_err) > 2.2:
			# mírné potlačení místo obratu na záda
			a.in_pitch = clampf(l.y * 3.0, -0.6, 0.0)
			a.in_roll = clampf(l.x * 2.5, -1.0, 1.0)
		else:
			a.in_roll = clampf(roll_err * 1.5 * gain, -1.0, 1.0)
			a.in_pitch = clampf(ang * 2.2 * gain, 0.0, 1.0) * clampf(cos(roll_err) * 1.4, 0.0, 1.0)
		a.in_yaw = clampf(l.x * 0.8, -0.4, 0.4)
	return ang

## Upraví směr, aby letadlo nenarazilo do hor
func avoid(dir: Vector3) -> Vector3:
	var p := a.global_position
	var reg := sim.world.region
	var v := a.vel
	var sp := maxf(v.length(), 40.0)
	var worst := 0.0
	for k: float in [0.9, 2.0, 3.6, 5.5]:
		var q := p + (v / sp * 0.55 + dir * 0.45) * sp * k
		var need := reg.obstacle(q.x, q.z) + min_agl * (0.6 + 0.4 * minf(k, 2.0)) - q.y
		if need > 0.0: worst = maxf(worst, need / (sp * k))
	if worst > 0.0:
		var up := clampf(worst * 2.2, 0.0, 2.2)
		# volba strany s nižším terénem
		var h := Vector3(dir.x, 0, dir.z).normalized()
		if worst > 0.45:
			var r := h.cross(Vector3.UP)
			var gl := reg.obstacle(p.x - r.x * 700.0 + h.x * 700.0, p.z - r.z * 700.0 + h.z * 700.0)
			var gr := reg.obstacle(p.x + r.x * 700.0 + h.x * 700.0, p.z + r.z * 700.0 + h.z * 700.0)
			h = (h + r * (0.9 if gr < gl else -0.9)).normalized()
		return Vector3(h.x, maxf(dir.y, 0.0) + up, h.z).normalized()
	return dir

func think(dt: float) -> void:
	if a.dead: return
	t += dt
	_cool -= dt
	_mcool -= dt
	_flare_cd -= dt
	a.in_boost = false
	a.in_brake = false
	var vmax: float = a.stats.vmax
	var want := a.fwd()
	var throttle := 0.8
	var ev := sim.combat.threat_to(a)
	if ev < 900.0 and _flare_cd < 0.0 and a.stats.get("flares", 0) > 0 and randf() < dt * (0.5 + skill):
		a.stats.flares -= 1
		_flare_cd = 5.0
		sim.combat.drop_flare(a.global_position, a.vel * 0.6 + Vector3(0, -12, 0), a.team)
	var close := false
	if leader and is_instance_valid(leader) and not leader.dead and mode == "form":
		# místo ve formaci se drží podle vodorovného směru letu, takže výkrut velitele s ním nemává
		var f := leader.vel.normalized()
		var r := f.cross(Vector3.UP).normalized()
		var gp := leader.global_position + r * form_off.x + Vector3.UP * form_off.y - f * form_off.z
		var d := gp - a.global_position
		want = (leader.vel * lerpf(2.2, 1.1, clampf(d.length() / 400.0, 0.0, 1.0)) + d + (leader.vel - a.vel) * 0.9).normalized()
		var along := d.dot(f)
		throttle = clampf(leader.throttle + along * 0.02 + (leader.speed - a.speed) * 0.06, 0.05, 1.0)
		a.in_boost = along > 60.0 and a.boost > 0.05
		a.in_brake = along < -40.0 and a.speed > leader.speed
		close = d.length() < 90.0
		if assist_fire and is_instance_valid(assist_fire) and not assist_fire.dead:
			var to := assist_fire.global_position - a.global_position
			var eta := to.length() / float(a.stats.get("bullet_v", 850.0))
			var tv: Vector3 = assist_fire.vel if "vel" in assist_fire else Vector3.ZERO
			var dir := (to + (tv - a.vel) * eta + Vector3(0, 4.9 * eta * eta, 0)).normalized()
			if a.fwd().angle_to(dir) < 0.12 and to.length() < 1100.0 and sim.can_fire(a): _shoot(dir, dt)
	elif mode == "attack" and not passive and is_instance_valid(target) and not target.dead:
		var r := _attack(dt)
		want = r[0]
		throttle = r[1]
	elif route.size() > 0:
		var wp := route[ri]
		if a.global_position.distance_to(wp) < maxf(220.0, a.speed * 1.6):
			ri += 1
			if ri >= route.size(): ri = 0 if loop_route else route.size() - 1
		want = (route[ri] - a.global_position).normalized()
		throttle = 0.6 if speed_want <= 0.0 else clampf(0.55 + (speed_want - a.speed) * 0.04, 0.05, 1.0)
	else:
		want = (Vector3(cos(t * 0.12), 0.0, sin(t * 0.12)) + Vector3(0, (sim.world.region.obstacle(a.global_position.x, a.global_position.z) + 500.0 - a.global_position.y) * 0.002, 0)).normalized()
	# okraj oblasti
	var pp := a.global_position
	if maxf(absf(pp.x), absf(pp.z)) > 11500.0: want = (Vector3(-pp.x, 0, -pp.z).normalized() + want * 0.3).normalized()
	want = avoid(want)
	if a.speed < float(a.stats.vstall) * 1.35:
		want = (want + Vector3(0, -0.35, 0)).normalized()
		throttle = 1.0
	a.throttle = move_toward(a.throttle, throttle, dt * 1.2)
	steer(want, lerpf(0.75, 1.15, skill))
	if close and a.in_pitch < 0.7:
		# vedle velitele přebírá jeho náklon
		var lb := leader.global_transform.basis
		var ob := a.global_transform.basis
		if lb.y.y > 0.1 and ob.y.y > 0.1: a.in_roll = clampf((atan2(-lb.x.y, lb.y.y) - atan2(-ob.x.y, ob.y.y)) * 1.8 + a.in_roll * 0.25, -1.0, 1.0)
	if a.speed > vmax * 1.15: a.throttle = 0.2

func _attack(dt: float) -> Array:
	var p := a.global_position
	var tp := target.global_position
	var tv: Vector3 = target.vel if "vel" in target else Vector3.ZERO
	# soupeře v mraku nevidí: letí k místu, kde by podle posledního pohledu měl být
	_see_t -= dt
	if _see_t <= 0.0:
		_see_t = randf_range(0.25, 0.4)
		_see = sim.sees(p, tp)
	if _see:
		_last_p = tp
		_last_v = tv
	else:
		_last_p += _last_v * dt
		tp = _last_p
		tv = _last_v
	var d := tp - p
	var dist := d.length()
	var to := d / maxf(dist, 1.0)
	var tb: float = to.dot(a.fwd())
	# je útočník za mnou?
	if _evade > 0.0:
		_evade -= dt
		var j := sin(t * 1.9) * 0.6
		var h := (_evdir + a.global_transform.basis.x * j).normalized()
		a.in_boost = skill > 0.4 and a.boost > 0.3
		return [h, 1.0]
	if target is Aircraft and dist < 700.0 and tb < -0.2 and (target as Aircraft).fwd().dot(-to) > 0.93 and randf() < dt * (0.35 + skill * 0.9):
		_evade = randf_range(1.6, 3.4)
		var rr := a.global_transform.basis.x * (1.0 if randf() > 0.5 else -1.0)
		_evdir = (rr + Vector3(0, randf_range(-0.25, 0.7), 0) + a.fwd() * 0.3).normalized()
	# po přeletu se vzdálí, aby se mohl vrátit
	if _ext > 0.0:
		_ext -= dt
		if dist > (1300.0 if target is Aircraft else 2100.0): _ext = 0.0
		if not target is Aircraft: return [_evdir, 1.0]
		return [(a.fwd() * Vector3(1, 0.2, 1) + Vector3(0, 0.12, 0)).normalized(), 1.0]
	if target is Aircraft:
		if dist < 170.0 and tb > 0.0: _ext = randf_range(1.5, 3.5)
	else:
		# velký nebo pozemní cíl: přelet a návrat z odstupu
		var big := target is Capital or target is Capital.Part
		var rr: float = 240.0
		if target is Capital.Part: rr = (target as Capital.Part).host.radius * 0.8 + 260.0
		elif target is Capital: rr = (target as Capital).radius + 260.0
		else: rr = clampf(a.speed * 3.2, 300.0, 560.0)
		if dist < rr:
			_ext = randf_range(9.0, 13.0)
			var away := a.global_transform.basis.x * (1.0 if to.dot(a.global_transform.basis.x) < 0.0 else -1.0)
			_evdir = (Vector3(a.fwd().x, 0, a.fwd().z).normalized() + Vector3(away.x, 0, away.z) * (0.8 if big else 0.35) + Vector3(0, 0.55, 0)).normalized()
			return [_evdir, 1.0]
	var bs: float = a.stats.get("bullet_v", 850.0)
	var eta := dist / bs
	var aim := tp + (tv - a.vel * 0.0) * eta + Vector3(0, 4.9 * eta * eta, 0)
	# chyba míření podle dovednosti
	var err := lerpf(20.0, 4.0, skill) * (dist / 600.0)
	aim += Vector3(sin(t * 1.1), sin(t * 1.7 + 1.0), sin(t * 1.3 + 2.0)) * err
	var dir := (aim - p).normalized()
	var closing := a.speed - tv.dot(to)
	var thr := 1.0
	if dist < 420.0 and closing > 25.0 and tb > 0.7: thr = 0.35
	a.in_boost = dist > 1600.0 and a.boost > 0.4
	var off := a.fwd().angle_to(dir)
	if off < lerpf(0.05, 0.03, skill) and dist < lerpf(650.0, 950.0, skill) and _see and sim.can_fire(a):
		_burst = maxf(_burst, 0.25)
	if _burst > 0.0:
		_burst -= dt
		_shoot(dir, dt)
		if _burst <= 0.0: _cool = randf_range(0.5, 1.4) * lerpf(1.6, 0.7, skill)
	if a.stats.get("missiles", 0) > 0 and _mcool < 0.0 and dist > 500.0 and dist < 2200.0 and tb > 0.94 and _see and sim.can_missile():
		_mcool = randf_range(14.0, 24.0) * lerpf(1.4, 0.8, skill)
		a.stats.missiles -= 1
		sim.combat.fire_missile(p - a.global_transform.basis.y * 1.5, a.vel + a.fwd() * 30.0, target, a, a.team, 34.0, lerpf(0.75, 1.05, skill), 230.0)
	return [dir, thr]

var _acc := 0.0
func _shoot(dir: Vector3, dt: float) -> void:
	if _cool > 0.0 and _burst <= 0.0: return
	_acc += float(a.stats.get("rof", 14.0)) * dt
	while _acc >= 1.0:
		_acc -= 1.0
		var o := a.global_position + a.fwd() * a.radius
		if a.guns.size() > 0:
			_gun = (_gun + 1) % a.guns.size()
			o = a.guns[_gun].global_position
		var sp := lerpf(0.012, 0.005, skill)
		var d := (a.fwd().lerp(dir, 0.75) + Vector3(randf_range(-sp, sp), randf_range(-sp, sp), randf_range(-sp, sp))).normalized()
		sim.combat.fire(o, a.vel + d * float(a.stats.get("bullet_v", 850.0)), a.team, a.stats.get("dmg", 3.0), a, 1.6, a.stats.get("laser", false))
		if a.stats.get("laser", false): Sfx.play3d("laser_shot", o)
	if not a.stats.get("laser", false): sim.gun_sound(a)
