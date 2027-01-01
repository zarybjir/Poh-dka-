class_name Honicka
extends Hricka
## Honěná s písmenky: písmenka slova se probudí a utíkají. Chytit jde dotykem, chycené skočí na svůj podstavec. Po chvíli běhu se každé zadýchá.
## slovo, pi = [Nosit], so = [Sokl] ve stejném pořadí, navic = [Nosit], která do slova nepatří. Od střední obtížnosti se chytají popořadě.
class Beh:
	var n: Nosit
	var i := -1
	var w: Node3D
	var nohy := []
	var oci := []
	var d := Vector3.ZERO
	var dech := 2.0
	var odp := 0.0
	var v := 0.0
	var f := randf() * 6.0
	var kam := 0.0
var _be: Array[Beh] = []
var _vz := false
var _ticho := 0.0
func setup() -> void: enabled = false
func _pridej(n: Nosit, i: int) -> void:
	n.enabled = false; n.set_physics_process(false); var b := Beh.new(); b.n = n; b.i = i; b.dech = _dech(); _be.append(b)
	b.w = Node3D.new(); n.add_child(b.w); b.w.rotation.y = -.785; n.m.reparent(b.w, false); n.m.rotation = Vector3.ZERO; n.m.position = Vector3(0, .16, 0); n.m.scale = Vector3.ONE * 1.3
	var vyska := 0.0; for q: MeshInstance3D in n.m.find_children("*", "MeshInstance3D", true, false): vyska = maxf(vyska, q.get_aabb().end.y * 1.3)
	for s in [-1, 1]:
		var q := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = .055; c.height = .26; q.mesh = c; q.material_override = Mats.get_mat("latka", true); Mats.tint(q, Color("4a3550")); var k := Node3D.new(); k.position = Vector3(s * .12, .22, 0); b.w.add_child(k); k.add_child(q); q.position.y = -.10; b.nohy.append(k); k.visible = false
		var o := Node3D.new(); b.w.add_child(o); o.position = Vector3(s * .13, vyska + .20, .04); o.visible = false; b.oci.append(o)
		for e in [[.095, Color(1, .99, .95), 0.0], [.05, Color(.12, .08, .16), .062]]: var g := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = e[0]; sm.height = e[0] * 2.0; sm.radial_segments = 14; sm.rings = 8; g.mesh = sm; g.material_override = Mats.get_mat("latka", true); Mats.tint(g, e[1]); g.position.z = e[2]; o.add_child(g)
func _dech() -> float: return float(Hra.diff(1.5, 2.1, 2.8))
func _dalsi() -> int:
	for i in p.so.size(): if not p.so[i].v: return i
	return -1
func _chce(b: Beh) -> bool: return b.i >= 0 and (Game.diff == 0 or b.i == _dalsi() or p.slovo[b.i] == p.slovo[_dalsi()])
func tick(dt: float) -> void:
	if _be.is_empty(): for i in p.pi.size(): _pridej(p.pi[i], i)
	if _be.size() == p.pi.size(): for q in p.get("navic", []): _pridej(q, -1)
	_ticho -= dt; var hr := hraji(); var dal := _dalsi()
	for i in p.so.size(): var s: Sokl = p.so[i]; if s._gh: s._gh.scale = Vector3.ONE * (1.0 + (.16 * sin(t * 5.0) if i == dal and Game.diff > 0 and _vz else 0.0))
	if not _vz:
		if hr.is_empty() or L.talking: return
		_vz = true; Zvuk.play("promena"); uvod("hon_0")
		for b in _be:
			for q in b.nohy + b.oci: q.visible = true
			b.w.scale = Vector3(1.3, .6, 1.3); create_tween().tween_property(b.w, "scale", Vector3.ONE, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); L.burst(b.n.global_position + Vector3.UP * .5, Color(1, .85, .4), 10, "hvezda"); b.odp = .5
		return
	if not _rek: uvod("hon_0")
	for b in _be: if not b.n.used and not (hotovo and b.i < 0): _bez(b, hr, dt)
func _bez(b: Beh, hr: Array, dt: float) -> void:
	var g := b.n.global_position; var h: Hrac = null; var l := 99.0; b.odp -= dt; b.f += dt * (4.0 + b.v * 5.0)
	for q: Hrac in hr: var e := Vector2(q.global_position.x - g.x, q.global_position.z - g.z).length(); if e < l: l = e; h = q
	if h and l < (.95 if h.um < 0 else .72) and b.odp < 1.2:      # chycené
		if _chce(b): _chyceno(b, h); return
		b.odp = 0.0; b.dech = _dech() * 1.2; b.kam = 0.0; if _ticho <= 0.0: _ticho = 5.0; Zvuk.play("skok_houba", 1.5, -6); if b.i >= 0: zvolej("hon_ne")
	var utika := h != null and l < float(Hra.diff(2.3, 2.8, 3.3)) and b.odp <= 0.0 and b.dech > 0.0
	if utika:
		b.dech -= dt; b.kam -= dt
		if b.kam <= 0.0:
			b.kam = .16; var nej := -99.0; var z: Array = p.zona; var od := b.d
			for i in 16:
				var s := Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16)); var c := g + s * 1.1; if c.x < z[0] or c.x > z[2] or c.z < z[1] or c.z > z[3]: continue
				var r := 9.0; for q: Hrac in hr: r = minf(r, Vector2(q.global_position.x - c.x, q.global_position.z - c.z).length())
				for o in _be: if o != b and not o.n.used: r -= maxf(0.0, 1.0 - o.n.global_position.distance_to(c))
				r += s.dot(od) * .35; if r > nej: nej = r; b.d = s
		if b.dech <= 0.0: b.odp = float(Hra.diff(2.4, 1.8, 1.3)); b.kam = 0.0; Zvuk.play("drep", 1.6, -8, g)
	elif b.odp <= 0.0: b.dech = minf(_dech(), b.dech + dt * .8) if b.dech > 0.0 else _dech()
	b.v = lerpf(b.v, float(Hra.diff(2.5, 3.3, 3.9)) * (.55 if h and h.um < 0 else 1.0) if utika else 0.0, .2)
	var c2 := g + b.d * b.v * dt; if L.is_floor(c2.x, c2.z): b.n.global_position = Vector3(clampf(c2.x, p.zona[0], p.zona[2]), global_position.y, clampf(c2.z, p.zona[1], p.zona[3]))
	var fu := b.odp > 0.0 and not utika; b.w.position.y = absf(sin(b.f)) * .22 * minf(b.v * .5, 1.0); b.w.scale = Vector3(1, 1.0 + (.09 * sin(b.f * 3.0) if fu else .03 * sin(b.f)), 1); b.w.rotation.z = sin(b.f) * .10 * minf(b.v, 1.0)
	b.w.rotation.y = lerp_angle(b.w.rotation.y, -.785 + clampf(b.d.dot(Kamera.right()), -1, 1) * .5 * minf(b.v, 1.0), .15)
	for i in 2: b.nohy[i].rotation.x = sin(b.f + i * PI) * .9 * minf(b.v * .5, 1.0); b.oci[i].scale.y = .3 if fu or fmod(b.f, 11.0) < .5 else 1.0
func _chyceno(b: Beh, h: Hrac) -> void:
	var i := b.i if Game.diff == 0 or b.i == _dalsi() else _dalsi()
	if i != b.i: for o in _be: if o.i == i: o.i = b.i      # dvě stejná písmena si jen prohodí místo
	b.i = i; b.n.kdo = h; b.w.position.y = 0; b.w.rotation = Vector3(0, -.785, 0); b.w.scale = Vector3.ONE; for q in b.nohy: q.visible = false
	for q in b.oci: q.scale = Vector3.ONE
	h.rig.squash(-.25); Game.rumble(.2, .3, .15); L.burst(b.n.global_position + Vector3.UP * .5, Color(1, .85, .4), 14, "hvezda"); p.so[i].place(b.n)
	if _dalsi() < 0: await get_tree().create_timer(.5, false).timeout; vyhra(p.so[p.so.size() / 2].global_position); for o in _be: if o.n.used: var w := create_tween(); w.tween_interval(o.i * .12); w.tween_property(o.w, "position:y", .5, .15); w.tween_property(o.w, "position:y", 0.0, .2)
func vodit() -> Dictionary:
	for b in _be: if not b.n.used and _chce(b): return {"v": b.n, "tx": "chytit"}
	return {"v": self}
func resit(b: Bot) -> void:
	await b.until(func(): return _vz, 20.0, "honěná"); var od := t
	while not hotovo and b.fail == "" and t - od < 90.0:
		var c: Beh = null; for o in _be: if not o.n.used and _chce(o) and (c == null or o.n.global_position.distance_to(b.pos()) < c.n.global_position.distance_to(b.pos())): c = o
		if c == null: await b.tick(); continue
		if await b._fight(): pass
		var d := c.n.global_position - b.pos(); d.y = 0; b._move(d.normalized()); await b.tick()
	b.stop(); await b.flag(id)
