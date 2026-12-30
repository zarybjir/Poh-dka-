class_name Skorapky
extends Vec
## Závěr 2-2: vodník míchá tři hrnečky a pod jednou pokličkou je hlas. Kdo mávne na správný, hlas získá. Vedle = vyskočí kaňka (na nejlehčí jen bubliny) a hrneček se ukáže znovu.
## Na nejlehčí obtížnosti, a všude po dvou omylech, hlas pod pokličkou prosvítá.
var hr: Array[Hrnek] = []
var vod: Rig
var _nit: Nitky
var _st := "nic"
var _kde := 0                # ve kterém hrnečku je hlas
var _kolo := 0
var _omyl := 0
var _h: Hlas
const ZVUKY := [["pip", 1.0, "7ee08a"], ["pist", 1.2, "6fc8ff"], ["deska_dolu", .8, "ffd84a"]]
func setup() -> void:
	enabled = false; for i in 3: var q := L.pridej(Hrnek, global_position.x + (i - 1) * 2.7, global_position.z, {"i": i}) as Hrnek if L.ready_ else L.dej(Hrnek, global_position.x + (i - 1) * 2.7, global_position.z, {"i": i, "y": global_position.y}) as Hrnek; q.sk = self; hr.append(q)
func kol() -> int: return Hra.diff(2, 3, 3)
func vodit() -> Dictionary: return {"v": hr[_kde], "u": "stetec", "tx": "mávnout"} if _st == "vyber" and (Game.diff == 0 or _omyl > 1) else {"v": self}
func zacalo() -> bool: return _st != "nic"
func tick(_dt: float) -> void:
	if _st == "nic" and near(6.4, 3.0) and L.ticho() and pl().is_on_floor(): _uvod()
	if vod and is_instance_valid(vod): var d := pl().global_position - vod.global_position; vod.rotation.y = lerp_angle(vod.rotation.y, atan2(d.x, d.z), .06)
	for q in hr: q.sviti = _st == "vyber" and q.i == _kde and (Game.diff == 0 or _omyl > 1)
func _uvod() -> void:
	_st = "uvod"; L.scena(global_position + Vector3(0, .8, -1.0)); L.zoom = 25.0; await L.cekej(.3); var g := global_position + Vector3(0, 0, -3.4); L.burst(g + Vector3.UP * .4, Color(.6, .9, 1), 26); Zvuk.play("namoceni", .7)
	vod = Rig.new("brcal"); L.add_child(vod); vod.global_position = g + Vector3.DOWN * 2.2; vod.scale = Vector3.ONE * 1.25; vod.rotation.y = -.5; L.herci["vodnik"] = vod; var w := create_tween(); w.tween_property(vod, "global_position:y", g.y, L.dl(.45)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); await w.finished
	_nit = Nitky.na(self, vod, 3, 15.0, 1.3); vod.set_meta("nitky", true); await L.rekni("s22_1"); await L.rekni("s22_2"); L.konec_sceny(); L.rada("s22_2", id); _hraj()
## Hlas skočí do hrnečku, pokličky se zavřou a hrnečky se promíchají.
func _hraj() -> void:
	_st = "micha"; var z: Array = ZVUKY[_kolo]; _kde = randi() % 3; if _h == null or not is_instance_valid(_h): _h = Hlas.na(L, vod.global_position + Vector3.UP * 1.6, Color(z[2]), z[0], 1.1); Zvuk.play(z[0], z[1])
	vod.play("mavnuti", .5); hr[_kde].otevri(true); await _cas(.35); await _h.let(hr[_kde].global_position + Vector3.UP * .75, .8); await _cas(.25); _h.visible = false; hr[_kde].otevri(false); Zvuk.play("zvonek_4", 1.4, -8); await _cas(.5)
	var n: int = [2, 3, 4][_kolo] + Hra.diff(0, 0, 2) - (1 if _omyl > 1 else 0); var s: float = Hra.diff(.95, .72, .5) - .08 * _kolo
	for k in maxi(1, n):
		var a := randi() % 3; var b := (a + 1 + randi() % 2) % 3
		if k == 0: a = _kde; b = (_kde + 1 + randi() % 2) % 3
		await _prohod(a, b, s)
	_st = "vyber"
func _cas(s: float) -> void: await get_tree().create_timer(.03 if L.rychle() else s, false).timeout
## Dva hrnečky si obloukem vymění místo.
func _prohod(a: int, b: int, s: float) -> void:
	var x := hr[a]; var y := hr[b]; var p0 := x.global_position; var p1 := y.global_position; var c := (p0 + p1) * .5; Zvuk.play("bedna_tlaceni", 1.6, -12, c); vod.play("mavnuti", s * .8)
	var w := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); w.tween_method(func(k: float): var u := k * PI; var v := (p0 - c).rotated(Vector3.UP, u); var o := (p1 - c).rotated(Vector3.UP, u); v.z *= .55 if absf(p0.x - p1.x) > 3.5 else .8; o.z *= .55 if absf(p0.x - p1.x) > 3.5 else .8; x.global_position = c + v; y.global_position = c + o, 0.0, 1.0, maxf(.03, L.dl(s))).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await w.finished; x.global_position = p1; y.global_position = p0
func vyber(q: Hrnek) -> void:
	if _st != "vyber": return
	_st = "ukaz"; q.otevri(true); Zvuk.play("zvonek_2", 1.3, -5); await _cas(.3)
	if q.i == _kde: await _nasel(q); return
	_omyl += 1; Zvuk.play("spatna_barva"); vod.play("jasa", .8); L.burst(q.global_position + Vector3.UP * .9, Color(.6, .9, 1), 22)
	if L.ticho(): L.jiskra_say("s22_3")
	if Game.diff > 0 and L.enemies.filter(func(e): return is_instance_valid(e) and not e.dead and e.global_position.distance_to(global_position) < 9.0).size() < 2: _kanka(q.global_position)
	await _cas(.7); hr[_kde].otevri(true); _h.global_position = hr[_kde].global_position + Vector3.UP * .75; _h.visible = true; await _cas(1.1); q.otevri(false); _hraj_znovu()
func _hraj_znovu() -> void: var w := hr[_kde]; _h.visible = true; await _h.let(vod.global_position + Vector3.UP * 1.6, .6); w.otevri(false); _hraj()
func _kanka(q: Vector3) -> void: var e := Nepritel.new(); e.L = L; e.druh = "kanka"; e.p = {"dosah": 12.0, "hned": true}; e.position = q + Vector3(0, 0, 1.4); L.enemies.append(e); L.add_child(e); e.setup(); e.stun = 1.2
func _nasel(q: Hrnek) -> void:
	_h.global_position = q.global_position + Vector3.UP * .75; _h.visible = true; var z: Array = ZVUKY[_kolo]; Zvuk.play("spravne"); L.fountain(q.global_position + Vector3.UP); Zvuk.play(z[0], z[1]); vod.play("au", .6); _omyl = 0; _kolo += 1; var h := _h; _h = null
	_odlet(h); await _cas(1.1); q.otevri(false)
	if _kolo >= kol(): _hotovo()
	else: await _cas(.5); _hraj()
func _odlet(h: Hlas) -> void: await h.let(pl().global_position + Vector3.UP * 2.0, .7); if is_instance_valid(h): await h.let(global_position + Vector3(-7.0, 7.0, -6.0), 1.4); if is_instance_valid(h): h.queue_free()
func _hotovo() -> void:
	_st = "konec"; L.scena(global_position + Vector3(0, .8, -1.0)); L.zoom = 25.0; await L.rekni("s22_4"); Zvuk.play("namoceni", .7); L.burst(vod.global_position + Vector3.UP * .4, Color(.6, .9, 1), 26); if is_instance_valid(_nit): _nit.queue_free()
	var w := create_tween(); w.tween_property(vod, "global_position:y", vod.global_position.y - 2.6, L.dl(.6)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); await w.finished; L.herci.erase("vodnik"); vod.queue_free(); vod = null
	L.malba.splash(global_position, 34.0, 14.0); for q in hr: q.otevri(true); L.fountain(q.global_position + Vector3.UP * .8)
	L.set_flag("klape", true); await L.cekej(1.4); await L.rekni("s22_5"); L.konec_sceny(); flag()
func resit(b: Bot) -> void:
	await b.until(func(): return zacalo() and not L.talking, 40.0, "skořápky"); var n := 0
	while _st != "konec" and b.fail == "" and n < 400:
		n += 1
		if await b._fight(): continue
		if _st == "vyber": var q := hr[(_kde + 1) % 3] if n == 1 else hr[_kde]; await b.brush(q.global_position.x, q.global_position.z); await b.wait(.3)
		else: await b.wait(.1)
	await b.flag(id, 40.0); await b.until(func(): return not L.talking, 40.0)
