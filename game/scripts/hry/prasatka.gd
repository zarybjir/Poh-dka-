class_name Prasatka
extends Hricka
## Házení prasátek: kdo drží zrcátko, vrhá před sebe světelné prasátko. Spící motýli za ním letí a doprovodí se tak přes lávu k tmavému krystalu.
## zr = [Nosit] zrcátka, motyli = [[x,z], …], krystal = [x,z].
class Mo:
	var r: Rig
	var q := Vector3.ZERO
	var doma := Vector3.ZERO
	var vz := false
	var hot := false
	var kdo: Hrac
	var c := Color.WHITE
var _mo: Array[Mo] = []
var _pr := {}          # hráč -> [uzel prasátka, paprsek, poloha]
var _kry: Node3D
var _y := 0.0
var _ob: Array[Rig] = []     # šedí motýli nad krystalem: kolik jich ještě chybí
var _rek1 := false
var _ceka := 0.0
func setup() -> void:
	enabled = false; _y = global_position.y
	for i in p.motyli.size():
		var e := Mo.new(); e.r = Rig.new("motyl"); e.r.wings(3, .25); add_child(e.r); e.r.scale = Vector3.ONE * 1.7; e.c = Color.from_hsv([.13, .92, .55, .3][i % 4], .6, 1); Mats.tint(e.r, Color(.50, .50, .62)); e.q = Vector3(p.motyli[i][0], _y + .5, p.motyli[i][1]); e.doma = e.q; _mo.append(e); e.r.global_position = e.q
	_kry = model("krystal_velky", true); _kry.global_position = Vector3(p.krystal[0], _y, p.krystal[1]); _kry.scale = Vector3.ONE * .62; Mats.flash(_kry, Color(.12, .10, .22, .75))
	for i in _mo.size(): var r := Rig.new("motyl"); r.wings(3, .25); add_child(r); r.scale = Vector3.ONE * 1.5; r.global_position = _kry.global_position + Kamera.right() * (i - (_mo.size() - 1) * .5) * 1.25; r.position.y = 2.55; Mats.flash(r, Color(.93, .92, .97, .88)); _ob.append(r)
	for z: Nosit in p.zr: z.m.scale = Vector3.ONE * .62
static func _plocha(par: Node3D, c: Color, sx: float, sz: float, x: float, z: float, y := 0.0) -> void:
	var m_ := MeshInstance3D.new(); var o := CylinderMesh.new(); o.top_radius = 1.0; o.bottom_radius = 1.0; o.height = .02; o.radial_segments = 24; m_.mesh = o; m_.scale = Vector3(sx, 1, sz); m_.position = Vector3(x, y, z); m_.material_override = Fx.glow_mat(c, 1.0, false); m_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; par.add_child(m_)
## Prasátko ze světla: kolo, uši, rypáček a oči.
func _prase() -> Node3D:
	var n := Node3D.new(); add_child(n); n.top_level = true; n.rotation.y = -.785; var s := Color(1, .93, .62); var t_ := Color(.86, .55, .32)
	_plocha(n, s, .62, .56, 0, 0); _plocha(n, s, .17, .24, -.42, -.46); _plocha(n, s, .17, .24, .42, -.46); _plocha(n, Color(1, .80, .55), .25, .17, 0, .12, .02)
	for x in [-1, 1]: _plocha(n, t_, .05, .07, x * .09, .12, .04); _plocha(n, t_, .06, .08, x * .22, -.12, .02)
	var l := OmniLight3D.new(); l.light_color = Color(1, .88, .55); l.light_energy = 1.6; l.omni_range = 3.2; l.shadow_enabled = false; l.position.y = .8; n.add_child(l); return n
func tick(dt: float) -> void:
	for h in L.hraci:
		var ma: bool = h.held in p.zr and not hotovo and not h.dead
		if ma and not _pr.has(h): var w := Stuha.nova(self); w.material_override = Fx.glow_mat(Color(1, .9, .55, .3), .8, true); _pr[h] = [_prase(), w, h.global_position + h.dir * 2.0]; Zvuk.play("paprsek", 1.4, -4)
		if not _pr.has(h): continue
		var e: Array = _pr[h]; e[0].visible = ma; e[1].visible = ma; if not ma: continue
		var c: Vector3 = h.global_position + h.dir.normalized() * float(p.get("dal", 3.0)); c.y = maxf(L.floor_at(c.x, c.z), _y - .5) + .07; if absf(c.y - _y) > 1.5: c.y = _y + .07
		e[2] = e[2].move_toward(c, dt * minf(float(Hra.diff(3.7, 4.5, 5.2)), .4 + c.distance_to(e[2]) * 6.0));      # prasátko klouže, aby mu motýli stačili
		e[0].global_position = e[2]; e[0].scale = Vector3.ONE * (1.0 + .06 * sin(t * 9.0)); e[1].kresli([h.global_position + Vector3.UP * 1.3, (h.global_position + Vector3.UP * 1.3).lerp(e[2], .5), e[2]], .5, Color.WHITE)
	var sviti := _pr.values().any(func(e): return e[0].visible)
	if not hraji().is_empty() and not hotovo and not L.talking:
		if not sviti: uvod("pras_0")
		_ceka = 0.0 if not sviti or _mo.any(func(m_): return m_.kdo != null and not m_.hot) else _ceka + dt
		if sviti and L.ticho() and (not _rek1 or _ceka > 14.0): _rek = true; _rek1 = true; _ceka = 0.0; rec = "pras_1"; L.rada("pras_1", id); L.jiskra_say("pras_1")      # se zrcátkem v ruce řekne, k čemu motýli jsou
	for i in _ob.size(): _ob[i].position.y = 2.55 + sin(t * 2.2 + i) * .06; _ob[i].rotation.y = -.785 + sin(t * 1.3 + i) * .25
	for m_ in _mo: _leti(m_, dt)
func _leti(e: Mo, dt: float) -> void:
	if e.hot: var a := t * 1.4 + _mo.find(e) * TAU / _mo.size(); var g := Vector3(p.krystal[0] + cos(a) * 1.0, _y + 1.5 + sin(a * 2.0) * .2, p.krystal[1] + sin(a) * 1.0); e.r.rotation.y = lerp_angle(e.r.rotation.y, atan2(g.x - e.q.x, g.z - e.q.z), .1); e.q = e.q.lerp(g, dt * 3.0); e.r.global_position = e.q; return
	if hotovo: return
	var c := Vector3.INF; var l := 99.0; var r := float(Hra.diff(2.2, 1.8, 1.5))
	for h in _pr: var q: Array = _pr[h]; if q[0].visible: var d := Vector2(q[2].x - e.q.x, q[2].z - e.q.z).length(); if d < l and d < r * (1.5 if h.um < 0 else 1.0): l = d; c = q[2]; e.kdo = h
	if c != Vector3.INF:
		if not e.vz: e.vz = true; e.r.wings(24, .9); Mats.tint(e.r, e.c); Zvuk.play("zvonek_%d" % (3 + _mo.find(e)), 1.2); L.burst(e.q, e.c, 12, "hvezda")
		c.y = _y + 1.0 + sin(t * 4.0 + e.c.h * 9.0) * .18; var d := c - e.q; e.q += d.normalized() * minf(d.length(), float(Hra.diff(3.6, 3.4, 3.3)) * dt); if d.length() > .2: e.r.rotation.y = lerp_angle(e.r.rotation.y, atan2(d.x, d.z), .15)
	else: e.q.y = lerpf(e.q.y, _y + (.9 + sin(t * 3.0) * .15 if e.vz else .5), .05)      # bez světla čeká na místě
	e.r.global_position = e.q
	if Vector2(e.q.x - p.krystal[0], e.q.z - p.krystal[1]).length() < 1.6:
		e.hot = true; var n := _mo.filter(func(m_): return m_.hot).size(); Zvuk.play("spravne", .9 + n * .1); L.burst(_kry.global_position + Vector3.UP, e.c, 18, "hvezda"); Mats.flash(_kry, Color(.12, .10, .22, .75 * (1.0 - float(n) / _mo.size())))
		Mats.flash(_ob[n - 1], Color(1, 1, 1, 0)); Mats.tint(_ob[n - 1], e.c); Mats.glow(_ob[n - 1], .5)
		if n == _mo.size(): _konec()
func _konec() -> void:
	Mats.glow(_kry, .6); var o := OmniLight3D.new(); o.light_color = Color(.7, .85, 1); o.light_energy = 3.0; o.omni_range = 8.0; o.shadow_enabled = false; _kry.add_child(o); o.position.y = 3.0; vyhra(_kry.global_position + Vector3.UP); zvolej("pras_ano")
	for h in L.hraci: if h.held in p.zr: h.drop(false)
	await get_tree().create_timer(.3, false).timeout
	for z: Nosit in p.zr: z.used = true; z.enabled = false; create_tween().tween_property(z.m, "scale", Vector3.ONE * .01, .4); L.burst(z.global_position + Vector3.UP * .4, Color(1, .95, .7), 10, "hvezda")
func vodit() -> Dictionary:
	if not L.hraci.any(func(h): return h.held in p.zr): return {"v": p.zr[0], "u": "pouzit", "tx": "vzít zrcátko"}
	for e in _mo: if not e.hot and not e.vz: return {"v": self, "o": e.q - global_position, "tx": "posvítit na motýla"}
	return {"v": self, "o": Vector3(p.krystal[0], global_position.y, p.krystal[1]) - global_position, "tx": "dovést motýly ke krystalu"}
func resit(b: Bot) -> void:
	var z: Nosit = p.zr[0]; var od := t
	while not hotovo and b.fail == "" and t - od < 120.0:
		if b.p().held != z: await b.go(z.global_position.x, z.global_position.z + .8, .3); await b.use(z.global_position.x, z.global_position.z); continue
		var e: Mo = null; for m_ in _mo: if not m_.hot and (e == null or m_.vz and not e.vz): e = m_
		if e == null: await b.tick(); continue
		var g := Vector3(p.krystal[0], 0, p.krystal[1]); var pq := e.q; var pr: Vector3 = _pr[b.p()][2] if _pr.has(b.p()) else b.pos(); var u := pr - pq; u.y = 0
		await _svit(b, g if u.length() < 1.3 else pq)
	b.stop(); await b.flag(id)
## Automat si stoupne na cestu a natočí se tak, aby prasátko dopadlo na cíl.
func _svit(b: Bot, c: Vector3) -> void:
	var o := b.pos(); var d := c - o; d.y = 0; var s := Vector3(clampf(c.x, p.zona[0] + 1.0, p.zona[2] - 1.0), 0, clampf(c.z + float(p.get("dal", 3.0)) * (1.0 if c.z < p.draha else -1.0), p.draha - 1.0, p.draha + 1.0))
	if absf(o.z - p.draha) > 1.4: s = Vector3(o.x, 0, p.draha)      # nejdřív zpátky na cestu mezi lávou
	var e := s - o; e.y = 0
	if e.length() > .6: b._move(e.limit_length(1.0) * (1.0 if Game.diff < 2 else .8)); await b.tick(); return
	if b.p().dir.dot(d.normalized()) < .97: b._move(d.normalized() * .35); await b.tick(); b.stop()
	for i in 6: await b.tick()
