class_name SpiciDrak
extends Node3D
## Hora, která otevře oko: hlava spícího draka na obzoru vyhlídky. Dýchá, z nozder jde pára, a když jede hráč kolem, oko se otevře a sleduje ho.
var L: Level
var m: Node3D
var stred: Vector3
var r := 8.0
var k := 0.0                                   # 0 spí, 1 bdí
var _t := 0.0
var _o := []                                   # [bulva, víčko, směr oka, osa víčka, materiál]
var _sv := OmniLight3D.new()
var _para := []
var _spi := true
func _init(l: Level, mo: Node3D, x: float, z: float, polomer := 8.0) -> void:
	L = l; m = mo; stred = Vector3(x, 0, z); r = polomer; l.ter.add_child(self)
	for s in [["l", 1.0], ["p", -1.0]]:
		var d := Vector3(.86 * s[1], .16, .50).normalized(); var b := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.5; sm.height = 3.0; sm.radial_segments = 48; sm.rings = 24; b.mesh = sm; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/draci_oko.gdshader"); b.material_override = mt; m.find_child("oko_" + s[0], true, false).add_child(b); _o.append([b, m.find_child("vicko_" + s[0], true, false), d, d.cross(Vector3.UP).normalized(), mt, d])
		var q := pary(Vector3(s[1] * .5, .35, 1.0), m.scale.x); m.find_child("nozdra_" + s[0], true, false).add_child(q); _para.append(q)
	_sv.light_color = Color(1, .62, .22); _sv.omni_range = 9.0; _sv.light_energy = 0.0; _o[0][0].get_parent().add_child(_sv); _sv.position = Vector3(1.6, -.4, 2.6)
## Obláčky páry: papírové chomáčky, které stoupají a tají.
static func pary(d: Vector3, mer := 1.0, c := Color(1, .93, .96, .75)) -> CPUParticles3D:
	var q := CPUParticles3D.new(); var qm := QuadMesh.new(); qm.size = Vector2.ONE * 1.1; qm.material = Fx.pmat("para"); q.mesh = qm; q.amount = 14; q.lifetime = 3.2; q.direction = d; q.spread = 14; q.initial_velocity_min = 1.0 * mer; q.initial_velocity_max = 1.7 * mer; q.gravity = Vector3(0, .35, 0); q.damping_min = .3; q.damping_max = .6; q.color = c; q.angle_max = 360; q.local_coords = false; q.emitting = false
	var cu := Curve.new(); cu.add_point(Vector2(0, .25)); cu.add_point(Vector2(.35, 1)); cu.add_point(Vector2(1, .1)); q.scale_amount_curve = cu; q.scale_amount_min = .5 * mer; q.scale_amount_max = 1.2 * mer; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return q
func _process(dt: float) -> void:
	if not m.visible or L.player == null: k = 0.0; return
	_t += dt; var h := L.hrac(stred); var bl := Vector2(h.global_position.x - stred.x, h.global_position.z - stred.z).length() < r and L.cam.pitch < 24.0; k = clampf(k + dt * (.42 if bl else -.8), 0.0, 1.0)
	if bl and _spi and k > .05: _spi = false; Zvuk.play("balvan", .6, -12); Zvuk.play("oci", .55, -4); L.cam.shake = maxf(L.cam.shake, .25)
	if not bl and k <= 0.0: _spi = true
	var n := sin(_t * 1.25); m.scale = m.scale.x * Vector3(1, 1, 1); (m.find_child("hlava", true, false) as Node3D).scale = Vector3(1.0 + .006 * n, 1.0 + .020 * n, 1.0)
	for q: CPUParticles3D in _para: q.emitting = n < -.1
	for i in 2:
		var a: Array = _o[i]; var kk := clampf(k * 1.25 - i * .25, 0.0, 1.0); var e := smoothstep(0.0, .35, kk) * .30 + smoothstep(.5, .85, kk) * .70      # nejdřív škvírka, pak dokořán
		var mrk := smoothstep(.10, .0, absf(fposmod(_t, 4.7) - 4.4)) * float(kk >= 1.0); (a[1] as Node3D).basis = Basis(a[3], deg_to_rad(64.0) * e * (1.0 - mrk))
		var cil: Vector3 = (a[0] as Node3D).global_transform.affine_inverse() * (h.global_position + Vector3.UP * .8); cil = cil.normalized(); var s0: Vector3 = a[2]; if s0.angle_to(cil) > .62: cil = s0.slerp(cil, .62 / s0.angle_to(cil))
		a[5] = (a[5] as Vector3).lerp(cil, 1.0 - exp(-dt * 3.0)).normalized(); (a[4] as ShaderMaterial).set_shader_parameter("smer", a[5]); (a[4] as ShaderMaterial).set_shader_parameter("otevreno", e)
	for s in ["l", "p"]: var u: Node3D = m.find_child("ucho_" + s, true, false); u.rotation = Vector3(sin(_t * .9) * .05 - k * .12, 0, (sin(_t * 1.25) * .06 + smoothstep(.93, 1.0, sin(_t * .7)) * .2) * (1 if s == "l" else -1))
	_sv.light_energy = 2.2 * k
