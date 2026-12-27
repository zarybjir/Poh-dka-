class_name Kukacka
extends Hricka
## Kukačkové hodiny: kukačka zakuká, děti to spočítají a obří ručičku na podlaze dotlačí tělem na stejné číslo. r = poloměr ciferníku.
var _ru: Node3D
var _uh := 0.0             # natočení ručičky v hodinách 0..12
var cil := 0
var _bylo := []
var _kolik := 0
var _klid := 0.0
var _hnul := false
var _kuka := false
var _znovu := 0.0
var _pt: Node3D
var _pz: Vector3
var _hv: Node3D
static func smer(h: float) -> Vector3: var a := h * TAU / 12.0; return Kamera.up_dir() * cos(a) + Kamera.right() * sin(a)
static func hodina(v: Vector3) -> float: return fposmod(atan2(v.dot(Kamera.right()), v.dot(Kamera.up_dir())) * 12.0 / TAU, 12.0)
func _me(me: Mesh, c: Color, mt := "hladka") -> MeshInstance3D: var q := MeshInstance3D.new(); q.mesh = me; q.material_override = Mats.get_mat(mt, true); Mats.tint(q, c); return q
func setup() -> void:
	enabled = false; var r: float = p.r; var c := CylinderMesh.new(); c.top_radius = r + .25; c.bottom_radius = r + .3; c.height = .06; c.radial_segments = 40; var o := _me(c, Color("7a4a2c"), "drevo"); o.position.y = .03; add_child(o)
	c = CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = .07; c.radial_segments = 40; o = _me(c, Color("fff0cf"), "papir"); o.position.y = .04; add_child(o)
	for i in range(1, 13): var l := Label3D.new(); l.text = str(i); l.font = Hud.font(); l.font_size = 150; l.outline_size = 0; l.pixel_size = .0056; l.modulate = Color("5a3423"); l.basis = Basis(Kamera.right(), Kamera.up_dir(), Vector3.UP); l.position = smer(i) * (r - .55) + Vector3.UP * .1; add_child(l)
	_ru = Node3D.new(); add_child(_ru); var b := BoxMesh.new(); b.size = Vector3(.34, .3, r - 1.45); var h := _me(b, Color("c8372f"), "drevo"); h.position = Vector3(0, .28, -(r - 1.45) * .5); _ru.add_child(h); var s := PrismMesh.new(); s.size = Vector3(.95, .75, .3); h = _me(s, Color("c8372f"), "drevo"); h.rotation.x = -PI / 2; h.position = Vector3(0, .28, -(r - 1.45) - .3); _ru.add_child(h)
	c = CylinderMesh.new(); c.top_radius = .34; c.bottom_radius = .42; c.height = .5; o = _me(c, Color("ffd23c"), "kov"); o.position.y = .27; add_child(o); _toc()
	_pz = global_position + Vector3.UP * .1; _pt = Node3D.new(); add_child(_pt); _pt.top_level = true; _pt.global_transform = Transform3D(Basis(Vector3.UP, -PI / 4).scaled(Vector3.ONE * 1.35), _pz)
	for q in [[.34, Vector3.ZERO, Vector3(.9, .9, 1.25), "58a7d6"], [.25, Vector3(0, .30, .26), Vector3.ONE, "58a7d6"], [.2, Vector3(0, -.06, .16), Vector3(1, 1, 1.2), "fff0d0"], [.05, Vector3(.13, .36, .46), Vector3.ONE, "2a1a2a"], [.05, Vector3(-.13, .36, .46), Vector3.ONE, "2a1a2a"]]: var k := SphereMesh.new(); k.radius = q[0]; k.height = q[0] * 2; k.radial_segments = 14; k.rings = 8; o = _me(k, Color(q[3])); o.position = q[1]; o.scale = q[2]; _pt.add_child(o)
	var z := CylinderMesh.new(); z.top_radius = 0.0; z.bottom_radius = .09; z.height = .24; o = _me(z, Color("ffa42e")); o.rotation.x = PI / 2; o.position = Vector3(0, .28, .58); _pt.add_child(o); _pt.visible = false; _hv = Node3D.new(); add_child(_hv)
func _toc() -> void: _ru.basis = Basis.looking_at(smer(_uh), Vector3.UP)
func _kol() -> int: return Hra.diff(2, 3, 3)
func _nove() -> void:
	var a := range(2, Hra.diff(7, 10, 13)); for q in _bylo: a.erase(q)
	a = a.filter(func(x): return absf(wrapf(x - _uh, -6.0, 6.0)) > 1.5)      # sousední číslo by ručička dojela sama
	cil = a[randi() % a.size()]; _bylo.append(cil); _volej()
## Vykoukne z hodin a zakuká. Hvězdičky nad ciferníkem počítají s ní.
func _volej() -> void:
	_kuka = true; for q in _hv.get_children(): q.queue_free()
	_pt.visible = true
	for i in cil:
		if hotovo or not is_inside_tree(): return
		Zvuk.play("kukacka", 1.0, 2); var w := create_tween(); w.tween_property(_pt, "global_position", _pz + Vector3.UP * .95, .13).set_trans(Tween.TRANS_BACK); w.tween_interval(.28); w.tween_property(_pt, "global_position", _pz, .2)
		if int(p.get("hv", 1)) > 0 and (Game.diff == 0 or has_meta("rada")): var h := Mats.model("tvar_hvezda", true); _hv.add_child(h); h.scale = Vector3.ONE * .7; h.rotation.y = -.785; h.position = Vector3.UP * 2.1 + Kamera.right() * (i - (cil - 1) * .5) * .8; Mats.tint(h, Color(1, .82, .25)); Mats.glow(h, .4)
		await get_tree().create_timer(.05 if Game.test else .85, false).timeout
	_pt.visible = false; _kuka = false; _znovu = 14.0; _klid = 0.0
func tick(dt: float) -> void:
	if hotovo: _uh = fposmod(_uh + dt * 1.6, 12.0); _toc(); return
	var hr := hraji(); if hr.is_empty() or L.talking or not on(): return
	if not uvod("u52_hodiny"): return
	if cil == 0: _nove(); return
	var tl := false
	for h in L.pesi():
		var d := h.global_position - global_position; if absf(d.y) > .75 or h.dead: continue
		d.y = 0; var l := d.length(); if l < .75 or l > float(p.r) + .1: continue
		var s := asin(clampf(.62 / l, 0, 1)) * 12.0 / TAU; var o := wrapf(hodina(d) - _uh, -6.0, 6.0); if absf(o) >= s: continue
		_uh = fposmod(hodina(d) - s * (1.0 if o >= 0.0 else -1.0), 12.0); tl = true
	if tl:
		_klid = 0.0; _hnul = true; if fmod(t, .28) < dt: Zvuk.play("tik", .7, -4)
	else: _klid += dt
	if not tl and _klid > .35:
		var c := float(roundi(_uh)); if _hnul and absf(wrapf(cil - _uh, -6.0, 6.0)) < Hra.diff(1.1, .85, .5): c = cil      # stačí dotlačit ručičku skoro na místo
		_uh = fposmod(_uh + wrapf(c - _uh, -6, 6) * minf(1.0, dt * 9.0), 12.0)
	_toc(); if _kuka: return
	_znovu -= dt
	if _hnul and _klid > float(Hra.diff(2.2, 1.4, .9)): _hnul = false; _over()
	elif _znovu <= 0.0 and not tl: _volej()
func _over() -> void:
	if roundi(_uh) % 12 != cil % 12:
		Zvuk.play("spatna_barva"); L.wrong(self); set_meta("rada", true); L.hud.whisper("kuk_ne", Zvuk.say("kuk_ne")); _kuka = true; await get_tree().create_timer(.2 if Game.test else 2.2, false).timeout; _volej(); return
	_kolik += 1; Zvuk.play("spravne", 1.0 + .1 * _kolik); L.burst(global_position + smer(_uh) * float(p.r) + Vector3.UP * .4, Color(1, .8, .3), 20, "hvezda"); L.cam.shake = .15; _kuka = true
	for q in _hv.get_children(): create_tween().tween_property(q, "scale", Vector3.ONE * .02, .3)
	if _kolik >= _kol(): vyhra(global_position); return
	await get_tree().create_timer(.2 if Game.test else 1.4, false).timeout; _nove()
func vodit() -> Dictionary: return {"v": self, "o": smer(cil) * float(p.r), "tx": "dotlačit ručičku sem"} if cil > 0 and Game.diff < 2 else {"v": self, "tx": "dotlačit ručičku"}
func resit(b: Bot) -> void:
	await b.until(func(): return cil > 0, 15.0, "kukačka"); var g := global_position; var r: float = float(p.r) - .9
	for k in 9:
		if hotovo or b.fail != "": break
		await b.until(func(): return not _kuka or hotovo, 25.0); if hotovo: break
		var ven := float(p.r) + .6; var tam := hodina(b.pos() - g); var w := smer(tam) * ven; await b.go(g.x + w.x, g.z + w.z, .35)
		for i in 12:
			var o := wrapf(_uh - 1.9 - tam, -6.0, 6.0); if absf(o) < .2: break
			tam += clampf(o, -1.0, 1.0); w = smer(tam) * ven; await b.go(g.x + w.x, g.z + w.z, .35)
		var a := tam; var q := smer(a) * r; await b.go(g.x + q.x, g.z + q.z, .3)
		var kam := float(cil) - asin(.62 / r) * 12.0 / TAU; var n := fposmod(float(cil) - _uh, 12.0) + wrapf(kam - float(cil) + _uh - a, -6.0, 6.0); var c := cil
		while n > 0.0: var dn := minf(n, .8); a += dn; n -= dn; q = smer(a) * r; await b.go(g.x + q.x, g.z + q.z, .2 if n > .01 else .1)
		q = smer(a - .9) * (r + .2); await b.go(g.x + q.x, g.z + q.z, .3); for j in 360: if not (hotovo or cil != c or _kuka): await b.tick()
		await b.wait(.5)
	await b.flag(id)
