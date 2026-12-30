class_name Ohrivarna
extends Vec
## Závěr 4-1: lavina zasypala zvířátka. Děti je vyhrabou, každé doběhne k ohni a ten s ním povyroste a rozpustí sníh kolem. Nakonec se k ohni přijde ohřát i medvěd.
const MISTA := [[-4.2, -3.8, "kotatko", 1.3], [4.4, -4.2, "stenatko", 1.3], [-3.4, 4.6, "kachnatko", 1.5], [5.0, 3.4, "zajic", 1.0], [.6, -5.6, "kotatko", 1.1]]
var zs: Array[Zavej] = []
var _st := "nic"
var _pl: Node3D
var _o: OmniLight3D
var _v := .55
var _n := 0
func setup() -> void:
	enabled = false; m = model("ohniste", true); m.scale = Vector3.ONE * 1.3; _pl = part("plamen"); solid(Vector3(1.0, .5, 1.0), Vector3(0, .25, 0)); _o = OmniLight3D.new(); _o.light_color = Color(1, .62, .25); _o.omni_range = 9.0; _o.position.y = 1.3; add_child(_o)
	for q in L.things: if q is Zavej: zs.append(q)
func zacalo() -> bool: return _st != "nic"
func vodit() -> Dictionary: var v := zs.filter(func(q): return not q.venku); return v[0].vodit() if v else {"v": self}
func tick(dt: float) -> void:
	_v = lerpf(_v, .55 + .32 * _n, dt * 2.0); if _pl: _pl.scale = Vector3(_v, _v * (1.0 + .12 * sin(t * 11.0)), _v); Mats.glow(_pl, .7)
	_o.light_energy = (1.0 + .5 * _n) * (.9 + .1 * sin(t * 9.0)); if _st == "nic" and near(6.6, 3.0) and L.ticho() and pl().is_on_floor(): _uvod()
	if _st == "hra":
		for q in zs: if q.venku and not q.has_meta("bezi"): q.set_meta("bezi", true); _k_ohni(q)
func _uvod() -> void:
	_st = "uvod"; L.scena(global_position + Vector3.UP * .5); L.zoom = 26.0; L.malba.splash(global_position, 13.0, 20.0); await L.cekej(.8); await L.rekni("t41_1"); L.set_flag("zaveje_hra", true); L.konec_sceny(); L.rada("t41_1", id); _st = "hra"
	for i in Hra.diff(0, 1, 2): var e := Nepritel.new(); e.L = L; e.druh = "kanka"; e.p = {"dosah": 10.0, "hned": true}; e.position = global_position + Vector3([2.4, -2.4][i], 0, [-2.6, 2.8][i]); L.enemies.append(e); L.add_child(e); e.setup(); e.stun = 1.6
func _k_ohni(q: Zavej) -> void:
	await get_tree().create_timer(L.dl(.45), false).timeout; var a := TAU * zs.find(q) / zs.size() + .6; var g := global_position + Vector3(cos(a), 0, sin(a)) * 1.75; await L.dojdi(q.rig, g.x, g.z, 1.1); if not is_instance_valid(q): return
	q.rig.rotation.y = atan2(global_position.x - g.x, global_position.z - g.z); q.rig.pose = "jasa"; _n += 1; Zvuk.play("ohen", 1.0 + .1 * _n, -3); L.malba.splash(global_position, 4.0 + 1.6 * _n); L.burst(global_position + Vector3.UP * 1.2, Color(1, .7, .3), 18, "hvezda"); if _n == zs.size(): _hotovo()
func _hotovo() -> void:
	_st = "konec"; for e in L.enemies: if is_instance_valid(e) and not e.dead and e.global_position.distance_to(global_position) < 13.0: e.die()
	await get_tree().create_timer(.8, false).timeout; L.scena(global_position + Vector3.UP * .8); L.zoom = 26.0; L.malba.splash(global_position, 34.0, 14.0); L.fountain(global_position + Vector3.UP * 1.4); var b := L.objev("medved", global_position.x + 5.2, global_position.z - 1.4, Level.VOID, "medved"); await L.dojdi(b, global_position.x + 2.7, global_position.z - .5, 1.3)
	b.rotation.y = -1.2; var h := Mats.model("med_hrnec", true); b.add_child(h); h.scale = Vector3.ONE * .5; h.position = Vector3(0, .55, .62); await L.rekni("t41_2"); await L.rekni("t41_3"); L.herci.erase("medved"); b.pose = "sedi"; L.konec_sceny(); flag()
func resit(b: Bot) -> void:
	await b.until(func(): return _st == "hra" and not L.talking, 40.0, "závěje")
	for q in zs: var n := 0; while not q.venku and b.fail == "" and n < 20: n += 1; if not await b._fight(): await b.brush(q.global_position.x, q.global_position.z); await b.wait(.25)
	await b.flag(id, 40.0); await b.until(func(): return not L.talking, 40.0)
