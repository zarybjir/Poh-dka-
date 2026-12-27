class_name F35
extends Node3D
## Pohyblivé části letounu Poštolka (F-35B). Pod letovou rychlostí a při brzdění se za kabinou otevře zvedací ventilátor,
## tryska ze tří článků se sklopí dolů a letoun nese tah místo křídel.
## Bez letadla (v hangáru) se části otevírají a zavírají samy.

var a: Aircraft
var open := 0.0        # 0 běžný let, 1 kryty otevřené a tryska dole
var spin := 0.0        # otáčky ventilátoru 0..1
var hot := 0.0
var _thr := 0.0
var _t := 0.0
var _ang := 0.0
var _brk := 0.0
var _was := false
var _swing := 0.0      # výkyv trysky podle řízení ve visu
var _n := {}
var _base := {}
var _flame: MeshInstance3D
var _fm: ShaderMaterial
var _svit: Array[ShaderMaterial] = []
var _em := {}
var _jas := 1.0

const PARTS := ["FanDoor", "AuxL", "AuxR", "FanLowL", "FanLowR", "NozDoorL", "NozDoorR", "Fan", "Noz1", "Noz2", "Noz3", "AileronL", "AileronR", "RudderL", "RudderR", "ElevatorL", "ElevatorR"]
const DOWN := 1.62     # největší sklopení trysky v radiánech
const TIME := 1.15     # doba otevření v sekundách

func setup(ac: Aircraft, root: Node3D, mats: Array[ShaderMaterial], w: World) -> void:
	a = ac
	for n: String in PARTS:
		var x := root.find_child(n, true, false) as Node3D
		_n[n] = x
		_base[n] = x.transform.basis
	for m in mats:
		var e: Variant = m.get_shader_parameter("emission")
		if e is Vector3 and (e as Vector3).length() > 0.01:
			_svit.append(m)
			_em[m] = e
	if w: _jas = minf(1.0, 0.45 / w.base_exposure)
	_t = 4.0
	if a == null: return
	_fm = ShaderMaterial.new()
	_fm.shader = load("res://shaders/plamen.gdshader")
	_fm.set_shader_parameter("jas", _jas)
	_fm.set_shader_parameter("b1", Vector3(1.0, 0.42, 0.10))
	_fm.set_shader_parameter("b2", Vector3(0.62, 0.30, 0.70))
	_fm.set_shader_parameter("b3", Vector3(1.0, 0.80, 0.55))
	_flame = MeshInstance3D.new()
	_flame.mesh = Rorys._tube([[1.0, 0.0], [0.6, 1.0]], 36, 14)
	_flame.material_override = _fm
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.extra_cull_margin = 12.0
	(_n.Noz3 as Node3D).add_child(_flame)
	_flame.position = Vector3(0, 0, 0.22)
	_flame.scale = Vector3(0.38, 0.38, 0.62)

## Má letoun nést tah místo křídel? Platí stejně za letu i v záznamu.
func wanted() -> bool:
	if a == null or a.dead: return false
	var vs: float = a.stats.vstall
	if a.boosting and not a.vis and a.speed > vs * 0.9: return false
	if a.gear and a.gear.field: return a.in_brake and a.speed < 25.0
	return a.vis or a.speed < vs * 1.30 or a.in_brake and a.speed < vs * 2.2

func visual(dt: float) -> void:
	_t += dt
	var on := a != null and not a.dead
	var goal := 0.0
	if a == null: goal = smoothstep(-0.15, 0.15, sin(_t * 0.42 - 1.2))
	elif wanted(): goal = 1.0
	if a and a.is_player and on:
		if goal > 0.5 != _was: Sfx.play("f35_kryty", -4.0, 1.0 if goal > 0.5 else 0.88)
		_was = goal > 0.5
	open = move_toward(open, goal, dt / TIME)
	spin = lerpf(spin, open if on else open * 0.25, 1.0 - exp(-dt * 2.6))
	# nejdřív kryty, potom tryska; při zavírání obráceně
	var lid := smoothstep(0.0, 0.55, open)
	var noz := smoothstep(0.30, 1.0, open)
	_rot("FanDoor", Vector3.RIGHT, lid * 1.13)
	_rot("AuxL", Vector3.BACK, lid * 1.25)
	_rot("AuxR", Vector3.BACK, -lid * 1.25)
	_rot("FanLowL", Vector3.BACK, -lid * 1.45)
	_rot("FanLowR", Vector3.BACK, lid * 1.45)
	_rot("NozDoorL", Vector3.BACK, -lid * 1.40)
	_rot("NozDoorR", Vector3.BACK, lid * 1.40)
	# tah pomáhá brzdit i zrychlovat ve visu
	var sw := 0.0
	if on and open > 0.2: sw = (0.16 if a.in_brake and a.speed > 6.0 else 0.0) - (clampf(a.throttle * 0.5, 0.0, 0.35) if a.speed < 60.0 else 0.35)
	_swing = lerpf(_swing, sw, 1.0 - exp(-dt * 4.0))
	var q := noz * (DOWN + _swing) / 3.0
	for n in ["Noz1", "Noz2", "Noz3"]: _rot(n, Vector3.RIGHT, q)
	_ang = fposmod(_ang + dt * spin * 34.0, TAU)
	_rot("Fan", Vector3.UP, _ang)
	# klapky dolů při pomalém letu, obě směrovky ven jako vzdušná brzda
	_brk = lerpf(_brk, 1.0 if on and a.in_brake and not (a.gear and a.gear.field) else 0.0, 1.0 - exp(-dt * 8.0))
	for s: float in [-1.0, 1.0]:
		var k := "L" if s < 0.0 else "R"
		var f := noz * 0.42
		if on: (_n["Aileron" + k] as Node3D).transform.basis *= Basis(Vector3.RIGHT, f)
		else: _rot("Aileron" + k, Vector3.RIGHT, f)
		if on: (_n["Rudder" + k] as Node3D).transform.basis *= Basis(Vector3.UP, s * _brk * 0.45)
	_thr = lerpf(_thr, maxf(a.throttle * 0.55, open * 0.35) if on else 0.0, 1.0 - exp(-dt * 6.0))
	hot = lerpf(hot, 1.0 if on and a.boosting else 0.0, 1.0 - exp(-dt * (8.0 if on and a.boosting else 4.0)))
	if _flame:
		_fm.set_shader_parameter("sila", hot * 0.85)
		_fm.set_shader_parameter("hori", hot)
		_flame.visible = hot > 0.02 # bez posílení plamen vidět není, jen žhne vnitřek trysky
	for m in _svit: m.set_shader_parameter("emission", (_em[m] as Vector3) * (0.22 + 0.55 * _thr + 1.3 * hot) * _jas)

func _rot(n: String, ax: Vector3, r: float) -> void:
	(_n[n] as Node3D).transform.basis = Basis(ax, r) * (_base[n] as Basis)
