class_name Mission
extends RefCounted
## Fáze mise podle dat z Missions.

var sim: Sim
var cfg := {}
var phases: Array = []
var pi := -1
var ph := {}
var pt := 0.0
var limit := 0.0
var objective := ""
var progress := ""
var spawned: Array[Node3D] = []
var queue: Array = []
var escort: Capital
var boss: Capital
var streak := 0
var best_streak := 0
var wave := 0
var need := 0
var rivals: Array[Rival] = []
var place := 1
var failed := ""
var _back := {} # hráč -> čas do návratu
var trick_need := {}
var tut_i := 0
var tut_t := 0.0
var _tut_acc := 0.0
var lap_times: Array[float] = []
var splits: Array[float] = []
var final_t := 0.0 # výsledný čas tratě včetně penalizací
var _boss_t := -1.0

func tell(tx: String, col := Style.INK, only := -1) -> void:
	for q in sim.seats: if only < 0 or q.idx == only: q.hud.message(tx, col)
func goal_text(tx: String, hold := 9.0) -> void:
	for q in sim.seats: q.hud.objective(tx, hold)

## Má let smysl s křídelníkem? Jen tam, kde se bojuje a nezávodí.
## Dá se letět ve dvou?
static func fits(c: Dictionary) -> bool:
	return fights(c) or c.get("mode", "") in ["free", "endless"]

static func fights(c: Dictionary) -> bool:
	if c.get("time_attack", false) or not c.get("weapons", true): return false
	for p: Dictionary in c.get("phases", []):
		if int(p.get("rivals", 0)) > 0: return false
		if p.t in ["kill", "escort", "boss", "endless"] or p.has("ambush") or (p.t == "free" and int(c.get("foes", 0)) > 0): return true
	return false

func setup(s: Sim, c: Dictionary) -> void:
	sim = s
	cfg = c
	phases = c.get("phases", [])
	var reg := s.world.region
	var st: Array = c.get("start", [0, 0, 500, 0])
	var y := reg.obstacle(st[0], st[1]) + float(st[2])
	var h := deg_to_rad(float(st[3]))
	var dir := Vector3(sin(h), 0, -cos(h))
	var pos := Vector3(st[0], y, st[1])
	# kruhy se staví předem, aby start ležel na trati
	for p: Dictionary in phases:
		if p.t == "rings":
			sim.rings = Rings.new()
			sim.add_child(sim.rings)
			sim.rings.setup(sim, p.route, p.count, p)
			if c.has("medal_v"):
				# časy denní výzvy podle délky trati a rychlosti letounu
				var tm: float = sim.rings.track() / float(c.medal_v)
				c.medals = [tm * 2.0, tm * 1.34, tm * 1.10]
			sim.rings.passed.connect(_ring)
			sim.rings.missed.connect(_ring_miss)
			sim.rings.finished.connect(func() -> void:
				if ph.get("t", "") == "rings": _rings_end())
			if not c.has("start"):
				var cv := sim.rings.curve
				pos = cv.sample_baked(0.0)
				dir = (cv.sample_baked(60.0) - pos).normalized()
				pos -= dir * 250.0
				pos.y = maxf(pos.y, reg.obstacle(pos.x, pos.z) + 60.0)
			for i in int(p.get("rivals", 0)):
				var rv := Rival.new()
				rv.setup(sim, i, "p%d" % (i + 1), float(p.get("pace", 0.85)) * (1.0 - 0.035 * i))
				rivals.append(rv)
				sim.allies.append(rv.a)
				sim.rivals.append(rv.a)
			break
	sim.player.spawn(pos, dir, Planes.cruise(sim.player.stats))
	sim.allies.append(sim.player)
	sim.checkpoint = {pos = pos, dir = dir}
	for q in sim.seats:
		if q.idx == 0: continue
		# druhý hráč letí jako křídelník prvního
		var r := dir.cross(Vector3.UP).normalized()
		q.player.spawn(pos + r * 70.0 * q.idx - dir * 60.0 * q.idx, dir, Planes.cruise(q.player.stats))
		sim.allies.append(q.player)
		q.checkpoint = sim.checkpoint
	_field_start(c)
	if sim.seats.size() > 1: for q in sim.seats: q.player.label = "Hráč %d" % (q.idx + 1)
	elif fights(cfg) and Game.opt.wingman:
		var w := Wingman.new()
		w.setup(sim.seats[0])
		w.launch()
	sim.weapons = c.get("weapons", true)

## Start na zemi (start_field = pořadí dráhy) nebo na přiblížení (approach = vzdálenost v metrech)
func _field_start(c: Dictionary) -> void:
	if c.has("start_voda") and sim.seats[0].player.gear is Plovaky:
		var l := Dno.seznam(sim.world.region.id)
		var s: Array = l[clampi(int(c.start_voda), 0, l.size() - 1)].spot
		var at := Vector3(s[0], 0, s[1])
		var g := sim.seats[0].player.gear as Plovaky
		# příď do nejdelší volné hladiny
		var nej := Vector3.FORWARD
		var nd := 0.0
		for i in 24:
			var d := Vector3(sin(i * TAU / 24.0), 0, -cos(i * TAU / 24.0))
			var x := 0.0
			while x < 3000.0 and g.voda.over(at + d * x): x += 30.0
			if x > nd:
				nd = x
				nej = d
		g.polozit(at, nej)
		sim.checkpoint = {pos = at + Vector3(0, 300, 0), dir = nej}
		return
	var fs := sim.world.fields
	if fs.is_empty(): return
	if c.has("start_field"):
		var f := fs[clampi(int(c.start_field), 0, fs.size() - 1)]
		for q in sim.seats: q.player.gear.place(f, q.idx)
	elif c.has("approach"):
		var f := fs[clampi(int(c.get("field", 0)), 0, fs.size() - 1)]
		var d: float = c.approach
		var side: float = c.get("off", 0.0)
		var ad := f.dir.rotated(Vector3.UP, f.bend)
		var at := f.path(d) + f.right * side
		at.y = maxf(at.y + 40.0, sim.world.region.obstacle(at.x, at.z) + 120.0)
		for q in sim.seats:
			q.player.spawn(at + f.right * 60.0 * q.idx, ad, float(q.player.stats.vstall) * 2.0)
			q.player.throttle = 0.5
		sim.checkpoint = {pos = at, dir = ad}

## Letoun po přistání stojí
var landings: Array[Dictionary] = []
func on_landing(q: Seat, r: Dictionary) -> void:
	landings.append(r)
	q.add_score(int(r.points) * 20)
	var k := "pristani_" + str(r.field)
	Game.save.best[k] = maxi(int(Game.save.best.get(k, 0)), int(r.points))
	if ph.get("t", "") != "land" or failed != "": return
	var f := _land_field()
	if f and q.player.gear.field == f:
		landed = r
		_phase_done()

var landed := {}
func _land_field() -> Field:
	var fs := sim.world.fields
	return null if fs.is_empty() else fs[clampi(int(ph.get("field", 0)), 0, fs.size() - 1)]

func begin() -> void:
	for q in sim.seats: q.hud.count = -1
	if not rivals.is_empty() or cfg.get("time_attack", false): Sfx.play("countdown_go")
	sim.state = "play"
	_next()
	if cfg.get("start_clun", false) and sim.rybar: sim.rybar.nastup()

func skill() -> float:
	return clampf(float(cfg.get("skill", 0.5)) + [-0.2, 0.0, 0.25][Game.opt.difficulty], 0.05, 1.0)

func _next() -> void:
	pi += 1
	pt = 0.0
	progress = ""
	if pi >= phases.size():
		sim.finish(true)
		_voice_end(true)
		return
	ph = phases[pi]
	objective = ph.get("text", "")
	goal_text(objective)
	if ph.has("say"): Sfx.say(ph.say, true, 0 if ph.say == "boss" else -1)
	if ph.has("music"): Sfx.music(ph.music)
	match ph.t:
		"rings":
			sim.rings.active = true
			limit = ph.get("limit", 0.0)
			if not rivals.is_empty(): tell("Start")
		"kill":
			spawned.clear()
			queue = (ph.get("waves", [ph.get("spawn", [])]) as Array).duplicate(true)
			_wave()
		"tricks":
			trick_need = (ph.get("need", {}) as Dictionary).duplicate()
			limit = ph.get("limit", 0.0)
		"escort":
			spawned.clear()
			var r: Array[Vector3] = _pts(ph.route)
			escort = sim.spawn_capital("transport", r[0], (r[1] - r[0]).normalized(), 0, r)
			queue = (ph.waves as Array).duplicate(true)
		"boss":
			var r: Array[Vector3] = _pts(ph.route)
			boss = sim.spawn_capital(ph.get("who", "airship"), r[0], (r[1] - r[0]).normalized(), 1, r, skill())
			queue = (ph.get("waves", []) as Array).duplicate(true)
			need = boss.parts.size()
		"endless":
			wave = 0
			_endless()
		"tutorial":
			tut_i = 0
			_tut_show()

func _pts(a: Array) -> Array[Vector3]:
	var o: Array[Vector3] = []
	var reg := sim.world.region
	for p: Array in a: o.append(Vector3(p[0], reg.obstacle(p[0], p[1]) + float(p[2]) if p.size() < 4 else float(p[2]), p[1]))
	# hladká výška nad překážkami mezi body
	for i in o.size():
		var q := o[(i + 1) % o.size()]
		var m := 0.0
		for k in 20:
			var f := k / 20.0
			var x := lerpf(o[i].x, q.x, f)
			var z := lerpf(o[i].z, q.z, f)
			m = maxf(m, reg.obstacle(x, z) + 160.0 - lerpf(o[i].y, q.y, f))
		if m > 0.0 and i + 1 < o.size():
			o[i].y += m
			o[i + 1].y += m
	return o

func _wave() -> void:
	if queue.is_empty(): return
	var w: Array = queue.pop_front()
	wave += 1
	for g: Dictionary in w: spawn_group(g)

func spawn_group(g: Dictionary) -> void:
	var reg := sim.world.region
	var n: int = g.get("n", 1)
	for i in n:
		if g.type in ["flak", "sam", "radar", "balloon"]:
			var at: Array = g.at[i % g.at.size()]
			if g.type != "balloon": at = flat_spot(at)
			var p := Vector3(at[0], reg.surface(at[0], at[1]) + (float(at[2]) if at.size() > 2 else 0.0), at[1])
			var t := sim.spawn_target(g.type, p, skill())
			spawned.append(t)
		elif g.type == "bomber":
			var r: Array[Vector3] = _pts(g.route)
			var d := (r[1] - r[0]).normalized()
			var off := d.cross(Vector3.UP) * (i - (n - 1) * 0.5) * 75.0 - d * absf(i - (n - 1) * 0.5) * 60.0
			for k in r.size(): r[k] += off
			spawned.append(sim.spawn_capital("bomber", r[0], d, 1, r, skill()))
		else:
			var p: Vector3
			var pl := sim.player
			if g.has("at"): p = Vector3(g.at[0], reg.obstacle(g.at[0], g.at[1]) + float(g.at[2]), g.at[1])
			else:
				# před hráče nebo ze strany, vždy uvnitř oblasti a nad terénem
				var a := randf_range(-0.6, 0.6) + (PI if g.get("behind", false) else 0.0)
				var f := pl.fwd().rotated(Vector3.UP, a)
				f = Vector3(f.x, 0, f.z).normalized()
				p = pl.global_position + f * float(g.get("dist", 2200.0))
				if maxf(absf(p.x), absf(p.z)) > 10500.0: p = pl.global_position + (Vector3(-p.x, 0, -p.z)).normalized() * 2200.0
				p.y = maxf(maxf(reg.obstacle(p.x, p.z) + 350.0, pl.global_position.y + randf_range(-50, 250)), 0.0)
			p += Vector3((i - n * 0.5) * 60.0, i * 18.0, i * 40.0)
			var e := sim.spawn_plane(g.type, p, (pl.global_position - p).normalized() * Vector3(1, 0, 1), 1, skill() + float(g.get("skill", 0.0)), sim.seats[i % sim.seats.size()].player)
			if g.get("target", "") == "escort" and escort:
				(e.get_meta("pilot") as Pilot).target = escort if i % 2 == 0 else sim.player
			spawned.append(e)
	Sfx.say(g.get("say", "enemy_spotted" if not g.type in ["balloon", "bomber"] else ("bomber_sighted" if g.type == "bomber" else "")))

## Nejrovnější suché místo v okolí bodu
func flat_spot(at: Array) -> Array:
	var reg := sim.world.region
	var best := at
	var bv := -1e9
	for i in 160:
		var r := 26.0 * sqrt(float(i))
		var a := i * 2.39996
		var x: float = at[0] + cos(a) * r
		var z: float = at[1] + sin(a) * r
		if reg.is_water(x, z): continue
		var v := reg.normal(x, z).y - r / 2600.0
		for k in 4:
			var q := Vector2.from_angle(k * PI / 2.0) * 14.0
			if reg.is_water(x + q.x, z + q.y): v -= 0.3
			v = minf(v, reg.normal(x + q.x, z + q.y).y - r / 2600.0)
		if v > bv:
			bv = v
			best = [x, z]
	return best

func _alive() -> int:
	var n := 0
	for s in spawned: if is_instance_valid(s) and not s.dead: n += 1
	return n

func step(dt: float) -> void:
	pt += dt
	if _boss_t > 0.0:
		_boss_t -= dt
		if _boss_t <= 0.0 and failed == "":
			_phase_done()
			return
	if failed != "": return
	for q in sim.seats:
		if not _back.has(q): continue
		_back[q] -= dt
		if _back[q] > 0.0: continue
		_back.erase(q)
		_do_respawn(q)
	if _back.size() == sim.seats.size(): return
	match ph.get("t", ""):
		"rings":
			var r := sim.rings
			progress = "%d / %d" % [r.n_pass, r.data.size()]
			if rivals.size() > 0: _race(dt)
			if limit > 0.0 and pt > limit and not cfg.get("time_attack", false): _fail("Čas vypršel")
			if limit > 0.0 and limit - pt < 20.0 and limit - pt > 19.5: Sfx.say("time_low")
			if ph.has("max_miss") and r.n_miss > int(ph.max_miss): _fail("Příliš mnoho vynechaných kruhů")
			if ph.has("ambush") and r.next >= int(ph.ambush.ring):
				var am: Dictionary = ph.ambush
				ph = ph.duplicate()
				ph.erase("ambush")
				spawn_group(am)
		"kill":
			var a := _alive()
			if ph.has("guard"):
				for s in spawned:
					if is_instance_valid(s) and s is Capital and not s.dead and Vector2(s.global_position.x - ph.guard[0], s.global_position.z - ph.guard[1]).length() < 700.0: _fail(ph.guard[2])
			progress = "Zbývá: %d" % a
			if a == 0:
				if queue.is_empty(): _phase_done()
				elif pt > 0.5:
					_wave()
					pt = 0.0
		"tricks":
			if limit > 0.0:
				if pt > limit:
					if trick_need.is_empty() and sim.tricks.total >= int(ph.get("points", 0)): _phase_done()
					else: _fail("Čas vypršel")
				elif limit - pt < 20.0 and limit - pt > 19.5: Sfx.say("time_low")
			var parts: Array[String] = []
			for k: String in trick_need: parts.append("%s ×%d" % [Tricks.NAMES[k][0], trick_need[k]])
			if ph.has("points"): parts.append("%d / %d bodů" % [sim.tricks.total, ph.points])
			progress = "\n".join(parts)
			if trick_need.is_empty() and sim.tricks.total >= int(ph.get("points", 0)): _phase_done()
		"escort":
			if is_instance_valid(escort) and not escort.dead:
				var left := 0.0
				for i in range(escort.ri, escort.route.size()): left += (escort.route[i] - (escort.global_position if i == escort.ri else escort.route[i - 1])).length()
				if escort.ri == 0 and pt > 30.0: left = 0.0
				progress = "Stav letounu %d %%   Zbývá %.1f km" % [int(100.0 * escort.hp / escort.max_hp), left / 1000.0]
				if not queue.is_empty() and pt > float(queue[0][0].get("time", 0.0)): _wave()
				if escort.hp < escort.max_hp * 0.7: Sfx.say("escort_attack")
				if left <= 0.0 or (escort.ri == 0 and pt > 30.0):
					Sfx.say("escort_safe", true)
					for s in spawned: if is_instance_valid(s) and not s.dead and s is Aircraft: (s.get_meta("pilot") as Pilot).passive = true
					_phase_done()
		"boss":
			if boss:
				var al := 0
				for p in boss.parts: if not p.dead: al += 1
				progress = "Slabá místa: %d" % al if need > 0 else "Stav: %d %%" % int(100.0 * boss.hp / boss.max_hp)
				if not queue.is_empty() and pt > float(queue[0][0].get("time", 0.0)): _wave()
		"endless":
			progress = "Vlna %d   Zbývá: %d" % [wave, _alive()]
			if _alive() == 0 and pt > 3.0: _endless()
		"tutorial": _tutorial(dt)
		"takeoff":
			var g := sim.player.gear
			var up := sim.player.global_position.y - sim.world.region.surface(sim.player.global_position.x, sim.player.global_position.z)
			progress = "Rychlost pro vzlet %d km/h" % int(float(sim.player.stats.vstall) * 1.15 * 3.6) if g.field else "Výška %d / %d m" % [int(up), int(ph.get("up", 150))]
			if g.field == null and up >= float(ph.get("up", 150)): _phase_done()
		"land":
			var f := _land_field()
			var g := sim.player.gear
			progress = "Stání na dráze" if g.field else "%s   %.1f km" % [f.name, f.pos.distance_to(sim.player.global_position) / 1000.0]
		"free":
			_discover()
			var foes: int = cfg.get("foes", 0)
			if foes > 0 and pt > 12.0:
				spawned = spawned.filter(func(s: Variant) -> bool: return is_instance_valid(s) and not s.dead)
				if spawned.size() < foes * 2:
					pt = -20.0
					spawn_group({type = ["scout", "fighter", "drone"][randi() % 3], n = foes, dist = 2800.0})

var marks: Array[Dictionary] = []
func _discover() -> void:
	if marks.is_empty():
		marks = Landmarks.collect(sim.world.region)
		if marks.is_empty(): return
	var all: Dictionary = Game.save.get_or_add("found", {})
	var f: Dictionary = all.get_or_add(sim.world.region.id, {})
	var p := sim.player.global_position
	for m in marks:
		if f.has(m.name): continue
		var d: Vector3 = p - m.p
		if d.x * d.x + d.z * d.z < m.r * m.r and d.y < 700.0:
			f[m.name] = true
			tell("Objeveno: " + Landmarks.text(m), Style.ACC)
			Sfx.play("unlock", -4.0)
			sim.add_score(150)
	progress = "Objevená místa: %d / %d" % [f.size(), marks.size()]

func _endless() -> void:
	pt = 0.0
	wave += 1
	spawned.clear()
	if wave > 1:
		for q in sim.seats:
			if not q.player.dead: q.player.hp = minf(q.player.hp + q.player.max_hp * 0.3, q.player.max_hp)
			q.missiles_left = mini(q.missiles_left + 2, q.missiles_max)
			q.bombs_left = mini(q.bombs_left + 2, q.bombs_max)
			q.flares_left += 2
		sim.add_score(250 * wave)
	Sfx.say("wave_start", true)
	goal_text("Vlna %d" % wave)
	cfg.skill = clampf(0.2 + wave * 0.055, 0.2, 0.95)
	var budget := 2 + wave
	if wave % 5 == 0:
		var p := sim.player.global_position
		var c := Vector3(-p.x, 0, -p.z).normalized()
		spawn_group({type = "bomber", n = mini(1 + wave / 5, 3), route = [[p.x + c.x * 2500.0, p.z + c.z * 2500.0, 700], [p.x + c.x * 9000.0, p.z + c.z * 9000.0, 700], [p.x, p.z, 700]]})
		budget -= 3
	while budget > 0:
		var ty := "scout"
		var cost := 1
		var r := randf()
		if wave > 6 and r < 0.25: ty = "ace"; cost = 3
		elif wave > 2 and r < 0.6: ty = "fighter"; cost = 2
		elif wave > 3 and r < 0.8: ty = "drone"
		spawn_group({type = ty, n = 1, dist = randf_range(1900.0, 3000.0)})
		budget -= cost
		if _alive() > 9: break

func _phase_done() -> void:
	tell("Splněno")
	Sfx.play("checkpoint")
	sim.add_score(500)
	_next()

func _ring(i: int, gold: bool) -> void:
	streak += 1
	best_streak = maxi(best_streak, streak)
	sim.add_score((300 if gold else 100) * mini(1 + streak / 5, 5))
	Sfx.play("ring_gold" if gold else "ring_pass", 0.0, 1.0, 0 if gold else mini(streak - 1, 4))
	Game.rumble(0.25, 0.1, 0.12)
	sim.hud.ring_flash = 1.0
	sim.player.boost = minf(sim.player.boost + (0.45 if gold else 0.16), 1.0)
	if gold: sim.player.hp = minf(sim.player.hp + sim.player.max_hp * 0.08, sim.player.max_hp)
	if streak % 5 == 0: Sfx.play("combo_up", -3.0)
	if streak == 5 or streak == 12: Sfx.say("ring_streak")
	var d := sim.rings.data[i]
	sim.checkpoint = {pos = d.pos, dir = d.dir}
	splits.append(pt)
	if sim.ghost: sim.hud.split(sim.ghost.split_delta(i, pt))

func _ring_miss(_i: int) -> void:
	streak = 0
	tell("Kruh vynechán")
	Sfx.play("ring_miss")
	Sfx.say("ring_missed")
	splits.append(NAN) # mezičasy drží pořadí kruhů
	if cfg.get("time_attack", false): pt += 5.0
	for r in rivals: r.s += 110.0

func _race(dt: float) -> void:
	var ps := sim.rings.progress(sim.player.global_position)
	place = 1
	var end: float = sim.rings.data[-1].s
	for r in rivals:
		if r.fin < 0.0:
			r.step(dt, ps)
			if r.s >= end: r.fin = pt
		else: r.step(dt, r.s)
		if r.fin >= 0.0 or r.s > ps: place += 1
	progress = "Pořadí: %d. ze %d\nKruhy: %d / %d" % [place, rivals.size() + 1, sim.rings.n_pass, sim.rings.data.size()]
	if place == 1 and pt > 20.0: Sfx.say("race_lead")

func _rings_end() -> void:
	final_t = pt
	if rivals.size() > 0:
		cfg.place = place
		if place > 3:
			_fail("Cíl dosažen na posledním místě")
			return
		sim.add_score([0, 3000, 1800, 900][place])
	_phase_done()

func on_trick(n: String) -> void:
	for k: String in trick_need.keys():
		if Tricks.NAMES[k][0] == n:
			trick_need[k] -= 1
			if trick_need[k] <= 0: trick_need.erase(k)

func on_kill(t: Node3D) -> void:
	if t == boss: 
		_boss_t = 6.0 # dopad vraku; počítá se ve hře, takže ho pauza nezruší

func on_ally_down(t: Node3D) -> void:
	if t == escort: _fail("Doprovázený letoun byl sestřelen")

func on_player_down(q: Seat) -> void:
	var lives: int = cfg.get("lives", 2)
	if ph.get("t", "") in ["free", "tutorial"] or cfg.get("time_attack", false): lives = 9999
	var used := _back.size()
	for o in sim.seats: used += o.respawns
	if sim.seats.size() > 1: lives += 1 # ve dvou společná zásoba pokusů
	if used < lives:
		_back[q] = 2.6
		var who := "" if sim.seats.size() < 2 else q.player.label + ": "
		tell(who + ("Letoun ztracen. Zbývající pokusy: %d" % (lives - used - 1) if lives < 100 else "Letoun ztracen"))
	elif not _back.is_empty() or sim.seats.any(func(o: Seat) -> bool: return not o.player.dead): tell("Bez dalšího návratu do této mise", Style.RED, q.idx)
	else: _fail("Letoun zničen")
	streak = 0

func _do_respawn(s: Seat) -> void:
	var reg := sim.world.region
	var p: Vector3 = sim.checkpoint.pos
	var d: Vector3 = sim.checkpoint.dir
	if ph.get("t", "") == "land" and cfg.has("approach"):
		s.respawn(p, d)
		s.player.throttle = 0.5
		s.player.vel = d * float(s.player.stats.vstall) * 2.0
		return
	if ph.get("t", "") != "rings" or s.idx > 0:
		var q := s.player.global_position
		var c := Vector3(-q.x, 0, -q.z).normalized()
		p = q + c * 300.0
		d = c
		p.y = 0.0
		# nad okolní terén
		for k in 12: p.y = maxf(p.y, reg.obstacle(p.x + d.x * k * 200.0, p.z + d.z * k * 200.0) + 350.0)
	else:
		# volný prostor před letounem i po obnovení uprostřed trati
		var tp := p
		if sim.rings and sim.rings.next < sim.rings.data.size(): tp = sim.rings.data[sim.rings.next].pos
		var lift := 0.0
		var fw := (tp - p) if tp.distance_to(p) > 50.0 else d * 600.0
		var n := maxi(6, int(fw.length() / 60.0))
		for k in n:
			var q := p + fw * (float(k) / n)
			var h := reg.obstacle(q.x, q.z) + 45.0 - q.y
			lift = maxf(lift, h if k < 6 else h * 0.6)
		p.y += minf(lift, 400.0)
		d = (tp - p).normalized() if tp.distance_to(p) > 50.0 else d
	s.respawn(p, d)
	if cfg.get("time_attack", false): pt += 5.0

func _fail(why: String) -> void:
	if failed != "": return
	failed = why
	sim.finish(false, {reason = why})
	_voice_end(false)

func _voice_end(win: bool) -> void:
	Sfx.say("mission_done" if win else "mission_failed", true)
	Sfx.music("victory" if win else "defeat", 0.8)

func medal(r: Dictionary) -> int:
	if not r.win: return 0
	var m: Array = cfg.get("medals", [0, 4000, 8000])
	var v: float = r.score
	if cfg.get("medal_by", "") == "place": return clampi(4 - int(cfg.get("place", 4)), 1, 3)
	if cfg.get("medal_by", "score") == "time":
		v = r.time
		return 3 if v <= m[2] else (2 if v <= m[1] else 1)
	return 3 if v >= m[2] else (2 if v >= m[1] else 1)

# ---------- výcvik ----------
const TUT := [
	{say = "throttle", text = "Tah motoru se mění klávesou {throttle}.", c = "throttle"},
	{say = "pitch", text = "Podélný sklon řídí {stick}. Přitažení zvedá příď.", c = "pitch"},
	{say = "roll", text = "Pohyb páčkou do strany naklání letoun. Po náklonu a přitažení letoun zatáčí.", c = "roll"},
	{say = "rudder", text = "Směrovku ovládá {yaw}.", c = "yaw"},
	{say = "boost", text = "Posílení výkonu: {boost}.", c = "boost"},
	{say = "brake", text = "Vzdušné brzdy: {brake}.", c = "brake"},
	{say = "rings", text = "Trať tvoří kruhy. Oranžový kruh je další na řadě.", c = "rings"},
	{say = "guns", text = "Palba: {fire}. Kroužek před cílem ukazuje předsazení.", c = "guns"},
	{say = "missiles", text = "Raketa se odpaluje po zaměření cíle: {missile}. Další cíl: {target}.", c = "missile"},
	{say = "flares", text = "Světlice odvádějí rakety: {flare}.", c = "flare"},
	{say = "aerobatics", text = "Akrobacie přináší body. Stačí jeden výkrut nebo přemet.", c = "trick"},
	{say = "finish", text = "Výcvik je u konce.", c = "end"},
]
func _tut_show() -> void:
	var d: Dictionary = TUT[tut_i]
	tut_t = 0.0
	_tut_acc = 0.0
	var tx: String = d.text
	for k: String in ["throttle", "stick", "yaw", "boost", "brake", "fire", "missile", "target", "flare"]: tx = tx.replace("{%s}" % k, "[" + Game.glyph(k) + "]")
	objective = tx.replace("klávesou ", "")
	goal_text(objective, 99.0)
	Sfx.say("tut_" + str(d.say), true)
	match d.c:
		"rings":
			var p := sim.player
			var f := Vector3(p.fwd().x, 0, p.fwd().z).normalized()
			if maxf(absf(p.global_position.x + f.x * 5000.0), absf(p.global_position.z + f.z * 5000.0)) > 10500.0: f = Vector3(-p.global_position.x, 0, -p.global_position.z).normalized()
			var pts := []
			for i in 5:
				var q := p.global_position + f * (300.0 + i * 1000.0) + f.cross(Vector3.UP) * sin(i * 1.3) * 220.0
				pts.append([q.x, q.z, maxf(p.global_position.y - sim.world.region.obstacle(q.x, q.z), 160.0)])
			if sim.rings: sim.rings.queue_free()
			sim.rings = Rings.new()
			sim.add_child(sim.rings)
			sim.rings.setup(sim, pts, 5, {start = 800.0})
			sim.rings.passed.connect(_ring)
			sim.rings.missed.connect(_ring_miss)
			sim.rings.active = true
		"guns", "missile":
			spawned.clear()
			var p := sim.player
			for i in (4 if d.c == "guns" else 2):
				var q := p.global_position + p.fwd() * Vector3(1, 0, 1) * (1300.0 + i * 450.0) + Vector3(randf_range(-120, 120), randf_range(-20, 60), randf_range(-120, 120))
				q.y = maxf(q.y, sim.world.region.obstacle(q.x, q.z) + 120.0)
				spawned.append(sim.spawn_target("balloon", q))
			sim.missiles_left = maxi(sim.missiles_left, 4)

func _tutorial(dt: float) -> void:
	tut_t += dt
	var p := sim.player
	var ok := false
	match TUT[tut_i].c:
		"throttle":
			_tut_acc += absf(Input.get_axis("throttle_down", "throttle_up")) * dt + (dt if sim.bot else 0.0)
			ok = _tut_acc > 0.5
		"pitch":
			_tut_acc += absf(p.in_pitch) * dt
			ok = _tut_acc > 1.0
		"roll":
			_tut_acc += absf(p.in_roll) * dt
			ok = _tut_acc > 1.2
		"yaw":
			_tut_acc += absf(p.in_yaw) * dt
			ok = _tut_acc > 0.6
		"boost":
			_tut_acc += dt if p.in_boost else 0.0
			ok = _tut_acc > 1.0
		"brake":
			_tut_acc += dt if p.in_brake else 0.0
			ok = _tut_acc > 0.6
		"rings":
			progress = "%d / %d" % [sim.rings.n_pass, sim.rings.data.size()] if sim.rings else ""
			ok = sim.rings == null or sim.rings.next >= sim.rings.data.size()
		"guns", "missile":
			progress = "Zbývá: %d" % _alive()
			ok = _alive() == 0
			if tut_t > 45.0 and not ok:
				for s in spawned: if is_instance_valid(s) and not s.dead: s.gone = true; s.dead = true
				_tut_show()
		"flare":
			ok = sim.combat.flares.size() > 0
			sim.flares_left = maxi(sim.flares_left, 2)
		"trick": ok = sim.tricks.total > 0
		"end": ok = tut_t > 5.0
	if ok and tut_t > 3.0:
		progress = ""
		if tut_i == TUT.size() - 1:
			_next()
			return
		Sfx.play("checkpoint")
		tut_i += 1
		_tut_show()
