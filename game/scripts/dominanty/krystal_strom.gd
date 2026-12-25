class_name KrystalStrom
extends Node3D
## Křišťálový strom: jádra pulsují, duhové skvrny pod ním se hýbou s hráčem jako odlesky z broušeného skla.
var L: Level
var m: Node3D
var sila := 1.0                                # 0 spí, 1 svítí
var _d := []                                   # [skvrna, místo, materiál]
var _t := 0.0
var _sv := OmniLight3D.new()
var _k := -1.0
## body = [[x, z, průměr, úhel], ...], pole = podlaha, za kterou se skvrny nekreslí
func _init(l: Level, mo: Node3D, body: Array, pole: Rect2, s := 1.0) -> void:
	L = l; m = mo; sila = s; l.ter.add_child(self)
	for b in body:
		var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2.ONE * b[2]; q.mesh = pm; var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/duha.gdshader"); mt.set_shader_parameter("pole", Vector4(pole.position.x, pole.position.y, pole.end.x, pole.end.y)); mt.render_priority = 1; q.material_override = mt; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ
		add_child(q); var o := Vector3(b[0], l.base_y(b[0], b[1]) + .035, b[1]); q.position = o; q.rotation.y = deg_to_rad(b[3]); _d.append([q, o, mt])
	_sv.light_color = Color(.55, .85, 1.0); _sv.omni_range = 9.0; _sv.light_energy = 0.0; add_child(_sv); _sv.position = mo.position + Vector3(0, 4.5, 0) * mo.scale.y + Vector3(-1.8, 0, 1.8)
func _process(dt: float) -> void:
	if L.player == null: return
	_t += dt; var h := L.hrac(m.position).global_position; var v := h - m.position; v.y = 0.0; if v.length() > 34.0: visible = false; return
	visible = true; _k = sila if _k < 0.0 else lerpf(_k, sila, 1.0 - exp(-dt * 1.6)); var pul := .85 + .15 * sin(_t * 1.7)
	for i in _d.size():
		var d: Array = _d[i]; var q: MeshInstance3D = d[0]; q.position = d[1] + v.rotated(Vector3.UP, sin(i * 2.4) * .8) * -.16; q.rotation.y += sin(_t * .3 + i) * dt * .03
		(d[2] as ShaderMaterial).set_shader_parameter("faze", Vector2(v.x, v.z) * .012 + Vector2(i * .37, i * .21)); (d[2] as ShaderMaterial).set_shader_parameter("sila", _k * (.75 + .25 * sin(_t * .9 + i * 1.7)))
	Mats.glow(m, .04 + .18 * _k * pul); _sv.light_energy = 1.6 * _k * pul
