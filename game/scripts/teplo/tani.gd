class_name Tani
extends Vec
## Vrchol 4-3: kamarádi nesli králi něco teplého a cestou zmrzli. Děti je vysekají z ledu, každý dá králi svůj dar a s každým darem kus paláce roztaje. Pod sněhem byla celou dobu louka.
const KDO := [["snehulak", "klubko", 1.1, 30.0], ["medved", "med_hrnec", 1.0, 112.0], ["jezek", "jablko", 1.5, 205.0], ["kotatko", "polstare", 1.6, 318.0]]
var kral: Rig
var ls: Array[LedovyKamarad] = []
var _st := "nic"
var _n := 0
var _e := 0.0
func setup() -> void: enabled = false
func vodit() -> Dictionary: var v := ls.filter(func(q): return not q.venku); return {"v": v[0], "u": "stetec", "tx": "rozbít led"} if v else {"v": self}
func zacni(r: Rig) -> void:
	kral = r; _st = "uvod"; _e = L._slunce.light_energy; L.scena(global_position + Vector3.UP * .6); L.zoom = 28.0; await L.dojdi(kral, global_position.x, global_position.z, 1.2); kral.pose = "smutny"; kral.rotation.y = -.785
	for i in KDO.size(): var a := deg_to_rad(KDO[i][3]); var q := L.pridej(LedovyKamarad, global_position.x + cos(a) * 5.4, global_position.z - sin(a) * 5.4, {"i": i, "druh": KDO[i][0], "dar": KDO[i][1], "mer": KDO[i][2]}) as LedovyKamarad; q.d = self; ls.append(q)
	await L.cekej(.8); await L.rekni("t43_1"); L.konec_sceny(); L.rada("t43_1", id); _st = "hra"
func dar(q: LedovyKamarad) -> void:
	var a := deg_to_rad(KDO[q.p.i][3]); var g := global_position + Vector3(cos(a), 0, -sin(a)) * 1.9; await L.dojdi(q.rig, g.x, g.z, 1.3); if not is_instance_valid(q): return
	q.rig.rotation.y = atan2(global_position.x - g.x, global_position.z - g.z); q.rig.pose = "jasa"; _n += 1; kral.squash(.3); Zvuk.play("zvonek_%d" % (_n + 1)); Zvuk.play("led_taje", 1.0, -4); L.burst(kral.global_position + Vector3.UP * 1.4, Color(1, .6, .4), 24, "hvezda"); _kvety(1.5 + 1.7 * _n, 10); create_tween().tween_property(L._slunce, "light_energy", _e * (1.0 + .14 * _n), .8)
	if _n == ls.size(): _hotovo()
## Kolem krále vyraší kruh kytek.
func _kvety(r: float, n: int) -> void:
	L.malba.splash(global_position, r + 3.0)
	for i in n:
		var a := TAU * i / n + r; var q := global_position + Vector3(cos(a), 0, sin(a)) * (r + .5 * sin(i * 2.3)); if not L.is_floor(q.x, q.z) or absf(L.floor_at(q.x, q.z) - global_position.y) > .2: continue
		var k := Mats.model(["trs_kytky", "trs_kytky_2", "trs_jetel", "trs_travy"][i % 4], true); L.add_child(k); k.global_position = q; k.rotation.y = a * 2.0; k.scale = Vector3.ONE * .01; var w := k.create_tween(); w.tween_interval(i * .04); w.tween_property(k, "scale", Vector3.ONE * 1.35, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _hotovo() -> void:
	_st = "konec"; await get_tree().create_timer(.8, false).timeout; L.scena(global_position + Vector3.UP * 1.2); L.zoom = 33.0; L.cam.naklon = -6.0; Zvuk.music("vitezstvi"); kral.pose = "jasa"; L.malba.splash(global_position, 44.0, 15.0); L.herci["kral_led"] = kral; await L.rekni("t43_2")
	for i in 6: _kvety(3.0 + i * 1.15, 16 + i * 3); Zvuk.play("stonek_roste", 1.2 + i * .06, -8); await L.cekej(.22)
	for i in 14: var m_ := Motyl.new(); L.add_child(m_); m_.global_position = global_position + Vector3(randf_range(-6, 6), randf_range(.3, 1.6), randf_range(-6, 6)); m_.go(Color.from_hsv(i / 14.0, .55, 1))
	await L.rekni("t43_3"); await L.cekej(.8); await L.rekni("ramp_2"); await L.rekni("ramp_3"); kral.pose = "spi"; Zvuk.play("dopad"); L.cam.shake = .4; await L.cekej(.5); await L.rekni("ramp_4"); L.herci.erase("kral_led"); L.konec_sceny(); flag(); Zvuk.music(Game.WORLDS[L.world])
func resit(b: Bot) -> void:
	await b.until(func(): return _st == "hra" and not L.talking, 60.0, "tání")
	for q in ls: var n := 0; while not q.venku and b.fail == "" and n < 16: n += 1; await b.brush(q.global_position.x, q.global_position.z); await b.wait(.25)
	await b.flag(id, 60.0); await b.until(func(): return not L.talking, 60.0)
