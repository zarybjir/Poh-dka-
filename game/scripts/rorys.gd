class_name Rorys
extends Node3D
## Pohyblivé části letounu Rorýs: křídla se při posílení složí dozadu, prstencový motor hoří podle tahu,
## při průchodu rychlostí zvuku se kolem trupu srazí pára. Drží i robota Šroubka. Bez letadla (v hangáru) jen stojí.

const SVIT := 6.0

var a: Aircraft
var sweep := 0.0        # 0 šípovitost dopředu, 1 složená křídla
var robot: Sroubek
var _wing := {}         # uzel -> základní natočení
var _flame: MeshInstance3D
var _fm: ShaderMaterial
var _cone: MeshInstance3D
var _cm: ShaderMaterial
var _svit: Array[ShaderMaterial] = []
var _em := {}
var _thr := 0.0
var _hot := 0.0
var _pop := 0.0         # rázová vlna po překročení rychlosti zvuku
var _super := false
var _was := false
var _jas := 1.0

static func zvuk(y: float) -> float: return 340.0 - 0.004 * clampf(y, 0.0, 11000.0)

func setup(ac: Aircraft, root: Node3D, mats: Array[ShaderMaterial], w: World) -> void:
	a = ac
	for n in ["WingL", "WingR"]:
		var x := root.find_child(n, true, false) as Node3D
		if x: _wing[x] = x.transform.basis
	for m in mats:
		var e: Variant = m.get_shader_parameter("emission")
		if e is Vector3 and (e as Vector3).length() > 0.01:
			_svit.append(m)
			_em[m] = e
	if w: _jas = minf(1.0, 0.45 / w.base_exposure)
	if a:
		var ex := root.find_child("Exhaust_1", true, false) as Node3D
		_fm = ShaderMaterial.new()
		_fm.shader = load("res://shaders/plamen.gdshader")
		_fm.set_shader_parameter("jas", _jas)
		_flame = _part(_tube([[1.02, 0.0], [0.62, 1.0]], 48, 14), _fm)
		_flame.position = ex.position if ex else Vector3(0, -0.05, 5.5)
		_cm = ShaderMaterial.new()
		_cm.shader = load("res://shaders/kuzel.gdshader")
		_cm.set_shader_parameter("svetlo", (w.sun_col * 0.32 + w.amb * 1.4))
		_cone = _part(_kuzel(), _cm)
		_cone.position = Vector3(0, -0.05, -0.6)
		_cone.visible = false
	robot = Sroubek.new()
	add_child(robot)
	robot.setup(self, w)

func _part(m: Mesh, mt: ShaderMaterial) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.mesh = m
	q.material_override = mt
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.extra_cull_margin = 20.0
	add_child(q)
	return q

## Trubky o poloměru 1; délku a zúžení dopočítá shader
static func _tube(shells: Array, seg: int, rows: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for s: Array in shells:
		for j in rows + 1:
			for i in seg + 1:
				var an := TAU * i / seg
				st.set_uv(Vector2(float(i) / seg, float(j) / rows))
				st.set_color(Color(s[1], 0, 0))
				st.set_normal(Vector3(cos(an), sin(an), 0))
				st.add_vertex(Vector3(cos(an) * s[0], sin(an) * s[0], float(j) / rows))
		for j in rows:
			for i in seg:
				var q := base + j * (seg + 1) + i
				for k: int in [q, q + 1, q + seg + 1, q + 1, q + seg + 2, q + seg + 1]: st.add_index(k)
		base += (rows + 1) * (seg + 1)
	return st.commit()

static func _kuzel() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 56
	var rows := 10
	for j in rows + 1:
		var t := float(j) / rows
		for i in seg + 1:
			var an := TAU * i / seg
			var r := lerpf(1.35, 6.2, pow(t, 0.72))
			st.set_uv(Vector2(float(i) / seg, t))
			st.set_normal(Vector3(cos(an), sin(an), -0.6).normalized())
			st.add_vertex(Vector3(cos(an) * r, sin(an) * r, t * 4.6))
	for j in rows:
		for i in seg:
			var q := j * (seg + 1) + i
			for k: int in [q, q + 1, q + seg + 1, q + 1, q + seg + 2, q + seg + 1]: st.add_index(k)
	return st.commit()

func _fold(k: float) -> void:
	var an := deg_to_rad(68.0) * smoothstep(0.0, 1.0, k)
	for n: Node3D in _wing: n.transform.basis = Basis(Vector3.UP, an if n.name == &"WingL" else -an) * (_wing[n] as Basis)

func visual(dt: float) -> void:
	if a == null:
		_glow(0.30 + 0.05 * sin(Time.get_ticks_msec() * 0.0017))
		robot.step(dt)
		return
	var on := not a.dead
	var bo := on and a.in_boost and a.boost > 0.0
	var tgt := 1.0 if bo else (0.0 if a.gear and a.gear.ext > 0.05 else 0.42 * smoothstep(300.0, 540.0, a.speed))
	if bo != _was:
		_was = bo
		if a.is_player: Sfx.play("wing_fold", 0.0, 1.0, 0 if bo else 1)
	sweep = move_toward(sweep, tgt, dt * (2.0 if bo else 1.3))
	_fold(sweep)
	_thr = lerpf(_thr, a.throttle if on else 0.0, 1.0 - exp(-dt * 5.0))
	_hot = lerpf(_hot, 1.0 if bo else 0.0, 1.0 - exp(-dt * (9.0 if bo else 4.0)))
	_glow(0.12 + 0.55 * _thr + 0.9 * _hot)
	_fm.set_shader_parameter("sila", clampf(_thr * 0.8 + _hot * 0.3, 0.0, 1.0))
	_fm.set_shader_parameter("hori", _hot)
	_flame.visible = _thr > 0.02 or _hot > 0.02
	# rychlost zvuku
	var m := a.speed / zvuk(a.global_position.y)
	if m > 1.0 and not _super and on:
		_super = true
		_pop = 1.0
		if a.is_player:
			Sfx.play("sonic_boom", -2.0)
			var s := a.sim.seat_of(a)
			if s: s.add_shake(0.75)
	elif m < 0.96: _super = false
	_pop = maxf(_pop - dt * 2.8, 0.0)
	var k := smoothstep(0.93, 0.99, m) * (1.0 - smoothstep(1.02, 1.10, m)) if on else 0.0
	k = maxf(k, _pop * _pop * 0.6)
	_cone.visible = k > 0.01
	if _cone.visible:
		_cm.set_shader_parameter("k", k)
		_cm.set_shader_parameter("rozpeti", 1.0 + (1.0 - _pop) * 0.6 if _pop > 0.0 else lerpf(0.75, 1.0, k))
	robot.step(dt)

func _glow(k: float) -> void:
	for m in _svit: m.set_shader_parameter("emission", (_em[m] as Vector3) * k * _jas)

func reset() -> void: robot.home()
