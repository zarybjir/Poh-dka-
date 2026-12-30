class_name Vzpominka
extends Vec
## Závěr 5-1: Vypravěč vygumoval postavy z prvních čtyř světů. Děti si vzpomenou na každou z nich, a na koho si někdo vzpomene, toho vygumovat nejde.
const KDE := [["jezibaba", -3.6, -3.8], ["brcal", 2.6, -4.6], ["skvarek", 4.6, 2.8], ["rampouch", -2.6, 4.4]]
var vs: Array[Vygumovany] = []
var _st := "nic"
func setup() -> void: enabled = false; for q in L.things: if q is Vygumovany: vs.append(q)
func zacalo() -> bool: return _st != "nic"
func vodit() -> Dictionary: var v := vs.filter(func(q): return not q.doma); v.sort_custom(func(a, b): return a.global_position.distance_to(pl().global_position) < b.global_position.distance_to(pl().global_position)); return v[0].vodit() if v else {"v": self}
func tick(_dt: float) -> void:
	if _st == "nic" and near(6.8, 3.0) and L.ticho() and pl().is_on_floor(): _uvod()
	if _st == "hra" and vs.all(func(q): return q.doma) and not L.talking: _hotovo()
func _uvod() -> void: _st = "uvod"; L.scena(global_position + Vector3.UP * .8); L.zoom = 28.0; L.malba.splash(global_position, 13.0, 20.0); await L.cekej(.5); Zvuk.play("guma"); L.cam.shake = .3; await L.rekni("t51_1"); await L.rekni("t51_2"); L.set_flag("vzpo_hra", true); L.konec_sceny(); L.rada("t51_2", id); _st = "hra"
func _hotovo() -> void:
	_st = "konec"; await get_tree().create_timer(.4, false).timeout; L.scena(global_position + Vector3.UP * .9); L.zoom = 28.0; L.malba.splash(global_position, 36.0, 14.0)
	for i in 6: var q := vs[i % 4]; q.rig.squash(.35); Zvuk.play("zvonek_%d" % (1 + [0, 2, 4, 3, 5, 5][i]), 1.0, -4); L.burst(q.global_position + Vector3.UP * 1.6, Color.from_hsv(i / 6.0, .55, 1), 16, "hvezda"); await L.cekej(.32)
	await L.rekni("t51_3"); L.konec_sceny(); flag()
func resit(b: Bot) -> void:
	await b.until(func(): return _st == "hra" and not L.talking, 40.0, "vzpomínka")
	for q in vs: var n := 0; while not q.doma and b.fail == "" and n < 12: n += 1; if not await b._fight(): await b.at(q, -.4, 1.35); await b.wait(.4); await b.until(func(): return not L.talking, 20.0)
	await b.flag(id, 40.0); await b.until(func(): return not L.talking, 40.0)
