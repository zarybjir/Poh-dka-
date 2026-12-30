class_name Mazlik
extends Node3D
## Zvířátko z krámku. Poskakuje po stopě svého hráče a nosí mu kapky, které leží kolem. Motýlek létá.
var L: Level
var druh := ""
var h: Hrac
var i := 0                    # kolikáté zvířátko to je: další jde o kousek dál
var m: Node3D
var _b: Array[Vector3] = []   # stopa hráče po pevné zemi
var _s := 0.0
var _t := randf() * 5.0
var _pryc := false
var _klid := 0.0
var _n := {}
var _leta := false
static func zacatek(L_: Level) -> void:
	var z := Game.zviratka()
	for j in z.size():
		var q := Mazlik.new(); q.L = L_; q.druh = z[j]; q.i = j; q.h = L_.hraci[j % L_.hraci.size()]; L_.add_child(q); q._leta = z[j] == "motyl"; q.m = Mats.model(z[j], true); q.add_child(q.m); q.m.scale = Vector3.ONE * (2.2 if q._leta else 1.0); if q._leta: Mats.tint(q.m, Color("ff9ad0"))
		for k in ["telo", "hlava", "v_ocas", "kridlo_l", "kridlo_p", "v_ucho_l", "v_ucho_p"]: var u := q.m.find_child(k, true, false) as Node3D; if u: q._n[k] = [u, u.rotation]
		q._k_hraci(q.h.global_position)
func _k_hraci(p: Vector3) -> void: _b = [p] as Array[Vector3]; _s = 0.0; global_position = p; reset_physics_interpolation()
func _uzel(k: String, r: Vector3) -> void: if _n.has(k): _n[k][0].rotation = _n[k][1] + r
func _poof(ven: bool) -> void: _pryc = ven; L.burst(global_position + Vector3.UP * .25, Color(1, .95, .8), 6, "prach"); visible = not ven
func _physics_process(dt: float) -> void:
	if not L.ready_ or not is_instance_valid(h): return
	_t += dt; var p := h.global_position; var jede: bool = L.things.any(func(q): return is_instance_valid(q) and (q is Vlak or q is Hon or q is Stoupa or q is Cukr) and q.get("bezi") == true)
	if h.dead or jede:
		if not _pryc: _poof(true)
		return
	var z := h.is_on_floor() and L.is_floor(p.x, p.z) and absf(L.floor_at(p.x, p.z) - p.y) < .15
	if _pryc:
		_klid = _klid + dt if z else 0.0
		if _klid > .7: _klid = 0.0; _k_hraci(p); _poof(false)
		return
	if _leta: _let(dt, p)
	else: _jdi(dt, p, z)
	_kapky(p)
func _let(dt: float, p: Vector3) -> void:
	var c := p + Vector3(cos(_t * .9) * 1.1, 1.5 + sin(_t * 2.1) * .25, sin(_t * .9) * 1.1); var d := c - global_position; global_position += d * minf(1.0, dt * 3.0); m.rotation.y = lerp_angle(m.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 6.0))
	var k := sin(_t * 22.0) * .9; _uzel("kridlo_l", Vector3(0, 0, k)); _uzel("kridlo_p", Vector3(0, 0, -k))
func _jdi(dt: float, p: Vector3, z: bool) -> void:
	if z and p.distance_to(_b[-1]) > .3: _b.append(p)
	if _b.size() > 90: _b = _b.slice(-60); _s = maxf(0.0, _s - 31.0)
	if global_position.distance_to(p) > 11.0 and z: _poof(true); return
	var dal := Vector2(global_position.x - p.x, global_position.z - p.z).length(); var mez := 1.0 + .55 * i; var jde := dal > mez and _s < _b.size() - 1.001
	if jde:
		var j := int(_s); var a := _b[j]; var b := _b[j + 1]; var d := a.distance_to(b); _s = minf(_s + dt * clampf((dal - mez) * 3.2, 1.6, 9.0) / maxf(d, .05), _b.size() - 1.0); var f := _s - j if _s < j + 1 else 1.0
		global_position = a.lerp(b, f) + Vector3.UP * (sin(f * PI) * (.35 + d * .22) if d > 1.0 else 0.0); var v := b - a; if Vector2(v.x, v.z).length() > .02: m.rotation.y = lerp_angle(m.rotation.y, atan2(v.x, v.z), 1.0 - exp(-dt * 12.0))
		var k := absf(sin(_t * 9.0)); m.position.y = k * .16; m.scale = Vector3(1.0 - .06 * k, 1.0 + .09 * k, 1.0 - .06 * k); _klid = 0.0
	else:
		_klid += dt; m.position.y = move_toward(m.position.y, 0.0, dt); var y := 1.0 + sin(_t * 3.0) * .018; m.scale = Vector3(1, y, 1); m.rotation.y = lerp_angle(m.rotation.y, atan2(p.x - global_position.x, p.z - global_position.z) + (.7 if fmod(_t, 9.0) > 7.0 else 0.0), 1.0 - exp(-dt * 4.0))
	_uzel("v_ocas", Vector3(0, sin(_t * (13.0 if druh == "stenatko" else 3.4)) * .45, 0)); _uzel("hlava", Vector3(sin(_t * 1.7) * .05, 0, sin(_t * 1.1) * .07)); var w := sin(_t * (18.0 if jde else 2.5)) * (.5 if jde else .1); _uzel("kridlo_l", Vector3(0, 0, .2 + w)); _uzel("kridlo_p", Vector3(0, 0, -.2 - w)); _uzel("v_ucho_l", Vector3(0, 0, m.position.y * 2.0)); _uzel("v_ucho_p", Vector3(0, 0, -m.position.y * 2.0))
## Kapka poblíž sama skočí k hráči.
func _kapky(p: Vector3) -> void:
	for d in L._drops:
		if d[2] or absf(d[0].x - p.x) > 4.0 or absf(d[0].z - p.z) > 4.0 or d[0].distance_to(global_position) > 2.8 or absf(d[0].y - p.y) > 2.2: continue
		d[2] = true; var u: Node3D = d[1]; var a := u.global_position; var w := u.create_tween(); w.tween_method(func(k: float): if is_instance_valid(h): u.global_position = a.lerp(h.global_position + Vector3.UP * .6, k) + Vector3.UP * sin(k * PI) * .9, 0.0, 1.0, .38); w.tween_callback(func(): L.got_drops(1, u.global_position); u.queue_free()); return
