class_name Combat
extends Node3D
## Střely, rakety, světlice a protiletadlová palba.

class Missile:
	var node: Node3D
	var trail: Trail
	var see := true
	var see_t := 0.0
	var pos: Vector3
	var vel: Vector3
	var target: Node3D
	var owner: Node
	var team := 0
	var life := 9.0
	var dmg := 70.0
	var turn := 1.6
	var speed := 260.0
	var snd: Node
	var puma := false

var sim: Sim
# pole střel: poloha, rychlost, zbývající čas, tým, poškození, barva, vlastník
var bp := PackedVector3Array()
var bv := PackedVector3Array()
var bl := PackedFloat32Array()
var bt := PackedInt32Array()
var bd := PackedFloat32Array()
var bo: Array[Node] = []
var bk := PackedByteArray() # 0 střela, 1 laser, 2 laser, který skončí o zem
var missiles: Array[Missile] = []
var flares: Array[Dictionary] = []
var flak: Array[Dictionary] = []
var mm: MultiMesh
var shots := 0
var hits := 0
const MAXB := 900
const BEAM := 150.0 # délka laserového paprsku
var ghost := false # přehrávání záznamu: střely nic nezasahují

func setup(s: Sim) -> void:
	sim = s
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = MAXB
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -30000, Vector3.ONE * 60000)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/tracer.gdshader")
	mi.material_override = m
	add_child(mi)

func fire(p: Vector3, v: Vector3, team: int, dmg: float, owner_: Node, life := 1.6, laser := false) -> void:
	if bp.size() >= MAXB: return
	var kind := 0
	if laser:
		# paprsek letí rovně, místo dopadu se dá spočítat předem
		kind = 1
		life = 1.1
		var sp := v.length()
		var d := sim.world.region.raycast(p, v / sp, sp * life)
		if d >= 0.0:
			life = maxf(d / sp, 0.004)
			kind = 2
	bk.append(kind)
	bp.append(p)
	bv.append(v)
	bl.append(life)
	bt.append(team)
	bd.append(dmg)
	bo.append(owner_)
	if ghost: return
	var st := sim.seat_of(owner_)
	if sim.rec: sim.rec.ev("shot", [p, v, team, life, st.idx if st else -1, laser])
	if owner_ is Aircraft and (owner_ as Aircraft).is_player:
		shots += 1
		sim.seat_of(owner_).shots += 1

func fire_missile(p: Vector3, v: Vector3, target: Node3D, owner_: Node, team: int, dmg := 70.0, turn := 1.6, speed := 270.0) -> Missile:
	var m := Missile.new()
	m.pos = p
	m.vel = v
	m.target = target
	m.owner = owner_
	m.team = team
	m.dmg = dmg
	m.turn = turn
	m.speed = speed
	m.node = sim.fx.missile_node()
	add_child(m.node)
	m.node.global_position = p
	m.trail = Trail.new()
	add_child(m.trail)
	m.trail.setup(sim.world, Color(0.93, 0.93, 0.95, 0.55), 0.2, 1.5, 2.6)
	missiles.append(m)
	Sfx.play3d("missile_launch", p)
	return m

## Puma: letí jen setrvačností a tíhou, dopad ukazuje zaměřovač
func drop_bomb(p: Vector3, v: Vector3, owner_: Node, team: int, dmg: float) -> Missile:
	var m := Missile.new()
	m.puma = true
	m.pos = p
	m.vel = v
	m.owner = owner_
	m.team = team
	m.dmg = dmg
	m.life = 60.0
	m.node = sim.fx.bomb_node()
	m.node.set_meta("puma", true)
	add_child(m.node)
	m.node.global_position = p
	missiles.append(m)
	return m

## Kam puma puštěná z místa p rychlostí v dopadne; [bod, čas], prázdné mimo oblast
func bomb_point(p: Vector3, v: Vector3) -> Array:
	var h := 0.2
	for i in 160:
		var n := p + v * h + Vector3(0, -4.9 * h * h, 0)
		var g := sim.world.region.obstacle(n.x, n.z)
		if g > n.y:
			var a := p
			var b := n
			for k in 5:
				var c := (a + b) * 0.5
				if sim.world.region.obstacle(c.x, c.z) > c.y: b = c
				else: a = c
			b.y = sim.world.region.obstacle(b.x, b.z)
			return [b, i * h]
		p = n
		v.y -= 9.8 * h
	return []

func _puma(m: Missile, at: Vector3, zem: bool) -> void:
	var voda := sim.world.region.is_water(at.x, at.z)
	sim.fx.explosion(at, 3.0, true)
	if zem and not ghost and not voda and at.y < sim.world.region.ground(at.x, at.z) + 4.0: sim.fx.rana(at, randf_range(9.5, 11.5))
	sim.shake_at(at, 0.7, 900.0)
	if ghost: return
	var by: Node = m.owner if is_instance_valid(m.owner) else null
	var q := sim.seat_of(by)
	for t in sim.team_targets(1 - m.team):
		var d := maxf(t.global_position.distance_to(at) - t.radius, 0.0)
		if d > 45.0: continue
		t.hit(m.dmg * (1.0 if d < 10.0 else 1.0 - (d - 10.0) / 40.0), t.global_position, by)
		if q: sim.on_player_hit(t, q)

func drop_flare(p: Vector3, v: Vector3, team := 0) -> void:
	if sim.rec: sim.rec.ev("flare", [p, v, team])
	flares.append({pos = p, vel = v, life = 3.2, team = team, node = sim.fx.flare_node(p)})
	Sfx.play3d("flare_pop", p)

## Protiletadlový granát s časovaným výbuchem
func fire_flak(at: Vector3, delay: float, dmg: float, r: float, team := 1) -> void:
	flak.append({pos = at, t = delay, dmg = dmg, r = r, team = team})

func threat_to(a: Node3D) -> float:
	var best := 1e9
	for m in missiles:
		if m.target == a: best = minf(best, m.pos.distance_to(a.global_position))
	return best

## Odstraní všechny střely, rakety a světlice ve vzduchu
func clear() -> void:
	bp.clear(); bv.clear(); bl.clear(); bt.clear(); bd.clear(); bo.clear(); bk.clear()
	for m in missiles:
		if is_instance_valid(m.node): m.node.queue_free()
		if m.trail: m.trail.finish()
	missiles.clear()
	for f in flares: if is_instance_valid(f.node): f.node.queue_free()
	flares.clear()
	flak.clear()

func step(dt: float) -> void:
	_bullets(dt)
	_missiles(dt)
	var i := flares.size() - 1
	while i >= 0:
		var f := flares[i]
		f.life -= dt
		f.vel += (Vector3(0, -9.8, 0) - f.vel * 0.7) * dt
		f.pos += f.vel * dt
		if is_instance_valid(f.node): f.node.global_position = f.pos
		if f.life <= 0.0:
			if is_instance_valid(f.node): f.node.queue_free()
			flares.remove_at(i)
		i -= 1
	i = flak.size() - 1
	while i >= 0:
		var k := flak[i]
		k.t -= dt
		if k.t <= 0.0:
			sim.fx.flak(k.pos)
			for t: Node3D in sim.team_targets(1 - int(k.team)):
				var d: float = t.global_position.distance_to(k.pos)
				if d < k.r: t.hit(k.dmg * (1.0 - d / k.r * 0.7), k.pos, null)
				if t is Aircraft and (t as Aircraft).is_player and d < k.r * 3.0: sim.seat_of(t).add_shake(0.5 * (1.0 - d / (k.r * 3.0)))
			flak.remove_at(i)
		i -= 1

func _bullets(dt: float) -> void:
	var tg0: Array[Node3D] = []
	var tg1: Array[Node3D] = []
	if not ghost: tg0 = sim.team_targets(0)
	if not ghost: for e in sim.team_targets(1):
		if e is Capital:
			for q in (e as Capital).parts: if not q.dead: tg1.append(q)
		tg1.append(e)
	var i := bp.size() - 1
	var reg := sim.world.region
	while i >= 0:
		var p := bp[i]
		var v := bv[i]
		var q := p + v * minf(dt, maxf(bl[i], 0.0) if bk[i] > 0 else dt)
		var reach := 25.0 if bk[i] == 0 else p.distance_to(q) + 10.0
		bl[i] -= dt
		var gone := bl[i] <= 0.0
		var land := gone and bk[i] == 2
		if not gone or land:
			for t: Node3D in (tg1 if bt[i] == 0 else tg0):
				var c: Vector3 = t.global_position
				var r: float = t.radius
				if absf(c.x - q.x) > r + reach or absf(c.z - q.z) > r + reach: continue
				var tv: Vector3 = t.vel * dt if "vel" in t else Vector3.ZERO
				var a := p - (c - tv)
				var d := (q - c) - a
				var u := clampf(-a.dot(d) / maxf(d.length_squared(), 1e-6), 0.0, 1.0)
				if t is Aircraft and (t as Aircraft).is_player and (a + d * u).length_squared() < 200.0: Sfx.play3d("bullet_whiz", c + a + d * u, -4.0)
				if (a + d * u).length_squared() < r * r and (not t.has_method("test_hit") or t.test_hit(c + a + d * u)):
					var o: Node = bo[i] if is_instance_valid(bo[i]) else null
					t.hit(bd[i], c + a + d * u, o)
					if o is Aircraft and (o as Aircraft).is_player:
						hits += 1
						sim.on_player_hit(t, sim.seat_of(o))
					gone = true
					land = false
					if bk[i] > 0: sim.fx.laser_hit(c + a + d * u, false, t.vel if "vel" in t else Vector3.ZERO)
					break
			if land: sim.fx.laser_hit(q, reg.is_water(q.x, q.z), Vector3.ZERO)
			if not gone and bk[i] == 0 and q.y < reg.h_min + reg.h_rng and (i + Engine.get_process_frames()) % 2 == 0:
				var h := reg.obstacle(q.x, q.z)
				if q.y < h:
					gone = true
					sim.fx.ground_hit(Vector3(q.x, h, q.z), reg.is_water(q.x, q.z))
		if gone:
			var e := bp.size() - 1
			bp[i] = bp[e]; bv[i] = bv[e]; bl[i] = bl[e]; bt[i] = bt[e]; bd[i] = bd[e]; bo[i] = bo[e]; bk[i] = bk[e]
			bp.remove_at(e); bv.remove_at(e); bl.remove_at(e); bt.remove_at(e); bd.remove_at(e); bo.remove_at(e); bk.remove_at(e)
		else:
			bp[i] = q
			if bk[i] == 0: bv[i] = v + Vector3(0, -9.8 * dt, 0)
		i -= 1

func draw_tracers() -> void:
	var n := mini(bp.size(), MAXB)
	mm.visible_instance_count = n
	for i in n:
		var d := bv[i].normalized()
		if bk[i] > 0:
			# Dlouhý paprsek se na sousedních snímcích překrývá, jinak by ho časové vyhlazování obrazu potlačilo.
			# Konec nesahá za hlaveň.
			var o: Node3D = bo[i] if is_instance_valid(bo[i]) else null
			var ln := BEAM if o == null else clampf((bp[i] - o.global_position).dot(d) - 4.0, 1.0, BEAM)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3(1, 0, 0), d * ln, Vector3(0, 0, 1)), bp[i] - d * ln * 0.5))
			mm.set_instance_color(i, Color(0.04, 0.62, 1.0, 0.0) if bt[i] == 0 else Color(1.0, 0.22, 0.04, 0.0)) # nulové krytí = vzhled paprsku
			continue
		# osa Y = směr, zbytek dopočítá shader
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(1, 0, 0), d * 9.0, Vector3(0, 0, 1)), bp[i]))
		mm.set_instance_color(i, Color(1.0, 0.72, 0.3) if bt[i] == 0 else Color(0.55, 1.0, 0.45))

func _missiles(dt: float) -> void:
	var i := missiles.size() - 1
	while i >= 0:
		var m := missiles[i]
		m.life -= dt
		var boom := m.life <= 0.0
		if m.puma: m.vel.y -= 9.8 * dt
		var tp := Vector3.ZERO
		var has: bool = is_instance_valid(m.target) and not m.target.dead
		if has:
			# mrak pohlcuje teplo motoru, střela v něm cíl ztrácí
			m.see_t -= dt
			if m.see_t <= 0.0:
				m.see_t = 0.15
				m.see = sim.sees(m.pos, m.target.global_position)
		if has and m.see:
			tp = m.target.global_position
			for f in flares:
				if f.team == m.team: continue
				# rakety protivníků AI se dají odvést snáz
				var fd := (f.pos as Vector3).distance_to(m.pos)
				if fd < (420.0 if m.team != 0 else 300.0) and (m.team == 0 or (f.pos - m.pos).normalized().dot(m.vel.normalized()) > 0.6):
					tp = f.pos
					break
			var tv: Vector3 = m.target.vel if "vel" in m.target else Vector3.ZERO
			var eta := m.pos.distance_to(tp) / m.speed
			var want := (tp + tv * minf(eta, 2.5) - m.pos).normalized()
			var cur := m.vel.normalized()
			var ang := cur.angle_to(want)
			if ang > 0.001: cur = cur.slerp(want, minf(1.0, m.turn * dt / ang))
			m.vel = cur * move_toward(m.vel.length(), m.speed, 220.0 * dt)
		var np := m.pos + m.vel * dt
		if has:
			var c: Vector3 = m.target.global_position
			var r: float = minf(m.target.radius, 14.0) + 5.0
			var d := np - m.pos
			var u := clampf((c - m.pos).dot(d) / maxf(d.length_squared(), 1e-6), 0.0, 1.0)
			var close: Vector3 = m.pos + d * u
			var hit_big: bool = m.target.has_method("test_hit") and close.distance_to(c) < m.target.radius and m.target.test_hit(close)
			if close.distance_to(c) < r or hit_big:
				m.target.hit(m.dmg, close, m.owner if is_instance_valid(m.owner) else null)
				var sh := sim.seat_of(m.owner)
				if sh: sim.on_player_hit(m.target, sh)
				np = close
				boom = true
		var gy := sim.world.region.obstacle(np.x, np.z)
		var zem := gy > np.y
		if zem:
			boom = true
			np.y = gy
		m.pos = np
		m.node.global_position = np
		if m.vel.length() > 1.0: m.node.look_at(np + m.vel, Vector3.UP if absf(m.vel.normalized().y) < 0.99 else Vector3.RIGHT)
		if m.trail: m.trail.feed(np, true, dt)
		if boom and m.puma:
			_puma(m, np, zem)
			m.node.queue_free()
			missiles.remove_at(i)
		elif boom:
			sim.fx.explosion(np, 0.9 if not zem else 1.1, zem)
			if zem and not ghost and np.y < sim.world.region.ground(np.x, np.z) + 4.0: sim.fx.rana(np, 4.5, 1.0)
			m.node.queue_free()
			m.trail.finish()
			missiles.remove_at(i)
		i -= 1
