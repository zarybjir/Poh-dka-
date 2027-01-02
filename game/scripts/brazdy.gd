class_name Brazdy
extends RefCounted
## Brázdy a tříšť od přídě lodí v provozu. Vzhled vody kreslí brazdy.gdshaderinc ze šesti nejbližších lodí.

const NEJVIC := 6
const STRIK := 2 # u tolika nejbližších lodí stříká voda od přídě

var w: World
var L: Array[Dictionary] = [] # n uzel, hl a hw poloviny trupu, osa přídě v souřadnicích lodi
var blizko: Array[Dictionary] = []
var _t := 0.0
var _p: Array[GPUParticles3D] = []
var _zatez := PackedFloat32Array([0.0, 0.0])
var _y0 := PackedFloat32Array([0.0, 0.0])

func setup(world: World) -> void:
	w = world
	for b in w.props.boats: _pridej(b, Vector3.RIGHT)
	if w.city and w.city.things: for b in w.city.things.boats: _pridej(b, Vector3.FORWARD)

func _pridej(b: Dictionary, osa: Vector3) -> void:
	var x := Svetla.box(b.n)
	var bok := osa.cross(Vector3.UP)
	L.append({b = b, n = b.n, hl = absf(x.size.dot(osa.abs())) * 0.5, hw = absf(x.size.dot(bok.abs())) * 0.42, osa = osa, stred = x.get_center()})

func step(dt: float, c: Vector3) -> void:
	if L.is_empty(): return
	_t -= dt
	if _t <= 0.0:
		_t = 0.5
		var r: Array = []
		for d in L:
			var v := (d.n as Node3D).global_position.distance_to(c)
			# velká loď má brázdu znát z větší dálky
			if v < 700.0 + float(d.hl) * 90.0: r.append([v / (1.0 + float(d.hl) * 0.05), d])
		r.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		blizko.clear()
		for i in mini(r.size(), NEJVIC): blizko.append(r[i][1])
	var A: Array[Vector4] = []
	var B: Array[Vector4] = []
	for d in blizko:
		var n: Node3D = d.n
		var f := n.global_basis * (d.osa as Vector3)
		var s := n.global_transform * (d.stred as Vector3)
		var q := Vector2(f.x, f.z).normalized()
		var v := n.global_position.distance_to(c)
		A.append(Vector4(s.x, s.z, q.x, q.y))
		B.append(Vector4(float(d.b.v), d.hl, d.hw, 1.0 - smoothstep(500.0 + float(d.hl) * 65.0, 700.0 + float(d.hl) * 90.0, v)))
	var m := w.terrain.mat as ShaderMaterial
	m.set_shader_parameter("lodi", A.size())
	if A.is_empty(): return
	while A.size() < NEJVIC:
		A.append(Vector4(0, 0, 1, 0))
		B.append(Vector4.ZERO)
	m.set_shader_parameter("lode_a", A)
	m.set_shader_parameter("lode_b", B)

## Tříšť: příď rozráží vlny, v bouři vyletí sprška pokaždé, když do vlny spadne
func trist(fx: Fx, dt: float, c: Vector3) -> void:
	if DisplayServer.get_name() == "headless": return
	while _p.size() < STRIK:
		var p := fx.puffs(fx.m_water, 420, 1.5, 0.25, 2.1, 12.5, {one = false, expl = 0.0, dir = Vector3.UP, spread = 50.0, grav = Vector3(w.wind.x * 0.5, -8.5, w.wind.z * 0.5), alpha = 0.40, er = 3.2, inh = 0.35, damp = 0.5, fin = 0.05, box = 90.0})
		p.emitting = false
		_p.append(p)
	for i in STRIK:
		var p := _p[i]
		var d: Dictionary = blizko[i] if i < blizko.size() else {}
		p.emitting = not d.is_empty() and float(d.b.v) > 1.5 and (d.n as Node3D).global_position.distance_to(c) < 650.0
		if not p.emitting: continue
		var n: Node3D = d.n
		var pr := n.global_transform * ((d.stred as Vector3) + (d.osa as Vector3) * (float(d.hl) + 1.6))
		pr.y = float(d.b.y) + w.region.vlna(pr.x, pr.z) + 0.9
		var vy := (n.global_transform * ((d.osa as Vector3) * float(d.hl))).y
		var pad := (_y0[i] - vy) / maxf(dt, 0.001) # jak rychle příď klesá
		_y0[i] = vy
		_zatez[i] = maxf(_zatez[i] - dt * 1.6, clampf((pad - 0.35) * 0.9, 0.0, 1.0))
		p.amount_ratio = clampf((0.16 + 0.24 * w.region.vlny.bourka) * smoothstep(1.5, 7.0, float(d.b.v)) + 0.75 * _zatez[i], 0.05, 1.0)
		p.global_position = pr
