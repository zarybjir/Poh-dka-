class_name Hledac
extends Vec
## Obří ruka hledá hráče: její stín jezdí po trase. Schovat se jde pod úkryty [[x,z,r],...] nebo mimo stín. zona [x0,z0,x1,z1], zpet [x,z].
var ru: Ruka
var st: MeshInstance3D
var _mat: ShaderMaterial
var _i := 0
var _w := 0.0
var _vid := {}
var _chyt := 0.0
var bezi := false
var r := 2.3
var _cil := Vector3.ZERO
var _rek := false
func setup() -> void:
	enabled = false; r = Hra.diff(2.0, 2.3, 2.6); ru = Ruka.new(); ru.top_level = true; add_child(ru); ru.scale = Vector3.ONE * 1.5; ru.visible = false; m = ru
	st = MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(2, 2); st.mesh = q; _mat = ShaderMaterial.new(); _mat.shader = preload("res://shaders/stin.gdshader"); st.material_override = _mat; st.top_level = true; st.visible = false; st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(st); _cil = Vector3(p.trasa[0][0], 0, p.trasa[0][1])
func uvnitr(h: Hrac) -> bool: var z: Array = p.zona; var g := h.global_position; return g.x > z[0] and g.x < z[2] and g.z > z[1] and g.z < z[3]
func skryt(h: Hrac) -> bool:
	for u in p.ukryty: if Vector2(h.global_position.x - u[0], h.global_position.z - u[1]).length() < u[2]: return true
	return false
func tick(dt: float) -> void:
	var nekdo: bool = L.hraci.any(func(h): return not h.dead and uvnitr(h)) and on() and not L.finished
	if nekdo != bezi:
		bezi = nekdo; Zvuk.music("ticho" if bezi else Game.WORLDS[L.world]); ru.visible = true; st.visible = true
		if bezi and not _rek: _rek = true; Zvuk.play("ruka"); L.jiskra_say(p.get("veta", "ruka_1"))
	if not ru.visible or L.talking: return
	var tr: Array = p.trasa; var g := Vector3(tr[_i][0], 0, tr[_i][1]); var sp: float = p.get("rychlost", 3.2) * Hra.diff(.7, 1.0, 1.35)
	if _chyt > 0.0: _chyt -= dt
	elif _w > 0.0: _w -= dt
	else:
		_cil = _cil.move_toward(g, sp * dt)
		if _cil.distance_to(g) < .05: _i = (_i + 1) % tr.size(); _w = Hra.diff(.9, .6, .35)
	var y := L.base_y(_cil.x, _cil.z); var vy := 7.5 + sin(t * 1.4) * .4 if bezi else 22.0
	if _chyt > .5: vy = 2.2
	ru.global_position = ru.global_position.lerp(Vector3(_cil.x, y + vy, _cil.z), 1.0 - exp(-dt * (4.0 if _chyt <= 0 else 9.0))); ru.rotation = Vector3(0, -.785 + sin(t * .7) * .3, 0); ru.sevreni = 1.0 if _chyt > 0.0 else .15 + .15 * sin(t * 2.0)
	st.global_position = Vector3(_cil.x, y + .06, _cil.z); st.scale = Vector3.ONE * r; var nej := 0.0
	for h in L.hraci:
		var ve: bool = bezi and not h.dead and not h.frozen and uvnitr(h) and Vector2(h.global_position.x - _cil.x, h.global_position.z - _cil.z).length() < r * .86 and not skryt(h)
		_vid[h] = clampf(_vid.get(h, 0.0) + (dt / Hra.diff(1.5, .8, .45) if ve else -dt * 2.0), 0.0, 1.0); nej = maxf(nej, _vid[h])
		if _vid[h] >= 1.0: _chytni(h)
	_mat.set_shader_parameter("k", nej); _mat.set_shader_parameter("sila", clampf(1.4 - (ru.global_position.y - y) / 16.0, 0.0, 1.0)); if not bezi and ru.global_position.y > y + 20.0: ru.visible = false; st.visible = false
func _chytni(h: Hrac) -> void:
	_vid[h] = 0.0; _chyt = 1.1; Zvuk.play("ruka", 1.2); L.cam.shake = .6; if randf() < .5 and not L.talking: L.hud.whisper("ruka_v", Zvuk.say("ruka_v"))
	if Game.diff > 0: h.hearts -= 1; h.hits += 1; L.hud.refresh(); if h.hearts <= 0: h.konec(); return
	h.bubble(L.floor_pos(Vector3(p.zpet[0], 0, p.zpet[1])), false)
