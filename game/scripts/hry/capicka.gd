class_name Capicka
extends Hricka
## „Čáp ztratil čepičku, měla barvu barvičku…“ Sova zavolá barvu a kdo se jí včas nedotkne, dostane klovanec. Po každém kole si klubka vymění místa.
## Když zavolaná barva nikde není, musí si ji děti vyrobit: namíchat a obarvit bílé klubko. Na to je času dost.
## mista [[x,z],...] = klubka, barvy = jejich barvy ("" = bílé), kola = volané barvy.
class Klubko extends Vec:
	var bar := ""
	var hra: Capicka
	var _kdo: Hrac
	func setup() -> void: reach = .45; m = model("klubko", true); m.scale = Vector3.ONE * .74; obarvi(p.barva); solid(Vector3(.8, .7, .8), Vector3(0, .35, 0))
	func obarvi(c: String) -> void: bar = c; Mats.flash(m, Color(Hra.c(c) if c != "" else Color(1, .99, .95), (.82 if c != "" else .85)))
	func paintable() -> bool: return p.barva == "" and not hra.hotovo
	func painted(q: Hrac) -> void:
		if q.color == "" and q.saje == "" and bar == "": nope(); L.jiskra_say("bez_barvy"); return
		var st := bar; var cil: String = hra.volana(); var r := q.smichej(st, cil if hra.michat() else "")
		if r[0] == st: nope(); Zvuk.play("spatna_barva", 1.3, -6); return
		if not q.vejde(r): nope(); L.jiskra_say("brat_plno"); return
		if q.spolu() and _kdo == q and Game.Z_CEHO.has(r[0]) and r[1] == "" and st != "": nope(); L.jiskra_say("paleta_spolu"); return
		if r[2] != "": q.utrat(r[2])
		if r[1] != "": q.pridej(r[1]); Zvuk.play("vysati", 1.3, -4)
		_kdo = q if st == "" else null; obarvi(r[0]); pop(1.3); Zvuk.play("rozliti", 1.2, -4); L.burst(global_position + Vector3.UP * .5, Hra.c(r[0]), 16)
		if r[1] == "" and st != "" and r[0] != "": L.hud.mix(r[0], Game.Z_CEHO[r[0]][0], Game.Z_CEHO[r[0]][1])
var npc: Npc
var kl: Array[Klubko] = []
var kolo := -1
var _cas := 0.0
var _max := 1.0
var _bezi := false
var _hot := {}             # kdo už se dotkl
var _kr: MeshInstance3D
var _cep: Node3D
var _spi := 0.0
var _zname := false        # barva už zazněla; do té doby je čepička bílá a nikde není vidět, která to bude
const SLOVO := {"r": 4.6, "b": 4.38, "y": 4.4, "g": 4.35, "o": 4.35, "p": 4.45}      # kdy v nahrávce zazní barva
static func postav(l: Level, x: float, z: float, p_: Dictionary) -> Capicka:
	var g: Capicka = l.dej(Capicka, x, z, p_)
	for i in p_.barvy.size(): var k: Klubko = l.dej(Klubko, p_.mista[i][0], p_.mista[i][1], {"barva": p_.barvy[i]}); k.hra = g; g.kl.append(k)
	return g
func setup() -> void:
	enabled = false; _kr = kruh_na_zemi(1.0, .05); add_child(_kr); _kr.position.y = .07; _kr.visible = false
	_cep = Node3D.new(); add_child(_cep); var q := Mats.model("cep_papirova", true); _cep.add_child(q); q.scale = Vector3.ONE * 2.6; _cep.position.y = 2.7; _cep.visible = false
func volana() -> String: return p.kola[kolo] if _zname and kolo >= 0 and kolo < p.kola.size() else ""
func michat() -> bool: return _zname and kolo >= 0 and not hotovo and not p.barvy.has(volana())
func _dalsi() -> void:
	kolo += 1; _hot.clear(); _zname = false; _bezi = true; var c: String = p.kola[kolo]; var k := "cap_" + c; _cep.visible = true; Mats.flash(_cep, Color(1, .99, .95, .9)); _cep.scale = Vector3.ONE * .2; create_tween().tween_property(_cep, "scale", Vector3.ONE, .4).set_trans(Tween.TRANS_BACK); Zvuk.play("nitka", 1.2)
	var d: float = Zvuk.say(k) if not Game.test else 0.0; var s: float = SLOVO[c] if d > SLOVO[c] else d; L.hud.whisper(k, maxf(d, 3.0), Zvuk.text(k).get_slice("…", 0) + "…")
	if s > 0.0: await get_tree().create_timer(s, false).timeout
	if hotovo or not is_inside_tree(): return
	_zname = true; L.hud.whisper(k, 3.0); Mats.flash(_cep, Color(Hra.c(c), .9)); var tw := create_tween(); tw.tween_property(_cep, "scale", Vector3.ONE * 1.35, .12); tw.tween_property(_cep, "scale", Vector3.ONE, .25).set_trans(Tween.TRANS_BACK); L.burst(_cep.global_position, Hra.c(c), 18, "hvezda"); Zvuk.play("nitka", 1.6)
	_max = float(Hra.diff(11.0, 7.0, 5.0)); _cas = _max + .6
	if michat(): _spi = 0.0; await get_tree().create_timer(maxf(d - s, 0.0) + .6, false).timeout; if michat(): L.jiskra_say("cap_mix"); rec = "cap_mix"; L.rada("cap_mix", id)
func _u(h: Hrac) -> bool: return kl.any(func(k): return k.bar == volana() and Vector2(k.global_position.x - h.global_position.x, k.global_position.z - h.global_position.z).length() < 1.4)
func tick(dt: float) -> void:
	_cep.rotation.y = -.6 + sin(t * 1.3) * .5; _cep.position.y = 2.7 + sin(t * 2.0) * .12
	if hotovo: return
	var hr := hraji()
	if hr.is_empty() or L.talking or not on():
		_kr.visible = false; return
	if not _rek: _rek = true; rec = "cap_0"; L.jiskra_say("cap_0"); L.rada("cap_0", id); _spi = 2.6 if not Game.test else .3; return
	if not _bezi:
		_spi -= dt; if _spi <= 0.0 and (kolo < 0 or L.ticho()): _dalsi()
		return
	if not _zname: _kr.visible = false; return
	for h in hr: if not _hot.has(h) and _u(h): _hot[h] = true; Zvuk.play("spravne", 1.2 + .1 * _hot.size()); L.burst(h.global_position + Vector3.UP, Hra.c(volana()), 14, "hvezda"); h.rig.play("jasa", .5); h.rig.squash(.25)
	if hr.all(func(h): return _hot.has(h) or h.um < 0 and hr.any(func(q): return q.um >= 0)): _kolo_ok(); return
	if michat(): _kr.visible = false; return
	_cas -= dt; var k := clampf(_cas / _max, 0.0, 1.0); _kr.visible = true; _kr.material_override = Fx.glow_mat(Hra.c(volana()), 1.1, false); _kr.scale = Vector3(1, .35, 1) * maxf(.05, k * 4.6)
	if _cas < 2.0 and fmod(_cas, .5) < dt: Zvuk.play("menu_pohyb", 1.6 - _cas * .2, -3)
	if _cas <= 0.0: _pozde(hr)
func _kolo_ok() -> void:
	_bezi = false; _kr.visible = false; _spi = 1.5
	if kolo >= p.kola.size() - 1: _konec(); return
	_prohod()
## Klubka si vymění místa, aby nestačilo pamatovat si, kde co leží.
func _prohod() -> void:
	Zvuk.play("skok", .8); var a := kl.filter(func(k): return k.bar != ""); a.shuffle()
	for i in range(0, a.size() - 1, 2):
		var x: Vector3 = a[i].global_position; var y: Vector3 = a[i + 1].global_position
		for q in [[a[i], x, y], [a[i + 1], y, x]]: var kk: Klubko = q[0]; create_tween().tween_method(func(f: float): kk.global_position = q[1].lerp(q[2], f) + Vector3.UP * sin(f * PI) * 1.6; kk.m.rotation.y = f * TAU, 0.0, 1.0, .7).set_trans(Tween.TRANS_SINE)
func _pozde(hr: Array) -> void:
	_bezi = false; _kr.visible = false; _spi = 1.2; kolo -= 1; Zvuk.play("spatna_barva"); L.hud.whisper("cap_ne", Zvuk.say("cap_ne"))
	for h in hr:
		if _hot.has(h) or h.um < 0: continue
		h.rig.play("au", .4); h.rig.squash(-.3); h.velocity.y = 4.0; h.ztrata(2)
func _konec() -> void:
	Zvuk.play("promena"); create_tween().tween_property(_cep, "scale", Vector3.ONE * .05, .4); await get_tree().create_timer(.4, false).timeout; _cep.visible = false; if npc: npc.rig.hat("cep_duha"); npc.rig.squash(.3); L.kresli(npc.rig.n.klobouk, .6)
	vyhra(global_position)
func vodit() -> Dictionary:
	if kolo < 0 or not _zname: return {"v": npc if npc and not _rek else self}
	var c := volana(); for q in kl: if q.bar == c: return {"v": q, "b": c, "tx": "dotknout se"}
	for q in kl: if q.p.barva == "": return L.vod._obarvi(q, c, q.bar)
	return {"v": self}
func resit(b: Bot) -> void:
	await b.until(func(): return kolo >= 0, 15.0, "čáp")
	var od := t
	while t - od < 150.0:
		if hotovo or b.fail != "": break
		if not _bezi or not _zname: await b.wait(.2); continue
		if michat() and not kl.any(func(k): return k.bar == volana()): await b.namichej(volana()); var w: Klubko = kl.filter(func(k): return k.p.barva == "" and k.bar == "")[0]; await b.go(w.global_position.x, w.global_position.z + 1.2, .3); await b.brush(w.global_position.x, w.global_position.z); await b.wait(.3); continue
		var c := volana(); var k: Klubko = kl.filter(func(q): return q.bar == c)[0]; for i in range(1, L.hraci.size()): b.stin().posli(L.hraci[i], k.global_position.x + (.95 if i == 1 else -.95), k.global_position.z + .2)
		await b.go(k.global_position.x, k.global_position.z + .95, .25, 6.0); await b.wait(.2)
	for i in range(1, L.hraci.size()): b.stin().volno(L.hraci[i])
	await b.flag(id)
