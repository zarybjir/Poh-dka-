class_name Klubka
extends Hricka
## Zamotaná klubka: po zemi vede několik propletených nití, jen první z nich drží postava. Kdo po ní jde krok za krokem, tomu se pod nohama vybarvuje až ke klubku.
## drzi = [x, z] postavy, která drží konec první nitky v ruce. nitky = [[[x,z], …], …], první je správná, začíná u postavy a končí klubkem. kdyz = kdy začít.
var _b := []           # body všech nití
var _kl := []
var _zl: Stuha
var _pod := []         # podklad správné nitky
var _drz := []         # kus nitky od ruky postavy na zem
var _k := 0
var _ticho := 0.0
const PRIZE := [["fff2dc", "c9a98a"], ["fbe4d6", "c79a8c"], ["e9f0dc", "a9b896"], ["f0e0f0", "b99cb8"]]
func setup() -> void:
	enabled = false
	for i in p.nitky.size():
		var b := Stuha.krivka(p.nitky[i], global_position.y); _b.append(b); var y: float = .035 + i * .016
		var s1 := Stuha.nova(self); var s2 := Stuha.nova(self); s1.kresli(b, .30, Color("5b4038"), y); s2.kresli(b, .19, Color(PRIZE[i][0]), y + .007, Color(PRIZE[i][1])); if i == 0: _pod = [s1, s2]
		var q := model("klubko", true); q.scale = Vector3.ONE * .82; q.global_position = b[-1] + Vector3.UP * .05; Mats.flash(q, Color(Color(PRIZE[i][0]), .85)); _kl.append(q)
		var u := q.find_child("koule", true, false); q.set_meta("stred", u if u else q)
	_zl = Stuha.nova(self); if p.has("drzi"): _drzena()
## Konec nitky od ruky postavy až na zem a první kousek po zemi svítí, aby bylo jasné, která to je.
func _drzena() -> void:
	var a := Vector3(p.drzi[0], global_position.y + .62, p.drzi[1]); var z: Vector3 = _b[0][0]; a += (z - a).slide(Vector3.UP).normalized() * .34; var o := a
	for i in range(1, 9):
		var k := i / 8.0; var q := a.lerp(z, k); q.y = lerpf(a.y, z.y + .08, k) - sin(k * PI) * .10; var u := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .05; c.bottom_radius = .05; c.height = o.distance_to(q) + .04; c.radial_segments = 8; u.mesh = c; u.material_override = Fx.glow_mat(Color("ff8a3c"), .6); u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(u); _drz.append(u)
		u.global_position = (o + q) * .5; u.quaternion = Quaternion(Vector3.UP, (q - o).normalized()); o = q
	_k = mini(5, _b[0].size() - 1); _zl.kresli(_b[0].slice(0, _k + 1), .24, Color("ff8a3c"), .035 + _b.size() * .016 + .01, Color("ffc23c"))
## Klubko se točí na místě kolem svislé osy a kýve se kolem středu (uzel koule), aby neprojelo podlahou.
func _stred(i: int) -> Node3D: return _kl[i].get_meta("stred")
func _r(h: Hrac) -> float: return .95 if h.um < 0 else float(Hra.diff(.75, .62, .52))
func tick(dt: float) -> void:
	if hotovo or not on() or L.talking: return
	if not _rek and L.ticho(): _rek = true; L.jiskra_say("klub_0"); rec = "klub_0"; L.rada("klub_0", id)
	_ticho -= dt; var b: Array = _b[0]; var z := _k
	for h in hraji():
		for i in 4: if _k < b.size() - 1 and Vector2(h.global_position.x - b[_k + 1].x, h.global_position.z - b[_k + 1].z).length() < _r(h): _k += 1
		for i in range(1, _kl.size()):
			if _ticho <= 0.0 and Vector2(h.global_position.x - b[_k].x, h.global_position.z - b[_k].z).length() > 1.3 and Vector2(h.global_position.x - _b[i][-1].x, h.global_position.z - _b[i][-1].z).length() < 1.0:
				_ticho = 7.0; Zvuk.play("spatna_barva", 1.2, -5); zvolej("klub_ne"); var q := _stred(i); var w := create_tween(); for j in 4: w.tween_property(q, "rotation:z", .3 * (1 if j % 2 else -1), .08)
				w.tween_property(q, "rotation:z", 0.0, .08)
		var c: Vector3 = b[-1]      # ke správnému klubku přišel rovnou, ne po nitce
		if _ticho <= 0.0 and _k < b.size() - 12 and Vector2(h.global_position.x - c.x, h.global_position.z - c.z).length() < 1.0: _ticho = 9.0; Zvuk.play("spravne", 1.3, -8); zvolej("klub_0"); var w := create_tween(); for j in 4: w.tween_property(_kl[0], "scale", Vector3.ONE * (1.05 if j % 2 == 0 else .82), .12)
	_stred(0).rotation.y = lerpf(_stred(0).rotation.y, _k * .3, minf(1.0, dt * 9.0))
	if _k == z: return
	_zl.kresli(b.slice(0, _k + 1), .24, Color("ff8a3c"), .035 + _b.size() * .016 + .01, Color("ffc23c"))
	if _k / 5 != z / 5: Zvuk.play("zvonek_%d" % (1 + mini(5, _k * 6 / b.size())), 1.0 + .3 * float(_k) / b.size(), -7); L.burst(b[_k] + Vector3.UP * .15, Color(1, .8, .35), 4, "hvezda")
	if _k >= b.size() - 1: _konec()
## Klubko si navine svou nitku od konce v ruce postavy až k sobě.
func _navin(f: float) -> void:
	var b: Array = _b[0]; var k := int(f * b.size()); for i in _drz.size(): _drz[i].visible = f * 20.0 < float(i)
	for s in _pod: s.visible = false
	_zl.kresli(b.slice(k), .24, Color("ff8a3c"), .035 + _b.size() * .016 + .01, Color("ffc23c")); _stred(0).rotation.y += .22
## Klubko trhne sebou a zmizí nahoru: nitka vede někam k nebi.
func _konec() -> void:
	vyhra(_b[0][-1]); var q: Node3D = _kl[0]; var o := q.global_position; var n := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = Vector3(.04, 22.0, .04); n.mesh = x; n.material_override = Nitky.mat(); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.add_child(n); n.position.y = 11.3; n.visible = false; n.rotation = Vector3.ZERO; _stred(0).rotation = Vector3.ZERO
	var w := create_tween(); w.tween_method(_navin, 0.0, 1.0, L.dl(1.5)); w.tween_property(q, "global_position", o + Vector3.UP * .9, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); w.tween_interval(.5); w.tween_callback(func(): Zvuk.play("nitka", .8); n.visible = true); w.tween_property(q, "global_position", o + Vector3.UP * 16.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); w.tween_callback(q.queue_free)
func vodit() -> Dictionary: return {"v": self, "o": _b[0][mini(_k + 6, _b[0].size() - 1)] - global_position, "tx": "jít po nitce"}
func resit(b: Bot) -> void:
	await b.until(func(): return on() and _rek, 40.0, "klubka"); var q: Array = _b[0]; await b.go(q[0].x, q[0].z, .6)
	while not hotovo and b.fail == "": var c: Vector3 = q[mini(_k + 5, q.size() - 1)]; await b.go(c.x, c.z, .35)
	await b.flag(id)
