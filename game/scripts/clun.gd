class_name Clun
extends Node3D
## Nafukovací člun: jízda, kotva, pohupování, brázda a motor.

const MOTORY := [{n = "8 koní", v = 6.8, a = 1.5}, {n = "15 koní", v = 9.6, a = 2.2}, {n = "30 koní", v = 13.0, a = 3.1}]
const ZDVIH := 0.045 # podlaha zůstává i při houpání nad hladinou

var w: World
var dno: Dno
var voda: Hladina
var vel := Vector3.ZERO
var kurz := 0.0      # 0 = sever (-Z), kladně doprava
var plyn := 0.0      # -1 zpátečka až 1
var rid := 0.0       # kormidlo -1..1
var kotva := false
var at := Vector3.ZERO # místo kotvy
var skluz := 0.0
var otacky := 0.0
var tah := Vector3.ZERO # síla velké ryby na vlasci, m/s²
var narazil := false
var hlad := 0.0 # klidová hladina
var vln := 0.0  # zdvih vlny pod člunem
var dopad := 0.0 # síla dopadu po odskoku z vlny, v tomto kroku
var _vy := 0.0
var _yv := 0.0
var model: Node3D
var displej: MeshInstance3D
var _motor: Node3D
var _vrtule: Node3D
var _m0 := Basis.IDENTITY
var _v0 := Basis.IDENTITY
var _t := 0.0
var _pitch := 0.0
var _roll := 0.0
var _om := 0.0
var _spray: Array[GPUParticles3D] = []

func setup(sim: Sim, d: Dno) -> void:
	w = sim.world
	dno = d
	voda = Hladina.new_for(w.region)
	const F := "res://models/rybareni/clun.glb"
	if ResourceLoader.exists(F):
		model = Mats.scena(F).instantiate()
		add_child(model)
		displej = model.find_child("EcholotDisplej", true, false) as MeshInstance3D
		Mats.convert(model, w)
		_motor = model.find_child("Motor", true, false)
		_vrtule = model.find_child("Vrtule", true, false)
		if _motor: _m0 = _motor.transform.basis
		if _vrtule: _v0 = _vrtule.transform.basis
	visible = false
	if DisplayServer.get_name() == "headless": return
	for i in 3:
		var p := sim.fx.puffs(sim.fx.m_water, 60, 0.7 if i < 2 else 0.9, 0.07, 0.55 if i < 2 else 0.8, 2.6 if i < 2 else 1.2,
			{one = false, expl = 0.0, dir = Vector3([-1.0, 1.0, 0.0][i], 0.55, 0.5), spread = 18.0 if i < 2 else 45.0, grav = Vector3(0, -8.0, 0), alpha = 0.38, er = 0.16, inh = 0.4, damp = 1.0, fin = 0.08, box = 40.0})
		p.emitting = false
		_spray.append(p)

func poloz(p: Vector3, k: float) -> void:
	kurz = k
	vel = Vector3.ZERO
	plyn = 0.0
	skluz = 0.0
	at = p
	hlad = voda.height(p)
	_yv = -1e3
	_vy = 0.0
	global_position = Vector3(p.x, hlad + ZDVIH, p.z)
	step(0.0)

func vpred() -> Vector3: return Vector3(sin(kurz), 0, -cos(kurz))
func rychlost() -> float: return vel.dot(vpred())

func kotvit(on: bool) -> void:
	kotva = on
	at = global_position

func step(dt: float) -> void:
	_t += dt
	var m: Dictionary = MOTORY[clampi(int(Vybava.st().clun.motor), 0, 2)]
	var f := vpred()
	var r := f.cross(Vector3.UP)
	var v := vel.dot(f)
	var side := vel.dot(r)
	var vm: float = m.v
	otacky = move_toward(otacky, absf(plyn), dt * 1.8)
	if kotva: plyn = 0.0
	skluz = lerpf(skluz, smoothstep(3.6, 5.6, v), 1.0 - exp(-dt * 1.8))
	var a := float(m.a) * plyn * (1.0 if plyn > 0.0 else 0.45)
	a -= signf(v) * (float(m.a) * v * v / (vm * vm) * (1.0 + 0.9 * exp(-pow((absf(v) - 3.6) / 1.3, 2.0))) + 0.10 * minf(absf(v), 1.0))
	v += a * dt
	side *= exp(-dt * 1.7)
	vel = f * v + r * side
	# vítr a proud snášejí, kotva a velká ryba táhnou
	var vitr := Vector3(w.wind.x, 0, w.wind.z) * 0.035 * maxf(1.0, float(w.weather.wind) / 6.0)
	if not kotva: vel += (vitr - vel) * minf(dt * 0.05, 1.0) if absf(plyn) < 0.05 else Vector3.ZERO
	vel += tah * dt
	var p := global_position
	if kotva:
		var o := Vector3(at.x - p.x, 0, at.z - p.z)
		vel += (o * 0.5 - vel * 1.6) * dt
	var turn := rid * clampf(v / 3.0, -1.0, 1.0) * lerpf(0.75, 0.42, skluz)
	if absf(v) < 1.2: turn += rid * plyn * 0.35
	if kotva: turn = 0.0
	_om = lerpf(_om, turn, 1.0 - exp(-dt * 2.6))
	kurz = wrapf(kurz + _om * dt, -PI, PI)
	var np := p + vel * dt
	narazil = false
	for q: Vector3 in [f * 1.9, f * -1.9, r * 0.9, r * -0.9]:
		var x := np + q
		if voda.shore(x.x, x.z) > 0.4: continue
		narazil = absf(v) > 1.5
		var g := Vector3(voda.shore(x.x + 4.0, x.z) - voda.shore(x.x - 4.0, x.z), 0, voda.shore(x.x, x.z + 4.0) - voda.shore(x.x, x.z - 4.0)).normalized()
		vel = vel * 0.2 + g * 0.5
		np = p + g * dt * 0.9
		break
	if maxf(absf(np.x), absf(np.z)) > 12100.0:
		np = p
		vel = Vector3.ZERO
	hlad = voda.height(np)
	# člun leží na skutečné vlně a z jejího hřebene v rychlosti odskočí
	var vl := w.region.vlny.plave(np, Vector2(vpred().x, vpred().z), 3.2, 1.5)
	vln = maxf(vl.x, w.region.vlna(np.x, np.z))
	dopad = 0.0
	if _yv < -100.0 or dt <= 0.0: _yv = vln
	else:
		_vy -= 11.0 * dt
		var ny := _yv + _vy * dt
		if ny <= vln:
			var hv := clampf((vln - _yv) / dt, -3.0, 2.4)
			dopad = maxf(hv - _vy, 0.0) if _yv > vln + 0.02 or _vy < -1.5 else 0.0
			_vy = hv
			ny = vln
		_yv = ny
	var chop := skluz * 0.045 * sin(_t * 7.3 + np.x * 0.7)
	np.y = hlad + ZDVIH + _yv + 0.006 * sin(_t * 1.7) + absf(chop) + 0.05 * skluz
	_pitch = lerpf(_pitch, 0.010 * sin(_t * 1.2) + clampf(vl.y, -0.42, 0.42) * (1.0 - 0.35 * skluz) + 0.15 * exp(-pow((v - 3.8) / 1.5, 2.0)) + 0.055 * skluz + chop * 0.4, 1.0 - exp(-dt * 6.0))
	_roll = lerpf(_roll, 0.010 * sin(_t * 0.9) + clampf(vl.z, -0.40, 0.40) - _om * 0.16 * clampf(v / 5.0, 0.0, 1.0), 1.0 - exp(-dt * 6.0))
	global_transform = Transform3D(Basis(Vector3.UP, -kurz) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.FORWARD, _roll), np)
	tah = Vector3.ZERO

func visual(dt: float) -> void:
	if _motor: _motor.transform.basis = _m0 * Basis(Vector3.UP, rid * 0.55)
	if _vrtule: _vrtule.transform.basis = _v0 * Basis(Vector3.BACK, _t * 40.0 * otacky)
	var f := vpred()
	var v := rychlost()
	var m := w.terrain.mat as ShaderMaterial
	m.set_shader_parameter("clun_on", visible)
	m.set_shader_parameter("clun_a", Vector4(global_position.x, global_position.z, f.x, f.z))
	m.set_shader_parameter("clun_v", Vector4(absf(v), skluz, clampf(otacky * 1.3, 0.0, 1.0), 0.0))
	for i in _spray.size():
		var p := _spray[i]
		var k := smoothstep(2.6, 7.0, v) if i < 2 else otacky * smoothstep(1.0, 4.0, v)
		p.emitting = visible and k > 0.05
		if not p.emitting: continue
		p.amount_ratio = clampf(k, 0.1, 1.0)
		var q := global_transform * Vector3([-0.85, 0.85, 0.0][i], 0, [-0.4, -0.4, 1.9][i])
		p.global_transform = Transform3D(Basis(Vector3.UP, -kurz), Vector3(q.x, hlad + _yv + 0.05, q.z))

func skryt() -> void:
	visible = false
	(w.terrain.mat as ShaderMaterial).set_shader_parameter("clun_on", false)
	for p in _spray: p.emitting = false
