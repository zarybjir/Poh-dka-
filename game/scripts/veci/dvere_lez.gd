class_name DvereLez
extends Vec
## Dvoje dveře přehradí chodbu a Vypravěč jedny doporučí. Lže. barvy ["b","y"], ok = index správných, veta = co tvrdí; dveře stojí na z -sir a +sir.
var _d := []
var _k := []
var done := false
var _rek := false
func setup() -> void:
	enabled = false; var s: float = p.get("sir", 1.7)
	for i in 2:
		var z := -s if i == 0 else s; var q := model("dvere_barevne", true); Mats.pruhledna(q); q.position = Vector3(0, 0, z); q.rotation.y = -PI / 2; q.scale = Vector3(s * 2.0 / 4.24, .95, 1.0); var b: Node3D = q.find_child("barva", true, false); Mats.tint(b, Hra.c(p.barvy[i])); var ic := L.icon(self, p.barvy[i], 3.4); ic.position.z = z
		_d.append([q, b]); _k.append(solid(Vector3(.5, 2.6, s * 1.45), Vector3(0, 1.3, z))); for o in [-1, 1]: solid(Vector3(.6, 2.8, s * .3), Vector3(0, 1.4, z + o * s * .86))
func can_use(_q: Hrac) -> bool: return false
func tick(_dt: float) -> void:
	if done or not on(): return
	# Vypravěč mluví o těchhle dveřích, až když hráč stojí před nimi, ne už u předchozích. Kdo odejde a vrátí se, uslyší ho znovu.
	var dx := pl().global_position.x - global_position.x; var pred := dx < 0.0 and dx > -float(p.get("slysi", 4.0)) and near(6.0, 3.0)
	if _rek and dx < -9.0: _rek = false
	if not _rek and pred and not L.talking: _rek = true; L.hud.pas(p.veta, Zvuk.say(p.veta))
	for h in L.pesi():
		var d := h.global_position - global_position; if h.dead or absf(d.x) > 1.0 or absf(d.y) > 1.5: continue
		var i := 0 if d.z < 0 else 1; if absf(d.z - _d[i][0].position.z) > .9 or absf(h.velocity.x) + absf(h.velocity.z) < 1.0 or h.inv > 0.0: continue
		if i == int(p.ok): _otevri(i); return
		_bum(h, i)
func _otevri(i: int) -> void:
	done = true; L.hud.pas_konec(p.veta); _k[i].collision_layer = 0; var k: Node3D = _d[i][1]; create_tween().tween_property(k, "position:y", k.position.y - 2.4, .6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); Zvuk.play("brana"); Zvuk.play("spravne"); flag(); L.solved(self, 7.0, false)
## Za špatnými dveřmi je pružinová rukavice.
func _bum(h: Hrac, i: int) -> void:
	Zvuk.play("hop_dvere"); h.inv = .8; h.velocity = Vector3(-9.0, 6.0, 0); h._busy = .5; h._vy = 0; h.rig.play("au", .4); L.cam.shake = .4; var r := Ruka.new(); add_child(r); r.sevreni = 1.0; r.scale = Vector3.ONE * .35; r.rotation = Vector3(0, -PI / 2, PI / 2); r.position = Vector3(.4, 1.0, _d[i][0].position.z)
	var tw := create_tween(); tw.tween_property(r, "position:x", -1.7, .12).set_ease(Tween.EASE_OUT); tw.tween_property(r, "position:x", .6, .5).set_trans(Tween.TRANS_ELASTIC); tw.tween_callback(r.queue_free)
	h.ztrata(2)
	L.wrong(self); if not get_meta("rada", false): set_meta("rada", true); L.jiskra_say("lez_4")
