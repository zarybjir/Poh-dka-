class_name VolbaCesty
extends Vec
## Závěr 5-2: stránka končí a dál nic není. Děti si samy vyberou, kdo je odveze: velryba, drak, nebo vlak. Správná je každá odpověď.
const CO := [["velryba", .17, .75, 0.0, .10, 0.0], ["dracek", 1.7, 5.2, 1.5708, 2.0, -.5], ["vlak", .30, .95, 0.0, 1.0, -.2]]      # model, měřítko na podstavci, v letu, natočení po směru, výška sedla, posun sedla
var ns: Array[CestaKarta] = []
var _st := "nic"
var _v: Node3D
func setup() -> void: enabled = false; for q in L.things: if q is CestaKarta: q.vo = self; ns.append(q)
func zacalo() -> bool: return _st != "nic"
func vodit() -> Dictionary: return ns[1].vodit() if ns else {"v": self}
func tick(_dt: float) -> void: if _st == "nic" and near(4.4, 3.0) and L.ticho() and pl().is_on_floor(): _uvod()
func _uvod() -> void:
	_st = "uvod"; L.scena(global_position + Vector3(2.0, .8, 0)); L.zoom = 28.0; await L.cekej(.4); await L.rekni("t52_1"); for q in ns: q.ukaz(); await L.cekej(.3)
	await L.rekni("t52_2"); L.konec_sceny(); L.rada("t52_2", id); _st = "hra"
func vyber(k: CestaKarta) -> void:
	if _st != "hra": return
	_st = "jede"; var c: Array = CO[k.p.i]; Zvuk.play("vyreseno"); L.fountain(k.global_position + Vector3.UP * 1.4); for q in ns: q.schovej(q == k)
	L.scena(global_position + Vector3(4.0, 1.0, 0)); L.zoom = 30.0; _v = Mats.model(c[0], true); L.add_child(_v); _v.scale = Vector3.ONE * c[2]; _v.rotation.y = c[3]; var z := global_position + Vector3(4.6, 0, 0); _v.global_position = z + Vector3(-6, -9, 5); Zvuk.play("promena"); Zvuk.play({"velryba": "rozliti", "dracek": "drak_rev", "vlak": "pist"}[c[0]], 1.2 if c[0] == "dracek" else .9, -3)
	var w := create_tween(); w.tween_property(_v, "global_position", z, L.dl(1.1)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); await w.finished; await L.cekej(.3)
	_c = c; _pre = L.hraci.map(func(h): return h.global_position); w = create_tween(); w.tween_method(_nasedni, 0.0, 1.0, L.dl(.7)); await w.finished; for h in L.hraci: h.rig.squash(-.3); h.rig.pose = "sedi"
	var g := Vector3(p.kam[0], global_position.y, p.kam[1]); _o = z; _g = g; w = create_tween(); w.tween_method(_leti, 0.0, 1.0, L.dl(5.2)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await w.finished
	_pre = L.hraci.map(func(h): return h.global_position); w = create_tween(); w.tween_method(_seskoc, 0.0, 1.0, L.dl(.7)); await w.finished
	for h in L.hraci: h.safe = h.global_position; h.rig.pose = "stoj"; h.rig.squash(-.3)
	Zvuk.play("dopad"); L.malba.splash(g, 30.0, 16.0); L.cam.focus = g + Vector3.UP * .8; var u := _v; var t2 := u.create_tween(); t2.tween_property(u, "global_position", u.global_position + Vector3(9, 11, -9), 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t2.tween_callback(u.queue_free); await L.cekej(.5); await L.rekni("t52_3"); L.konec_sceny(); _st = "konec"; flag()
var _c := []
var _pre := []
var _o := Vector3.ZERO
var _g := Vector3.ZERO
var _sp := 0.0
func _sedlo(i: int) -> Vector3: return _v.global_position + Vector3(float(_c[5]) + (i - (L.hraci.size() - 1) * .5) * -.75, float(_c[4]), 0)
func _nasedni(q: float) -> void:
	for i in L.hraci.size(): var h: Hrac = L.hraci[i]; h.global_position = (_pre[i] as Vector3).lerp(_sedlo(i), q) + Vector3.UP * sin(q * PI) * 1.4; h.velocity = Vector3.ZERO; h.rig.rotation.y = PI * .5
func _leti(q: float) -> void:
	_v.global_position = _o.lerp(_g + Vector3(-3.4, 0, 0), q) + Vector3(0, sin(q * PI) * 3.4 + sin(q * 14.0) * .22, sin(q * TAU) * 1.3); _v.rotation.z = cos(q * PI) * .16 if _c[3] == 0.0 else 0.0; L.cam.focus = _v.global_position + Vector3.UP
	for i in L.hraci.size(): var h: Hrac = L.hraci[i]; h.global_position = _sedlo(i); h.velocity = Vector3.ZERO; h.rig.rotation.y = PI * .5
	if q > _sp: _sp += .11; L.malba.splash(Vector3(_v.global_position.x, _g.y, _v.global_position.z), 8.5, 14.0)      # let po prázdném papíru za sebou nechává barvy
	if randf() < .5: L.burst(_v.global_position + Vector3(-1.6, .4, randf_range(-.6, .6)), Color.from_hsv(q, .55, 1), 2, "hvezda")
func _seskoc(q: float) -> void:
	for i in L.hraci.size(): var h: Hrac = L.hraci[i]; h.global_position = (_pre[i] as Vector3).lerp(_g + Vector3(.6, .05, (i - (L.hraci.size() - 1) * .5) * .9), q) + Vector3.UP * sin(q * PI) * 1.3; h.velocity = Vector3.ZERO
func resit(b: Bot) -> void:
	await b.until(func(): return _st == "hra" and not L.talking, 40.0, "volba"); var q := ns[randi() % 3]; for i in 6: if _st == "hra": await b.at(q, -1.2, 0.0); await b.wait(.4)
	await b.flag(id, 60.0); await b.until(func(): return not L.talking, 40.0)
