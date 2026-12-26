class_name Tricks
extends RefCounted
## Rozpoznávání akrobatických prvků a násobič.

signal done(name: String, pts: int, mult: int)
signal ended(total: int)

const NAMES := {
	loop = ["Přemet", 500], outside = ["Vnější přemet", 900], roll = ["Výkrut", 150], barrel = ["Sudový výkrut", 300],
	immel = ["Immelmann", 450], splits = ["Půlvýkrut s půlpřemetem", 400], cuban = ["Kubánská osmička", 1200], knife = ["Nožový let", 300],
	inverted = ["Let na zádech", 250], hammer = ["Souvrat", 700], low = ["Nízký průlet", 250], turn = ["Ostrá zatáčka", 250], close = ["Těsný průlet", 200],
}
var a: Aircraft
var sim: Seat
var combo := 0
var combo_t := 0.0
var bank_pts := 0
var total := 0
var counts := {}
var recent: Array[String] = []
var enabled := true

var _pitch := 0.0
var _roll := 0.0
var _rollg := 0.0
var _rollt := 0.0
var _loop_roll := 0.0
var _t := 0.0
var _hold := {}
var _turn := 0.0
var _last_yaw := 0.0
var _dir0 := Vector3.FORWARD
var _alt0 := 0.0
var _phase := ""
var _phase_t := 0.0
var _half := 0.0
var _hdir := Vector3.FORWARD
var _hup := 1.0
var _halt := 0.0
var _hroll := 0.0
var _up_t := -99.0
var _last_half_cuban := -99.0
var _low_cd := 0.0
var _roll_dir0 := Vector3.FORWARD

func setup(ac: Aircraft, s: Seat) -> void:
	a = ac
	sim = s

func _award(k: String, scale := 1.0) -> void:
	if not enabled: return
	var pts := int(NAMES[k][1] * scale)
	if recent.size() > 0 and recent[-1] == k: pts = int(pts * 0.6)
	if recent.count(k) > 2: pts = int(pts * 0.5)
	recent.append(k)
	if recent.size() > 6: recent.pop_front()
	# opakování téhož prvku násobič nezvyšuje
	combo = mini(combo + 1, 8) if combo == 0 or recent.count(k) == 1 else combo
	combo_t = 7.0
	counts[k] = counts.get(k, 0) + 1
	var gain := pts * combo
	bank_pts += gain
	total += gain
	sim.add_score(gain)
	done.emit(NAMES[k][0], gain, combo)

func _held(k: String, on: bool, dt: float, need: float) -> void:
	if on:
		_hold[k] = _hold.get(k, 0.0) + dt
		if _hold[k] >= need:
			_hold[k] = -need * 0.5
			_award(k)
	else: _hold[k] = 0.0

func reset() -> void:
	_pitch = 0.0
	_roll = 0.0
	_half = 0.0
	_hroll = 0.0
	_phase = ""

func step(dt: float) -> void:
	if a.dead: return
	_t += dt
	if combo_t > 0.0:
		combo_t -= dt
		if combo_t <= 0.0:
			ended.emit(bank_pts)
			combo = 0
			bank_pts = 0
	var b := a.global_transform.basis
	var f := -b.z
	var p := a.omega.x * dt
	var r := -a.omega.z * dt
	var pos := a.global_position
	# --- výkruty ---
	if absf(a.omega.z) > 0.6 and signf(r) == signf(_roll if _roll != 0.0 else r):
		if _roll == 0.0:
			_roll_dir0 = f
			_rollg = 0.0
			_rollt = 0.0
		_roll += r
		_rollg += absf(p)
		_rollt += dt
		if absf(_roll) >= TAU * 0.97:
			if _roll_dir0.angle_to(f) < deg_to_rad(50.0):
				_award("barrel" if _rollg > deg_to_rad(38.0) else "roll")
			_roll = 0.0
	elif absf(a.omega.z) < 0.35 or signf(r) != signf(_roll): _roll = 0.0
	# --- přemet ---
	if absf(a.omega.x) > 0.12:
		if signf(p) != signf(_pitch) and absf(_pitch) > 0.05: _pitch = 0.0
		if _pitch == 0.0:
			_loop_roll = 0.0
			_dir0 = f
		_pitch += p
		_loop_roll += r
		if absf(_pitch) >= deg_to_rad(335.0):
			if absf(_loop_roll) < deg_to_rad(80.0) and absf(_dir0.y) < 0.6: _award("loop" if _pitch > 0.0 else "outside")
			_pitch = 0.0
			_half = 0.0
			_phase = ""
	else: _pitch = move_toward(_pitch, 0.0, dt * 0.8)
	# --- složené prvky: Immelmann, půlvýkrut s půlpřemetem, půlosmička ---
	if _phase == "":
		if absf(f.y) < 0.3:
			_hdir = f
			_hup = b.y.y
			_halt = pos.y
			_half = 0.0
			_hroll = 0.0
			_phase = "ready"
			_phase_t = _t
	else:
		_half += p
		_hroll += r
		if _half < deg_to_rad(25.0) and absf(f.y) < 0.3:
			_hdir = f
			_hup = b.y.y
			_halt = pos.y
			_half = maxf(_half, 0.0)
			if absf(_hroll) < 0.4: _phase_t = _t
		var hd := Vector3(_hdir.x, 0, _hdir.z).normalized().dot(Vector3(f.x, 0, f.z).normalized())
		if _half > deg_to_rad(140.0) and hd < -0.75 and b.y.y > 0.85 and _t - _phase_t < 16.0:
			var dh := pos.y - _halt
			if dh > 60.0 and _hup > 0.5 and absf(f.y) < 0.35:
				_award("immel")
				_phase = ""
			elif dh > -80.0 and _hup > 0.5 and f.y < -0.4:
				if _t - _last_half_cuban < 28.0:
					_award("cuban")
					_last_half_cuban = -99.0
				else: _last_half_cuban = _t
				_phase = ""
			elif dh < -60.0 and _hup < -0.5 and absf(f.y) < 0.4:
				_award("splits")
				_phase = ""
		if _half > deg_to_rad(320.0) or _t - _phase_t > 18.0: _phase = ""
	# --- souvrat ---
	if f.y > 0.82 and a.speed < float(a.stats.vstall) * 1.35: _up_t = _t
	if _t - _up_t < 4.5 and f.y < -0.65:
		_award("hammer")
		_up_t = -99.0
	# --- držené polohy ---
	var agl := pos.y - sim.world.region.surface(pos.x, pos.z)
	var bank := absf(atan2(-b.x.y, b.y.y))
	_held("knife", absf(b.x.y) > 0.93 and absf(f.y) < 0.35 and absf(a.omega.z) < 0.5 and absf(a.omega.x) < 0.25, dt, 2.2)
	_held("inverted", bank > deg_to_rad(150.0) and absf(f.y) < 0.4, dt, 2.8)
	_low_cd -= dt
	_held("low", agl < 24.0 and a.speed > float(a.stats.vmax) * 0.6 and _low_cd < 0.0, dt, 2.0)
	if agl > 60.0: _low_cd = minf(_low_cd, 0.0)
	# --- ostrá zatáčka ---
	var yaw := atan2(-f.x, -f.z)
	if a.g_load > 3.2 and absf(f.y) < 0.55 and bank > 0.9 and bank < 2.0: _turn += absf(angle_difference(_last_yaw, yaw))
	else: _turn = move_toward(_turn, 0.0, dt * 2.0)
	_last_yaw = yaw
	if _turn > TAU * 0.97:
		_award("turn")
		_turn = 0.0
	# --- průlet těsně podél stěny ---
	if Engine.get_process_frames() % 6 == 0 and agl > 24.0:
		var side := false
		for s: float in [-1.0, 1.0]:
			var q := pos + b.x * 32.0 * s
			if sim.world.region.ground(q.x, q.z) > q.y: side = true
		_held("close", side, dt * 6.0, 1.0)
