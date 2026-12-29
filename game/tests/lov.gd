extends Node
## Zvěř a lov bez grafiky: smysly jelena, šíp, porcování, vlci a oheň, medvěd, pohyb mimo vodu a stromy. --region= --x= --z=
var chyb := 0
var r: Rybar
var t: Tabor
var c: Chodec
var v: Zver
var P := Vector2.ZERO
var _us := 0
var _n := 0
func ov(ok: bool, co: String) -> void:
	print("  ", "ok   " if ok else "CHYBA ", co)
	if not ok: chyb += 1

func krok(n: int, vst := {}) -> void:
	for i in n:
		r._in = {x = 0.0, y = 0.0, rt = 0.0, lt = 0.0}
		r._in.merge(vst, true)
		var a := Time.get_ticks_usec()
		r.step(1.0 / 60.0)
		_us += Time.get_ticks_usec() - a
		_n += 1
		for z in v.L:
			if r.w.region.is_water(z.p.x, z.p.z): _voda += 1
			if not c.kmen(z.p.x, z.p.z, 0.0).is_empty(): _kmen += 1
var _voda := 0
var _kmen := 0

func postav(at: Vector2, kam := 0.0) -> void:
	c.postav(Vector3(at.x, 0, at.y), kam)
	r.yaw = kam
	r.sklon = 0.0

func ocista() -> void:
	v.konec()
	v.cas = {jelen = 1e9, vlk = 1e9, medved = 1e9}
	Pobyt.st().zdravi = 100.0
	for k: String in ["sytost", "voda", "teplo", "sila"]: Pobyt.st()[k] = 90.0
	c.drep = false
	c.bezi = false
	c.unava = 0.0
	postav(P)

## Volné místo ve vzdálenosti d od hráče v daném směru, nejblíž možnému
func misto(d: float, u := 0.0) -> Vector2:
	for k in 40:
		var q := P + Vector2.from_angle(u + (k + 1) / 2 * 0.15 * (1 if k % 2 else -1)) * d
		if v._volno(q, q, 0.5): return q
	return Vector2.INF

func _ready() -> void:
	var a := Game.args
	Game.save.plane = "p9"
	Game.save.erase("pobyt")
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	app.start(Missions.free_flight(a.get("region", "hallstatt"), "polojasno", 35.0, 200.0, 0))
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	app.sim.set_process(false)
	r = app.sim.rybar
	t = r.tabor
	c = r.chodec
	v = r.zver
	P = Vector2(float(a.get("x", "3490")), float(a.get("z", "-2800")))
	r._do_clunu(app.sim.player.global_position, 0.0)
	postav(P)
	r._stav("breh")
	t.zapni(true)
	# --- stádo přijde samo
	v.cas.jelen = 0.0
	krok(3)
	ov(v.zivi("jelen").size() == 1, "stádo se objevilo: %d jelen, %d laní, %d m" % [v.zivi("jelen").size(), v.zivi("lan").size(), int(v.L[0].p.distance_to(c.p)) if not v.L.is_empty() else -1])
	krok(60 * 20)
	ov(not v.L.is_empty(), "stádo se 20 s pase, stavy %s" % str(v.L.map(func(z: Dictionary) -> String: return z.stav)))
	# --- smysly: podřep proti větru, běh, po větru
	var od := (-v.vitr()).angle() # zvíře stojí proti větru, pach jde od něj k hráči
	var cas := {}
	for q: Array in [["podřep proti větru", od, true, 0.0], ["klid po větru", od + PI, false, 0.0], ["běh", od, false, 1.0]]:
		ocista()
		var z := v.pridej("lan", misto(34.0, q[1]))
		z.yaw = PI * 0.5 + atan2(c.p.x - z.p.x, c.p.z - z.p.z)
		c.drep = q[2]
		var k := 0
		while z.stav != "utek" and k < 60 * 40:
			if q[3] > 0.0:
				c.bezi = true
				c.unava = 0.0
				if k % 60 == 0: postav(P)
				c.bezi = true
			krok(1, {y = -q[3]})
			k += 1
		cas[q[0]] = k / 60.0
		if q[0] == "klid po větru" and v.vitr().dot(Vector2(z.p.x - P.x, z.p.z - P.y).normalized()) < 0.9: cas[q[0]] = 0.0 # po větru tu není volné místo
		print("  %s: směr větru ke zvěři %.2f, vzdálenost %d m" % [q[0], v.vitr().dot(Vector2(z.p.x - P.x, z.p.z - P.y).normalized()), int(z.p.distance_to(c.p))])
	print("  útěk za: ", cas)
	ov(cas["podřep proti větru"] > 25.0, "v podřepu proti větru se dá zblízka vydržet")
	ov(cas["běh"] < 6.0, "běh zvěř vyplaší")
	ov(cas["klid po větru"] < cas["podřep proti větru"], "po větru zvěř hráče ucítí")
	# --- lov lukem
	ocista()
	for k: String in ["luk", "nuz", "sekera"]: if not Pobyt.nastroj(k): Pobyt.st().nastroje.append(k)
	Pobyt.pridej("sip", 12)
	t._vyber("luk")
	var tref := 0
	var z := {}
	for pok in 6:
		z = v.pridej("lan", misto(20.0, od + pok * 0.9))
		z.t = 99.0
		z.yaw = PI * 0.5 + atan2(c.p.x - z.p.x, c.p.z - z.p.z)
		var o: Array = v._osa(z)
		var m: Vector3 = o[0].lerp(o[1], 0.12)
		var ock := c.p + Vector3(0, c.oci, 0)
		var d := m - ock
		r.yaw = atan2(d.x, -d.z)
		r.sklon = atan2(d.y, Vector2(d.x, d.z).length())
		r.seat.cam.global_transform = Transform3D(Basis(Vector3.UP, -r.yaw) * Basis(Vector3.RIGHT, r.sklon), ock)
		c.yaw = r.yaw
		for i in 60: t.ovladej(1.0 / 60.0, {rt = 1.0, lt = 0.0, xb = false, lb = false, rb = false, up = false, a = false, b = false, rt_ = i == 0})
		t.ovladej(1.0 / 60.0, {rt = 0.0, lt = 0.0, xb = false, lb = false, rb = false, up = false, a = false, b = false, rt_ = false})
		for i in 60 * 6:
			v.krok(1.0 / 60.0)
			t._krok_sipu(1.0 / 60.0)
			if z.stav == "mrtvy": break
		if z.stav == "mrtvy": tref += 1
	ov(tref >= 4, "luk na 20 m složil %d z 6" % tref)
	var mrt := v.L.filter(func(q: Dictionary) -> bool: return q.stav == "mrtvy")
	if not mrt.is_empty():
		z = mrt[0]
		postav(Vector2(z.p.x, z.p.z) + Vector2(0, 1.2), 0.0)
		krok(90)
		t._zamer()
		ov(t.cil.get("t", "") == "zver", "nabízí se porcování: %s" % t.cil.get("text", "nic"))
		var pred := Pobyt.mam("maso")
		t.akce()
		await get_tree().create_timer(2.2, false).timeout
		ov(Pobyt.mam("maso") > pred and Pobyt.mam("kuze") > 0, "maso %d, kůže %d" % [Pobyt.mam("maso"), Pobyt.mam("kuze")])
	# --- vlci bez ohně
	ocista()
	t._vyber("")
	for i in 3: v.pridej("vlk", misto(45.0, od + i * 0.2), "krouzi")
	v.smecka = 0.0
	v.utok_t = 6.0
	var s := 0
	while float(Pobyt.st().zdravi) > 60.0 and s < 60 * 90:
		krok(1)
		s += 1
	ov(float(Pobyt.st().zdravi) <= 60.0, "vlci bez ohně útočí: zdraví %d po %d s" % [int(Pobyt.st().zdravi), s / 60])
	# --- vlci a pochodeň
	ocista()
	Pobyt.pridej("pochoden", 1)
	t._vyber("pochoden")
	t._pochoden = 300.0
	t.ruka = "pochoden"
	for i in 3: v.pridej("vlk", misto(45.0, od + i * 0.2), "krouzi")
	v.smecka = 0.0
	v.utok_t = 6.0
	krok(60 * 75)
	ov(float(Pobyt.st().zdravi) > 97.0, "pochodeň vlky udrží: zdraví %d" % int(Pobyt.st().zdravi))
	ov(v.L.filter(func(q: Dictionary) -> bool: return q.stav != "pryc").is_empty(), "smečka to vzdala, zbývá %d" % v.L.size())
	# --- vlk a sekera
	ocista()
	t.ruka = "sekera"
	z = v.pridej("vlk", misto(1.5, 0.3), "krouzi")
	r.yaw = atan2(z.p.x - c.p.x, -(z.p.z - c.p.z))
	r.seat.cam.global_position = c.p + Vector3(0, 1.6, 0)
	var ran := 0
	while z.stav != "mrtvy" and ran < 5:
		t._sekni()
		ran += 1
	ov(z.stav == "mrtvy", "sekera vlka složila na %d rány" % ran)
	# --- medvěd: varuje, po ústupu odejde
	for ut: bool in [true, false]:
		ocista()
		t._vyber("")
		z = v.pridej("medved", misto(15.0, od))
		z.pozor = 0.6
		s = 0
		while z.stav != "varuje" and s < 600:
			krok(1)
			s += 1
		ov(z.stav == "varuje", "medvěd varuje po %.1f s" % (s / 60.0))
		r.yaw = atan2(z.p.x - c.p.x, -(z.p.z - c.p.z))
		var utocil := false
		for i in 60 * 14:
			if ut: krok(1, {y = 1.0})
			else:
				c.bezi = true
				krok(1, {y = -1.0 if i > 20 else 0.0})
			if z.stav == "utok": utocil = true
		if ut: ov(not utocil and float(Pobyt.st().zdravi) > 97.0, "po pomalém ústupu odejde (%s)" % z.stav)
		else: ov(utocil and float(Pobyt.st().zdravi) < 97.0, "běh vyvolá útok, zdraví %d" % int(Pobyt.st().zdravi))
	ov(_voda == 0, "zvěř nevstoupila do vody (%d)" % _voda)
	ov(_kmen == 0, "zvěř nestála ve stromě (%d)" % _kmen)
	print("krok výpočtu %d µs" % (_us / maxi(_n, 1)))
	print("chyb ", chyb)
	get_tree().quit()
