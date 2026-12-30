class_name ZabiSbor
extends Vec
## Závěr 2-1: kaňky spolkly žabí hlasy a samy kvákají. Zahnaná kaňka hlas pustí, ten doletí ke své žabce a ta se ozve. Nakonec sbor zakváká celý a svět má zase hudbu.
const BARVY := ["ff9a5a", "ffd84a", "6fc8ff", "7ee08a"]
const TONY := [1.25, 1.1, 1.4, .8]
var zaby: Array[Rig] = []
var _k := []                  # {e: Nepritel, i: žába, h: Hlas nad kaňkou, q: kde naposled byla}
var _st := "nic"
var _zpet := 0
var _kv := 0.0
func setup() -> void:
	enabled = false
	for i in 4: var r := Rig.new("zaba"); add_child(r); r.scale = Vector3.ONE * [1.0, .85, .95, 1.7][i]; r.position = Vector3([-3.4, -1.7, 3.1, .8][i], 0, [-4.4, -5.3, -4.6, -5.1][i]); r.rotation.y = -.5; r.pose = "smutny"; zaby.append(r); _bublina(r)
func _bublina(r: Rig) -> void: var b := Mats.model("dusicka", true); r.add_child(b); b.name = "chce"; b.position = Vector3(0, 1.15, 0); b.scale = Vector3.ONE * .7; b.rotation.y = -.3; L.sketchify(b, Color(1, 1, 1, .9))
func vodit() -> Dictionary:
	var v := _k.filter(func(q): return is_instance_valid(q.e) and not q.e.dead); return {"v": v[0].e, "u": "stetec", "tx": "mávnout"} if v else {"v": self}
func zacalo() -> bool: return _st != "nic"
func _kanka(i: int, druh: String, x: float, z: float) -> void:
	var e := Nepritel.new(); e.L = L; e.druh = druh; e.p = {"dosah": 15.0, "hned": true}; e.position = global_position + Vector3(x, 0, z); L.enemies.append(e); L.add_child(e); e.setup(); e.stun = 1.6; e.home = global_position; L.burst(e.global_position + Vector3.UP * .4, Color("4a3b86"), 14); Zvuk.play("prasknuti", .8)
	if e._kap: e._kap.queue_free(); e._kap = null; e.bar = ""
	_k.append({"e": e, "i": i, "h": Hlas.na(L, e.global_position + Vector3.UP * 1.2, Color(BARVY[i])), "q": e.global_position})
func _uvod() -> void:
	_st = "uvod"; L.scena(global_position + Vector3(0, .8, -1.0)); L.zoom = 26.0; await L.cekej(.6); for i in 3: _kanka(i, "kanka", [-3.0, .4, 3.4][i], [1.2, 2.6, .6][i]); await L.cekej(.25)
	await L.cekej(.6); for q in _k: Hlas.ozvi(q.e.rig, "kvak", L, TONY[q.i]); await L.cekej(.45)
	await L.rekni("t21_4"); L.konec_sceny(); _st = "boj"
func _pust(q: Dictionary) -> void:
	var r: Rig = zaby[q.i]; q.h.zvuk = "kvak"; await q.h.domu(r, 1.1); _zpet += 1; var b := r.get_node_or_null("chce"); if b: b.queue_free()
	r.pose = "jasa"; L.set_flag("hlas_%s" % id + str(q.i), true)
	if _zpet == 3: await get_tree().create_timer(.6, false).timeout; _kanka(3, "kanka" if Game.diff == 0 else "tlustokanka", 0.0, 1.0); L.cam.shake = .4; Zvuk.play("kvak", .6)
	if _zpet == 4: _hotovo()
func tick(dt: float) -> void:
	if _st == "nic" and near(6.6, 3.0) and L.ticho() and pl().is_on_floor(): _uvod()
	for r in zaby: if r.pose == "jasa" and randf() < dt * .5: Hlas.ozvi(r, "kvak", L, TONY[zaby.find(r)])
	for q in _k.duplicate():
		if is_instance_valid(q.e) and not q.e.dead: q.q = q.e.global_position; q.h.global_position = q.q + Vector3.UP * (1.05 + q.e.height * .55); continue
		_k.erase(q); _pust(q)
	_kv -= dt; if _st == "boj" and _kv <= 0.0 and _k: _kv = randf_range(1.1, 2.0); var q: Dictionary = _k.pick_random(); if is_instance_valid(q.e) and not q.e.dead: Hlas.ozvi(q.e.rig, "kvak", L, TONY[q.i])
func _hotovo() -> void:
	_st = "konec"; for e in L.enemies: if is_instance_valid(e) and not e.dead and e.global_position.distance_to(global_position) < 14.0: e.die()
	await get_tree().create_timer(.6, false).timeout; L.scena(global_position + Vector3(0, .8, -1.5)); L.zoom = 24.0; L.malba.splash(global_position, 34.0, 14.0)
	for k in [0, 1, 2, 1, 0, 2, 3, -1, 2, 1, 0, 3]:
		if k >= 0: Hlas.ozvi(zaby[k], "kvak", L, TONY[k]); Zvuk.play("zvonek_%d" % [3, 2, 5, 1][k], 1.0, -7)
		await L.cekej(.3)
	for r in zaby: L.fountain(r.global_position + Vector3.UP * .6)
	Zvuk.music(Game.WORLDS[L.world]); L.herci["zaba"] = zaby[3]; await L.rekni("zaba_3"); L.got_letter(0, zaby[3].global_position + Vector3.UP * 1.4); await L.cekej(.8); await L.stripek("u21", zaby[3]); await L.rekni("t21_5"); L.herci.erase("zaba"); L.konec_sceny(); flag()
## Automat zažene všechny kaňky.
func resit(b: Bot) -> void:
	await b.until(func(): return _st == "boj" and not L.talking, 40.0, "žabí sbor"); while _st == "boj" and b.fail == "": if not await b._fight(): await b._vrat_se(self)
	await b.flag(id, 40.0); await b.until(func(): return not L.talking, 40.0)
