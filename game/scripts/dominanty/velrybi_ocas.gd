class_name VelrybiOcas
extends Node3D
## Velryba prorazí zamrzlé moře: ocas se zvedne z ledu, zamává a s ranou zmizí.
var L: Level
var m: Node3D
var kry: Node3D
var _t := 1.2
var _y := 0.0
var _r := 0.0
const CELK := 13.0
func _init(l: Level, mo: Node3D, k: Node3D) -> void: L = l; m = mo; kry = k; _y = mo.position.y; _r = mo.rotation.y; l.ter.add_child(self)
## Zamrzlé moře ve výšce y, pod kterým plave stejná velryba jako pod ledem na cestě.
static var _more: ShaderMaterial
static func more(l: Level, y: float) -> void:
	_more = ShaderMaterial.new(); _more.shader = preload("res://shaders/led_more.gdshader"); var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(320, 220); q.mesh = pm; q.material_override = _more; q.position = Vector3(60, y, -10); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ; l.ter.add_child(q)
func _process(dt: float) -> void:
	if _more and L.ter.mat: _more.set_shader_parameter("ryba", L.ter.mat.get_shader_parameter("ryba"))
	if not m.visible: return
	var o := _t; _t = fmod(_t + dt, CELK); var v := smoothstep(1.0, 3.6, _t) - smoothstep(8.0, 9.7, _t); m.position.y = _y - (1.0 - v) * 9.5 * m.scale.x; m.rotation.y = _r + sin(_t * .5) * .16
	var oc: Node3D = m.find_child("ocas", true, false); var pl: Node3D = m.find_child("ploutev", true, false); var pad := smoothstep(7.2, 8.8, _t); oc.rotation.x = -.30 * (1.0 - smoothstep(1.0, 4.4, _t)) + .16 * sin(_t * 1.1) * v + pad * .55; pl.rotation.x = .75 * (1.0 - smoothstep(2.2, 4.8, _t)) + .22 * sin(_t * 1.6 + .8) * v - pad * .7
	kry.position.y = lerpf(kry.position.y, _y - .25 + .35 * v + .06 * sin(_t * 2.0), .1)
	if o < 1.3 and _t >= 1.3: _vystrik(1.0); Zvuk.play("led_taje", .6, -6)
	if o < 8.9 and _t >= 8.9: _vystrik(1.7); Zvuk.play("rozliti", .6, -4); L.cam.shake = maxf(L.cam.shake, .35)
func _vystrik(k: float) -> void:
	if Game.args.has("bot"): return
	var p := Vector3(m.position.x, _y + .4, m.position.z); Fx.burst(L, p, Color(.80, .95, 1), int(34 * k), "kapka", 13.0 * k, .75); Fx.burst(L, p, Color(1, 1, 1), int(16 * k), "para", 7.0 * k, 2.6)
