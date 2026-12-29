class_name Host
extends Vec
## Host, který jde na oslavu a na něčem uvázl. Ukáže, co nejde a proč, a jakmile mu děti cestu uvolní, poděkuje a běží napřed.
## druh = postava, mer = velikost, dela = co přitom dělá (skace, mava, stoji, zkousi, diriguje, tanci, spi), rec = věta, kterou řekne, když přijde dítě, kdyz = příznak, po kterém jde dál,
## kdy = příznak, od kterého tu host je, dal = {co se změní na dalším místě: dela, kdyz, cesta…},
## dik = věta potom, cesta = [[x, z] nebo [x, z, y], …] kudy běží, nese = model v náručí, uhni = [x, z] kam ustoupí před bednou, cuka = [x, z] brána, která při každém dopadu cukne, zustane = na konci cesty nezmizí.
var rig: Rig
var hotovo := false           # cesta je volná, host už jde
var pryc := false             # doběhl
var _rek := 0
var _rt := 0.0
var _sk := 0.0
var _y := 0.0
var _vy := 0.0
var _bylv := false
var _dar: Node3D
var _uh := 0.0
func setup() -> void:
	rig = Rig.new(p.druh); add_child(rig); rig.scale = Vector3.ONE * float(p.get("mer", 1.0)); rig.rotation.y = deg_to_rad(p.get("rot", -45.0)); m = rig; if p.has("barva"): Mats.tint(rig, Color(p.barva))
	if p.has("nese"): _dar = Mats.model(p.nese, true); rig.add_child(_dar); _dar.position = Vector3(0, float(p.get("nese_y", 1.02)), .04); _dar.scale = Vector3.ONE * float(p.get("nese_mer", .8)) / float(p.get("mer", 1.0)); rig.pose = "nese"
	if p.get("dela", "") == "spi": rig.pose = "spi"
	if p.has("cepice"): rig.hat(p.cepice)
	_sk = randf(); if p.has("kdyz") and on(): _zmiz(false)
func _klid() -> void: rig.pose = "nese" if _dar else "stoj"; rig.speed = 0.0
func tick(dt: float) -> void:
	if pryc: return
	if p.has("kdy") and not L.cond(p.kdy): visible = false; return
	var h := pl(); var v := h.global_position - global_position; var d := Vector2(v.x, v.z).length(); visible = d < 40.0; if not visible: return
	if hotovo and not p.get("dela", "") == "tanci": return
	if p.has("kdyz") and not hotovo and on(): _vyraz(); return
	if d < 6.5 and p.get("dela", "") != "spi": rig.rotation.y = lerp_angle(rig.rotation.y, atan2(v.x, v.z), 1.0 - exp(-dt * 5.0))
	_rt -= dt; _delej(dt, d)
	if p.has("rec") and d < float(p.get("slysi", 5.0)) and absf(v.y) < 2.5 and _rt <= 0.0 and _rek < 3 and L.ticho() and not L.things.any(func(q): return q is Lekce and q.bezi): _rek += 1; _rt = 24.0; rekni(p.rec)
## Řekne větu, aniž by se hra zastavila. Obrázek mluvčího je u titulku.
func rekni(k: String) -> void:
	L.jiskra_say(k); rig.talk = 2.6; rig.play("mavnuti", .6); if id != "": L.set_flag(id, true)
func _delej(dt: float, d: float) -> void:
	_sk -= dt
	match p.get("dela", "mava"):
		"skace", "tanci":
			if _y <= 0.0 and _sk <= 0.0: _vy = 3.6 if p.dela == "skace" else 2.6; _sk = 1.15 if p.dela == "skace" else .55; rig.squash(.25)
			if p.dela == "tanci": rig.rotation.y += dt * 1.8 * (1.0 if fmod(t, 6.0) < 3.0 else -1.0)
		"mava": if _sk <= 0.0: _sk = 2.6; rig.play("mavnuti", .7); rig.squash(.12)
		"zkousi": if _sk <= 0.0 and _y <= 0.0: _sk = 1.7; _vy = 3.0; rig.squash(.3)
		"diriguje": if _sk <= 0.0: _sk = .62; rig.play("mavnuti" if fmod(t, 1.3) < .65 else "zvedni", .5)
	if _y > 0.0 or _vy > 0.0:
		_vy -= 12.0 * dt; _y = maxf(0.0, _y + _vy * dt); rig.position.y = _y
		if _y <= 0.0: _vy = 0.0; rig.squash(-.3); if p.has("cuka") and d < 14.0: _cukni()
	if p.has("uhni") and _uh <= 0.0:
		for b in L.things:
			if is_instance_valid(b) and b is Bedna and Vector2(b.global_position.x - global_position.x, b.global_position.z - global_position.z).length() < 2.1:
				_uh = 1.0; var g := Vector3(p.uhni[0], L.floor_at(p.uhni[0], p.uhni[1]), p.uhni[1]); var a := global_position; create_tween().tween_method(func(k: float): global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * .7, 0.0, 1.0, .45); p.dela = "mava"; break
func _cukni() -> void:
	Zvuk.play("deska_dolu", 1.5, -14, global_position)
	for b in L.things: if is_instance_valid(b) and b is Brana and not b.open and Vector2(b.global_position.x - p.cuka[0], b.global_position.z - p.cuka[1]).length() < 1.0: b.cukni()
func _vyraz() -> void:
	hotovo = true; rig.position.y = 0.0; _y = 0.0; _vy = 0.0
	if L.rychle() and not Game.args.has("pak"): _zmiz(not p.get("zustane", false)); return
	rig.pose = "jasa"; rig.play("mavnuti", .5); var od := L.time; while not L.ticho() and L.time - od < 14.0 and is_inside_tree(): await get_tree().process_frame
	if not is_inside_tree(): return
	if p.has("dik") and u_mne(pl(), 16.0, 6.0): rekni(p.dik); await get_tree().create_timer(.9, false).timeout
	_klid()
	for q: Array in p.get("cesta", []):
		var a := global_position; var g := Vector3(q[0], q[2] if q.size() > 2 else L.base_y(q[0], q[1]), q[1]); var s := maxf(.3, Vector2(g.x - a.x, g.z - a.z).length() / float(p.get("rychlost", 3.6))); var skok := absf(g.y - a.y) > .45 or q.size() > 3
		rig.rotation.y = atan2(g.x - a.x, g.z - a.z); rig.speed = 1.0; if not _dar: rig.pose = "beh"
		var ob := (maxf(0.0, g.y - a.y) + 1.0) if skok else 0.0; var n := maxf(1.0, roundf(s / .34)); if skok: Zvuk.play("skok_houba" if q.size() > 3 else "skok_1", 1.3, -10, a)
		var tw := create_tween(); tw.tween_method(func(k: float): global_position = a.lerp(g, k) + Vector3.UP * (sin(k * PI) * ob * .6 if skok else absf(sin(k * PI * n)) * .16), 0.0, 1.0, s if not skok else maxf(s, .6)); await tw.finished
		if not is_inside_tree(): return
		if skok: rig.squash(-.25)
	_klid(); if _dalsi(): return
	if p.get("zustane", false): return
	_zmiz(true)
## Na konci cesty čeká další překážka.
func _dalsi() -> bool:
	if not p.has("dal"): return false
	var d: Dictionary = p.dal; p.erase("dal"); for k in ["rec", "dik", "cesta", "cuka", "uhni"]: p.erase(k)
	p.merge(d, true); hotovo = false; _rek = 0; _rt = 1.0; return true
func _zmiz(fx: bool) -> void:
	if p.has("dal") and p.has("cesta"): var c: Array = p.cesta[-1]; global_position = Vector3(c[0], L.base_y(c[0], c[1]), c[1]); _dalsi(); return
	if p.get("zustane", false) and p.has("cesta"): var q: Array = p.cesta[-1]; global_position = Vector3(q[0], L.base_y(q[0], q[1]), q[1]); hotovo = true; return
	pryc = true; hotovo = true; visible = false; set_physics_process(false); if fx and not L.rychle(): L.burst(global_position + Vector3.UP * .5, Color(1, .9, .6), 10, "hvezda")
