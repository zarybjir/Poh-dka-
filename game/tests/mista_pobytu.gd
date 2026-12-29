extends Node
## Vybere místa jeskyní a tajemství tak, aby k nim šlo dojít pěšky od místa, kde se dá vystoupit z člunu.
## usage: --region=hallstatt; výsledek zapíše do --vystup=…/<oblast>.json, spojí je tools/pobyt/mista.py
const B := 4.0
var c: Chodec
var g: Region
var r: Rybar
var _h := {}
func vys(q: Vector2i) -> float:
	if not _h.has(q): _h[q] = c.teren(q.x * B, q.y * B)
	return _h[q]
func suche(q: Vector2i) -> bool: return not g.is_water(q.x * B, q.y * B)

func _ready() -> void:
	var a := Game.args
	Game.save.plane = "p9"
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	var rid: String = a.get("region", "hallstatt")
	app.start(Missions.free_flight(rid, "polojasno", 35.0, 200.0, 0))
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	app.sim.set_process(false)
	r = app.sim.rybar
	c = r.chodec
	g = app.world.region
	var rng := RandomNumberGenerator.new()
	rng.seed = rid.hash()
	var jesk := []
	var taj := []
	var vody := Dno.seznam(rid)
	for vi in vody.size():
		var v: Dictionary = vody[vi]
		var s := Vector2(v.spot[0], v.spot[1])
		# místa k přistání v okolí
		var pr: Array[Vector3] = []
		for i in 260:
			var u := Vector2.from_angle(rng.randf() * TAU)
			var p := s
			var d := 0.0
			for k in 60:
				var sh := r.clun.voda.shore(p.x, p.y)
				if sh < 3.5: break
				d += maxf(sh - 2.5, 1.5)
				if d > 1600.0: break
				p = s + u * d
			if d > 1600.0 or r.clun.voda.shore(p.x, p.y) > 6.0: continue
			r.clun.poloz(Vector3(p.x, 0, p.y), 0.0)
			var q := r._vystup_od(r.clun.global_position)
			if q.is_finite(): pr.append(q)
		if pr.is_empty():
			print("%s: nejde vystoupit" % v.name)
			continue
		# dosažitelné okolí
		var kde := {}
		var fr: Array[Vector2i] = []
		for q in pr:
			var k := Vector2i(roundi(q.x / B), roundi(q.z / B))
			for o: Vector2i in [k, k + Vector2i(1, 0), k + Vector2i(0, 1), k - Vector2i(1, 0), k - Vector2i(0, 1)]:
				if suche(o) and not kde.has(o) and absf(vys(o) - q.y) < 3.0:
					kde[o] = 0.0
					fr.append(o)
		var i := 0
		while i < fr.size() and kde.size() < 26000:
			var q := fr[i]
			i += 1
			if kde[q] > 620.0: continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := q + o
				if kde.has(n) or absf(n.x * B) > 11200.0 or absf(n.y * B) > 11200.0 or not suche(n): continue
				if absf(vys(n) - vys(q)) > B * 0.80: continue
				kde[n] = float(kde[q]) + B
				fr.append(n)
		# vchod: rovné místo pod stěnou
		var best := {}
		var bs := -1e9
		for q in fr:
			var l: float = kde[q]
			if l < 60.0 or l > 560.0: continue
			var gr := Vector2(vys(q + Vector2i(2, 0)) - vys(q - Vector2i(2, 0)), vys(q + Vector2i(0, 2)) - vys(q - Vector2i(0, 2)))
			if gr.length() < 5.0: continue
			var P := Vector2(q) * B
			for k in 16:
				var u := Vector2.from_angle(TAU * k / 16.0)
				if u.dot(gr.normalized()) < 0.85: continue
				var h0 := c.teren(P.x, P.y)
				var h := func(d: float, b := 0.0) -> float: return c.teren(P.x + u.x * d - u.y * b, P.y + u.y * d + u.x * b) - h0
				var pred := maxf(absf(h.call(-2.0)), absf(h.call(-4.0)) * 0.6)
				var bok := maxf(absf(h.call(0.0, 2.0)), absf(h.call(0.0, -2.0)))
				var za: float = minf(h.call(6.0), minf(h.call(5.5, 2.0), h.call(5.5, -2.0)))
				if za < 4.2 or h.call(9.0) < 6.5 or pred > 1.3 or bok > 1.0: continue
				if not c.kmen(P.x, P.y, 2.2).is_empty() or not c.kmen(P.x - u.x * 3.0, P.y - u.y * 3.0, 1.2).is_empty(): continue
				if app.world.buildings and app.world.buildings.hit_test(Vector3(P.x, h0 + 1.0, P.y)): continue
				var sc: float = minf(za, 8.0) * 1.0 - pred * 2.0 - bok * 2.0 - absf(l - 190.0) / 90.0 - 2.0 * g.mask(P.x, P.y).r
				if sc > bs:
					bs = sc
					best = {x = snappedf(P.x, 0.01), z = snappedf(P.y, 0.01), kam = snappedf(atan2(u.x, -u.y), 0.001), cesta = int(l), voda = v.name, sc = snappedf(sc, 0.01)}
		if not best.is_empty(): jesk.append(best)
		print("%s: přístavišť %d, dosažitelných polí %d, vchod %s" % [v.name, pr.size(), kde.size(), best])
		# tajemství: rozprostřená rovnější místa
		var body := []
		for k in 4000:
			if body.size() >= 14 or fr.size() < 60: break
			var q: Vector2i = fr[rng.randi() % fr.size()]
			var P := Vector2(q) * B + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
			var ok := true
			for o: Dictionary in body: if Vector2(o.x, o.z).distance_to(P) < 70.0: ok = false
			if not ok or kde[q] < 25.0: continue
			var h0 := c.teren(P.x, P.y)
			var s0 := 0.0
			for o: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]: s0 = maxf(s0, absf(c.teren(P.x + o.x, P.y + o.y) - h0) / 3.0)
			if s0 > 0.32 or not c.kmen(P.x, P.y, 2.5).is_empty(): continue
			if app.world.buildings and app.world.buildings.hit_test(Vector3(P.x, h0 + 1.0, P.y)): continue
			body.append({x = snappedf(P.x, 0.01), z = snappedf(P.y, 0.01), cesta = int(kde[q]), les = snappedf(g.mask(P.x, P.y).r, 0.01), sklon = snappedf(s0, 0.01), voda = vi})
		# lahve se vzkazem leží přímo u vody
		for k in 2:
			var q := pr[rng.randi() % pr.size()]
			body.append({x = snappedf(q.x, 0.01), z = snappedf(q.z, 0.01), cesta = 0, les = 0.0, sklon = 0.0, voda = vi, breh = true})
		taj.append_array(body)
	var f := FileAccess.open(str(a.vystup) + "/" + rid + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({jeskyne = jesk, mista = taj}))
	f.close()
	print("jeskyní %d, míst %d" % [jesk.size(), taj.size()])
	get_tree().quit()
