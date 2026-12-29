class_name Vzducholod
extends Vec
## Vzducholoď u výšiny. Kdo k ní přijde a zmáčkne „použít“, nastoupí se všemi dětmi a obletí celý svět. body = [[x, y, z], ...] trasa, na konci přistane zpátky. Skok let zkrátí.
var leti := false
var _k := Curve3D.new()
var _s := 0.0
var _jedou: Array[Hrac] = []
var _dom := Vector3.ZERO
var _rot := 0.0
const MISTA := [Vector3(.75, .02, 0), Vector3(-.05, .02, .15), Vector3(-.85, .02, -.1)]
func setup() -> void:
	m = model("vzducholod", true); reach = 1.6; _dom = global_position; _rot = deg_to_rad(p.get("rot", 45.0)); rotation.y = _rot; var b: Array = p.body; var P: Array[Vector3] = [_dom]; for q in b: P.append(Vector3(q[0], q[1], q[2]))
	P.append(_dom); var n := P.size()
	for i in n:
		var t_ := (P[mini(i + 1, n - 1)] - P[maxi(i - 1, 0)]) * .20
		if i in [0, n - 1]: t_ = Vector3.UP * (2.5 if i == 0 else -2.5)
		_k.add_point(P[i], -t_, t_)
func can_use(q: Hrac) -> bool: return visible and not leti and on() and q.held == null and not L.talking
func use(_q: Hrac) -> void:
	leti = true; _s = 0.0; _jedou = []; Zvuk.play("skok_houba", .8); L.set_flag(id if id != "" else "let", true); L.scena(global_position); L.jiskra_say("osl_let", true)
	for h in L.hraci:
		if h.dead: continue
		_jedou.append(h); h.set_physics_process(false); h.velocity = Vector3.ZERO; h.inv = 3.0; h.rig.pose = "stoj"; h.rig.speed = 0.0
		if h.held: h.drop(false)
func tick(dt: float) -> void:
	if part("vrtule"): part("vrtule").rotation.x += dt * (9.0 if leti else 1.4)
	if part("vlajka"): part("vlajka").rotation.y = sin(t * 5.0) * .3
	visible = on(); if not leti: m.position.y = sin(t * 1.1) * .10; return
	var l := _k.get_baked_length(); var rych := 9.0 * smoothstep(0.0, 6.0, _s + .8) * smoothstep(-.6, 9.0, l - _s); _s += maxf(rych, .5) * dt * (4.0 if Game.test and not Game.args.has("sceny") else 1.0)
	if _s > 6.0 and _s < l - 14.0 and _jedou.any(func(h): return h.vst.drzi("skok")): _s = l - 14.0
	var a := _k.sample_baked(minf(_s, l)); var b := _k.sample_baked(minf(_s + 1.2, l)); var d := b - a; global_position = a; if Vector2(d.x, d.z).length() > .3: rotation.y = lerp_angle(rotation.y, atan2(-d.z, d.x), 1.0 - exp(-dt * 1.6))
	var kr := minf(smoothstep(0.0, 14.0, _s), smoothstep(0.0, 12.0, l - _s)); L.cam.focus = a + Vector3.DOWN * a.y * .5 * kr; L.zoom = lerpf(24.0, 50.0, kr)
	for i in _jedou.size(): var h := _jedou[i]; if is_instance_valid(h): h.global_position = global_transform * (MISTA[i % 3] as Vector3); h.rig.rotation.y = lerp_angle(h.rig.rotation.y, -.785, .1); h.inv = 1.0
	if _s >= l - .05: _vystup()
func _vystup() -> void:
	leti = false; global_position = _dom; rotation.y = _rot; var v: Array = p.vystup
	for i in _jedou.size(): var h := _jedou[i]; if is_instance_valid(h): h.global_position = L.floor_pos(Vector3(v[0] + [0, 1.0, -1.0][i % 3], 0, v[1] + [0, 1.0, -1.0][i % 3])) + Vector3.UP * .1; h.safe = h.global_position; h.set_physics_process(true); h.velocity = Vector3.ZERO
	L.konec_sceny(); Zvuk.play("spravne")
