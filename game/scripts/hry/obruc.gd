class_name Obruc
extends Nosit
## Těžké kolo, které se nedá unést: kutálí se před sebou jako obruč. Žene ho mávnutí štětcem i strkání tělem, po schodech samo skáče dolů.
## Bez pohonu se převalí na bok, další ťuknutí ho zase postaví. r = poloměr, sokl = hřídel, zona = [x0,z0,x1,z1], odkud nevyjede.
var v := Vector3.ZERO
var _vy := 0.0
var _lez := 1.0
var _pi: Node3D
var _toc := 0.0
var _hrk := 0.0
func setup() -> void:
	super(); reach = float(p.r) * .6; _pi = Node3D.new(); add_child(_pi); m.reparent(_pi, false); m.position = Vector3(0, float(p.r), 0); _pi.rotation.x = 1.45; _pi.position.y = .22
func can_use(_q: Hrac) -> bool: return false
func paintable() -> bool: return not used
func painted(q: Hrac) -> void: _zen(q.dir, 4.6); q.rig.squash(-.1); Zvuk.play("krok_drevo", .7, 4, global_position)
## Rozjezd ve směru d. Když míří zhruba ke hřídeli, kolo si směr trochu srovná.
func _zen(d: Vector3, s: float) -> void:
	d.y = 0; d = d.normalized(); var g: Vector3 = p.sokl.global_position - global_position; if absf(g.y) < .5: g.y = 0; if d.dot(g.normalized()) > float(Hra.diff(.3, .6, .8)): d = d.lerp(g.normalized(), .6).normalized()
	if v.length() < .3: _pi.rotation.y = atan2(-d.z, d.x)
	v = d * maxf(s, v.length()); if _lez > .5: Zvuk.play("kolo", 1.4, -4); L.dust(global_position, 6)
func go_home() -> void: if not used: super(); v = Vector3.ZERO; _lez = 1.0; _pi.visible = true
func tick(dt: float) -> void:
	if used: return
	var g := global_position; _hrk -= dt
	for h in L.pesi():      # strkání tělem
		var d := g - h.global_position; if absf(d.y) > 1.0 or h.dead: continue
		d.y = 0; var hv := Vector3(h.velocity.x, 0, h.velocity.z); if d.length() < float(p.r) * .75 and hv.length() > .8 and hv.normalized().dot(d.normalized()) > .25 and v.dot(hv.normalized()) < hv.length(): _zen(hv.lerp(d.normalized() * hv.length(), .5), hv.length() * 1.12)
	var s := v.length(); _lez = move_toward(_lez, 0.0 if s > .5 else 1.0, dt * (5.0 if s > .5 else 1.6)); v = v.move_toward(Vector3.ZERO, dt * (1.25 if L.time > 0 else 0.0))
	if s > .05:
		var c := g + v * dt; var pr := c + v.normalized() * .45; var z: Array = p.zona
		var zed := func(q: Vector3) -> bool: return q.x < z[0] or q.x > z[2] or q.z < z[1] or q.z > z[3] or not L.is_floor(q.x, q.z) or L.floor_at(q.x, q.z) > g.y + .3
		if zed.call(pr):
			if zed.call(Vector3(pr.x, 0, g.z)): v.x *= -.55
			if zed.call(Vector3(g.x, 0, pr.z)): v.z *= -.55
			if _hrk <= 0: _hrk = .25; Zvuk.play("bedna_dopad", 1.3, -6, g); L.dust(g, 4)
		else: g.x = c.x; g.z = c.z
		_toc -= s * dt / float(p.r); m.rotation.z = _toc; _pi.rotation.y = lerp_angle(_pi.rotation.y, atan2(-v.z, v.x), .15) if v.length() > .3 else _pi.rotation.y
	var y := L.floor_at(g.x, g.z); _vy -= 18.0 * dt; g.y += _vy * dt
	if g.y <= y:
		if _vy < -2.0: Zvuk.play("bedna_dopad", 1.0, -3, g); L.dust(Vector3(g.x, y, g.z), 8); L.cam.shake = maxf(L.cam.shake, .15); _vy = -_vy * .38
		else: _vy = 0.0
		g.y = y
	global_position = g; _pi.rotation.x = smoothstep(0.0, 1.0, _lez) * 1.45 + (sin(L.time * 9.0) * .05 if _lez < .1 else 0.0); _pi.position.y = .22 * _lez
	var k: Sokl = p.sokl; if not k.v and absf(k.global_position.y - g.y) < .4 and Vector2(k.global_position.x - g.x, k.global_position.z - g.z).length() < 1.5:
		_pi.rotation = Vector3.ZERO; _pi.position.y = 0; _lez = 0.0; m.position.y = 0.0; kdo = L.hrac(g); m.reparent(self, false); m.rotation = Vector3.ZERO; k.place(self)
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
