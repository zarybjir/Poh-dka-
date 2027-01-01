class_name Hon
extends Vec
## Honička: něco velkého žene hráče po trase dopředu. druh: "balvan", "lavina", "guma".
## trasa [[x,z],...], start = [x,z,r] kde se spustí, rychlost, po = funkce na konci, veta, id. Koho dožene, toho popostrčí dopředu.
var body: Array[Vector3] = []
var dl_ := []
var cel := 0.0
var s := 0.0
var bezi := false
var hotovo := false
var _ceka := false
var _v := 0.0
var _cd := 0.0
var _kus := []
var _st := 0.0
var _um := 0.0
func setup() -> void:
	for b in p.trasa: body.append(Vector3(b[0], L.base_y(b[0], b[1]), b[1]))
	for i in body.size(): dl_.append(0.0 if i == 0 else dl_[i - 1] + Vector2(body[i].x - body[i - 1].x, body[i].z - body[i - 1].z).length())
	cel = dl_[-1]; m = Node3D.new(); m.top_level = true; add_child(m); m.visible = false
	match p.druh:
		"balvan": var q := model("skala_1", true, m); q.scale = Vector3.ONE * 1.35; var a := _obal(q); q.scale *= 2.5 / maxf(a.size.x, a.size.y); a = _obal(q); q.position = -a.get_center(); _kus.append(q)
		"lavina":
			for i in 15:
				var q := MeshInstance3D.new(); var k := SphereMesh.new(); k.radius = randf_range(.6, 1.25); k.height = k.radius * 2.0; k.radial_segments = 16; k.rings = 8; q.mesh = k; q.material_override = Mats.get_mat("snih", true); m.add_child(q); q.position = Vector3(randf_range(-2.4, 2.4), k.radius * .4 + randf() * 1.6, randf_range(-2.6, .2) - (i % 3) * .5); q.set_meta("o", q.position); _kus.append(q)
		"guma": m.add_child(Hon.gumak())
	Mats.pruhledna(m)      # honí zezadu a kamera se dívá přes něj: hrdina nesmí zmizet
## Obří ruka, která drží gumu. Míří po ose +Z.
static func gumak() -> Node3D:
	var n := Node3D.new(); var r := Ruka.new(); n.add_child(r); r.sevreni = .8; r.position = Vector3(0, 2.6, -1.0); r.scale = Vector3.ONE * 1.1; r.rotation = Vector3(.9, 0, 0)
	for i in 2: var g := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = [Vector3(1.5, 1.0, 2.2), Vector3(1.54, 1.04, 1.1)][i]; g.mesh = b; g.material_override = Mats.get_mat("hladka", true); Mats.tint(g, [Color("ff9db0"), Color("5b8fd8")][i]); g.position = Vector3(0, .6, -.75 * i); n.add_child(g)
	return n
func _obal(q: Node3D) -> AABB:
	var a := AABB(); var f := true
	for n in q.find_children("*", "MeshInstance3D", true, false) + ([q] if q is MeshInstance3D else []): var b: AABB = (n as Node3D).get_relative_transform_to(q) * (n as MeshInstance3D).get_aabb() if false else Transform3D(Basis.from_scale(q.scale), Vector3.ZERO) * (n as MeshInstance3D).get_aabb(); a = b if f else a.merge(b); f = false
	return a
func bod(d: float) -> Vector3:
	d = clampf(d, 0, cel)
	for i in range(1, body.size()): if d <= dl_[i]: return body[i - 1].lerp(body[i], (d - dl_[i - 1]) / maxf(.01, dl_[i] - dl_[i - 1]))
	return body[-1]
## Kde na trase je místo q.
func kde(q: Vector3) -> float:
	var b := 1e9; var r := 0.0
	for i in range(1, body.size()):
		var a := Vector2(body[i - 1].x, body[i - 1].z); var c := Vector2(body[i].x, body[i].z); var z := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), a, c); var d := z.distance_to(Vector2(q.x, q.z))
		if d < b: b = d; r = dl_[i - 1] + a.distance_to(z)
	return r
func spust() -> void:
	bezi = true; s = p.get("naskok", 0.0); m.visible = true; m.global_position = bod(s); L.cam.shake = .7; Zvuk.play(p.druh); Zvuk.music("honicka"); if id != "": L.set_flag(id + "_bezi", true)
	if not L.rychle() and p.has("ukaz"): L.scena(bod(s) + Vector3.UP); L.zoom = 26.0; await L.cekej(1.1); L.konec_sceny()
	if p.has("veta"): L.jiskra_say(p.veta)
func tick(dt: float) -> void:
	if hotovo or not on(): return
	if not bezi:
		var o: Array = p.start; for h in L.hraci: if not h.dead and Vector2(h.global_position.x - o[0], h.global_position.z - o[1]).length() < o[2] and h.is_on_floor() or not h.dead and p.has("cara") and h.global_position.x > o[0] and h.global_position.x < o[0] + 4.0 and absf(h.global_position.z - o[1]) < 4.5 and h.is_on_floor(): spust(); break
		return
	if L.talking: return
	var zadni := 1e9; for h in L.hraci: if not h.dead: zadni = minf(zadni, kde(h.global_position))
	if zadni > 1e8: _ceka = true; return
	if _ceka: _ceka = false; s = clampf(zadni - Hra.diff(6.5, 5.0, 4.0), 0.0, s)   # po návratu z pádu má hráč náskok
	var od := zadni - s; var v0: float = p.get("rychlost", 4.0) * Hra.diff(.62, .86, 1.0) + s * float(p.get("zrychl", 0.0))
	# na nejlehčí obtížnost zpomalí, když je blízko, a hráče nepustí z dohledu
	var k := 1.0; if od > 8.0: k = 1.9
	elif od < 3.2: k = Hra.diff(.35, .8, 1.0)
	_v = lerpf(_v, v0 * k if _st <= 0.0 else 0.0, dt * 4.0); _st -= dt; _cd -= dt; s = minf(cel, s + _v * dt); var c := bod(s); var pred := bod(s + .6) - bod(s - .1); m.global_position = c; if pred.length() > .01: m.rotation.y = lerp_angle(m.rotation.y, atan2(pred.x, pred.z), .15)
	Zvuk.loop(p.druh, clampf(1.2 - od * .07, .3, 1.0)); L.cam.shake = maxf(L.cam.shake, clampf(.34 - od * .03, .05, .3)); _um += _v * dt
	match p.druh:
		"balvan": m.position.y += 1.2; var q: Node3D = _kus[0]; q.position = Vector3.ZERO; m.get_child(0).rotate_x(_v * dt / 1.2)
		"lavina": for i in _kus.size(): var o: Vector3 = _kus[i].get_meta("o"); _kus[i].position = o + Vector3(0, absf(sin(t * 5.0 + i * 1.7)) * .7, sin(t * 3.0 + i) * .4); _kus[i].rotation.x = t * 4.0 + i
		"guma": m.position += Basis(Vector3.UP, m.rotation.y) * Vector3(sin(t * 11.0) * 1.0, 0, 0)
	if _um > .8:
		_um = 0.0
		match p.druh:
			"balvan": L.dust(c + Vector3(randf_range(-1, 1), .1, 0), 6)
			"lavina": Fx.burst(L, c + Vector3(randf_range(-2, 2), .8, 0), Color(1, 1, 1), 10, "prach", 3.4, .7)
			"guma": L.malba.smaz(c, 3.6, true); L.malba.smaz(c, 2.3); _gumuj(c); Fx.burst(L, c + Vector3.UP * .3, Color("ff9db0"), 8, "prach", 2.4, .16)
	for h in L.pesi():
		if h.dead or h.frozen: continue
		var q: Vector3 = h.global_position - c; if Vector2(q.x, q.z).length() < 1.7 and q.y > -.8 and q.y < 2.6 and _cd <= 0.0 and kde(h.global_position) - s < 1.6: _dostal(h)
	if zadni >= cel - .6 or s >= cel - .3: _konec()
## Guma vymaže i věci kolem cesty. Když honička skončí, všechno se zase dokreslí.
var _pryc := []
func _gumuj(c: Vector3) -> void:
	for k in L.things: if k is Kalamar: k.vysaj(c, 1.7)
	for k in L.things: if k is Kulisa and k.m and not k in _pryc and Vector2(k.global_position.x - c.x, k.global_position.z - c.z).length() < 4.6: _pryc.append(k); L.kresli(k.m, .7, 1.0, 0.0, false)
func _dokresli() -> void:
	for k in _pryc: if is_instance_valid(k): L.kresli(k.m, 1.4, 0.0, 1.0, k == _pryc[0])
	_pryc.clear()
	if p.druh == "guma": var x := 0.0; while x <= s + 3.0: L.malba.obnov(bod(minf(x, cel)), 6.0); x += 4.0
func _dostal(h: Hrac) -> void:
	# ve více hráčích odnese chyceného bublina k tomu, kdo ještě běží; konec je, až když neběží nikdo
	if p.has("chycen") and L.parak(h): h.za(L.parak(h), true); _st = .8; L.cam.shake = .6; Zvuk.play("au"); return
	if p.has("chycen"): bezi = false; hotovo = true; p.chycen.call(h); return
	_cd = 1.2; _st = Hra.diff(1.5, 1.0, .7); var d := bod(s + 3.0) - bod(s); h.velocity = d.normalized() * 7.5 + Vector3.UP * 6.5; h._busy = .45; h._vy = 0; h.inv = maxf(h.inv, 1.6); h.rig.play("au", .4); Zvuk.play("au"); L.cam.shake = .6
	h.ztrata()
func _konec() -> void:
	hotovo = true; bezi = false; _dokresli(); L.cam.shake = .8; var c := m.global_position; Zvuk.play("bedna_dopad", .5); flag(); Zvuk.music(Game.WORLDS[L.world])
	if p.has("po"): p.po.call()
	match p.druh:
		"balvan": L.burst(c, Color(.6, .55, .75), 30, "prach"); m.visible = false
		"lavina": var tw := m.create_tween(); tw.tween_property(m, "scale", Vector3(1.3, .05, 1.3), 1.2).set_trans(Tween.TRANS_SINE); tw.tween_callback(func(): m.visible = false)
		"guma": var tw := m.create_tween(); tw.tween_property(m, "position:y", c.y + 14.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); tw.tween_callback(func(): m.visible = false)
## Návrat ke kašně začne honičku znovu.
func respawn() -> void: if bezi: bezi = false; _dokresli(); m.visible = false; s = 0.0; _v = 0.0; Zvuk.music(Game.WORLDS[L.world])
