class_name Lustr
extends Vec
## Lustr visící na nitce. Nitka je přivázaná u kolíku (na místě věci): mávnutí ji přetrhne a lustr spadne na místo kam = [x,z]. Po chvíli ho někdo zase vytáhne.
## kdyz = dokud podmínka neplatí, lustr není vidět; pak se spustí shora.
var lu: Node3D
var _n: MeshInstance3D
var _v: MeshInstance3D
var _y := 0.0
var _vys := 5.0
var _st := 0             # 0 visí, 1 padá, 2 leží
var _c := 0.0
var _mk: MeshInstance3D
var _g := Vector3.ZERO
var _je := true
func setup() -> void:
	reach = .3; _g = Vector3(p.kam[0], L.base_y(p.kam[0], p.kam[1]), p.kam[1]); m = model("podstavec", true); m.scale = Vector3.ONE * .55; lu = Node3D.new(); lu.top_level = true; add_child(lu)
	for i in 5: var s := Mats.model("svicen", true); lu.add_child(s); s.scale = Vector3.ONE * .7; s.position = Vector3(cos(i * TAU / 5) * .85, 0, sin(i * TAU / 5) * .85)
	Mats.pruhledna(lu)
	var r := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = .72; t.outer_radius = .95; t.rings = 24; t.ring_segments = 8; r.mesh = t; r.material_override = Mats.get_mat("kov", true); Mats.tint(r, Color("e8b84a")); lu.add_child(r); var li := OmniLight3D.new(); li.light_color = Color(1, .75, .4); li.light_energy = 1.6; li.omni_range = 5.0; lu.add_child(li); li.position.y = 1.0
	_y = _vys; _n = _nit(); _v = _nit(); _mk = Strela.mark(L, _g, 1.5, Color(1, .75, .3)); add_child(_mk); _mk.global_position = _g + Vector3.UP * .05
	if not on(): _ukaz(false)
func _nit() -> MeshInstance3D: var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.045, 1, .045); q.mesh = b; q.material_override = Nitky.mat(); q.top_level = true; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q); return q
func _tah(q: MeshInstance3D, a: Vector3, b: Vector3) -> void: var y := b - a; var x := y.cross(Vector3(.3, 0, 1)).normalized(); q.global_transform = Transform3D(Basis(x, y, x.cross(y).normalized()), (a + b) * .5)
func _ukaz(v: bool) -> void: _je = v; enabled = v; for q in [m, lu, _n, _v, _mk]: q.visible = v
func paintable() -> bool: return _st == 0 and _je
func painted(_q: Hrac) -> void:
	_st = 1; _c = 0.0; Zvuk.play("nitka"); L.burst(global_position + Vector3.UP * .6, Color(1, 1, 1), 10, "hvezda")
func tick(dt: float) -> void:
	if not _je:
		if not on(): return
		_ukaz(true); _y = 12.0; Zvuk.play("nitka", .6)
	_c += dt; var s := _g + Vector3.UP * 13.0
	match _st:
		0:
			_y = move_toward(_y, _vys, dt * 2.4); _n.visible = true
		1:
			_n.visible = false; _y = maxf(.0, _vys - 13.0 * _c * _c)
			if _y <= 0.0: _st = 2; _c = 0.0; _dopad()
		2: if _c > Hra.diff(5.0, 7.0, 10.0): _st = 0; Zvuk.play("nitka", .6)
	var w := sin(t * 1.1) * .1 * float(_st == 0); lu.global_position = _g + Vector3(w, _y + .1, 0); lu.rotation.y = t * .1; _tah(_v, lu.global_position, s); _tah(_n, global_position + Vector3.UP * .4, s); (_mk.material_override as ShaderMaterial).set_shader_parameter("k", .2 if _st == 0 else 1.0)
func _dopad() -> void:
	L.cam.shake = .8; Zvuk.play("boss_dopad"); Zvuk.play("bedna_dopad", 1.5); L.dust(_g, 14); L.burst(_g + Vector3.UP * .4, Color(1, .75, .3), 22, "hvezda"); flag()
	for e in L.enemies.duplicate():
		if not is_instance_valid(e) or e.dead: continue
		var d: Vector3 = e.global_position - _g; d.y = 0
		if d.length() > 1.6 + e.radius * .6: continue
		if e is BossKral: e.lustr()
		elif e.has_method("die"): e.die()
	for h in L.hraci: if h.global_position.distance_to(_g) < 1.3: h.hurt(_g)
