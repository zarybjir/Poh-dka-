class_name Aircraft
extends Node3D
## Letový model a vzhled letadla. Společný pro hráče i protivníky.

signal destroyed(a: Aircraft)
signal damaged(a: Aircraft, amount: float)

var sim: Sim
var stats := {}
var team := 0
var is_player := false
var vel := Vector3.ZERO
var omega := Vector3.ZERO # stupně volnosti v osách letadla: x klopení, y bočení, z klonění
var throttle := 0.7
var in_pitch := 0.0 # + přitažení
var in_roll := 0.0 # + doprava
var in_yaw := 0.0 # + doprava
var in_boost := false
var in_brake := false
var boost := 1.0
## Posílení právě běží. Po vyčerpání zůstane vypnuté, dokud se tlačítko nepustí; jinak by se zapínalo a vypínalo každý snímek.
var boosting: bool:
	get: return in_boost and boost > 0.0 and not _dry
var _dry := false
var assist := 1 # 0 bez pomoci, 1 standardní, 2 zjednodušené
var hp := 100.0
var max_hp := 100.0
var radius := 5.0
var dead := false
var gone := false
var aoa := 0.0
var beta := 0.0
var g_load := 1.0
var speed := 0.0
var stalled := false
var updraft := 0.0
var mist := 0.0  # hustota mraku kolem letadla
var ice := 0.0   # námraza 0..1
var shake := 0.0
var label := ""
var last_hit_by: Node = null
var last_hit_t := -99.0
var on_fire := false
var spin := Vector3.ZERO
var god := false
var kind := "air"
var worth := 100

var model: Node3D
var props: Array[Node3D] = []
var surf := {}
var guns: Array[Node3D] = []
var exhausts: Array[Node3D] = []
var tips: Array[Node3D] = []
var mats: Array[ShaderMaterial] = []
var prop_mats: Array[ShaderMaterial] = []
var _prop_ang := 0.0
var _surf_state := Vector3.ZERO
var _turb := Vector3.ZERO
var _t := 0.0
var trail: Trail
var smoke: Trail
var burners: Array[GPUParticles3D] = []
var vapors: Array[Trail] = []
var smoke_on := false
var skody := Skody.new()
var extra: Rorys # pohyblivá křídla, prstencový motor a robot
var vaz: Vazka # natáčená křídla, ocas a motory
var sto: F35 # zvedací ventilátor a sklopná tryska
var vis := false # letoun visí na tahu a páka řídí stoupání a úkroky
var gear: Gear # podvozek má jen letoun hráče
var running := true # motor běží; na kotvě může stát
var _otacky := 1.0
var _thin: Array[GPUParticles3D] = [] # slabý dým poškozeného motoru

const G := 9.81

func setup(s: Sim, st: Dictionary) -> void:
	sim = s
	stats = st
	max_hp = st.hp
	hp = max_hp
	radius = st.get("radius", 5.0)
	label = st.get("name", "")
	_t = randf() * 100.0
	_load_model()

func _load_model() -> void:
	model = Node3D.new()
	add_child(model)
	var p: String = stats.get("model", "")
	if p != "" and ResourceLoader.exists(p):
		model.add_child(Mats.scena(p).instantiate())
	else:
		var m := MeshInstance3D.new()
		var b := PrismMesh.new()
		b.size = Vector3(stats.get("span", 10.0), 9.0, 1.2)
		m.mesh = b
		m.rotation_degrees = Vector3(-90, 0, 0)
		m.set_surface_override_material(0, StandardMaterial3D.new())
		model.add_child(m)
	bind_model(model)
	mats = Mats.convert(model, sim.world, (stats.get("mat", {}) as Dictionary).merged({matny = true}))
	skody.setup(sim, self, model, p)
	mats.append_array(skody.mats)
	_make_discs()
	if stats.get("ring", false):
		extra = Rorys.new()
		model.add_child(extra)
		extra.setup(self, model, mats, sim.world)
	if stats.get("vector", false):
		vaz = Vazka.new()
		model.add_child(vaz)
		vaz.setup(self, model, mats, sim.world)
	if stats.get("stovl", false):
		sto = F35.new()
		model.add_child(sto)
		sto.setup(self, model, mats, sim.world)
	if sim.world.moon or sim.world.night > 0.3: nav_lights(model, tips)
	if is_player and sim.world.svetla: sim.world.svetla.letadlo(self)

func bind_model(root: Node) -> void:
	for n: Node in root.find_children("*", "Node3D", true, false):
		var nm := String(n.name)
		if nm.begins_with("Propeller"): props.append(n)
		elif nm.begins_with("Gun_"): guns.append(n)
		elif nm.begins_with("Exhaust_"): exhausts.append(n)
		elif nm.begins_with("Wingtip"): tips.append(n)
		elif nm in ["AileronL", "AileronR", "Elevator", "ElevatorL", "ElevatorR", "Rudder", "RudderL", "RudderR"]:
			surf[nm] = [n, (n as Node3D).transform.basis]
	for n: Node3D in props:
		n.set_meta("base", n.transform.basis)

static var _disc_sh: Shader
func _make_discs() -> void:
	for p in props: prop_mats.append(disc(p))

## Rozmazaný kruh místo točící se vrtule
static func disc(p: Node3D) -> ShaderMaterial:
	if _disc_sh == null: _disc_sh = load("res://shaders/prop_disc.gdshader")
	var r := 1.5
	for mi: MeshInstance3D in ([p] if p is MeshInstance3D else []) + p.find_children("*", "MeshInstance3D", true, false):
		var ab := mi.get_aabb()
		r = maxf(maxf(absf(ab.position.x), absf(ab.end.x)), maxf(absf(ab.position.y), absf(ab.end.y)))
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(r, r) * 2.0
	q.mesh = qm
	var m := ShaderMaterial.new()
	m.shader = _disc_sh
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.get_parent().add_child(q)
	q.position = p.position
	return m

## Poziční světla: vlevo červené, vpravo zelené, na ocase bílé, záblesky na koncích křídel a maják na hřbetě.
static func nav_lights(model: Node3D, tips: Array[Node3D]) -> void:
	var box := AABB()
	var first := true
	var inv := model.global_transform.affine_inverse()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is QuadMesh or not mi.is_visible_in_tree(): continue
		var ab := (inv * mi.global_transform) * mi.get_aabb()
		box = ab if first else box.merge(ab)
		first = false
	if first: return
	var l := Vector3(box.position.x, box.get_center().y, 0.0)
	var r := Vector3(box.end.x, l.y, 0.0)
	for t in tips:
		var p: Vector3 = inv * t.global_position
		if p.x < 0.0: l = p
		else: r = p
	var tail := Vector3(0.0, box.get_center().y, box.end.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in [[l, Color(1, 0.03, 0.02), 0], [r, Color(0.02, 1, 0.25), 0], [tail, Color(0.4, 0.37, 0.32), 0], [l + Vector3(0, 0, 0.35), Color(1, 1, 1), 1],
			[r + Vector3(0, 0, 0.35), Color(1, 1, 1), 1], [Vector3(0, box.end.y, lerpf(box.position.z, box.end.z, 0.86)), Color(1, 0.04, 0.02), 2]]:
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(e[1])
			st.set_uv(c)
			st.set_uv2(Vector2(e[2], 0))
			st.add_vertex(e[0])
	var q := MeshInstance3D.new()
	q.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pozicni.gdshader")
	m.set_shader_parameter("t0", randf())
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.extra_cull_margin = 40.0
	model.add_child(q)

func fwd() -> Vector3: return -global_transform.basis.z

func spawn(p: Vector3, dir: Vector3, v: float) -> void:
	global_position = p
	look_at(p + dir, Vector3.UP)
	vel = dir.normalized() * v
	speed = v
	vis = false
	omega = Vector3.ZERO

## Let v mraku: poryvy, kapky a námraza
var _gust := Vector3.ZERO
func _cloud(p: Vector3, dt: float) -> Vector3:
	var mr := sim.world.mrak
	mist = lerpf(mist, mr.density(p), 1.0 - exp(-dt * 6.0))
	var t := mr.temp(p.y)
	# mrznou jen přechlazené kapky; v teplejším vzduchu námraza rychle odpadá
	if mist > 0.1 and t < 0.0 and t > -22.0: ice = minf(ice + dt * mist * 0.022, 1.0)
	else: ice = maxf(ice - dt * (0.09 if t > 1.0 else 0.012), 0.0)
	var k := mr.rough * smoothstep(0.02, 0.45, mist)
	_gust = _gust.lerp(mr.gust(p) * k, 1.0 - exp(-dt * 10.0)) if k > 0.0 else _gust * exp(-dt * 3.0)
	return Vector3(_gust.x * 1.6, _gust.y * 7.0, _gust.z * 1.6)

## Jeden krok simulace
func step(dt: float) -> void:
	_t += dt
	if dead:
		_fall(dt)
		return
	if gear:
		gear.step(dt)
		if gear.field:
			gear.roll(dt)
			return
	if sto and _hover(dt): return
	var b := global_transform.basis.orthonormalized()
	var pos := global_position
	var w := sim.world
	updraft = sim.updraft(pos)
	var air := vel - Vector3(0, updraft, 0)
	speed = air.length()
	var loc := b.inverse() * air
	var vs: float = stats.vstall
	var rho := exp(-maxf(pos.y, 0.0) / 14000.0)
	var vr := speed / vs * sqrt(rho)
	aoa = atan2(-loc.y, -loc.z) if speed > 1.0 else 0.0
	beta = atan2(loc.x, -loc.z) if speed > 1.0 else 0.0
	var amax := deg_to_rad(16.0)
	# --- síly ---
	var gmax: float = stats.gmax
	var cl := aoa / amax
	var vt: bool = stats.get("vector", false) # motory míří tahem do všech stran
	var nes := sto.open * smoothstep(-0.1, 0.4, b.y.y) if sto else 0.0 # podíl tíhy, který unese ventilátor a sklopená tryska
	stalled = absf(cl) > 1.12 and not vt and nes < 0.6
	var pad := smoothstep(1.04, 1.32, absf(cl)) if not vt and nes < 0.6 else 0.0 # účinek pádu nastupuje postupně, jinak příď kmitá
	if absf(cl) > 1.0: cl = signf(cl) * maxf(1.0 - (absf(cl) - 1.0) * 0.9, 0.25)
	if cl < 0.0: cl *= 0.8
	var lift := G * vr * vr * cl
	lift = clampf(lift, -G * gmax * 0.6, G * gmax) * (1.0 - 0.10 * ice)
	var vmax: float = stats.vmax
	var A: float = stats.accel
	use_boost(dt)
	var health := 0.55 + 0.45 * clampf(hp / max_hp * 1.6, 0.0, 1.0)
	var thr := (throttle * throttle * 0.25 + throttle * 0.75) * (1.0 + (float(stats.get("boost_k", 0.75)) if boosting else 0.0)) * health
	var thrust := A * thr * (1.35 - 0.5 * minf(speed / vmax, 2.0)) * (0.6 + 0.4 * rho)
	var drag := A * 0.85 / (vmax * vmax) * speed * speed * rho * (1.0 + (2.2 if in_brake else 0.0))
	drag *= 1.0 + 0.30 * ice + (0.35 * gear.ext if gear and gear.parts.size() > 0 else 0.0)
	drag += absf(lift) * absf(aoa) * 0.42 + speed * speed * 0.0009 * rho * pad
	if vt and in_brake: thrust *= 0.2
	var side := -beta * 0.35 * G * vr * vr
	var acc := Vector3(0, -G, 0)
	if speed > 0.5:
		var ad := air / speed
		var ldir := b.x.cross(ad).normalized()
		acc += ldir * lift - ad * drag + b.x * clampf(side, -G * 2.5, G * 2.5)
	acc += -b.z * thrust
	var low := 0.0   # nakolik letoun drží motory místo křídel
	var drift := 0.0 # nakolik se nos otáčí nezávisle na směru letu
	if sto and in_brake and speed > 20.0: acc -= air / speed * 12.0 * rho # směrovky vychýlené proti sobě
	if nes > 0.0:
		low = nes * (1.0 - smoothstep(0.9, 1.7, vr))
		acc.y += G * low
		if in_brake and speed > 0.1: acc -= air / speed * minf(20.0, speed) * nes
		var sl := air + b.z * air.dot(-b.z)
		acc -= (sl * 1.5 * low).limit_length(G * 2.0)
	if vt:
		low = 1.0 - smoothstep(0.9, 1.7, vr)
		drift = maxf(low, 1.0 if in_brake else 0.0)
		acc.y += G * low
		if in_brake and speed > 0.1: acc -= air / speed * minf(58.0, speed * 2.2)
		# mimo rozsah křídel srovnávají dráhu motory
		var slip := air + b.z * air.dot(-b.z)
		acc -= (slip * 2.4 * maxf(maxf(low, 0.35 * drift), smoothstep(1.0, 2.0, absf(cl)))).limit_length(G * gmax * 0.7)
	# --- turbulence ---
	var tq: float = w.weather.get("turb", 0.2)
	var agl := pos.y - w.region.ground(pos.x, pos.z)
	tq *= 0.35 + smoothstep(700.0, 60.0, agl) * 0.9
	if is_player and tq > 0.0:
		_turb = _turb.lerp(Vector3(sin(_t * 2.3) + sin(_t * 5.1 + 1.0), sin(_t * 1.7 + 2.0) + sin(_t * 4.3), sin(_t * 3.1 + 4.0) + sin(_t * 6.7)) * 0.5, 0.1)
		acc += Vector3(_turb.x * 0.6, _turb.y * 2.2, _turb.z * 0.6) * tq
	if is_player: acc += _cloud(pos, dt)
	vel += acc * dt
	g_load = lerpf(g_load, (acc + Vector3(0, G, 0)).dot(b.y) / G, 1.0 - exp(-dt * 8.0))
	# --- rotace ---
	var eff := maxf(smoothstep(0.35, 1.15, vr), 0.9 if vt else 0.55 * nes)
	var pitch := in_pitch
	var roll := in_roll
	var yaw := in_yaw
	if assist > 0:
		var cmd := _assist(b)
		pitch = cmd.x
		roll = cmd.y
		yaw = cmd.z
	var pr: float = stats.pitch
	var q_cmd := pitch * pr * eff
	# rychlost změny dráhy při maximálním násobku
	var g_rate := gmax * G / maxf(speed, 30.0)
	if drift > 0.0: g_rate = lerpf(g_rate, 9.0, drift)
	q_cmd = clampf(q_cmd, -g_rate * 0.75, g_rate * 1.05)
	if (assist > 0 or not is_player) and drift < 0.5 and speed > 1.0:
		# Příď se smí otáčet jen tak rychle, jak se za ní stáčí dráha letu, a k meznímu úhlu náběhu se blíží plynule.
		var lim := amax * 0.94
		var path := acc.dot(b.x.cross(air / speed).normalized()) / maxf(speed, 20.0)
		var kq := minf(float(stats.get("resp", 6.0)) * 0.6, 4.5)
		q_cmd = lerpf(clampf(q_cmd, path - (aoa + lim * 0.8) * kq, path + (lim - aoa) * kq), q_cmd, smoothstep(0.2, 0.5, drift))
	q_cmd -= signf(aoa) * 0.9 * clampf(absf(aoa) * 2.0, 0.0, 1.0) * pad
	var r_cmd := roll * float(stats.roll) * clampf(eff * (1.25 - 0.35 * speed / vmax), 0.12, 1.1)
	var y_cmd := yaw * float(stats.yaw) * eff + beta * 1.7 * eff * (1.0 - 0.9 * drift)
	# pád po křídle
	if stalled and is_player:
		r_cmd += sin(_t * 1.3) * 0.7
	if is_player:
		q_cmd += _turb.y * tq * 0.035 + _gust.y * 0.012
		r_cmd += _turb.x * tq * 0.16 + _gust.x * 0.075
	r_cmd += skody.side * 0.22 * clampf(vr * 0.5, 0.0, 1.3) # chybějící kus křídla letadlo naklání
	var resp: float = stats.get("resp", 6.0)
	var k := 1.0 - exp(-dt * resp)
	omega.x = lerpf(omega.x, q_cmd, k)
	omega.y = lerpf(omega.y, -y_cmd, k)
	omega.z = lerpf(omega.z, -r_cmd, 1.0 - exp(-dt * resp * 1.3))
	# nos klesá, když křídla nenesou
	if eff < 0.6 and speed > 0.5:
		var want := (vel + Vector3(0, -8, 0)).normalized()
		var ax := (-b.z).cross(want)
		omega += b.inverse() * ax * (0.6 - eff) * 2.0 * dt
	b = b * Basis.from_euler(omega * dt)
	global_transform = Transform3D(b.orthonormalized(), pos + vel * dt)
	if gear: gear.touch(dt)
	if stats.get("jet", false) == false and hp < max_hp * 0.35: on_fire = true
	elif hp < max_hp * 0.3: on_fire = true

## Vis: letoun nese tah, páka svisle stoupá a klesá, vodorovně posouvá do stran, směrovka otáčí. Tah přidává dopřednou rychlost.
const VIS_V := 24.0
func _hover(dt: float) -> bool:
	if not vis:
		if not (is_player and in_brake and sto.open > 0.95 and speed < 26.0 and not boosting): return false
		vis = true
		throttle = 0.0
		if sim.seat_of(self): sim.seat_of(self).on_hover(true)
	if in_boost or throttle > 0.62:
		vis = false
		if in_boost: throttle = maxf(throttle, 0.8)
		if sim.seat_of(self): sim.seat_of(self).on_hover(false)
		return false
	boost = minf(boost + dt / (float(stats.boost_t) * 3.2), 1.0)
	var b := global_transform.basis.orthonormalized()
	var pos := global_position
	var f := Vector3(-b.z.x, 0, -b.z.z).normalized()
	var r := f.cross(Vector3.UP)
	var over := gear != null and gear.near != null and gear.near.over(pos)
	var ground: float = gear.near.height(pos) if over else sim.world.region.obstacle(pos.x, pos.z)
	var h := pos.y - ground
	var up := in_pitch * (12.0 if in_pitch > 0.0 else 10.0)
	# nad dráhou dosedne měkce, jinde zůstane kousek nad zemí
	if up < 0.0: up *= clampf((h - (1.0 if over else 7.0)) / 28.0, 0.16 if over else 0.0, 1.0)
	if not over and h < 6.5: up = maxf(up, (6.5 - h) * 1.5)
	var want := f * (VIS_V * throttle / 0.62) + r * (in_roll * 15.0) + Vector3.UP * up
	var health := 0.6 + 0.4 * clampf(hp / max_hp * 1.6, 0.0, 1.0)
	var acc := ((want - vel) * 1.7).limit_length(13.0 * health)
	if is_player: acc += _cloud(pos, dt) * 0.4 + Vector3(sin(_t * 1.3), sin(_t * 0.9 + 2.0), sin(_t * 1.1 + 4.0)) * 0.22
	vel += acc * dt
	speed = vel.length()
	aoa = 0.0
	beta = 0.0
	stalled = false
	updraft = 0.0
	g_load = lerpf(g_load, 1.0 + acc.y / G, 1.0 - exp(-dt * 8.0))
	# trup se naklání podle toho, kam ho tah posouvá
	var yaw_v := in_yaw * 1.05
	var bank := clampf(acc.dot(r) / G * 0.55 + in_roll * 0.07, -0.26, 0.26)
	var nose := clampf(0.03 - acc.dot(f) / G * 0.35, -0.16, 0.20)
	var k := 1.0 - exp(-dt * 3.2)
	omega.y = lerpf(omega.y, -yaw_v, k)
	var f2 := f.rotated(Vector3.UP, omega.y * dt)
	var goal := Basis.looking_at(f2, Vector3.UP) * Basis(Vector3.RIGHT, nose) * Basis(Vector3.FORWARD, bank)
	var q := Basis(Vector3.UP, omega.y * dt) * b
	omega.x = 0.0
	omega.z = 0.0
	global_transform = Transform3D(Basis(q.get_rotation_quaternion().slerp(goal.get_rotation_quaternion(), k)).orthonormalized(), pos + vel * dt)
	if gear: gear.touch(dt)
	if hp < max_hp * 0.3: on_fire = true
	return true

func use_boost(dt: float) -> void:
	if not in_boost: _dry = false
	if boosting:
		boost = maxf(boost - dt / float(stats.boost_t), 0.0)
		_dry = boost <= 0.0
	else: boost = minf(boost + dt / (float(stats.boost_t) * 3.2), 1.0)

func _assist(b: Basis) -> Vector3:
	var p := in_pitch
	var r := in_roll
	var y := in_yaw
	var bank := atan2(-b.x.y, b.y.y) # + doprava
	var level := clampf(1.0 - absf(-b.z.y) * 1.3, 0.0, 1.0)
	if assist >= 2:
		# páka do strany znamená zatáčku
		if absf(in_pitch) < 0.75 and b.y.y > -0.2:
			var tb := in_roll * deg_to_rad(68.0)
			r = clampf((tb - bank) * 1.6, -1.0, 1.0) * lerpf(1.0, level, 0.6)
			p += clampf(absf(sin(bank)) * 0.62, 0.0, 0.62) * (0.35 + absf(in_roll) * 0.65)
			y += clampf(in_roll, -1.0, 1.0) * 0.25
	else:
		if absf(in_roll) < 0.06 and absf(bank) < deg_to_rad(28.0) and absf(in_pitch) < 0.5:
			r = clampf(-bank * 0.7, -0.25, 0.25) * level
		y += sin(bank) * 0.10
	return Vector3(clampf(p, -1.0, 1.0), clampf(r, -1.0, 1.0), clampf(y, -1.0, 1.0))

func _fall(dt: float) -> void:
	vel += Vector3(0, -G, 0) * dt - vel * 0.05 * dt
	var b := global_transform.basis * Basis.from_euler(spin * dt)
	global_transform = Transform3D(b.orthonormalized(), global_position + vel * dt)
	if gone: return
	if global_position.y < sim.world.region.surface(global_position.x, global_position.z) + 1.0:
		gone = true
		sim.fx.explosion(global_position, 2.2 if radius < 9.0 else 5.0, true)
		sim.fx.wreck(self)
		visible = false

func hit(dmg: float, at: Vector3, by: Node) -> void:
	if dead or god: return
	hp -= dmg
	if by != null or not sim.mission is Battle:
		last_hit_by = by
		last_hit_t = _t
	damaged.emit(self, dmg)
	if dmg < 30.0: sim.fx.spark(at)
	skody.hit(dmg, at, by, hp / max_hp)
	for m in mats: m.set_shader_parameter("soot", clampf(1.0 - hp / max_hp, 0.0, 1.0) * 0.85)
	if hp <= 0.0: kill(at)

func kill(_at: Vector3) -> void:
	if dead: return
	dead = true
	hp = 0.0
	spin = Vector3(randf_range(-0.8, 0.5), randf_range(-0.6, 0.6), randf_range(2.0, 5.0) * (1 if randf() > 0.5 else -1))
	sim.fx.explosion(global_position, 1.6 if radius < 9.0 else 4.0, false)
	# při výbuchu se letadlo často rozlomí
	var side := "L" if randf() < 0.5 else "R"
	if randf() < 0.65:
		skody.lose(side)
		spin.z = absf(spin.z) * (1.3 if side == "L" else -1.3)
	if randf() < 0.35: skody.lose("F")
	if skody.lost.is_empty(): sim.fx.plates(global_position, vel * 0.8, 10)
	on_fire = true
	destroyed.emit(self)

func visual(dt: float) -> void:
	if gone: return
	_otacky = move_toward(_otacky, 1.0 if running else 0.0, dt * 0.6)
	_prop_ang = fposmod(_prop_ang + dt * lerpf(18.0, 55.0, throttle) * _otacky, TAU)
	for p in props:
		var bb: Basis = p.get_meta("base")
		p.transform.basis = bb * Basis(Vector3(0, 0, 1), -_prop_ang if p.name == &"Propeller2" else _prop_ang)
	for m in prop_mats:
		m.set_shader_parameter("ang", _prop_ang)
		m.set_shader_parameter("amt", 0.0 if dead or not running else 1.0)
	for p in props: p.visible = dead or props.size() == 0 or throttle < 0.02
	var tgt := Vector3(in_pitch, in_yaw, in_roll)
	_surf_state = _surf_state.lerp(tgt, 1.0 - exp(-dt * 12.0))
	for nm: String in surf:
		var n: Node3D = surf[nm][0]
		var bb: Basis = surf[nm][1]
		match nm:
			"AileronL": n.transform.basis = bb * Basis(Vector3.RIGHT, _surf_state.z * 0.35)
			"AileronR": n.transform.basis = bb * Basis(Vector3.RIGHT, -_surf_state.z * 0.35)
			"Rudder", "RudderL", "RudderR": n.transform.basis = bb * Basis(Vector3.UP, _surf_state.y * 0.4)
			_:
				# bez křidélek klopí i kloní letoun výškovky
				var rl := 0.0 if surf.has("AileronL") or nm == "Elevator" else _surf_state.z * (0.22 if nm == "ElevatorL" else -0.22)
				n.transform.basis = bb * Basis(Vector3.RIGHT, -_surf_state.x * (0.4 if extra == null and sto == null else 0.26) + rl)
	if gear: gear.visual()
	if extra: extra.visual(dt)
	if vaz: vaz.visual(dt)
	if sto: sto.visual(dt)
	_trails(dt)

func _trails(dt: float) -> void:
	if not on_fire and hp < max_hp * 0.62 and _thin.is_empty() and not dead:
		_thin = sim.fx.burner(self, Vector3(0, 0, -radius * 0.35) if exhausts.is_empty() else to_local(exhausts[0].global_position), 0.42, false)
	if on_fire and burners.is_empty():
		var off := Vector3(0, 0, -radius * 0.35) if exhausts.is_empty() else to_local(exhausts[0].global_position)
		burners = sim.fx.burner(self, off, clampf(radius / 5.0, 0.8, 3.0))
	if smoke == null and smoke_on:
		smoke = Trail.new()
		sim.add_child(smoke)
		smoke.setup(sim.world, Color(0.95, 0.95, 0.97, 0.75), 0.5, 5.0, 14.0)
	if smoke: smoke.feed(global_position + global_transform.basis.z * radius * 0.7, smoke_on and not dead, dt)
	if vapors.is_empty() and tips.size() >= 2 and (is_player or team != 0):
		for i in mini(tips.size(), 4):
			var t := Trail.new()
			sim.add_child(t)
			t.setup(sim.world, Color(1, 1, 1, 0.42), 0.06, 0.22, 1.1)
			vapors.append(t)
	var amt := absf(g_load) > 3.8 and speed > 60.0 and not dead
	if (extra or vaz or sto) and boosting and not dead: amt = true
	for i in vapors.size():
		vapors[i].feed(tips[i].global_position, amt, dt)

## Průběžná oprava za letu
func mend(n: float) -> void:
	if dead or hp >= max_hp: return
	hp = minf(hp + n, max_hp)
	for m in mats: m.set_shader_parameter("soot", clampf(1.0 - hp / max_hp, 0.0, 1.0) * 0.85)
	if on_fire and hp > max_hp * 0.42:
		on_fire = false
		for b in burners: if is_instance_valid(b): b.queue_free()
		burners.clear()
	if hp > max_hp * 0.68 and not _thin.is_empty():
		for b in _thin: if is_instance_valid(b): b.queue_free()
		_thin.clear()

## Oprava všeho, co je na letadle vidět i cítit
func repair() -> void:
	hp = max_hp
	on_fire = false
	if sim.rec: sim.rec.wound("repair", [self])
	for b in burners + _thin: if is_instance_valid(b): b.queue_free()
	burners.clear()
	_thin.clear()
	skody.reset()
	if extra: extra.reset()
	for m in mats: m.set_shader_parameter("soot", 0.0)

func free_fx() -> void:
	for t: Trail in vapors + [smoke]:
		if t: t.finish()
	vapors.clear()
	smoke = null
