class_name Kalamar
extends Vec
## Kalamář: kdo si do něj namočí štětec, tomu se nad prázdnem kreslí pod nohama cesta z inkoustu. Ostatní po ní mohou jít také.
## ukaz = Jiskra nejdřív předvede, jak se cesta kreslí.
## Inkoust vydrží jen kolem kalamáře a naznačené trasy, dál od nich na pevné zemi vyschne.
## metry = kolik cesty nakreslí, schne = za kolik sekund se kus cesty vypije, naznak [[x,z],...] = čárkovaný návrh trasy, y = výška cesty.
const KROK := .5
var _zb := {}          # hráč → zbývající metry
var _kap := {}         # hráč → kapka nad hlavou
var _cary := []        # [uzel, stáří]
var _na: Node3D
var _y := 0.0
var _max := 0.0
var pouzito := false
func setup() -> void:
	m = model("brk_velky", true); m.scale = Vector3.ONE * p.get("mer", .42); reach = .5; solid(Vector3(.9, 1.0, .9), Vector3(0, .5, 0)); _y = p.get("y", global_position.y); _max = p.get("metry", 8.0) * Hra.diff(1.7, 1.2, 1.0)
	if p.has("naznak"): _navrh()
func _navrh() -> void:
	_na = Node3D.new(); add_child(_na); _na.top_level = true; _na.global_transform = Transform3D.IDENTITY; var b: Array = p.naznak; var z := .0
	for i in range(1, b.size()):
		var a := Vector3(b[i - 1][0], _y, b[i - 1][1]); var c := Vector3(b[i][0], _y, b[i][1]); var l := a.distance_to(c)
		while z < l: var q := MeshInstance3D.new(); var s := BoxMesh.new(); s.size = Vector3(.12, .03, .42); q.mesh = s; q.material_override = Fx.glow_mat(Color(1, .97, .86), .9, false); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _na.add_child(q); q.position = a.lerp(c, z / l) + Vector3.UP * .05; q.rotation.y = atan2(c.x - a.x, c.z - a.z); z += .85
		z -= l
func can_use(q: Hrac) -> bool: return on() and q.held == null and float(_zb.get(q, 0.0)) < _max * .9
func use(q: Hrac) -> void: _namoc(q)
func paintable() -> bool: return on()
func painted(q: Hrac) -> void: if can_use(q): _namoc(q)
func _namoc(q: Hrac) -> void:
	for k in L.things: if k is Kalamar and k != self and k._zb.has(q): k._dopsal(q, false)
	_zb[q] = _max; pouzito = true; q.nakres = self; pop(1.0); Zvuk.play("namoceni", .8); Zvuk.play("skrt", 1.2, -4); L.burst(global_position + Vector3.UP * 1.2, Color("2a1c66"), 18); Game.rumble(.2, .3, .15)
	if Game.diff < 2: L.jiskra_say("kalamar_2", true)
	var t2 := m.create_tween(); t2.tween_property(m, "scale", m.scale * Vector3(1.15, .85, 1.15), .1); t2.tween_property(m, "scale", Vector3.ONE * p.get("mer", .42), .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not _kap.has(q): var k := Mats.model("kapka", true); Mats.tint(k, Color("26345c")); q.add_child(k); _kap[q] = k
	var b := q.brush.find_child("barva", true, false); if b: Mats.tint(b, Color("141c38"))
	flag()
func _dopsal(q: Hrac, zvuk := true) -> void:
	_zb.erase(q); if _kap.has(q): _kap[q].queue_free(); _kap.erase(q)
	if is_instance_valid(q): q.set_color(q.color); if q.nakres == self: q.nakres = null
	if zvuk: Zvuk.play("vysati", 1.3, -6); if Game.diff < 2: L.jiskra_say("kalamar_dosel", true)
func _pryc(g: Vector3) -> bool: return Vector2(g.x - global_position.x, g.z - global_position.z).length() > (6.5 if p.has("naznak") else 12.0) and p.get("naznak", []).all(func(b): return Vector2(g.x - b[0], g.z - b[1]).length() > 6.5)
func _pevne(q: Vector3) -> bool: return L.is_floor(q.x, q.z) and absf(L.floor_at(q.x, q.z) - _y) < .3
func _cara(q: Vector3, r: float) -> bool:
	for c in _cary: if c[1] >= 0.0 and Vector2(c[0].position.x - q.x, c[0].position.z - q.z).length() < r: return true
	return false
## Jiskra se namočí a proletí trasu, inkoust za ní hned mizí. Není pevný, projít jde až po vlastní cestě.
func _predved() -> void:
	_uk = true; var j := L.jiskra; j.predvadi = global_position + Vector3.UP * 1.5; await L.cekej(.8); j.predvadi = global_position + Vector3.UP * .9; await L.cekej(.3); pop(1.0); Zvuk.play("namoceni", 1.2); L.burst(global_position + Vector3.UP * 1.2, Color("18223f"), 14); await L.cekej(.25)
	var b: Array = p.naznak
	for i in range(1, b.size()):
		var a := Vector3(b[i - 1][0], _y, b[i - 1][1]); var c := Vector3(b[i][0], _y, b[i][1]); var n := int(a.distance_to(c) / .55)
		for k in n + 1:
			if pouzito or not is_inside_tree(): break
			var g := a.lerp(c, float(k) / maxi(1, n)); j.predvadi = g + Vector3.UP * .75; var q := Cara.new(); L.add_child(q); q.global_position = g; q.setup(); q.collision_layer = 0; q.scale = Vector3(.75, 1, .75); Zvuk.play("stetec", randf_range(1.5, 1.8), -12); get_tree().create_timer(1.3, false).timeout.connect(func(): if is_instance_valid(q): q.pryc())
			await L.cekej(.16)
	j.predvadi = null
var _uk := false
func tick(dt: float) -> void:
	if id != "" and pouzito and p.has("naznak") and not L.get_flag(id + "_pres"): var e: Array = p.naznak[-1]; if L.hraci.any(func(h): return h.is_on_floor() and Vector2(h.global_position.x - e[0], h.global_position.z - e[-1]).length() < 1.9 and L.is_floor(h.global_position.x, h.global_position.z)): L.set_flag(id + "_pres", true)
	if p.get("ukaz", false) and not _uk and not pouzito and on() and near(5.0, 3.0) and not L.talking: _predved()
	if _na: _na.visible = _zb.is_empty() and on() and near(12.0, 4.0); if _na.visible: for i in _na.get_child_count(): _na.get_child(i).scale = Vector3.ONE * (.75 + .35 * maxf(0.0, sin(t * 4.0 - i * .6)))
	for q: Hrac in _zb.keys():
		if not is_instance_valid(q): _zb.erase(q); continue
		var k: float = _zb[q] / _max; _kap[q].position = Vector3(0, 1.62 + sin(t * 3.0) * .04, 0); _kap[q].scale = Vector3.ONE * (.35 + .75 * k); _kap[q].rotation.y = t * 1.5
		if q.dead: _dopsal(q, false); continue
		var g := q.global_position; if _pryc(g) and L.is_floor(g.x, g.z): _dopsal(q, false); Zvuk.play("vysati", 1.3, -10); continue
		if g.y < _y - .3 or g.y > _y + 1.1 or q.velocity.y > .5: continue
		var v := Vector3(q.velocity.x, 0, q.velocity.z); var s := v.limit_length(1.0)
		for o: float in [0.0, .62]:
			var c := g + s * o; if _zb.get(q, 0.0) > 0.0 and not _pevne(c) and not _cara(c, .5): _tahni(c, s); _zb[q] -= KROK
		if _zb[q] <= 0.0: _dopsal(q)
	var sch: float = p.get("schne", 7.0) * Hra.diff(2.2, 1.3, 1.0)
	for c in _cary.duplicate():
		var u := false; if Game.diff < 2: for h in L.hraci: if absf(h.global_position.y - _y) < .4 and Vector2(h.global_position.x - c[0].position.x, h.global_position.z - c[0].position.z).length() < (2.6 if Game.diff == 0 else 1.1): u = true
		if not u: c[1] += dt
		if c[1] > sch: _smaz(c)
		elif c[1] > sch - 1.2: c[0].position.y = _y + sin(c[1] * 34.0) * .02
func _tahni(c: Vector3, s: Vector3) -> void:
	var n := Cara.new(); L.add_child(n); n.global_position = Vector3(c.x, _y, c.z); n.rotation.y = atan2(s.x, s.z) if s.length() > .1 else 0.0; n.setup(); _cary.append([n, 0.0]); Zvuk.play("stetec", randf_range(1.2, 1.5), -9)
func _smaz(c: Array) -> void: _cary.erase(c); c[0].pryc()
## Vypravěč cestu vysaje (pijavý papír, guma).
func vysaj(o: Vector3, r: float) -> void: for c in _cary.duplicate(): if c[0].global_position.distance_to(o) < r: _smaz(c)
func respawn() -> void: for c in _cary.duplicate(): _smaz(c)
## Jeden dotek štětce: mokrá skvrna s papírovým okrajem a stékajícími kapkami.
class Cara extends AnimatableBody3D:
	var _m: Node3D
	static var _me: Array = []
	func _init() -> void: sync_to_physics = false
	static func _kolo(r: float, h: float, zub: float, se: int) -> Mesh:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 28; st.set_color(Color.WHITE); var P := []; var ra := RandomNumberGenerator.new(); ra.seed = se; var f := [ra.randf() * TAU, ra.randf() * TAU]
		for i in n: var a := TAU * i / n; var q := r * (1.0 + zub * (sin(a * 3.0 + f[0]) * .5 + sin(a * 7.0 + f[1]) * .35)); P.append(Vector3(cos(a) * q, 0, sin(a) * q))
		for i in n:
			var a: Vector3 = P[i]; var b: Vector3 = P[(i + 1) % n]; var u := Vector3.UP * h; var a1 := a * .86 + u; var b1 := b * .86 + u
			for t: Array in [[u, a1, b1], [a1, a, b], [a1, b, b1], [a, a * .8 - u, b * .8 - u], [a, b * .8 - u, b]]:
				for k: int in [0, 1, 2]: st.set_normal(Vector3.UP if t[0] == u else (t[k] as Vector3).normalized() * .8 + Vector3.UP * .3); st.add_vertex(t[k])
		st.generate_normals(); return st.commit()
	func setup() -> void:
		if _me.is_empty(): for i in 4: _me.append([_kolo(.80, .05, .10, i + 1), _kolo(.93, .03, .09, i + 1)])
		collision_layer = 1; collision_mask = 0; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(1.35, .3, 1.35); c.shape = s; c.position.y = -.15; add_child(c)
		_m = Node3D.new(); add_child(_m); _m.rotation.y = randf() * TAU; var v: Array = _me[randi() % 4]
		for i in 2: var q := MeshInstance3D.new(); q.mesh = v[i]; q.material_override = Mats.get_mat("lesk.louze" if i == 0 else "hladka.ciste", true); Mats.tint(q, [Color("18223f"), Color(1, .97, .88)][i]); q.position.y = [-.02, -.09][i]; _m.add_child(q)
		for i in 3: var q := MeshInstance3D.new(); var k := SphereMesh.new(); k.radius = .07 + .03 * i; k.height = .5; k.radial_segments = 10; k.rings = 6; q.mesh = k; q.material_override = Mats.get_mat("lesk.inkoust", true); Mats.tint(q, Color("18223f")); q.position = Vector3(cos(i * 2.3) * .5, -.25, sin(i * 2.3) * .5); _m.add_child(q); var tw := q.create_tween(); q.scale.y = .2; tw.tween_property(q, "scale:y", randf_range(.7, 1.7), 1.6).set_trans(Tween.TRANS_SINE)
		_m.scale = Vector3(.1, 1, .1); var t := _m.create_tween(); t.tween_property(_m, "scale", Vector3.ONE, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func pryc() -> void: collision_layer = 0; var t := _m.create_tween(); t.tween_property(_m, "scale", Vector3(.02, .3, .02), .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); t.tween_callback(queue_free)
