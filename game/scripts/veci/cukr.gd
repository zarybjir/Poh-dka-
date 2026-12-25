class_name Cukr
extends Vec
## „Cukr, káva, limonáda“: Vypravěč odříkává se zavřenýma očima, pak je otevře a nikdo v zóně se nesmí hnout.
## zona [x0,z0,x1,z1], zpet [x,z], vec = [x,y,z] kde visí oči (měřítko mer).
var oci: Node3D
var _f := 0               # 0 čeká, 1 odříkává, 2 oči otevřené
var _c := 0.0
var _o := 0.0             # otevření víček
var _rek := false
var _vz := 1.0
var _w := {}
func setup() -> void:
	enabled = false; oci = model("oci_konec", true); oci.top_level = true; var v: Array = p.oci; oci.global_position = Vector3(v[0], v[1], v[2]); oci.rotation.y = -.785; oci.scale = Vector3.ONE * float(p.get("mer", 1.0)); m = oci
	for k in ["zornice_l", "zornice_p", "vicko_l", "vicko_p"]: _w[k] = oci.find_child(k, true, false)
func uvnitr(h: Hrac) -> bool: var z: Array = p.zona; var g := h.global_position; return not h.dead and g.x > z[0] and g.x < z[2] and g.z > z[1] and g.z < z[3]
func tick(dt: float) -> void:
	var tam := L.hraci.filter(uvnitr); _c -= dt
	if tam.is_empty() or L.finished or not on():
		if _f != 0: _f = 0; Zvuk.music(Game.WORLDS[L.world])
	elif not L.talking:
		if _f == 0:
			if not _rek: _rek = true; L.jiskra_say("cukr_2")
			Zvuk.music("ticho"); _odrikej()
		elif _f == 1 and _c <= 0.0: _f = 2; _c = Hra.diff(1.5, 1.8, 2.3); _vz = Hra.diff(.55, .38, .22); Zvuk.play("oci"); L.cam.shake = .25
		elif _f == 2:
			_vz -= dt
			if _vz <= 0.0: for h in tam: if Vector2(h.velocity.x, h.velocity.z).length() > .7 or absf(h.velocity.y) > 1.5: _videl(h); break
			if _c <= 0.0: _odrikej()
	_o = lerpf(_o, 1.0 if _f == 2 else (.12 if fmod(t, 5.0) < .3 else 0.0), 1.0 - exp(-dt * 14.0))
	for k in ["vicko_l", "vicko_p"]: if _w[k]: _w[k].rotation.x = 1.2 * (1.0 - _o)
	var c: Vector3 = tam[int(t * .8) % tam.size()].global_position if tam.size() > 0 else oci.global_position; var d := oci.to_local(c).normalized()
	for k in ["zornice_l", "zornice_p"]: if _w[k]: _w[k].position = _w[k].get_meta("o", _w[k].position) + Vector3(d.x, d.y, 0) * .16; if not _w[k].has_meta("o"): _w[k].set_meta("o", _w[k].position)
	oci.position.y = float(p.oci[1]) + sin(t * .9) * .15
func _odrikej() -> void:
	_f = 1; var l := Zvuk.say("cukr_1"); L.hud.pas("cukr_1", l); _c = Hra.diff(4.4, 3.6, randf_range(1.8, 4.2)); if l > .5: _c = l if Game.diff < 2 else minf(l, _c)
func _videl(h: Hrac) -> void:
	_f = 1; _c = 3.4; Zvuk.play("spatna_barva"); L.hud.pas("cukr_3", Zvuk.say("cukr_3")); L.cam.shake = .5
	if Game.diff == 2: h.hearts -= 1; h.hits += 1; L.hud.refresh(); if h.hearts <= 0: h.konec(); return
	h.bubble(L.floor_pos(Vector3(p.zpet[0], 0, p.zpet[1])), false)
