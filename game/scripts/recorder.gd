class_name Recorder
extends RefCounted
## Záznam letu: polohy letadel dvacetkrát za sekundu a události (střely, výbuchy, poškození). Drží poslední čtyři minuty.

const STEP := 0.05
const KEEP := 240.0
const W := 17 # poloha 3, natočení 4, rychlost 3, řízení 3, tah, násobek, stav, příznaky a podvozek

var sim: Sim
var on := false
var started := false
var clock := 0.0
var actors: Array[Track] = []

class Track:
	var puma := false
	var node: Node3D
	var kind := "air"
	var t := PackedFloat32Array()
	var d := PackedFloat32Array()
	var off := false

var events: Array[Array] = []      # čas, druh, údaje
var wounds: Array[Array] = []      # poškození letadel, drží se celou misi
var kills: Array[Dictionary] = []
var _idx := {}
var _next := 0.0
var _trim := 0.0

func setup(s: Sim) -> void: sim = s

func ev(kind: String, a: Array) -> void:
	if on: events.append([clock, kind, a])

func wound(kind: String, a: Array) -> void:
	if on: wounds.append([clock, kind, a])

func kill(t: Node3D, by: Node) -> void:
	if on and _idx.has(t.get_instance_id()): kills.append({t = clock, who = _idx[t.get_instance_id()], by = _idx.get(by.get_instance_id(), -1) if is_instance_valid(by) else -1})

func step(h: float) -> void:
	if not on: return
	clock += h
	if clock < _next: return
	_next = clock + STEP
	sample()
	if clock > _trim:
		_trim = clock + 10.0
		_prune()

func sample() -> void:
	for q in sim.seats: _put(q.player, "air")
	for e in sim.enemies: if not sim.is_seat(e): _put(e, "air" if e is Aircraft else "other")
	for e in sim.allies: if not sim.is_seat(e): _put(e, "air" if e is Aircraft else "other")
	for m in sim.combat.missiles: if is_instance_valid(m.node): _put(m.node, "missile")

func _put(n: Node3D, kind: String) -> void:
	var id := n.get_instance_id()
	if not _idx.has(id):
		_idx[id] = actors.size()
		var nt := Track.new()
		nt.node = n
		nt.kind = kind
		nt.puma = n.has_meta("puma")
		actors.append(nt)
	var a := actors[_idx[id]]
	var gone: bool = kind != "missile" and (n.get("gone") or not n.visible)
	if gone and a.off: return # odstraněný stroj se dál nezapisuje
	a.off = gone
	var p := n.global_position
	var q := n.global_transform.basis.orthonormalized().get_rotation_quaternion()
	var v: Vector3 = n.get("vel") if kind != "missile" and n.get("vel") != null else Vector3.ZERO
	var r := PackedFloat32Array([p.x, p.y, p.z, q.x, q.y, q.z, q.w, v.x, v.y, v.z, 0, 0, 0, 0, 1, 1, 0])
	var f := 0 if gone else 1
	if kind != "missile" and n.get("dead"): f |= 2
	if kind == "air":
		var c := n as Aircraft
		r[10] = c.in_pitch
		r[11] = c.in_roll
		r[12] = c.in_yaw
		r[13] = c.throttle
		r[14] = c.g_load
		if c.boosting: f |= 4
		if c.smoke_on: f |= 8
		if c.on_fire: f |= 16
		r[15] = clampf(c.hp / c.max_hp, 0.0, 1.0)
		if c.gear: f += int(c.gear.ext * 15.0) * 32
		if c.in_brake: f |= 512
		if c.vis: f |= 1024
	r[16] = f
	a.t.append(clock)
	a.d.append_array(r)

## Zničený stroj zůstane skrytý, dokud je v záznamu. Vrací false, pokud ho má hra uklidit sama.
func keep(n: Node3D) -> bool:
	if not on or not _idx.has(n.get_instance_id()): return false
	n.visible = false
	return true

func _prune() -> void:
	var t0 := clock - KEEP
	if t0 <= 0.0: return
	for a in actors:
		var t: PackedFloat32Array = a.t
		if t.is_empty() or t[0] > t0 - 20.0: continue
		var i := t.bsearch(t0)
		a.t = t.slice(i)
		a.d = a.d.slice(i * W)
		if a.t.is_empty() and a.off and is_instance_valid(a.node) and not sim.is_seat(a.node) and not a.node in sim.enemies and not a.node in sim.allies:
			(a.node as Node).queue_free()
			a.node = null
	var k := 0
	while k < events.size() and events[k][0] < t0: k += 1
	if k > 0: events = events.slice(k)

func begin_t() -> float: return maxf(0.0, clock - KEEP)

## Stav účastníka v čase t; prázdné pole, pokud v té době nebyl ve vzduchu
func at(i: int, t: float) -> PackedFloat32Array:
	var a := actors[i]
	var T: PackedFloat32Array = a.t
	var n := T.size()
	if n == 0 or t < T[0] - 0.06: return PackedFloat32Array()
	var k := n - 1 if t >= T[n - 1] - 0.001 else clampi(T.bsearch(t) - 1, 0, n - 1)
	var D: PackedFloat32Array = a.d
	if k == n - 1:
		if a.kind == "missile" and t > T[k] + 0.06: return PackedFloat32Array()
		return D.slice(k * W, k * W + W)
	var u := clampf((t - T[k]) / maxf(T[k + 1] - T[k], 1e-4), 0.0, 1.0)
	var o := D.slice(k * W, k * W + W)
	var x := k * W + W
	var p0 := Vector3(o[0], o[1], o[2])
	var p1 := Vector3(D[x], D[x + 1], D[x + 2])
	if p0.distance_to(p1) > 95.0 or T[k + 1] - T[k] > 0.3: return o # návrat po ztrátě
	var p := p0.lerp(p1, u)
	var q := Quaternion(o[3], o[4], o[5], o[6]).normalized().slerp(Quaternion(D[x + 3], D[x + 4], D[x + 5], D[x + 6]).normalized(), u)
	o[0] = p.x; o[1] = p.y; o[2] = p.z
	o[3] = q.x; o[4] = q.y; o[5] = q.z; o[6] = q.w
	for j in range(7, 16): o[j] = lerpf(o[j], D[x + j], u)
	return o

func pos(i: int, t: float) -> Vector3:
	var s := at(i, t)
	return Vector3(s[0], s[1], s[2]) if s.size() > 0 else Vector3.INF

func index(n: Node) -> int: return _idx.get(n.get_instance_id(), -1)

func free_kept() -> void:
	for a in actors:
		if is_instance_valid(a.node) and a.kind != "missile" and (a.node as Node).is_inside_tree() and not sim.is_seat(a.node) and not a.node in sim.enemies and not a.node in sim.allies: (a.node as Node).queue_free()
