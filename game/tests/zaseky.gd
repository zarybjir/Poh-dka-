extends Node
## Zaseknutí za letu: odehraje misi s autopilotem bez kreslení, změří dobu každého snímku na procesoru a vypíše ty dlouhé i s tím, co se v nich stalo.
## Spouští se s oknem (xvfb-run), bez něj se krajina neaktualizuje. --mission=prvni --sekund=60 --mez=8
func _ready() -> void:
	var a: Dictionary = Game.args
	RenderingServer.render_loop_enabled = false
	Game.args["bot"] = "1"
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	for i in 6: await get_tree().process_frame
	# misi z parametru --mission spustí hra sama
	while app.sim == null or app.loading != null or app.sim.state != "play": await get_tree().process_frame
	RenderingServer.render_loop_enabled = false # načítání kreslení zase zapíná
	app.sim.set_process(false)
	var s: Sim = app.sim
	var mez := float(a.get("mez", "8"))
	var ms := PackedFloat32Array()
	var dlouhe := []
	var casti := {}
	var t_end := Time.get_ticks_msec() + int(float(a.get("sekund", "60")) * 1000.0)
	while is_instance_valid(s) and s.state == "play" and Time.get_ticks_msec() < t_end:
		var b := _stav(s)
		var t0 := Time.get_ticks_usec()
		var ch := _tik(s, 1.0 / 60.0) if a.has("rozpad") else []
		if ch.is_empty(): s.advance(1.0 / 60.0)
		var t1 := Time.get_ticks_usec()
		var cs := _render(s, 1.0 / 60.0) if a.has("rozpad") else []
		if cs.is_empty(): s.render(1.0 / 60.0)
		var t2 := Time.get_ticks_usec()
		var c := _stav(s)
		var m := (t2 - t0) * 0.001
		ms.append(m)
		if m > mez:
			var co := []
			for k: String in c: if c[k] != b[k]: co.append("%s %s>%s" % [k, b[k], c[k]])
			dlouhe.append([m, "%.1f s: %.1f ms (hra %.1f, obraz %.1f) %s" % [s.time, m, (t1 - t0) * 0.001, (t2 - t1) * 0.001, ", ".join(co + (ch + cs).filter(func(q: Array) -> bool: return q[1] > 2.0).map(func(q: Array) -> String: return "%s %.1f" % q))]])
		for q: Array in ch + cs:
			if not casti.has(q[0]): casti[q[0]] = PackedFloat32Array()
			casti[q[0]].append(q[1])
		if ms.size() % 30 == 0: await get_tree().process_frame
		OS.delay_msec(3)
	ms.sort()
	var n := ms.size()
	print("ZASEKY %s: snímků %d (%.0f s hry), polovina %.1f ms, setina %.1f, tisícina %.1f, nejvíc %.1f, delších než %.0f ms: %d" % [a.get("mission", "prvni"), n, n / 60.0, ms[n / 2], ms[int(n * 0.99)], ms[int(n * 0.999)], ms[-1], mez, dlouhe.size()])
	dlouhe.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
	for d: Array in dlouhe.slice(0, 14): print("  ", d[1])
	for k: String in casti:
		var q: PackedFloat32Array = casti[k]
		q.sort()
		print("    %-10s polovina %.2f ms, setina %.2f, nejvíc %.2f" % [k, q[q.size() / 2], q[int(q.size() * 0.99)], q[-1]])
	if a.has("odpal"): await _odpal(s)
	get_tree().quit()

## Jednotlivé kroky odpalu, několikrát za sebou (--odpal)
func _odpal(s: Sim) -> void:
	var nove: Array[Node3D] = []
	for i in 4:
		var p := s.player.global_position
		var t := [Time.get_ticks_usec()]
		var o := []
		var k := func(n: String) -> void:
			o.append("%s %.2f" % [n, (Time.get_ticks_usec() - t[0]) * 0.001])
			t[0] = Time.get_ticks_usec()
		var n: Node3D = s.fx.missile_node()
		k.call("model")
		s.combat.add_child(n)
		k.call("do scény")
		var tr := Trail.new()
		s.combat.add_child(tr)
		tr.setup(s.world, Color(0.93, 0.93, 0.95, 0.55), 0.2, 1.5, 2.6)
		k.call("stopa")
		Sfx.play3d("missile_launch", p)
		k.call("zvuk")
		s.player.fwd()
		s.seats[0].add_shake(0.25)
		s.seats[0]._buzz(0.5, 0.4, 0.25)
		k.call("otřes")
		s.combat.drop_flare(p, s.player.vel)
		k.call("světlice")
		s.fx.explosion(p, 1.0, false)
		k.call("výbuch")
		s.fx.ground_burst(p, 1.0)
		k.call("výbuch na zemi")
		var bo: Node3D = s.fx.bomb_node()
		s.combat.add_child(bo)
		k.call("puma")
		s.fx.plates(p, Vector3(0, 0, -90), 10)
		k.call("plechy")
		for e: String in ["scout", "fighter", "ace", "drone", "bomber"]:
			if e == "bomber":
				var ro: Array[Vector3] = [p, p + Vector3(5000, 0, 0)]
				nove.append(s.spawn_capital("bomber", p + Vector3(300, 500, 0), Vector3.RIGHT, 1, ro))
			else: nove.append(s.spawn_plane(e, p + Vector3(200, 400, 0), Vector3.RIGHT, 1, 0.3))
			k.call(e)
		print("  odpal %d: %s" % [i, ", ".join(o)])
		n.queue_free()
		bo.queue_free()
		for e: Node3D in nove: e.set("gone", true)
		nove.clear()
		for q in 260: s.advance(1.0 / 60.0) # předchozí rakety, plechy i vraky zmizí
		for j in 3: await get_tree().process_frame

## Totéž co Sim.advance a Sim._tick za letu, po částech
func _tik(s: Sim, h: float) -> Array:
	if s.state != "play": return []
	var o := []
	var t := [Time.get_ticks_usec()]
	var k := func(n: String) -> void:
		var u := Time.get_ticks_usec()
		o.append([n, (u - t[0]) * 0.001])
		t[0] = Time.get_ticks_usec()
	s.time += h
	for q in s.seats: q.control(h)
	k.call("řízení")
	var p0: Array[Vector3] = []
	for q in s.seats:
		p0.append(q.player.global_position)
		q.player.step(h)
	for q in s.seats: if q.wing: q.wing.step(h)
	k.call("letoun")
	for p in s.pilots: p.think(h)
	k.call("piloti")
	for e in s.enemies + s.allies: if not s.is_seat(e) and not e.gone and not e in s.rivals: e.step(h)
	k.call("ostatní")
	s.combat.step(h)
	k.call("boj")
	s.fx.step(h)
	k.call("výbuchy")
	for q in s.seats: q.tick(h, p0[q.idx])
	k.call("hráč")
	s.rec.started = true
	s.rec.on = true
	s.rec.step(h)
	k.call("záznam")
	s.mission.step(h)
	k.call("mise")
	return o

## Totéž co Sim.render a World.update, po částech a s časem každé z nich (--rozpad)
func _render(s: Sim, dt: float) -> Array:
	var o := []
	var t := [Time.get_ticks_usec()]
	var k := func(n: String) -> void:
		var u := Time.get_ticks_usec()
		o.append([n, (u - t[0]) * 0.001])
		t[0] = Time.get_ticks_usec()
	var w := s.world
	var c := s.cam.global_position
	for e in s.enemies + s.allies: if e is Aircraft and not e.gone: (e as Aircraft).visual(dt)
	k.call("letadla")
	s.combat.draw_tracers()
	k.call("střely")
	for q in s.seats: q.render(dt)
	k.call("kamera")
	w.region.rany.flush()
	k.call("krátery")
	var e := w.eyes[0]
	w._adapt(e, c, dt)
	k.call("oko")
	var fresh: bool = e.horizon != null and e.horizon.update(c, e.vel)
	if e.pos.is_finite(): e.vel = (c - e.pos) / dt
	e.pos = c
	k.call("obzor")
	if not w.region.city: e.cover.update_cam(c)
	k.call("porost")
	w.terrain.update_cam(c, false)
	k.call("terén")
	w.forest.update_cam(c)
	k.call("les")
	if w.steny: w.steny.update_cam(c, Vector3.INF)
	k.call("stěny")
	if fresh: w._zakryt = 0
	if w._zakryt < 4:
		w._zakryj(w._zakryt)
		k.call("zákryt %d" % w._zakryt)
		w._zakryt += 1
	w.props.step(dt)
	w.birds.step(c, dt)
	k.call("ptáci")
	for q in s.seats:
		q._near_ground(dt)
		Sfx.engine(q.player, dt, q)
	k.call("zvuk")
	return o

func _stav(s: Sim) -> Dictionary:
	return {nepratele = s.enemies.size(), spojenci = s.allies.size(), zasahy = s.world.region.rany.poradi.size(), uzly = s.get_child_count(), efekty = s.fx.get_child_count(), objekty = int(Performance.get_monitor(Performance.OBJECT_COUNT) / 200.0) * 200}
