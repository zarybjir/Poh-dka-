class_name Capital
extends Node3D
## Velké stroje: bombardér, transport a vzducholoď se zranitelnými místy.

signal destroyed(c: Capital)
var sim: Sim
var team := 1
var kind := "bomber"
var label := ""
var hp := 400.0
var max_hp := 400.0
var radius := 14.0
var vel := Vector3.ZERO
var dead := false
var gone := false
var worth := 600
var model: Node3D
var parts: Array[Part] = []
var turrets: Array[Node3D] = []
var props: Array[Node3D] = []
var route: Array[Vector3] = []
var ri := 0
var speed := 75.0
var skill := 0.5
var half := Vector3(12, 3, 9) # poloosy elipsoidu trupu
var _cds: PackedFloat32Array = []
var _t := 0.0
var _bank := 0.0
var _launch_cd := 8.0
var on_fire := false
var skody := Skody.new()
var _spin := Vector3.ZERO

class Part extends Node3D:
	var sim: Sim
	var host: Capital
	var team := 1
	var kind := "part"
	var label := "Slabé místo"
	var hp := 160.0
	var max_hp := 160.0
	var radius := 7.0
	var dead := false
	var gone := false
	var worth := 400
	var vel: Vector3:
		get: return host.vel
	func hit(dmg: float, at: Vector3, by: Node) -> void:
		if dead: return
		hp -= dmg
		sim.fx.spark(at)
		if hp <= 0.0:
			dead = true
			sim.fx.explosion(global_position, 3.0, false)
			sim.fx.burner(self, Vector3.ZERO, 3.0)
			sim.on_kill(self, by)
			host.part_down(by)

func setup(s: Sim, k: String, st: Dictionary) -> void:
	sim = s
	kind = k
	label = st.name
	hp = st.hp
	max_hp = hp
	radius = st.radius
	half = st.half
	speed = st.speed
	worth = st.get("worth", 600)
	model = Node3D.new()
	add_child(model)
	if ResourceLoader.exists(st.model):
		model.add_child((load(st.model) as PackedScene).instantiate())
	else:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		m.mesh = sm
		m.scale = half * 2.0
		m.set_surface_override_material(0, StandardMaterial3D.new())
		model.add_child(m)
	Mats.convert(model, sim.world, st.get("mat", {}))
	if kind != "airship": skody.setup(sim, self, model, st.model)
	for n: Node in model.find_children("*", "Node3D", true, false):
		var nm := String(n.name)
		if nm.begins_with("Turret"): turrets.append(n)
		elif nm.begins_with("Propeller"):
			props.append(n)
			n.set_meta("base", (n as Node3D).transform.basis)
		elif nm.begins_with("Hardpoint"):
			var p := Part.new()
			p.sim = sim
			p.host = self
			p.team = team
			p.hp = st.get("part_hp", 160.0)
			p.max_hp = p.hp
			n.add_child(p)
			parts.append(p)
	for i in turrets.size(): _cds.append(randf_range(1.0, 5.0))

func test_hit(p: Vector3) -> bool:
	var l := global_transform.affine_inverse() * p
	return (l / half).length_squared() < 1.15

func hit(dmg: float, at: Vector3, by: Node) -> void:
	if dead: return
	if not parts.is_empty(): dmg *= 0.12 # pancíř, rozhodují slabá místa
	hp -= dmg
	sim.fx.spark(at)
	skody.hit(dmg * 1.6, at, by, 1.0)
	if hp <= 0.0: _die(by)

func part_down(by: Node = null) -> void:
	hp -= max_hp / parts.size() * 0.9
	var alive := 0
	for p in parts: if not p.dead: alive += 1
	sim.on_part_down(self, alive)
	if alive == 0: _die(by if by else sim.player as Node)

func _die(by: Node) -> void:
	if dead: return
	dead = true
	hp = 0.0
	_spin = Vector3(-0.05, 0.02, 0.1) if kind != "airship" else Vector3(-0.05, 0.01, 0.02)
	for p in parts: p.dead = true
	for i in (3 if kind != "airship" else 9):
		get_tree().create_timer(i * 0.35).timeout.connect(func() -> void:
			if is_instance_valid(self) and not gone:
				sim.fx.explosion(global_transform * (half * Vector3(randf_range(-.6, .6), randf_range(-.3, .3), randf_range(-.8, .8))), 3.5 if kind != "airship" else 6.0, false))
	skody.lose("L" if randf() < 0.5 else "R")
	sim.fx.burner(self, Vector3(0, 0, 0), 3.0 if kind != "airship" else 9.0)
	destroyed.emit(self)
	sim.on_kill(self, by)

func step(dt: float) -> void:
	_t += dt
	if gone: return
	if dead:
		vel += Vector3(0, -5.0 if kind != "airship" else -2.2, 0) * dt
		global_transform = Transform3D((global_transform.basis * Basis.from_euler(_spin * dt * minf(_t, 4.0))).orthonormalized(), global_position + vel * dt)
		if global_position.y < sim.world.region.obstacle(global_position.x, global_position.z) + half.y * 0.5:
			gone = true
			for i in 5: sim.fx.explosion(global_position + Vector3(randf_range(-1, 1) * half.x, 2, randf_range(-1, 1) * half.z), 5.0, true)
			sim.fx.scorch(global_position, half.x * 1.7)
			visible = false
		return
	if route.size() > 0:
		var wp := route[ri]
		var d := wp - global_position
		if Vector2(d.x, d.z).length() < maxf(250.0, speed * 3.0): ri = (ri + 1) % route.size()
		var f := -global_transform.basis.z
		var want := d.normalized()
		var yaw0 := atan2(-f.x, -f.z)
		var yaw1 := atan2(-want.x, -want.z)
		var rate := 0.16 if kind != "airship" else 0.05
		var dy := clampf(angle_difference(yaw0, yaw1), -rate * dt, rate * dt)
		_bank = lerpf(_bank, clampf(dy / maxf(dt, 1e-4) / rate, -1.0, 1.0) * (0.42 if kind != "airship" else 0.03), dt * 0.7)
		var p := asin(clampf(f.y, -1.0, 1.0))
		p = move_toward(p, clampf(want.y, -0.16, 0.16), dt * 0.06)
		var g := sim.world.region.obstacle(global_position.x + f.x * speed * 9.0, global_position.z + f.z * speed * 9.0)
		if global_position.y - g < 260.0 + half.y: p = move_toward(p, 0.3, dt * 0.2)
		global_transform.basis = Basis(Vector3.UP, yaw0 + dy) * Basis(Vector3.RIGHT, p) * Basis(Vector3.BACK, _bank)
		vel = -global_transform.basis.z * speed
	global_position += vel * dt
	for i in props.size():
		var bb: Basis = props[i].get_meta("base")
		props[i].transform.basis = bb * Basis(Vector3(0, 0, 1), _t * (22.0 if kind == "airship" else 45.0))
	if team == 1 or sim.mission is Battle:
		_fire(dt)
		if kind == "airship": _launch(dt)

func spin_props(dt: float) -> void:
	_t += dt
	for i in props.size():
		var bb: Basis = props[i].get_meta("base")
		props[i].transform.basis = bb * Basis(Vector3(0, 0, 1), _t * (22.0 if kind == "airship" else 45.0))

func _fire(dt: float) -> void:
	var tg := sim.nearest_target(1 - team, global_position, 1500.0 + radius)
	if tg == null: return
	for i in turrets.size():
		_cds[i] -= dt
		if _cds[i] > 0.0: continue
		var o := turrets[i].global_position
		var d := tg.global_position - o
		var dist := d.length()
		var up := (o - global_position).normalized()
		if dist > 1300.0 or up.dot(d / dist) < -0.15:
			_cds[i] = 0.5
			continue
		var v := 760.0
		var eta := dist / v
		var e := lerpf(0.036, 0.013, skill)
		var dir: Vector3 = (tg.global_position + (tg.vel - vel) * eta - o).normalized() + Vector3(randfn(0, e), randfn(0, e), randfn(0, e))
		sim.combat.fire(o, dir.normalized() * v + vel, team, 1.9, self, 1.8)
		_cds[i] = 0.12 if fmod(_t + i * 1.7, 4.2) < 1.2 else 0.6

func _launch(dt: float) -> void:
	_launch_cd -= dt
	if _launch_cd > 0.0 or parts.is_empty(): return
	_launch_cd = lerpf(16.0, 9.0, skill)
	var tg := sim.nearest_target(1 - team, global_position, 3500.0)
	if tg and sim.can_missile():
		sim.combat.fire_missile(global_position + Vector3(0, half.y + 6.0, 0), Vector3(0, 70, 0) + vel, tg, self, team, 30.0, 0.95, 230.0)
