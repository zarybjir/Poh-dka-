class_name Lampicky
extends Vec
## Závěr 3-1: v úplné tmě se ztratili permoníčci. Jsou vidět jen oči a je slyšet cinkání, čím blíž, tím hlasitěji. Kdo na ně mávne, rozsvítí jim lampičku. Čtyři lampičky tmu zaženou.
const MISTA := [[-4.4, -4.6], [4.6, -4.2], [-2.6, 4.8], [5.2, 3.6]]
var ps: Array[Permonicek] = []
var _st := "nic"
var _tma: Tma
func setup() -> void: enabled = false; for q in L.things: if q is Permonicek: ps.append(q)
func zacalo() -> bool: return _st != "nic"
func vodit() -> Dictionary:
	var v := ps.filter(func(q): return not q.sviti); v.sort_custom(func(a, b): return a.global_position.distance_to(pl().global_position) < b.global_position.distance_to(pl().global_position)); return v[0].vodit() if v else {"v": self}
func tick(_dt: float) -> void:
	if _st == "nic" and near(7.4, 3.0) and L.ticho() and pl().is_on_floor(): _uvod()
	if _st == "hra" and ps.all(func(q): return q.sviti): _hotovo()
func _uvod() -> void:
	_st = "uvod"; L.scena(global_position + Vector3.UP * .5); L.zoom = 27.0; L.malba.splash(global_position, 15.0, 24.0); _tma = Tma.zapni(L); await L.cekej(1.2); L.set_flag("lamp_tma", true); await L.rekni("t31_2"); L.konec_sceny(); _st = "hra"; L.rada("t31_2", id)
	for i in Hra.diff(0, 1, 2): var e := Nepritel.new(); e.L = L; e.druh = "kanka"; e.p = {"dosah": 9.0, "hned": true}; e.position = global_position + Vector3([1.0, -1.0][i], 0, [-5.0, 5.0][i]); L.enemies.append(e); L.add_child(e); e.setup(); e.stun = 1.5
func _hotovo() -> void:
	_st = "konec"; for e in L.enemies: if is_instance_valid(e) and not e.dead and e.global_position.distance_to(global_position) < 12.0: e.die()
	await get_tree().create_timer(.8, false).timeout; L.scena(global_position + Vector3.UP * .8); L.zoom = 27.0; _tma.vypni(); L.malba.splash(global_position, 34.0, 14.0)
	for i in ps.size(): L.fountain(ps[i].global_position + Vector3.UP); ps[i].rig.squash(.3); Zvuk.play("zvonek_%d" % (i + 1), 1.0, -5); await L.cekej(.3)
	L.herci["permonik"] = ps[0].rig; await L.rekni("t31_3"); Zvuk.play("drak_rev", .75, -12); L.cam.shake = .25; await L.cekej(.7); await L.rekni("t31_4"); L.herci.erase("permonik"); L.konec_sceny(); flag()
func resit(b: Bot) -> void:
	await b.until(func(): return _st == "hra" and not L.talking, 40.0, "tma")
	for q in ps: var n := 0; while not q.sviti and b.fail == "" and n < 20: n += 1; if not await b._fight(): await b.brush(q.global_position.x, q.global_position.z); await b.wait(.25)
	await b.flag(id, 40.0); await b.until(func(): return not L.talking, 40.0)
