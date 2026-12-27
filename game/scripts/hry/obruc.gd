class_name Obruc
extends Nosit
## Těžké kolo, které se nedá unést: kutálí se před sebou jako obruč. Kdo do něj tlačí, tomu se drží před tělem a jede, kam jde on; mávnutí štětcem ho pošle kousek napřed. Po schodech samo skáče dolů.
## Na začátku leží, prvním šťouchnutím se postaví a dál už jen stojí a kývá se. r = poloměr, sokl = hřídel, zona = [x0,z0,x1,z1], odkud nevyjede, schody = [x0,x1], kde se nezastaví a samo se kutálí dolů (+x).
var v := Vector3.ZERO
var _vy := 0.0
var _lez := 1.0
var _stoji := false
var _pi: Node3D
var _toc := 0.0
var _hrk := 0.0
var _tl := 0.0
func setup() -> void:
	super(); reach = float(p.r) * .6; _pi = Node3D.new(); add_child(_pi); m.reparent(_pi, false); m.position = Vector3(0, float(p.r), 0); _pi.rotation.x = 1.45; _pi.position.y = .22
func can_use(_q: Hrac) -> bool: return false
func paintable() -> bool: return not used
func painted(q: Hrac) -> void: _zen(q.dir, 4.2); q.rig.squash(-.1); Zvuk.play("krok_drevo", .7, 4, global_position)
## Směr k hřídeli, když je kolo na stejném patře (jinak nula).
func _cil() -> Vector3: var g: Vector3 = p.sokl.global_position - global_position; return Vector3.ZERO if absf(g.y) > .5 else Vector3(g.x, 0, g.z)
## Šťouchnutí ve směru d. Když míří zhruba ke hřídeli, kolo si směr srovná.
func _zen(d: Vector3, s: float) -> void:
	d.y = 0; d = d.normalized(); var g := _cil(); if g.length() > .1 and d.dot(g.normalized()) > float(Hra.diff(.3, .6, .8)): d = d.lerp(g.normalized(), .75).normalized()
	_vstan(d); v = d * maxf(s, v.length()); Zvuk.play("kolo", 1.4, -4); L.dust(global_position, 6)
func _vstan(d: Vector3) -> void:
	if not _stoji: _stoji = true; _pi.rotation.y = atan2(-d.z, d.x); Zvuk.play("kolo", 1.2, -4); L.dust(global_position, 6)
func go_home() -> void: if not used: super(); v = Vector3.ZERO; _lez = 1.0; _stoji = false; _pi.visible = true
## Nasazení: kolo vyskočí na hřídel a dotočí se tak, aby zuby zapadly do mezer.
func lock(at: Vector3) -> void:
	used = true; enabled = false; var a := global_position; var tw := create_tween(); tw.tween_method(func(k: float): global_position = a.lerp(at, k) + Vector3.UP * sin(k * PI) * .5, 0.0, 1.0, .35).set_trans(Tween.TRANS_QUAD); tw.tween_callback(func(): L.cam.shake = maxf(L.cam.shake, .15); Zvuk.play("bedna_dopad", 1.1, -2, at))
func tick(dt: float) -> void:
	if used: return
	var g := global_position; var r := float(p.r); _hrk -= dt; _tl -= dt
	for h in L.pesi():      # strkání tělem: kolo zůstává před tím, kdo tlačí
		var d := g - h.global_position; if absf(d.y) > 1.3 or h.dead: continue
		d.y = 0; var hv := Vector3(h.velocity.x, 0, h.velocity.z); var hd := hv.normalized(); if hv.length() < .8 or d.length() > r * .75 + .25 or d.dot(hd) < -.15: continue
		if d.length() > .1 and d.normalized().dot(hd) < .2 and _tl <= 0: continue
		_vstan(hd); var c := h.global_position + hd * (r * .75 + .1); c.y = g.y; v = hv + ((c - g) * 5.0).limit_length(2.6); _tl = .25
		var ci := _cil(); if ci.length() < 3.4 and ci.length() > .1 and hd.dot(ci.normalized()) > .3: v = v.lerp(ci.normalized() * v.length(), .5)
	var s := v.length(); _lez = move_toward(_lez, 0.0 if _stoji else 1.0, dt * 4.0); v = v.move_toward(Vector3.ZERO, dt * (0.0 if _tl > 0 else 2.4 if s > 1.2 else 4.0))
	var sc: Array = p.get("schody", [1.0, 0.0]); if _stoji and _tl <= 0 and g.x > sc[0] and g.x < sc[1] and L.time > 0: v = v.move_toward(Vector3(2.2, 0, 0), dt * 9.0); s = v.length()
	if s > .05:
		var c := g + v * dt; var pr := c + v.normalized() * .45; var z: Array = p.zona
		var zed := func(q: Vector3) -> bool: return q.x < z[0] or q.x > z[2] or q.z < z[1] or q.z > z[3] or not L.is_floor(q.x, q.z) or L.floor_at(q.x, q.z) > g.y + .3
		if zed.call(pr):      # podél zdi klouže, z rozjezdu se od ní lehce odrazí
			var od := -.35 if _tl <= 0 else 0.0
			if zed.call(Vector3(pr.x, 0, g.z)): v.x *= od
			if zed.call(Vector3(g.x, 0, pr.z)): v.z *= od
			if _hrk <= 0 and s > 1.5: _hrk = .5; Zvuk.play("bedna_dopad", 1.3, -6, g); L.dust(g, 4)
			c = g + v * dt; if not zed.call(c + v.normalized() * .45): g.x = c.x; g.z = c.z
		else: g.x = c.x; g.z = c.z
		if v.length() > .3:
			var a := atan2(-v.z, v.x); var o := absf(angle_difference(_pi.rotation.y, a)) > PI * .5; _toc += v.length() * dt / r * (1.0 if o else -1.0); m.rotation.z = _toc; _pi.rotation.y = lerp_angle(_pi.rotation.y, a + (PI if o else 0.0), 1.0 - exp(-9.0 * dt))      # couvá, místo aby se otáčelo o půl kruhu
	var y := L.floor_at(g.x, g.z); _vy -= 18.0 * dt; g.y += _vy * dt
	if g.y <= y:
		if _vy < -2.0: Zvuk.play("bedna_dopad", 1.0, -3, g); L.dust(Vector3(g.x, y, g.z), 8); L.cam.shake = maxf(L.cam.shake, .15); _vy = -_vy * .30
		else: _vy = 0.0
		g.y = y
	global_position = g; _pi.rotation.x = smoothstep(0.0, 1.0, _lez) * 1.45 + sin(L.time * 2.2) * .05 * (1.0 - _lez); _pi.position.y = .22 * _lez
	var k: Sokl = p.sokl; if not k.v and _cil().length() < 1.6 and absf(k.global_position.y - g.y) < .4:
		var ot := _pi.rotation.y; _pi.rotation = Vector3.ZERO; _pi.position = Vector3.ZERO; _lez = 0.0; kdo = L.hrac(g); m.reparent(self, false); m.position = Vector3.ZERO; m.rotation = Vector3(0, ot, _toc); global_position.y += r; k.place(self)
func resit(b: Bot, cesta: Array) -> void:
	for w in cesta + [[p.sokl.global_position.x, p.sokl.global_position.z]]:
		var od := t
		while not used and b.fail == "" and t - od < 40.0:
			var c := Vector3(w[0], 0, w[1]) - global_position; c.y = 0; if c.length() < .9: break
			if await b._fight(): pass
			var z := global_position - c.normalized() * (float(p.r) * .75 + .35); var d := z - b.pos(); d.y = 0; var j := global_position - b.pos(); j.y = 0
			if d.length() < .5 or j.normalized().dot(c.normalized()) > .85 and j.length() < 3.0: b._move(j.normalized())
			else:
				if j.length() < float(p.r) + .3 and j.normalized().dot(c.normalized()) < .3: d = Vector3(-j.z, 0, j.x).normalized() * (1.0 if Vector3(-j.z, 0, j.x).dot(d) > 0 else -1.0) - j.normalized() * .4      # obejde kolo
				b._move(d.normalized())
			await b.tick()
	b.stop(); if not used: b.bad("obruč zůstala na %s" % global_position)
