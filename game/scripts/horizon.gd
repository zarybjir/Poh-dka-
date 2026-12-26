class_name Horizon
extends RefCounted
## Zákryt krajiny: v kruhu kolem kamery zjistí, jak vysoko sahají hřebeny, a pozná díly, které jsou celé schované za nimi.
## Počítá se na pozadí na jiném jádru. Rezervy počítají s pohybem kamery do dalšího výpočtu, takže nic viditelného nezmizí.

const BINS := 192
const NEAR_D := 420.0 # bližší překážky se kvůli pohybu kamery nepočítají
const RINGS := 26
const GROW := 1.145

var region: Region
var other: Horizon # druhý hráč: schované je jen to, co nevidí ani jeden
var ready_ := false
var eye := Vector3.ZERO
var _tab := PackedFloat32Array() # [prstenec * BINS + směr] = největší převýšení k vzdálenosti blíž než prstenec
var _dist := PackedFloat32Array()
var _next := PackedFloat32Array()
var _next_eye := Vector3.ZERO
var _task := -1
var _last := Vector3(1e9, 0, 0)
var _skip := false

func setup(r: Region) -> void:
	region = r
	var d := NEAR_D
	for i in RINGS:
		_dist.append(d)
		d *= GROW

func stop() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1

## Vrací true, když je hotový nový výpočet
func update(c: Vector3, vel: Vector3) -> bool:
	var fresh := false
	if ready_ and c.distance_squared_to(eye) > 8100.0:
		# skok kamery: starý výpočet neplatí, vše se zase ukáže
		ready_ = false
		_last = Vector3(1e9, 0, 0)
		_skip = _task >= 0
		fresh = true
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if not _skip and c.distance_squared_to(_next_eye) < 8100.0:
			_tab = _next
			eye = _next_eye
			ready_ = true
			fresh = true
		_skip = false
	if _task < 0 and c.distance_squared_to(_last) > 324.0:
		_last = c
		# kamera se do příštího výpočtu posune vpřed a nejvýš o rezervu výš
		_next_eye = c + vel * 0.12 + Vector3(0, 26.0 + absf(vel.y) * 0.25, 0)
		_next = PackedFloat32Array()
		_task = WorkerThreadPool.add_task(_run.bind(_next_eye))
	return fresh

func now(c: Vector3) -> void:
	stop()
	_run(c + Vector3(0, 2, 0))
	_tab = _next
	eye = c + Vector3(0, 2, 0)
	_last = c
	ready_ = true

func _run(e: Vector3) -> void:
	var t := PackedFloat32Array()
	t.resize(RINGS * BINS)
	var s := PackedFloat32Array() # paprsky na hranách směrů
	s.resize(RINGS * BINS)
	for b in BINS:
		var a := b * TAU / BINS
		var sx := sin(a)
		var cz := cos(a)
		var m := -9.0
		for r in RINGS:
			s[r * BINS + b] = m # překážky blíž než prstenec r
			var d := _dist[r]
			var k := (region.ground(e.x + sx * d, e.z + cz * d) - 6.0 - d * 0.006 - e.y) / d
			if k > m: m = k
	# nejnižší hodnota ze sousedních paprsků: mezera v hřebeni nesmí nic schovat
	for r in RINGS:
		var o := r * BINS
		for b in BINS:
			t[o + b] = minf(minf(s[o + b], s[o + (b + 1) % BINS]), minf(s[o + (b + BINS - 1) % BINS], s[o + (b + 2) % BINS]))
	_next = t

## Je celý kvádr pod čarou hřebenů?
func hidden(x0: float, z0: float, size: float, top: float) -> bool:
	return _hidden(x0, z0, size, top) and (other == null or other._hidden(x0, z0, size, top))

func _hidden(x0: float, z0: float, size: float, top: float) -> bool:
	if not ready_: return false
	var dx := maxf(maxf(x0 - eye.x, eye.x - x0 - size), 0.0)
	var dz := maxf(maxf(z0 - eye.z, eye.z - z0 - size), 0.0)
	var d := sqrt(dx * dx + dz * dz)
	if d < NEAR_D * GROW * 1.2: return false
	var r := mini(int(log((d - 60.0) / NEAR_D) / log(GROW)), RINGS - 1)
	# rozsah směrů ze čtyř rohů
	var cx := x0 + size * 0.5 - eye.x
	var cz := z0 + size * 0.5 - eye.z
	var ac := atan2(cx, cz)
	var lo := 0.0
	var hi := 0.0
	for i in 4:
		var a := angle_difference(ac, atan2(x0 + size * (i & 1) - eye.x, z0 + size * (i >> 1) - eye.z))
		lo = minf(lo, a)
		hi = maxf(hi, a)
	var far := sqrt(cx * cx + cz * cz) + size * 0.75
	var h := top - eye.y
	var k := h / (d if h > 0.0 else far)
	var b0 := floori((ac + lo) / TAU * BINS)
	var b1 := floori((ac + hi) / TAU * BINS)
	var o := r * BINS
	for b in range(b0, b1 + 1):
		if _tab[o + posmod(b, BINS)] <= k: return false
	return true
