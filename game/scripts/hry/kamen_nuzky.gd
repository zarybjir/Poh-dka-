class_name KamenNuzky
extends Hricka
## Kámen, nůžky, papír s permoníkem. Co drží za zády, prozradí stín na plátně. V posledním kole si to pořád rozmýšlí: platí, co je na plátně ve chvíli výběru.
const V := ["kamen", "nuzky", "papir"]      # každé porazí to další v pořadí
const VETA := {"kamen": "knp_k", "nuzky": "knp_n", "papir": "knp_p"}
var npc: Npc
var _st := {}             # stíny na plátně
var _ma := 0
var _min := -1
var _vyhry := 0
var _hv := []
var _busy := false
var _pr := 0.0
var _pl: Node3D
static func postav(l: Level, x: float, z: float, p_: Dictionary) -> KamenNuzky:
	var g: KamenNuzky = l.dej(KamenNuzky, x, z, p_)
	for i in 3: var q: Array = p_.stoly[i]; l.dej(Volba, q[0], q[1], {"co": i, "uzel": func(k: int) -> Node3D: return vec(V[k]), "jde": func() -> bool: return g._rek and not g._busy and not g.hotovo, "vyber": func(k: int, _h: Hrac): g._zapas(k)}).set_meta("knp", i)
	return g
static func _mi(me: Mesh, c: Color, mt := "hladka") -> MeshInstance3D: var q := MeshInstance3D.new(); q.mesh = me; q.material_override = Mats.get_mat(mt, true); Mats.tint(q, c); return q
## Kámen, nůžky nebo papír složené z jednoduchých tvarů, ať je poznat i stín.
static func vec(k: String) -> Node3D:
	var n := Node3D.new()
	match k:
		"kamen": for q in [[Vector3.ZERO, .40, .8], [Vector3(.27, -.08, .05), .27, .85], [Vector3(-.26, -.10, 0), .25, .8]]: var s := SphereMesh.new(); s.radius = q[1]; s.height = q[1] * 2; s.radial_segments = 7; s.rings = 4; var a := _mi(s, Color(.62, .60, .70), "kamen"); a.position = q[0]; a.scale.y = q[2]; n.add_child(a)
		"nuzky":
			for i in [-1, 1]:
				var r := Node3D.new(); r.rotation.z = .38 * i; n.add_child(r); var b := PrismMesh.new(); b.size = Vector3(.17, .74, .06); var a := _mi(b, Color(.82, .87, .95), "kov"); a.position = Vector3(0, .40, .02 * i); r.add_child(a)
				var o := TorusMesh.new(); o.inner_radius = .10; o.outer_radius = .19; o.rings = 18; o.ring_segments = 8; var c := _mi(o, Color("e2475a")); c.rotation.x = PI / 2; c.position = Vector3(0, -.22, 0); r.add_child(c)
		"papir":
			var b := BoxMesh.new(); b.size = Vector3(.66, .84, .03); n.add_child(_mi(b, Color(1, .98, .92), "papir"))
			for i in 4: var l := BoxMesh.new(); l.size = Vector3(.46 if i < 3 else .28, .035, .045); var a := _mi(l, Color("5b6fc4")); a.position = Vector3(0 if i < 3 else -.09, .24 - i * .15, 0); n.add_child(a)
	return n
func setup() -> void:
	enabled = false; _pl = Node3D.new(); add_child(_pl); _pl.rotation.y = -.785
	for i in [-1, 1]: var c := CylinderMesh.new(); c.top_radius = .07; c.bottom_radius = .09; c.height = 2.9; var t_ := _mi(c, Color("8a5a34"), "drevo"); t_.position = Vector3(1.42 * i, 1.45, 0); _pl.add_child(t_)
	var b := BoxMesh.new(); b.size = Vector3(2.7, 2.1, .05); var pl_ := MeshInstance3D.new(); pl_.mesh = b; pl_.material_override = Fx.glow_mat(Color(1, .90, .66), .95, false); pl_.position.y = 1.65; _pl.add_child(pl_)
	solid(Vector3(2.0, 2.2, .5), Vector3(0, 1.1, 0)).rotation.y = -.785; var tm := Fx.plna(Color(.16, .09, .20))
	for i in 3:
		var o := Node3D.new(); o.position = Vector3(0, 1.62, .06); o.scale = Vector3(1.75, 1.75, .03); _pl.add_child(o); var q := vec(V[i]); o.add_child(q); for w in q.find_children("*", "MeshInstance3D", true, false): w.material_override = tm; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_st[i] = q; o.visible = false
	for i in _cil(): var h := model("tvar_hvezda", true, _pl); h.scale = Vector3.ONE * .55; h.position = Vector3((i - (_cil() - 1) * .5) * .7, 2.95, 0); Mats.tint(h, Color(.45, .42, .50)); _hv.append(h)
	_nove()
var _cile := 0            # podle obtížnosti na začátku stránky, tolik je i hvězd
func _cil() -> int:
	if _cile == 0: _cile = int(p.get("kol", Hra.diff(2, 3, 3)))
	return _cile
func _posledni() -> bool: return _vyhry == _cil() - 1
func _nove() -> void: var a := [0, 1, 2]; a.erase(_min); _ma = a[randi() % a.size()]; _min = _ma; _pr = 0.0
func tick(dt: float) -> void:
	var hr := on() and not hotovo
	if hr and not _busy and not hraji().is_empty() and not L.talking: uvod("knp_0")
	if hr and _rek and not _busy and _posledni():      # rozmýšlí si to
		_pr += dt
		if _pr > float(Hra.diff(2.6, 1.9, 1.3)): _pr = 0.0; _ma = (_ma + 1) % 3; Zvuk.play("kresleni_1", 1.3, -6, global_position); if npc: npc.rig.squash(.15)
	for i in 3: _st[i].get_parent().visible = hr and _rek and i == _ma and not _busy; _st[i].rotation = Vector3(0, sin(t * 1.6) * .5, sin(t * 2.3) * .07)
## 1 = hráč vyhrál, 0 = stejné, -1 = prohrál
static func vysledek(a: int, b: int) -> int: return 0 if a == b else 1 if (a + 1) % 3 == b else -1
func _zapas(k: int) -> void:
	_busy = true; var o := vysledek(k, _ma); var str_: Volba = null; for q in L.things: if q is Volba and q.get_meta("knp", -1) == k: str_ = q
	var kam := global_position + Kamera.DIR * 1.0 + Vector3.UP * 1.7; L.scena(global_position + Vector3.UP * 1.2 + Kamera.DIR * .6); L.zoom = 17.0; await L.rekni("knp_2", npc)
	var a := vec(V[k]); var b := vec(V[_ma]); for q in [a, b]: L.add_child(q); q.rotation.y = -.785; q.scale = Vector3.ONE * 1.1
	a.global_position = str_.global_position + Vector3.UP * 1.2; b.global_position = global_position + Vector3.UP * 1.6 - Kamera.DIR * .4; str_.u.visible = false
	var tw := create_tween().set_parallel(); tw.tween_property(a, "global_position", kam - Kamera.right() * .85, L.dl(.45)).set_trans(Tween.TRANS_BACK); tw.tween_property(b, "global_position", kam + Kamera.right() * .85, L.dl(.45)).set_trans(Tween.TRANS_BACK); await tw.finished; await L.cekej(.35)
	var vit := a if o >= 0 else b; var por := b if o >= 0 else a; var t2 := create_tween(); t2.tween_property(vit, "global_position", kam, L.dl(.16)).set_ease(Tween.EASE_IN); await t2.finished; Zvuk.play("bedna_dopad", 1.3); L.cam.shake = .3; L.burst(kam, Color(1, .9, .5), 14, "hvezda")
	if o != 0: var t3 := create_tween().set_parallel(); t3.tween_property(por, "scale", Vector3.ONE * .02, L.dl(.3)); t3.tween_property(por, "rotation:z", 5.0, L.dl(.3)); t3.tween_property(vit, "scale", Vector3.ONE * 1.6, L.dl(.3)).set_trans(Tween.TRANS_BACK); await L.rekni(VETA[V[k if o > 0 else _ma]])
	if o > 0:
		var h: Node3D = _hv[_vyhry]; _vyhry += 1; Mats.tint(h, Color(1, .82, .25)); Mats.glow(h, .5); var t4 := create_tween(); t4.tween_property(h, "scale", Vector3.ONE * .95, .12); t4.tween_property(h, "scale", Vector3.ONE * .55, .25); Zvuk.play("spravne", 1.0 + .12 * _vyhry)
		if npc: npc.rig.play("au", .5)
		if _vyhry < _cil(): await L.rekni("knp_ano" if not _posledni() else "knp_posl", npc)
	elif o < 0: Zvuk.play("spatna_barva"); if npc: npc.rig.play("hod", .5); npc.rig.squash(.4)
	if o < 0: await L.rekni("knp_ne", npc)
	elif o == 0: await L.rekni("knp_st", npc)
	for q in [a, b]: q.queue_free()
	str_.u.visible = true; L.konec_sceny(); _nove(); _busy = false
	if _vyhry >= _cil(): vyhra(global_position)
func vodit() -> Dictionary:
	if _rek and not _busy and Game.diff == 0: for q in L.things: if q is Volba and vysledek(int(q.get_meta("knp", 0)), _ma) == 1: return {"v": q, "u": "pouzit", "tx": "tohle vyhraje"}
	return {"v": self, "tx": "podívat se na stín"}
func resit(b: Bot) -> void:
	await b.until(func(): return _rek, 15.0, "kámen")
	for i in 12:
		if hotovo or b.fail != "": break
		await b.until(func(): return not _busy and not L.talking, 20.0); if hotovo: break
		var k := (_ma + 2) % 3; var s: Volba = null; for q in L.things: if q is Volba and q.get_meta("knp", -1) == k: s = q
		await b.go(s.global_position.x + .75, s.global_position.z - .75 if false else s.global_position.z + .95, .3); await b.until(func(): return vysledek(k, _ma) > 0, 9.0, "stín"); await b.use(s.global_position.x, s.global_position.z); await b.wait(.3)
	await b.flag(id)
