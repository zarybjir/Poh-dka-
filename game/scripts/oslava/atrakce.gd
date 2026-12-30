class_name Atrakce
extends Vec
## Obří věc v prvním světě. Dokud neplatí kdyz, stojí (s p.cedule na ní visí prkno KONEC), potom se rozjede napořád.
## druh = model a pohyb, cedule = [vpravo, nahoru, blíž ke kameře], kol = [šířka, výška, hloubka], rot ve stupních. Na kolotoči a desce se dá jet.
var jede := false
var beh := 0.0              # 0 stojí, 1 jede naplno
var _u := {}
var _ced: Node3D
var _dym: Dym
var _ton := 0.0
var _it := 0
var _voda := []
var _kruh := 0.0            # poloměr točící se desky
var _hor := 0.0             # její výška
const NAPEV := {"kolotoc": [0, 2, 4, 2, 4, 5, 4, 2, 1, 3, 2, 0], "gramodeska": [0, 0, 4, 4, 5, 5, 4, -1, 3, 3, 2, 2, 1, 1, 0, -1]}
func setup() -> void:
	m = model(p.druh); m.scale = Vector3.ONE * float(p.get("mer", 1.0)); m.rotation.y = deg_to_rad(p.get("rot", -45.0)); Mats.pruhledna(m)
	if p.has("kol"): var b := solid(Vector3(p.kol[0], p.kol[1], p.kol[2]), Vector3(0, p.kol[1] * .5, 0), 1); b.rotation.y = m.rotation.y
	match p.druh:
		"kolotoc": _toc(3.1, .44); _sloup(.95, 3.4)
		"gramodeska": _toc(2.6 * m.scale.x, .20 * m.scale.x)
		"hostina": _dym = Dym.na(m, Vector3(1.55, 2.4, -.1), .16, 1.4)
		"konvice_dum": _dym = Dym.na(m, Vector3(2.62, 2.5, 0), .26, 2.0)
		"pec": _dym = Dym.na(m, Vector3(.72, 6.0, -.55), .5, 3.6)
		"domek_pernik_1", "domek_pernik_3": _dym = Dym.na(m, Vector3(.55, 3.0, -.3), .24, 2.2)
		"domek_pernik_2": _dym = Dym.na(m, Vector3(.55, 3.9, -.3), .24, 2.2)
		"fontana_limo":
			for q in [[0, .33, 0, .30, 1.0], [0, 2.05, 0, .24, 1.0]]: var w := Fx.column(q[3], .1); m.add_child(w); w.position = Vector3(q[0], q[1], q[2]); _voda.append(w); _barvi(w, Color("ffc23a"))
	for q in m.find_children("*", "Node3D", true, false): _u[String(q.name)] = [q, q.position, q.rotation]
	jede = on(); beh = 1.0 if jede else 0.0
	if _dym: _dym.sila = beh
	if not jede and p.has("cedule"): _cedule(p.cedule)
	_rozjed(0.0)
func _barvi(n: Node, c: Color) -> void: for q in n.find_children("*", "GeometryInstance3D", true, false): if String(q.name).begins_with("kapka"): q.set_instance_shader_parameter("odstin", c)
func _toc(r: float, h: float) -> void:
	_kruh = r; _hor = h; var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var s := ConvexPolygonShape3D.new(); var P := PackedVector3Array(); for i in 24: var a := i * TAU / 24.0; P.append(Vector3(cos(a) * (r + h * 2.0), 0, sin(a) * (r + h * 2.0))); P.append(Vector3(cos(a) * r, h, sin(a) * r))
	s.points = P; c.shape = s; b.add_child(c); add_child(b)
func _sloup(r: float, h: float) -> void: var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = r; s.height = h; c.shape = s; c.position.y = h * .5; b.add_child(c); add_child(b)
## Prkno s razítkem KONEC, zavěšené na dvou nitkách.
func _cedule(q: Array) -> void:
	_ced = Node3D.new(); add_child(_ced); _ced.position = Kamera.right() * float(q[0]) + Vector3.UP * float(q[1]) + Kamera.DIR * float(q[2]); _ced.rotation.y = -PI / 4; var d := Mats.model("cedule_konec", true); _ced.add_child(d)
	var l := Label3D.new(); l.text = "KONEC"; l.font = Hud.font(); l.font_size = 170; l.pixel_size = .0050; l.modulate = Color("d3142f"); l.outline_size = 0; l.position.z = .16; l.double_sided = false; l.shaded = false; _ced.add_child(l)
	for x in [-1.1, 1.1]: var n := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.035, 14, .035); n.mesh = b; n.material_override = Nitky.mat(); n.position = Vector3(x, 7.4, 0); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _ced.add_child(n)
## Cedule se utrhne, věc sebou škubne a rozjede se.
func _uvolni() -> void:
	jede = true
	if _ced:
		var c := _ced; _ced = null; Zvuk.play("nitka", .8); for q in c.get_children().slice(2): var w := c.create_tween(); w.tween_property(q, "position:y", 26.0, .5); w.tween_callback(q.queue_free)
		var t := c.create_tween().set_parallel(); t.tween_property(c, "position:y", .35, .6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); t.tween_property(c, "rotation:z", .5, .6); t.chain().tween_callback(func(): Zvuk.play("bedna_dopad"); L.burst(c.global_position, Color(1, .95, .85), 26, "prach"); L.cam.shake = .4); t.chain().tween_interval(.5); t.chain().tween_property(c, "scale", Vector3.ONE * .02, .3); t.chain().tween_callback(c.queue_free)
	var o := Vector3.ONE * float(p.get("mer", 1.0)); var s := create_tween(); s.tween_interval(.6); s.tween_property(m, "scale", o * Vector3(1.07, .92, 1.07), .12); s.tween_property(m, "scale", o, .7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); Zvuk.play("kolo", 1.1)
func _uz(k: String) -> Node3D: return _u[k][0] if _u.has(k) else null
func jezdec(h: Hrac) -> bool: var d := h.global_position - global_position; return _kruh > 0.0 and Vector2(d.x, d.z).length() < _kruh + .1 and d.y > _hor - .2 and d.y < _hor + .4 and h.is_on_floor() and not h.dead
func tick(dt: float) -> void:
	if not jede and on(): _uvolni()
	beh = move_toward(beh, 1.0 if jede else 0.0, dt * .45)
	if _ced: _ced.rotation.z = sin(t * 1.3) * .05
	if beh <= 0.0 or not L.vidi(global_position, 24.0): return
	_rozjed(dt)
func _rozjed(dt: float) -> void:
	var b := smoothstep(0.0, 1.0, beh); if _dym: _dym.sila = b
	match p.druh:
		"kolotoc":
			var o := dt * b * .62; _uz("toc").rotation.y += o; for i in 6: var k := _uz("kun_%d" % i); if k: k.position.y = _u["kun_%d" % i][1].y + (.16 + .16 * sin(t * 2.1 + i * 2.1)) * b
			_vez(o); _hraj(dt, .30)
		"gramodeska": var o := dt * b * .8; m.rotation.y += o; _vez(o)
		"gramofon":
			var u := _uz("trouba"); var k := pow(absf(sin(t * PI / .9)), 3.0) * b; u.scale = Vector3(1.0 + .05 * k, 1.0 + .09 * k, 1.0 + .05 * k); u.rotation.z = sin(t * PI / .9) * .035 * b; _uz("klika").rotation.x += dt * b * 2.6; _hraj(dt, .45)
		"hostina", "konvice_dum":
			var u := _uz("vicko"); var k := maxf(0.0, sin(t * 1.7)); u.position.y = _u.vicko[1].y + absf(sin(t * 16.0)) * .06 * k * b; u.rotation.z = sin(t * 19.0) * .05 * k * b
		"fontana_limo":
			for i in 2: Fx.set_column(_voda[i], [.36, .26][i], (.12 + [1.0, .7][i] * b) * (1.0 + .12 * sin(t * 2.3 + i)))
			_uz("platek").position.y = _u.platek[1].y + sin(t * 1.4) * .05 * b; if L.u(global_position, 12.0): Zvuk.loop("gejzir", .22 * b)
		"pec":
			var u := _uz("ohen"); var s := 1.0 + (.05 * sin(t * 9.0) + .04 * sin(t * 13.7)) * b; u.scale = Vector3(s, s, 1.1);      # do hloubky se nezmenšuje, jinak zajede za černé pozadí a oheň bliká
			Mats.glow(u, (.55 + .35 * sin(t * 7.0)) * b); if L.u(global_position, 9.0): Zvuk.loop("ohen", .35 * b)
		"balonky": for i in 7: var u := _uz("b%d" % i); if u: u.rotation = Vector3(sin(t * .9 + i * 1.7), 0, cos(t * .75 + i * 2.3)) * (.05 + .07 * b)
		"hora_darku":
			for i in 4:
				var u := _uz("viko_%d" % i); var q := fposmod(t * .22 + i * .25, 1.0); var k := maxf(0.0, sin(minf(1.0, q * 3.0) * PI)) * b; u.position.y = _u["viko_%d" % i][1].y + .85 * k; u.rotation.z = .35 * k * (1 if i % 2 else -1)
				if k > .3 and _it != i and L.u(global_position, 11.0): _it = i; L.burst(u.global_position, Color.from_hsv(randf(), .6, 1), 14, "hvezda"); Zvuk.play("prasknuti", 1.7, -12)
		"pozvanka":
			for s in [["leva", -1.0], ["prava", 1.0]]: var u := _uz(s[0]); if u: var k := 1.0 - b; u.position = _u[s[0]][1] + Vector3(s[1] * .75 * k, 0, .35 * k * s[1]); u.rotation = Vector3(0, s[1] * -.35 * k, s[1] * -.16 * k)
## Kdo stojí na točně, jede s ní dokola.
func _vez(o: float) -> void:
	for h in L.hraci: if jezdec(h): var d := h.global_position - global_position; h.global_position += d.rotated(Vector3.UP, o) - d; h.dir = h.dir.rotated(Vector3.UP, o)
## Tichá zvonková melodie, když jsou děti poblíž.
func _hraj(dt: float, krok: float) -> void:
	_ton -= dt; if _ton > 0.0 or beh < .6: return
	_ton = krok; var n: Array = NAPEV.kolotoc if p.druh == "kolotoc" else NAPEV.gramodeska; var x: int = n[_it % n.size()]; _it += 1; if x >= 0 and L.u(global_position, 10.0) and not Zvuk.mluvi(): Zvuk.play("zvonek_%d" % (x + 1), 1.0, -13)
	if p.druh == "gramofon" and _it % 2 == 0 and L.u(global_position, 14.0): _nota()
func _nota() -> void:
	var l := Label3D.new(); l.text = "♪" if randf() < .5 else "♫"; l.font_size = 130; l.pixel_size = .006; l.outline_size = 26; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = Color.from_hsv(randf(), .55, 1); l.outline_modulate = Color(.25, .15, .35); L.add_child(l); l.global_position = _uz("trouba").global_position + Vector3(-.8, 1.4, .8); var g := l.global_position + Vector3(randf_range(-2.4, -.6), randf_range(1.2, 2.4), randf_range(.6, 2.4))
	var w := l.create_tween().set_parallel(); w.tween_property(l, "global_position", g, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT); w.tween_property(l, "modulate:a", 0.0, .8).set_delay(1.4); w.tween_property(l, "outline_modulate:a", 0.0, .8).set_delay(1.4); w.chain().tween_callback(l.queue_free)
