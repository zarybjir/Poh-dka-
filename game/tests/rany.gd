extends Node3D
## Poškození krajiny a pumy. --headless zkouška, jinak snímky náletu do --out.
var ok := 0
var bad := 0

func t(n: String, v: bool, x: Variant = "") -> void:
	if v: ok += 1
	else: bad += 1
	print("  %s %s %s" % ["ok" if v else "CHYBA", n, x])

func _ready() -> void:
	var a: Dictionary = Game.args
	var w := World.new()
	add_child(w)
	var c := Missions.free_flight(a.get("region", "hallstatt"), "jasno", 38.0, 215.0, 0)
	c.plane = a.get("plane", "p4")
	c.start = [1956, -7900, 420, 0]
	c.winter = float(a.get("winter", "0"))
	RenderingServer.render_loop_enabled = false
	await w.build(c)
	RenderingServer.render_loop_enabled = true
	var s := Sim.new()
	add_child(s)
	s.setup(w, c)
	s.mission.begin()
	s.set_process(false)
	s.state = "play"
	var q := s.seats[0]
	var g := w.region
	var r := g.rany
	if DisplayServer.get_name() != "headless":
		await _shots(s, w)
		return
	var h := 1.0 / 60.0
	print("Pumy")
	t("letoun má pumy", q.bombs_left == 4, q.bombs_left)
	var tg := s.spawn_target("flak", Vector3(1956, g.ground(1956, -8988), -8988))
	# přímý let střemhlav na cíl: puma padá ve chvíli, kdy na něj ukáže zaměřovač
	q.player.spawn(Vector3(1956, g.ground(1956, -8988) + 500.0, -7950), Vector3(0, -0.30, -1).normalized(), 150.0)
	var guess := Vector3.INF
	for i in 60 * 20:
		q.player.vel = Vector3(0, -0.30, -1).normalized() * 150.0
		q.player.hp = q.player.max_hp
		s.advance(h)
		if guess == Vector3.INF and not q.bomb_at.is_empty() and (q.bomb_at[0] as Vector3).distance_to(tg.global_position) < 12.0:
			t("tlačítko raket shodí pumu", q.bomb_ok, "zaměřeno %s" % q.locked)
			guess = q.bomb_at[0]
			q.bomb()
			q.player.spawn(Vector3(1956, 2600, -7000), Vector3(0, 0, 1), 150.0)
		if guess != Vector3.INF and s.combat.missiles.is_empty(): break
	t("puma puštěna", q.bombs_left == 3, q.bombs_left)
	t("kráter vznikl", r.poradi.size() >= 1, r.poradi.size())
	if r.poradi.is_empty():
		_end()
		return
	var k: int = r.poradi[0]
	var d := Vector2(r.x[k] - guess.x, r.z[k] - guess.z).length()
	t("dopad odpovídá zaměřovači", d < 6.0, "odchylka %.1f m" % d)
	t("dělo zničeno", tg.dead, tg.hp)
	print("Tvar")
	r.clear()
	t("po vymazání je zem původní", g.ground(2460, 0) == g._zem_h(2460, 0))
	r.add(-2460, 8052, 10.0, 1.0, 1.0)
	var mid := g.ground(-2460, 8052) - g._zem_h(-2460, 8052)
	t("dno", mid < -2.5 and mid > -3.5, "%.2f m" % mid)
	var top := -9.0
	for i in 40: top = maxf(top, r.height(-2460 + 8.0 + i * 0.25, 8052))
	t("okraj", top > 0.4 and top < 1.2, "%.2f m" % top)
	t("dál beze změny", r.height(-2460 + 25.0, 8052) == 0.0)
	print("Kde kráter nevznikne")
	r.clear()
	var af: Dictionary = g.meta.airfield
	s.fx.rana(Vector3(af.x, 0, af.z), 10.0)
	t("letiště", not r.any)
	var v := Vector3.INF
	for i in 4000:
		v = Vector3(randf_range(-9000, 9000), 0, randf_range(-9000, 9000))
		if g.is_water(v.x, v.z): break
	s.fx.rana(v, 10.0)
	t("voda", not r.any)
	print("Přehrávání")
	r.add(0, 0, 10, 1, 0, 5.0)
	r.add(300, 0, 10, 1, 0, 9.0)
	r.until(6.0)
	t("v čase 6 s je jen první", r.height(0, 0) < -2.0 and r.height(300, 0) == 0.0)
	r.until(1.0)
	t("v čase 1 s není žádný", not r.any)
	r.until(INF)
	t("na konci jsou oba", r.height(0, 0) < -2.0 and r.height(300, 0) < -2.0)
	print("Přeplnění")
	r.clear()
	for i in 600: r.add(randf_range(-9000, 9000), randf_range(-9000, 9000), randf_range(4, 12), 1.0, i, i)
	t("nejvýš 255", r.poradi.size() == 255, r.poradi.size())
	r.clear()
	for i in 200: r.add(randf_range(-60, 60), randf_range(-60, 60), 5.0, 1.0, i, i)
	var worst := 0.0
	var full := 0
	for i in 4000: worst = minf(worst, r.height(randf_range(-80, 80), randf_range(-80, 80)))
	for i in r.poradi: full += r.ziv[i]
	t("koberec na jednom místě", worst >= -7.0 and full == r.poradi.size(), "%d kráterů, nejhlouběji %.1f m" % [full, worst])
	var used := {}
	for b in r.grid: if b: used[b - 1] = true
	t("mřížka nemá zbytky", used.size() == r.poradi.size(), used.size())
	var t0 := Time.get_ticks_usec()
	for i in 20000: g.ground(i % 200 - 100.0, 30.0)
	var t1 := Time.get_ticks_usec()
	r.clear()
	for i in 20000: g.ground(i % 200 - 100.0, 30.0)
	print("  výška země: %.2f µs s krátery, %.2f µs bez" % [(t1 - t0) / 20000.0, (Time.get_ticks_usec() - t1) / 20000.0])
	_end()

func _end() -> void:
	print("VÝSLEDEK: %d v pořádku, %d chyb" % [ok, bad])
	get_tree().quit(1 if bad else 0)

func _shots(s: Sim, w: World) -> void:
	var q := s.seats[0]
	var g := w.region
	var out: String = Game.args.get("out", "/tmp")
	var fw := Vector3(0, -0.28, -1).normalized()
	q.player.spawn(Vector3(1956, g.ground(1956, -8988) + 330.0, -8300), fw, 130.0)
	var left := 3
	for i in 60 * 9:
		if i < 110: q.player.vel = fw * 130.0
		s.advance(1.0 / 60.0)
		if left > 0 and i > 20 and i % 16 == 0:
			q.missile_cd = 0.0
			q.bomb()
			left -= 1
		var sh := {18: "a", 60: "b", 330: "c"}
		RenderingServer.render_loop_enabled = sh.has(i)
		s.render(1.0 / 60.0)
		if sh.has(i):
			for k in 3:
				s.render(0.0)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, sh[i]])
		else: await get_tree().process_frame
		if i > 330: break
	print("HOTOVO krátery ", g.rany.poradi.size())
	get_tree().quit()
