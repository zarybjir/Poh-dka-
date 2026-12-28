class_name Battle
extends Mission
## Bitvy pro jednoho nebo dva hráče: souboj, zabírání bodů, střet armád, vlny protivníků a závod.

const MODES := ["duel", "zones", "army", "waves", "race"]
const INFO := {
	"duel": {name = "Letecký souboj", desc = "Vítězí tým, který jako první dosáhne cílového počtu sestřelů. Ztracený letoun se po chvíli vrací do boje.", text = "Sestřelení letounů druhého týmu"},
	"zones": {name = "Zabírání bodů", desc = "Tři oblasti A, B a C se zabírají přítomností letounu. Držené oblasti přinášejí body.", text = "Obsazení a udržení oblastí A, B a C"},
	"army": {name = "Souboj armád", desc = "Bombardéry obou stran útočí na základnu soupeře, kterou brání děla, odpalovače a stíhači. Prohrává strana, které první dojdou síly.", text = "Zničení základny a bombardérů soupeře"},
	"waves": {name = "Vlny protivníků", desc = "Společná obrana proti stále početnějším vlnám. Počet návratů do boje je omezený, každá vlna jeden přidá.", text = "Obrana vzdušného prostoru"},
	"race": {name = "Závod kruhy", desc = "Oba letouny letí stejnou trať. Vynechaný kruh znamená přirážku 5 sekund.", text = "Průlet tratí před soupeřem"},
}
const TEAM := ["Modrý tým", "Oranžový tým"]
const COL := [Style.BLU, Style.ACC]
const GOALS := {"duel": [5, 10, 20], "zones": [100, 200, 300], "army": [60, 100, 150], "waves": [2, 4, 6], "race": [1, 1, 1]}
const LEN := 600.0
## Střed bojiště v oblasti [x, z, směr osy mezi základnami]
const ARENA := {"hallstatt": [1900, -4200, 0], "glockner": [-700, -2100, 300], "geiranger": [-3300, 2300, 20], "eiger": [-2100, -700, 60], "zion": [-1300, 3400, 20], "yosemite": [-2600, 1500, 75], "fitzroy": [5200, 1600, 300], "newyork": [-1300, 2600, 40], "dubaj": [1200, 200, 45]}
const ZONE_R := 700.0
const ZONE_H := 1000.0

var b := {}
var mode := "duel"
var goal := 10.0
var pts := [0.0, 0.0]
var center := Vector3.ZERO
var axis := Vector3.FORWARD # od modrých k oranžovým
var zones: Array[Dictionary] = []
var slots: Array[Dictionary] = [] # letouny řízené počítačem
var base := [Vector3.ZERO, Vector3.ZERO]
var bombers: Array[Dictionary] = []
var _bomb_t := 8.0
var stat: Array[Dictionary] = []
var coop := true
var lives := 0
var _brain_t := 0.0
var over_t := -1.0

func setup(s: Sim, c: Dictionary) -> void:
	sim = s
	cfg = c
	b = c.battle
	mode = b.mode
	goal = float(b.get("goal", GOALS[mode][1]))
	ph = {t = "battle"}
	for q in s.seats:
		if q.team != s.seats[0].team: coop = false
		stat.append({kills = 0, lost = 0, back = -1.0, god = 0.0, fin = -1.0, miss = 0})
		q.player.label = "Hráč %d" % (q.idx + 1) if s.seats.size() > 1 else "Hráč"
	var a: Array = b.get("arena", ARENA[c.region])
	var h := deg_to_rad(float(a[2]))
	axis = Vector3(sin(h), 0, -cos(h))
	center = Vector3(a[0], _high(a[0], a[1], 1500.0), a[1])
	sim.weapons = mode != "race"
	if mode == "race": _race_setup()
	else:
		for q in s.seats:
			var p := _spawn_at(q.team, rank(q))
			q.player.spawn(p[0], p[1], Planes.cruise(q.player.stats))
			_list(q.team).append(q.player)
			q.checkpoint = {pos = p[0], dir = p[1]}
	match mode:
		"zones": _zones_setup()
		"army": _army_setup()
		"waves": lives = int(goal)
	if mode in ["duel", "zones", "army"]:
		var size: int = b.get("size", 2)
		for t in 2:
			var humans := 0
			for q in s.seats: humans += int(q.team == t)
			for i in maxi((size if t == 0 else int(b.get("foes", size))) - humans, 0): slots.append({team = t, n = humans + i, wait = 0.0, a = null})
		for k in slots: _launch(k)
	elif mode == "waves" and s.seats.size() == 1 and Game.opt.wingman:
		var w := Wingman.new()
		w.setup(s.seats[0])
		w.launch()
	objective = INFO[mode].text

## Pořadí hráče ve vlastním týmu; na stejné místo v sestavě nesmí nastoupit letoun počítače
func rank(q: Seat) -> int:
	var n := 0
	for o in sim.seats: n += int(o.idx < q.idx and o.team == q.team)
	return n

func _list(t: int) -> Array[Node3D]: return sim.allies if t == 0 else sim.enemies

## Nejvyšší překážka v okolí
func _high(x: float, z: float, r: float) -> float:
	var m := sim.world.region.obstacle(x, z)
	for i in 24:
		var v := Vector2.from_angle(i * 2.39996) * r * sqrt((i + 1) / 24.0)
		m = maxf(m, sim.world.region.obstacle(x + v.x, z + v.y))
	return m

## Místo příletu týmu: za vlastní polovinou, příď k bojišti, volný prostor před letounem
func _spawn_at(t: int, i: int) -> Array:
	var sd := -1.0 if t == 0 else 1.0
	var side := axis.cross(Vector3.UP)
	var p := center + axis * sd * (2600.0 if mode != "army" else 3400.0) + side * ((i % 5) - 2) * 110.0 - axis * sd * -40.0 * i
	p.x = clampf(p.x, -10500.0, 10500.0)
	p.z = clampf(p.z, -10500.0, 10500.0)
	var d := -axis * sd
	p.y = 0.0
	for k in 12: p.y = maxf(p.y, sim.world.region.obstacle(p.x + d.x * k * 200.0, p.z + d.z * k * 200.0) + 320.0 + 15.0 * i)
	return [p, d]

func skill() -> float:
	return clampf([0.25, 0.5, 0.8][b.get("ai", 1)], 0.05, 1.0)

func _launch(k: Dictionary) -> void:
	var ty: String = [["scout", "fighter"], ["fighter", "fighter"], ["ace", "fighter"]][b.get("ai", 1)][k.n % 2]
	var p := _spawn_at(k.team, k.n)
	var a := sim.spawn_plane(ty, p[0], p[1], k.team, skill())
	Planes.paint_mats(a.mats, 2 if k.team == 0 else 4)
	k.a = a
	k.wait = 0.0
	# první letouny počítače v týmu létají jako křídelníci hráčů
	if not k.has("seat"):
		k.seat = null
		if Game.opt.wingman: for q in sim.seats: if q.team == k.team and q.wing == null and k.seat == null:
			k.seat = q
			var w := Wingman.new()
			w.own = false
			w.setup(q)
	if k.seat: k.seat.wing.adopt(a)

func begin() -> void:
	sim.state = "play"
	Sfx.play("countdown_go")
	Sfx.music("race" if mode == "race" else "combat_1")
	for q in sim.seats:
		q.hud.count = -1
		q.hud.objective(objective)
		if q.rings: q.rings.active = true
	if mode == "waves": _next_wave()

# ---------- průběh ----------
func step(dt: float) -> void:
	pt += dt
	for q in sim.seats: _seat(q, dt)
	_brain_t -= dt
	if _brain_t <= 0.0:
		_brain_t = 0.7
		_brain()
	for k in slots:
		if k.a != null and (not is_instance_valid(k.a) or k.a.dead):
			k.wait += dt
			if k.wait > 7.0: _launch(k)
	match mode:
		"zones": _zones_step(dt)
		"army": _army_step(dt)
		"waves":
			if _alive() == 0 and pt > 3.0:
				if b.has("need") and wave >= int(b.need): _end(0)
				else: _next_wave()
		"race":
			_race_step(dt)
			return
	if mode == "waves": return
	if mode == "army":
		if pts[0] <= 0.0 or pts[1] <= 0.0: _end(0 if pts[0] > pts[1] else 1)
	elif maxf(pts[0], pts[1]) >= goal: _end(0 if pts[0] > pts[1] else 1)
	if sim.state == "play" and pt >= LEN: _end(-1 if int(pts[0]) == int(pts[1]) else (0 if pts[0] > pts[1] else 1))

func left() -> float: return maxf(LEN - pt, 0.0)

func _seat(q: Seat, dt: float) -> void:
	var st := stat[q.idx]
	if st.god > 0.0:
		st.god -= dt
		if st.god <= 0.0 or q._firing:
			st.god = 0.0
			q.player.god = false
	if st.back < 0.0: return
	st.back -= dt
	if st.back > 0.0: return
	st.back = -1.0
	var p := _spawn_at(q.team, rank(q))
	if mode == "race": p = _race_back(q)
	q.respawn(p[0], p[1])
	q.player.last_hit_by = null
	q.missiles_left = q.missiles_max
	q.bombs_left = q.bombs_max
	q.flares_left = int(q.player.stats.get("flares", 6))
	q.heat = 0.0
	st.god = 3.0
	q.player.god = true

func seat_down(q: Seat) -> void:
	var st := stat[q.idx]
	st.lost += 1
	if mode == "race":
		st.back = 2.4
		return
	var by: Variant = q.player.last_hit_by
	_loss(q.player, by if is_instance_valid(by) else null)
	if mode == "waves":
		if lives <= 0:
			var any := false
			for o in sim.seats: if not o.player.dead or stat[o.idx].back > 0.0: any = true
			if not any: _end(-2)
			else: tell("Bez dalšího návratu do konce vlny", Style.RED, q.idx)
			return
		lives -= 1
	st.back = 4.0

func killed(t: Node3D, by: Variant) -> void:
	_loss(t, by if is_instance_valid(by) else null)

func _loss(t: Node3D, by: Node) -> void:
	var s := sim.seat_of(by)
	var w := sim.wing_of(by)
	if w and w.s.team != t.team:
		w.kills += 1
		w.s.add_score(int(t.worth) if "worth" in t else 300)
		w.s.hud.message("Křídelník: %s" % t.label, Style.GRN)
	if s and s.team != t.team:
		var n := int(t.worth) if "worth" in t else 300
		n *= maxi(1, s.tricks.combo)
		stat[s.idx].kills += 1
		s.kills += 1
		s.add_score(n)
		s.hud.kill(t.label, n)
	var v := sim.seat_of(t)
	if v: tell("%s: letoun ztracen" % v.player.label, COL[v.team])
	match mode:
		"duel": if t is Aircraft: pts[1 - t.team] += 1.0
		"zones": if t is Aircraft: pts[1 - t.team] += 2.0
		"army":
			var k := 2.0
			if v: k = 4.0
			elif t is Capital: k = 7.0
			elif t is Target: k = {"flak": 8.0, "sam": 10.0, "radar": 14.0}.get(t.kind, 5.0)
			pts[t.team] = maxf(pts[t.team] - k, 0.0)
			if t is Target: tell("%s: %s zničen%s" % [TEAM[t.team], t.label.to_lower(), "a" if t.kind == "radar" else ("o" if t.kind == "flak" else "")], COL[t.team])

## Kdo proti komu: nejbližší soupeř, na kterého už neútočí příliš mnoho spolubojovníků
func _brain() -> void:
	var busy := {}
	for p in sim.pilots: if p.target and is_instance_valid(p.target) and p.mode == "attack": busy[p.target] = busy.get(p.target, 0) + 1
	for p in sim.pilots:
		if p.a.dead or sim.wing_of(p.a): continue
		var t := p.a.team
		var best: Node3D = null
		var bd := 1e9
		for e: Node3D in sim.team_targets(1 - t):
			if e.dead: continue
			var d := e.global_position.distance_to(p.a.global_position)
			var n: int = busy.get(e, 0) - int(e == p.target)
			d *= 1.0 + 0.6 * maxi(n, 0)
			if e == p.target: d *= 0.75
			if mode == "army":
				# lichá místa v sestavě útočí na zemi, sudá brání vlastní bombardéry
				var strike: bool = int(p.a.get_instance_id() / 64) % 2 == 0
				if strike and not e is Aircraft: d *= 0.45
			if d < bd:
				bd = d
				best = e
		p.target = best
		p.mode = "attack"
		if mode == "zones" and (best == null or best.global_position.distance_to(p.a.global_position) > 1700.0):
			var z := zone_for(p.a.global_position, t, p.a.get_instance_id())
			if not z.is_empty():
				p.mode = "route"
				p.speed_want = 95.0
				p.route.clear()
				for k in 3:
					var v := Vector2.from_angle(k * TAU / 3.0) * 330.0
					p.route.append(z.pos + Vector3(v.x, 330.0, v.y))
				p.ri = clampi(p.ri, 0, 2)

func _alive() -> int:
	var n := 0
	for e in sim.enemies: n += int(not e.dead)
	return n

func _end(winner: int) -> void:
	if sim.state == "end": return
	var rows: Array[Dictionary] = []
	for q in sim.seats:
		var st := stat[q.idx]
		rows.append({name = q.player.label, team = q.team, kills = st.kills, lost = st.lost, acc = 100.0 * q.hits / q.shots if q.shots > 0 else -1.0, score = q.score, time = st.fin, miss = st.miss, rings = q.rings.n_pass if q.rings else 0})
	var win: bool = winner >= 0 and (not coop or winner == sim.seats[0].team)
	sim.finish(win, {battle = {mode = mode, winner = winner, coop = coop, pts = pts.duplicate(), rows = rows, wave = wave}})
	Sfx.music("victory" if win or winner == -1 else "defeat", 0.8)

func medal(_r: Dictionary) -> int: return 0

# ---------- zabírání bodů ----------
func _zones_setup() -> void:
	var side := axis.cross(Vector3.UP)
	for i in 3:
		var p: Vector3 = center + side * (i - 1) * 2300.0 + axis * [500.0, 0.0, -500.0][i]
		p.x = clampf(p.x, -9800.0, 9800.0)
		p.z = clampf(p.z, -9800.0, 9800.0)
		p.y = sim.world.region.obstacle(p.x, p.z)
		var m := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = ZONE_R
		cy.bottom_radius = ZONE_R
		cy.height = 1.0
		cy.radial_segments = 96
		cy.rings = 1
		cy.cap_top = false
		cy.cap_bottom = false
		m.mesh = cy
		m.scale.y = ZONE_H + 700.0
		var mt := ShaderMaterial.new()
		mt.shader = load("res://shaders/zone.gdshader")
		m.material_override = mt
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sim.add_child(m)
		m.global_position = p + Vector3(0, (ZONE_H + 700.0) * 0.5 - 700.0, 0)
		zones.append({pos = p, name = "ABC"[i], c = 0.0, own = -1, mat = mt, n = [0, 0]})
		_zone_col(zones[-1])

func _zone_col(z: Dictionary) -> void:
	var c: Color = COL[z.own] if z.own >= 0 else Color(0.85, 0.88, 0.92)
	c = c.srgb_to_linear()
	(z.mat as ShaderMaterial).set_shader_parameter("c", Vector3(c.r, c.g, c.b))
	(z.mat as ShaderMaterial).set_shader_parameter("amt", (0.55 if z.own < 0 else 1.0) * (0.35 if cfg.get("night", false) else 1.0))

func in_zone(z: Dictionary, p: Vector3) -> bool:
	return Vector2(p.x - z.pos.x, p.z - z.pos.z).length() < ZONE_R and p.y < z.pos.y + ZONE_H

## Nejbližší oblast, kterou má smysl zabrat nebo bránit
func zone_for(p: Vector3, t: int, id := 0) -> Dictionary:
	var best := {}
	var bd := 1e9
	for i in zones.size():
		var z := zones[i]
		var d: float = Vector2(p.x - z.pos.x, p.z - z.pos.z).length() + 1200.0 * absf(float(id / 64 % 3) - i)
		if z.own == t and z.n[1 - t] == 0: d += 6000.0
		if d < bd:
			bd = d
			best = z
	return best

func _zones_step(dt: float) -> void:
	for z in zones:
		z.n = [0, 0]
		for t in 2:
			for e: Node3D in sim.team_targets(t): if not e.dead and in_zone(z, e.global_position): z.n[t] += 1
		var d := clampi(z.n[0] - z.n[1], -2, 2)
		z.c = clampf(z.c + d * dt / 7.0, -1.0, 1.0)
		var o: int = z.own
		if z.c >= 1.0: o = 0
		elif z.c <= -1.0: o = 1
		elif (o == 0 and z.c <= 0.0) or (o == 1 and z.c >= 0.0): o = -1
		if o != z.own:
			if o >= 0:
				tell("%s drží oblast %s" % [TEAM[o], z.name], COL[o])
				Sfx.play("checkpoint", -4.0)
				for q in sim.seats: if q.team == o and in_zone(z, q.player.global_position): q.add_score(400)
			z.own = o
			_zone_col(z)
		if z.own >= 0: pts[z.own] += dt * 0.5

# ---------- souboj armád ----------
func _army_setup() -> void:
	pts = [goal, goal]
	var reg := sim.world.region
	for t in 2:
		var c := center + axis * (-1.0 if t == 0 else 1.0) * 2300.0
		var got: Array[Vector3] = []
		for k: String in ["radar", "flak", "sam", "flak", "sam", "flak"]:
			var p := _ground(c, got)
			if p == Vector3.INF: continue
			got.append(p)
			var g := sim.spawn_target(k, p, skill() * 0.8, t)
			spawned.append(g)
		base[t] = c if got.is_empty() else got[0]
		base[t].y = reg.obstacle(base[t].x, base[t].z)

## Rovné suché místo bez domů, s odstupem od ostatních
func _ground(c: Vector3, got: Array[Vector3]) -> Vector3:
	var reg := sim.world.region
	var best := Vector3.INF
	var bv := -1e9
	for i in 420:
		var r := 75.0 * sqrt(float(i))
		var q := c + Vector3(cos(i * 2.39996), 0, sin(i * 2.39996)) * r
		if maxf(absf(q.x), absf(q.z)) > 11000.0 or reg.is_water(q.x, q.z): continue
		if got.any(func(o: Vector3) -> bool: return Vector2(o.x - q.x, o.z - q.z).length() < 170.0): continue
		var y := reg.surface(q.x, q.z)
		var v := reg.normal(q.x, q.z).y - r / 5200.0
		for k in 4:
			var e := Vector2.from_angle(k * PI / 2.0) * 13.0
			if reg.is_water(q.x + e.x, q.z + e.y): v -= 0.4
			v = minf(v, reg.normal(q.x + e.x, q.z + e.y).y - r / 5200.0)
			if reg.city and reg.obstacle(q.x + e.x, q.z + e.y) > y + 2.5: v -= 0.5
		if v > bv:
			bv = v
			best = Vector3(q.x, y, q.z)
	return best

func _army_step(dt: float) -> void:
	_bomb_t -= dt
	if _bomb_t <= 0.0:
		_bomb_t = 55.0
		for t in 2:
			var n := 0
			for q in bombers: n += int(q.team == t and is_instance_valid(q.c) and not q.c.dead)
			if n >= 3: continue
			var sd := -1.0 if t == 0 else 1.0
			var side := axis.cross(Vector3.UP) * ((wave % 3) - 1) * 260.0
			var r: Array[Vector3] = []
			for f: float in [4200.0, 2300.0, 0.0, -2300.0, -4600.0]:
				var p := center + axis * sd * f + side
				p.x = clampf(p.x, -11000.0, 11000.0)
				p.z = clampf(p.z, -11000.0, 11000.0)
				if f == -2300.0: p = Vector3(base[1 - t].x, 0, base[1 - t].z)
				p.y = _high(p.x, p.z, 900.0) + 480.0
				r.append(p)
			for k in range(1, r.size()): r[k].y = maxf(r[k].y, r[k - 1].y - 250.0)
			bombers.append({team = t, c = sim.spawn_capital("bomber", r[0], (r[1] - r[0]).normalized(), t, r, skill() * 0.7), drop = 0.0, n = 0})
		if wave == 0: tell("Bombardéry obou stran jsou na cestě")
		wave += 1
	for q in bombers:
		if not is_instance_valid(q.c) or q.c.dead: continue
		var e: Vector3 = base[1 - q.team]
		q.drop -= dt
		if q.drop > 0.0: continue
		if q.n == 0 and Vector2(q.c.global_position.x - e.x, q.c.global_position.z - e.z).length() < 420.0: q.n = 7
		if q.n > 0:
			q.n -= 1
			q.drop = 0.45 if q.n > 0 else 40.0
			var p := e + Vector3(randf_range(-150, 150), 0, randf_range(-150, 150))
			p.y = sim.world.region.surface(p.x, p.z)
			sim.fx.explosion(p, 3.2, true)
			sim.fx.rana(p, 8.0)
			if q.n == 0:
				pts[1 - q.team] = maxf(pts[1 - q.team] - 9.0, 0.0)
				tell("%s: základna bombardována" % TEAM[1 - q.team], COL[1 - q.team])

# ---------- vlny ----------
func _next_wave() -> void:
	pt = 0.0
	wave += 1
	if wave > 1:
		lives += 1
		for q in sim.seats:
			q.add_score(250 * wave)
			if q.player.dead:
				if stat[q.idx].back < 0.0:
					lives -= 1
					stat[q.idx].back = 1.0
				continue
			q.player.hp = minf(q.player.hp + q.player.max_hp * 0.35, q.player.max_hp)
			q.missiles_left = mini(q.missiles_left + 2, q.missiles_max)
			q.bombs_left = mini(q.bombs_left + 2, q.bombs_max)
			q.flares_left += 2
	Sfx.say("wave_start", true)
	for q in sim.seats: q.hud.objective(("Vlna %d z %d" % [wave, int(b.need)]) if b.has("need") else "Vlna %d" % wave)
	var sk := clampf(skill() - 0.25 + wave * 0.05, 0.15, 0.95)
	var budget := 1 + int(ceil((1.0 + wave) * (1.0 if sim.seats.size() < 2 else 1.6)))
	var f := axis.rotated(Vector3.UP, randf() * TAU)
	if wave % 4 == 0:
		var r: Array[Vector3] = []
		for k: float in [3600.0, 0.0, -3600.0]:
			var p := center + f * k
			p.y = _high(p.x, p.z, 900.0) + 450.0
			r.append(p)
		for i in mini(wave / 4, 3):
			var o := f.cross(Vector3.UP) * i * 90.0
			var rr: Array[Vector3] = []
			for p in r: rr.append(p + o)
			sim.spawn_capital("bomber", rr[0], -f, 1, rr, sk)
		budget -= 2
	var i := 0
	while budget > 0 and i < 12:
		var ty := "scout"
		var cost := 1
		var x := randf()
		if wave > 5 and x < 0.3: ty = "ace"; cost = 3
		elif wave > 2 and x < 0.65: ty = "fighter"; cost = 2
		elif wave > 3 and x < 0.8: ty = "drone"
		var p := center + f * 3400.0 + f.cross(Vector3.UP) * ((i % 6) - 2.5) * 130.0 + f * (i / 6) * 200.0
		p.y = _high(p.x, p.z, 700.0) + 380.0 + i * 22.0
		sim.spawn_plane(ty, p, -f, 1, sk)
		budget -= cost
		i += 1

# ---------- závod ----------
func _race_setup() -> void:
	var r := {}
	for m: Dictionary in Missions.RACES:
		if m.id == b.get("track", "") or (r.is_empty() and m.region == cfg.region): r = Missions.prep(m)
	var p: Dictionary = r.phases[0]
	for q in sim.seats:
		q.racing = true
		q.rings = Rings.new()
		sim.add_child(q.rings)
		q.rings.setup(sim, p.route, p.count, p)
		# každý hráč vidí jen své kruhy, protože barva ukazuje jeho postup
		if sim.seats.size() > 1:
			for v: VisualInstance3D in q.rings.find_children("*", "VisualInstance3D", true, false): v.layers = 1 << (10 + q.idx)
		var cv := q.rings.curve
		var pos := cv.sample_baked(0.0)
		var dir := (cv.sample_baked(60.0) - pos).normalized()
		pos += -dir * 250.0 + dir.cross(Vector3.UP).normalized() * (q.idx * 2 - 1) * 14.0 * (1.0 if sim.seats.size() > 1 else 0.0)
		pos.y = maxf(pos.y, sim.world.region.obstacle(pos.x, pos.z) + 60.0)
		q.player.spawn(pos, dir, Planes.cruise(q.player.stats))
		q.checkpoint = {pos = pos, dir = dir}
		sim.allies.append(q.player)
		q.rings.passed.connect(func(i: int, gold: bool) -> void:
			q.add_score(300 if gold else 100)
			Sfx.play("ring_gold" if gold else "ring_pass", -2.0)
			q._buzz(0.25, 0.1, 0.12)
			q.hud.ring_flash = 1.0
			q.player.boost = minf(q.player.boost + (0.45 if gold else 0.16), 1.0)
			q.checkpoint = {pos = q.rings.data[i].pos, dir = q.rings.data[i].dir})
		q.rings.missed.connect(func(_i: int) -> void:
			stat[q.idx].miss += 1
			q.hud.message("Kruh vynechán, +5 s")
			Sfx.play("ring_miss"))
		q.rings.finished.connect(func() -> void:
			stat[q.idx].fin = pt + 5.0 * stat[q.idx].miss
			q.player.god = true
			q.hud.message("Cíl  –  " + Style.time(stat[q.idx].fin), Style.GRN)
			if over_t < 0.0: over_t = pt + 40.0)
	for i in clampi(int(b.get("size", 0)), 0, 3):
		var rv := Rival.new()
		rv.setup(sim, i, "p%d" % (i + 1), [0.76, 0.84, 0.92][b.get("ai", 1)] * (1.0 - 0.035 * i))
		rivals.append(rv)
		sim.allies.append(rv.a)
		sim.rivals.append(rv.a)

func _race_step(dt: float) -> void:
	var ps := -1e9
	for q in sim.seats: ps = maxf(ps, q.rings.progress(q.player.global_position))
	var end: float = sim.seats[0].rings.data[-1].s
	for r in rivals:
		if r.fin < 0.0:
			r.step(dt, ps)
			if r.s >= end: r.fin = pt
		else: r.step(dt, r.s)
	var all := true
	for q in sim.seats: if stat[q.idx].fin < 0.0: all = false
	if all or (over_t > 0.0 and pt > over_t):
		var w := -1
		var bt := 1e9
		for q in sim.seats:
			var f: float = stat[q.idx].fin
			if f > 0.0 and f < bt:
				bt = f
				w = q.idx
		for r in rivals: if r.fin > 0.0 and r.fin < bt: w = -3
		_end(sim.seats[w].team if w >= 0 else w)

func race_place(q: Seat) -> int:
	var me := _race_key(q)
	var n := 1
	for o in sim.seats: if o != q and _race_key(o) > me: n += 1
	for r in rivals: if (1e6 - r.fin if r.fin > 0.0 else r.s) > me: n += 1
	return n
func _race_key(q: Seat) -> float:
	var f: float = stat[q.idx].fin
	return 1e6 - f if f > 0.0 else q.rings.progress(q.player.global_position)

func _race_back(q: Seat) -> Array:
	var p: Vector3 = q.checkpoint.pos
	var d: Vector3 = q.checkpoint.dir
	if q.rings.next < q.rings.data.size():
		var tp: Vector3 = q.rings.data[q.rings.next].pos
		if tp.distance_to(p) > 50.0: d = (tp - p).normalized()
	for k in 6: p.y = maxf(p.y, sim.world.region.obstacle(p.x + d.x * k * 60.0, p.z + d.z * k * 60.0) + 45.0)
	return [p, d]
