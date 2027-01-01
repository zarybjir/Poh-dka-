class_name Koulovacka
extends Hricka
## Koulovačka: sněhuláci vykukují zpoza závějí a házejí. Přes hromádku sněhu se přeběhne pro koule, mávnutí štětcem je hází (samo míří na nejbližšího, kdo vykukuje).
## snehulaci [[x,z],...], hromady [[x,z],...], prava = který má pravou (teplou) korunu. Komu spadne, tomu ji děti vezmou.
const DOLU := -1.75
var sn := []               # {r, k, x: Vector3, y, st, t, hp, venku}
var koule := []            # {n, v, od}
var _ma := {}              # hráč -> kolik má koulí
var _ko := {}              # hráč -> uzel s koulemi nad hlavou
var _mav := {}
var _hr := []
var prava := 0
var padla: Callable
var _bezi := false
func setup() -> void:
	enabled = false; prava = int(p.get("prava", randi() % p.snehulaci.size())); var sm := _sm(.0)
	for i in p.snehulaci.size():
		var q: Array = p.snehulaci[i]; var x := Vector3(q[0] - global_position.x, 0, q[1] - global_position.z); var r := Rig.new("snehulak"); add_child(r); r.scale = Vector3.ONE * 1.55; r.rotation.y = -.785; r.position = x + Vector3.UP * DOLU; for u in r.m.find_children("v_hrnec", "", true, false): u.visible = false
		var k := Mats.model("koruna", true); r.n.hlava.add_child(k); k.position = Vector3(0, .36, 0); k.scale = Vector3.ONE * .72; if i != prava: Mats.tint(k, Color("bfe0ff"))
		else: Mats.glow(k, .35); var c := CPUParticles3D.new(); var qm := QuadMesh.new(); qm.size = Vector2.ONE * .5; qm.material = Fx.pmat("para"); c.mesh = qm; c.amount = 8; c.lifetime = 1.4; c.direction = Vector3.UP; c.spread = 16; c.initial_velocity_min = .5; c.initial_velocity_max = .9; c.gravity = Vector3.ZERO; k.add_child(c)
		for j in 3: var z := Mats.model("zaveje"); add_child(z); z.position = x + Kamera.DIR * .75 + Kamera.right() * (j - 1) * .62; z.rotation.y = -.785; z.scale = Vector3(1.25, 3.4 if j == 1 else 2.8, 1.2)
		var b := solid(Vector3(1.7, .8, .6), x + Kamera.DIR * .75 + Vector3.UP * .4); b.get_child(0).rotation.y = -.785
		sn.append({"r": r, "k": k, "x": x, "y": DOLU, "st": "dole", "t": 1.0 + i * .9, "hp": int(Hra.diff(1, 2, 2)), "hod": false, "von": false})
	for q in p.hromady:
		var n := Node3D.new(); add_child(n); n.position = Vector3(q[0] - global_position.x, 0, q[1] - global_position.z); _hr.append(n)
		for w in [[0, .16, 0, .34], [.36, .12, .1, .26], [-.32, .12, .14, .27], [.06, .42, .04, .26], [.05, .12, -.34, .25]]: var o := MeshInstance3D.new(); o.mesh = sm; o.scale = Vector3.ONE * w[3]; o.position = Vector3(w[0], w[1], w[2]); o.material_override = Mats.get_mat("snih", true); n.add_child(o)
func _sm(_r: float) -> SphereMesh: var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 14; s.rings = 8; return s
var _mk: SphereMesh
func _p(q: Dictionary) -> Hrac: return q.od as Hrac if q.od is Object else null
func _kulka(q: Vector3, v: Vector3, od: Variant) -> void:
	if _mk == null: _mk = _sm(0)
	var o := MeshInstance3D.new(); o.mesh = _mk; o.scale = Vector3.ONE * .2; o.material_override = Mats.get_mat("snih", true); L.add_child(o); o.global_position = q; koule.append({"n": o, "v": v, "od": od, "t": 0.0})
func _balist(a: Vector3, b: Vector3, dur: float) -> Vector3: return (b - a) / dur + Vector3.UP * 7.0 * dur
func _hlava(i: int) -> Vector3: return global_position + sn[i].x + Vector3.UP * (sn[i].y + 1.35)
func _hod(h: Hrac) -> void:
	_ma[h] -= 1; var a := h.global_position + Vector3.UP * .9; var nej := -1; var bd := 1e9
	for i in sn.size():
		if sn[i].von or sn[i].y < -.7: continue
		var d := _hlava(i) - a; d.y = 0; var l := d.length() * (1.0 if d.normalized().dot(h.dir) > .55 else 2.6); if l < 13.0 and l < bd: bd = l; nej = i
	var c := _hlava(nej) if nej >= 0 else a + h.dir * 6.5 - Vector3.UP * .6; Zvuk.play("hod", 1.2); _kulka(a, _balist(a, c, clampf(a.distance_to(c) / 13.0, .18, .6)), h); _ukaz(h)
func _ukaz(h: Hrac) -> void:
	if not _ko.has(h): var n := Node3D.new(); h.add_child(n); n.position.y = 1.75; _ko[h] = n; for i in 3: var o := MeshInstance3D.new(); o.mesh = _sm(0); o.scale = Vector3.ONE * .13; o.material_override = Mats.get_mat("snih", true); o.position = Kamera.right() * (i - 1) * .32; n.add_child(o)
	for i in 3: _ko[h].get_child(i).visible = i < int(_ma.get(h, 0))
func tick(dt: float) -> void:
	_leti(dt); for e in sn:
		var cil: float = 0.0 if e.st == "venku" and not e.von else DOLU; e.y = lerpf(e.y, cil, 1.0 - exp(-dt * 7.0)); e.r.position = e.x + Vector3.UP * e.y
	if hotovo: return
	var hr := hraji(); var h_ := on() and not L.talking
	if hr.is_empty() or not h_: return
	if not uvod("kou_0"): return
	for h in hr:
		if int(_ma.get(h, 0)) < 3 and _hr.any(func(n): return Vector2(n.global_position.x - h.global_position.x, n.global_position.z - h.global_position.z).length() < .85): _ma[h] = 3; _ukaz(h); Zvuk.play("zvednuti", 1.2); h.rig.squash(.15)
		var s: bool = h._swing > 0; if s and not _mav.get(h, false) and int(_ma.get(h, 0)) > 0: _hod(h)
		_mav[h] = s
	for i in sn.size():
		var e: Dictionary = sn[i]; if e.von: continue
		e.t -= dt
		if e.st == "dole":
			if e.t <= 0.0: e.st = "venku"; e.t = float(Hra.diff(3.0, 2.2, 1.7)); e.hod = false; Zvuk.play("skok_houba", 1.2, -8, _hlava(i))
		else:
			var c: Hrac = hr[i % hr.size()]; var d: Vector3 = c.global_position - global_position - e.x; e.r.rotation.y = lerp_angle(e.r.rotation.y, atan2(d.x, d.z), .12)
			if not e.hod and e.t < float(Hra.diff(1.6, 1.3, 1.1)): e.hod = true; e.r.play("hod", .35); if c.um >= 0: var a := _hlava(i); var g := c.global_position + Vector3.UP * .4 + Vector3(c.velocity.x, 0, c.velocity.z) * (.35 if c.um >= 2 else 0.0); Zvuk.play("hod", .9); _kulka(a, _balist(a, g, float(Hra.diff(1.05, .85, .7))), e)
			if e.t <= 0.0: e.st = "dole"; e.t = randf_range(.8, 1.8) * float(Hra.diff(.7, 1.0, 1.1))
func _leti(dt: float) -> void:
	for q in koule.duplicate():
		q.t += dt; q.v.y -= 14.0 * dt; q.n.global_position += q.v * dt; var g: Vector3 = q.n.global_position; var pryc: bool = q.t > 3.0 or g.y < L.base_y(g.x, g.z)
		if _p(q): for i in sn.size(): if not pryc and not sn[i].von and sn[i].y > -.8 and g.distance_to(_hlava(i) - Vector3.UP * .25) < .75: _zasah(i); pryc = true
		for h in L.hraci:
			if pryc or h == _p(q) or h.dead or g.distance_to(h.global_position + Vector3.UP * .5) > .55: continue
			pryc = true; h.rig.squash(-.35); h.rig.play("au", .35); L.burst(h.global_position + Vector3.UP * .9, Color.WHITE, 14, "snih"); if not _p(q): h.velocity += Vector3(q.v.x, 0, q.v.z).limit_length(1.0) * 3.5; h._busy = maxf(h._busy, .2); if h.um >= 2 and h.inv <= 0.0 and not h.frozen and not hotovo: h.inv = 1.4; h.ztrata(2)
		if pryc: L.burst(g, Color.WHITE, 8, "snih"); Zvuk.play("dopad", 1.5, -4, g); q.n.queue_free(); koule.erase(q)
func _zasah(i: int) -> void:
	var e: Dictionary = sn[i]; e.hp -= 1; e.r.play("au", .4); e.r.squash(-.4); Zvuk.play("spravne", 1.2); L.burst(_hlava(i), Color.WHITE, 18, "snih"); if e.hp > 0: e.t = minf(e.t, .5); return
	e.von = true; var k: Node3D = e.k; var a := k.global_position; k.reparent(L); var g := L.floor_pos(global_position + e.x + Kamera.DIR * 2.2); var tw := create_tween(); tw.tween_method(func(f: float): k.global_position = a.lerp(g, f) + Vector3.UP * sin(f * PI) * 1.8; k.rotation.y = f * 9.0, 0.0, 1.0, .7); await tw.finished
	if i != prava: L.burst(g + Vector3.UP * .3, Color(.75, .9, 1), 18, "hvezda"); Zvuk.play("prasknuti", 1.2); k.queue_free(); zvolej("kou_led"); return
	k.queue_free(); for q in sn: q.von = true
	for h in _ko: _ma[h] = 0; _ukaz(h)
	padla.call(g); vyhra(g)
func vodit() -> Dictionary:
	if not L.hraci.any(func(h): return int(_ma.get(h, 0)) > 0):
		var g: Node3D = _hr[0]
		for n in _hr:
			if n.global_position.distance_to(L.player.global_position) < g.global_position.distance_to(L.player.global_position): g = n
		return {"v": self, "o": g.position, "tx": "nabrat sníh"}
	return {"v": self, "o": sn[prava].x, "u": "stetec", "tx": "hodit kouli"}
func resit(b: Bot) -> void:
	await b.until(func(): return _rek, 15.0, "koulovačka"); var od := t
	while not hotovo and b.fail == "" and t - od < 80.0:
		if int(_ma.get(b.p(), 0)) == 0: var n: Node3D = _hr[0]; await b.go(n.global_position.x, n.global_position.z, .5); await b.tick(); continue
		var v := range(sn.size()).filter(func(i): return not sn[i].von and sn[i].y > -.4); if v.is_empty(): b.stop(); await b.tick(); continue
		var g := _hlava(v[0]); await b.face(g.x, g.z); await b.tap("stetec"); await b.wait(.5)
	await b.flag(id)
