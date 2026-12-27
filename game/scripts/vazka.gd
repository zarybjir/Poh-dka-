class_name Vazka
extends Node3D
## Pohyblivé části letounu Vážka. Čtyři křídla se natáčejí samostatně, článkovaný ocas se ohýbá do zatáčky, výkyvné motory
## míří tahem tam, kam má letoun uhnout, a při brzdění se obrátí dopředu. Hlaveň pod přídí sleduje cíl.
## Bez letadla (v hangáru) části předvádějí pohyb samy.

var a: Aircraft
var s := Vector3.ZERO      # vyhlazené vychýlení: x klopení (+ nahoru), y bočení (+ doprava), z klonění (+ doprava)
var brk := 0.0             # 1 brzdění obráceným tahem
var fold := 0.0            # 1 křídla složená dozadu při posílení
var hover := 0.0           # 1 motory drží letoun na místě
var tilt := [0.0, 0.0]     # sklon motorů, 0 dozadu, + přes spodek dopředu
var _v := Vector3.ZERO
var _seg: Array[Vector3] = []
var _tail: Array[Node3D] = []
var _fin: Array[Node3D] = []
var _wing: Array[Node3D] = []   # přední levé, přední pravé, zadní levé, zadní pravé
var _eng: Array[Node3D] = []
var _turret: Node3D
var _base := {}
var _flame: Array[MeshInstance3D] = []
var _fm: Array[ShaderMaterial] = []
var _jet: Array[MeshInstance3D] = [] # řídicí trysky
var _jm: Array[ShaderMaterial] = []
var _svit: Array[ShaderMaterial] = []
var _em := {}
var _last := Basis.IDENTITY
var _has := false
var _thr := 0.0
var _hot := 0.0
var _jas := 1.0
var _t := 0.0
var _aim := Vector2.ZERO
var _cd := 0.0
var _brk_was := false

# místo, směr výtoku, osa a znaménko vychýlení, při kterém tryska pracuje
const JETS := [
	[Vector3(-0.66, 0.08, -4.42), Vector3.LEFT, 1, 1.0], [Vector3(0.66, 0.08, -4.42), Vector3.RIGHT, 1, -1.0],
	[Vector3(0, 0.26, -4.75), Vector3.UP, 0, -1.0], [Vector3(0, -0.50, -4.6), Vector3.DOWN, 0, 1.0],
]

func setup(ac: Aircraft, root: Node3D, mats: Array[ShaderMaterial], w: World) -> void:
	a = ac
	var get_ := func(n: String) -> Node3D:
		var x := root.find_child(n, true, false) as Node3D
		if x: _base[x] = x.transform.basis
		return x
	for i in 5:
		_tail.append(get_.call("Tail%d" % (i + 1)))
		_seg.append(Vector3.ZERO)
	for n in ["TailFinT", "TailFinL", "TailFinR"]: _fin.append(get_.call(n))
	for n in ["Wing1L", "Wing1R", "Wing2L", "Wing2R"]: _wing.append(get_.call(n))
	for n in ["EngineL", "EngineR"]: _eng.append(get_.call(n))
	_turret = get_.call("Turret")
	for m in mats:
		var e: Variant = m.get_shader_parameter("emission")
		if e is Vector3 and (e as Vector3).length() > 0.01:
			_svit.append(m)
			_em[m] = e
	if w: _jas = minf(1.0, 0.45 / w.base_exposure)
	_t = randf() * 20.0
	if a == null: return
	var big := Rorys._tube([[1.02, 0.0], [0.62, 1.0]], 32, 12)
	for e in _eng:
		var f := _plamen(big, e, _fm)
		f.position = Vector3(0, 0, 0.78)
		f.scale = Vector3(0.31, 0.31, 0.52)
		_flame.append(f)
	var small := Rorys._tube([[1.0, 0.0], [0.5, 1.0]], 10, 5)
	for j: Array in JETS: _jet.append(_tryska(small, self, j[0], j[1]))
	for i in 4:
		# na koncích křídel nahoru i dolů podle klonění
		var tip := root.find_child("Wingtip%d%s" % [i / 2 + 1, "L" if i % 2 == 0 else "R"], true, false) as Node3D
		_jet.append(_tryska(small, tip if tip else self, Vector3.ZERO, Vector3.UP))

func _plamen(m: Mesh, to: Node3D, arr: Array[ShaderMaterial]) -> MeshInstance3D:
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/plamen.gdshader")
	mt.set_shader_parameter("jas", _jas)
	mt.set_shader_parameter("b1", Vector3(0.04, 1.0, 0.42))
	mt.set_shader_parameter("b2", Vector3(0.05, 0.42, 0.85))
	mt.set_shader_parameter("b3", Vector3(0.72, 1.0, 0.86))
	arr.append(mt)
	var q := MeshInstance3D.new()
	q.mesh = m
	q.material_override = mt
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.extra_cull_margin = 8.0
	to.add_child(q)
	return q

func _tryska(m: Mesh, to: Node3D, at: Vector3, d: Vector3) -> MeshInstance3D:
	var q := _plamen(m, to, _jm)
	q.position = at
	q.basis = Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.9 else Vector3.BACK) * Basis.from_scale(Vector3(0.075, 0.075, 0.26))
	q.visible = false
	return q

func visual(dt: float) -> void:
	_t += dt
	var on := a != null and not a.dead
	var tgt := Vector3.ZERO
	var bo := false
	var bk := false
	var load_ := 0.0
	if a == null:
		# v hangáru: chvíli klid, chvíli předvádění
		var k := smoothstep(-0.25, 0.35, sin(_t * 0.33))
		tgt = Vector3(0.25 + 0.5 * sin(_t * 1.1), 0.75 * sin(_t * 0.73 + 1.0), 0.8 * sin(_t * 0.9 + 2.0)) * k
	elif on:
		# skutečné otáčení letounu platí i v záznamu, výchylky páky přidají okamžitou odezvu
		var b := a.global_transform.basis.orthonormalized()
		if _has and dt > 0.0:
			var r := (_last.inverse() * b).get_euler() / dt
			tgt = Vector3(r.x / 1.7, -r.y / 1.1, -r.z / 4.5).clamp(-Vector3.ONE, Vector3.ONE)
		_last = b
		_has = true
		tgt = (tgt * 0.7 + Vector3(a.in_pitch, a.in_yaw, a.in_roll) * 0.6).clamp(-Vector3.ONE, Vector3.ONE)
		if a.gear and a.gear.ext > 0.05: tgt.x = maxf(tgt.x, -0.15) # u země ocas nesmí škrtnout
		bo = a.boosting
		bk = a.in_brake
		load_ = clampf(a.g_load / 24.0, -0.5, 1.0)
	if on and a.is_player: _sound(tgt, bk, dt)
	# pružné dotažení do polohy, po kratších krocích
	var n := ceili(dt * 90.0)
	for i in n:
		_v += ((tgt - s) * 170.0 - _v * 17.0) * dt / n
		s += _v * dt / n
	brk = lerpf(brk, 1.0 if bk else 0.0, 1.0 - exp(-dt * 9.0))
	fold = lerpf(fold, 1.0 if bo else 0.0, 1.0 - exp(-dt * 5.0))
	hover = lerpf(hover, 1.0 - smoothstep(20.0, 46.0, a.speed) if on and not (a.gear and a.gear.field) else 0.0, 1.0 - exp(-dt * 5.0))
	_wings(load_)
	_tails(dt)
	_engines(dt, on)
	_gun(dt, on)
	_jets(tgt, on)
	_glow(0.16 + 0.05 * sin(_t * 1.9) + 0.45 * _thr + 0.35 * s.length() + 0.6 * _hot)

func _wings(load_: float) -> void:
	for i in 4:
		var w := _wing[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		var front := i < 2
		var inc := (s.x * 0.55 + brk * 1.0) * (1.0 if front else -0.85) - side * s.z * 0.55
		inc *= 1.0 - 0.6 * fold
		inc += 0.012 * sin(_t * 23.0 + i * 1.7) * clampf(absf(load_) * 3.0, 0.0, 1.0)
		var back := fold * (0.80 if front else 0.42) + brk * (-0.10 if front else 0.12) + side * s.y * 0.22
		var flap := 0.05 + load_ * 0.16 + (0.10 if front else -0.06) * hover + 0.02 * sin(_t * 1.3 + i)
		w.transform.basis = Basis(Vector3.UP, -side * back) * Basis(Vector3.BACK, side * flap) * Basis(Vector3.RIGHT, inc) * (_base[w] as Basis)

func _tails(dt: float) -> void:
	var prev := s
	var stiff := 1.0 - 0.6 * fold
	for i in 5:
		_seg[i] = _seg[i].lerp(prev, 1.0 - exp(-dt * 15.0)) # vlna postupuje článek po článku
		prev = _seg[i]
		var q := prev * stiff
		var w := 0.014 * sin(_t * 1.7 - i * 0.7)
		_tail[i].transform.basis = Basis(Vector3.UP, q.y * 0.17 + w) * Basis(Vector3.RIGHT, -q.x * 0.17 + w * 0.6) * Basis(Vector3.BACK, q.z * 0.10) * (_base[_tail[i]] as Basis)
	var e := _seg[4]
	var open := brk * 0.85 + 0.30 * minf(e.length(), 1.0) - 0.30 * fold
	for i in 3:
		# horní list pomáhá bočení, spodní dva klopení
		var d := open + (0.0 if i == 0 else e.x * 0.25 + (e.y if i == 1 else -e.y) * 0.25)
		_fin[i].transform.basis = (_base[_fin[i]] as Basis) * Basis(Vector3.RIGHT, -d)

func _engines(dt: float, on: bool) -> void:
	_thr = lerpf(_thr, maxf(maxf(a.throttle, brk * 0.9), hover * 0.6) if on else 0.0, 1.0 - exp(-dt * 7.0))
	_hot = lerpf(_hot, 1.0 if on and a.boosting else 0.0, 1.0 - exp(-dt * (9.0 if on and a.boosting else 4.0)))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var free := 1.0 - 0.5 * maxf(brk, hover)
		var want := lerpf(brk * 2.72, 1.5, hover) - s.x * 0.65 * free - side * s.z * 0.55 * free
		tilt[i] = lerpf(tilt[i], want, 1.0 - exp(-dt * 13.0))
		_eng[i].transform.basis = Basis(Vector3.UP, s.y * 0.30 * free) * Basis(Vector3.RIGHT, tilt[i]) * (_base[_eng[i]] as Basis)
		if _flame.is_empty(): continue
		_fm[i].set_shader_parameter("sila", clampf(_thr * 0.75 + _hot * 0.35 - side * s.z * 0.12, 0.0, 1.0))
		_fm[i].set_shader_parameter("hori", _hot)
		_flame[i].visible = _thr > 0.02 or _hot > 0.02

func _gun(dt: float, on: bool) -> void:
	var want := Vector2(s.y * 0.40, s.x * 0.22)
	if on and a.is_player and a.sim:
		var st := a.sim.seat_of(a)
		var t: Node3D = st.aim_target() if st else null
		if t:
			var d := _turret.get_parent_node_3d().global_transform.basis.orthonormalized().inverse() * (st.lead_point(t) - _turret.global_position)
			want = Vector2(atan2(d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	want = want.clamp(Vector2(-0.6, -0.6), Vector2(0.6, 0.12))
	_aim = _aim.lerp(want, 1.0 - exp(-dt * 14.0))
	_turret.transform.basis = Basis(Vector3.UP, -_aim.x) * Basis(Vector3.RIGHT, _aim.y) * (_base[_turret] as Basis)

func _jets(tgt: Vector3, on: bool) -> void:
	for i in _jet.size():
		var k := 0.0
		if on:
			if i < 4: k = tgt[JETS[i][2]] * float(JETS[i][3]) # odezva předbíhá pohyb trupu
			else:
				var up := tgt.z * (1.0 if i % 2 == 1 else -1.0) # vpravo se fouká vzhůru, když se kloní doprava
				k = absf(up)
				_jet[i].basis = Basis.looking_at(Vector3.DOWN if up > 0.0 else Vector3.UP, Vector3.BACK) * Basis.from_scale(Vector3(0.06, 0.06, 0.22))
		k = smoothstep(0.35, 0.9, k)
		_jet[i].visible = k > 0.02
		_jm[i].set_shader_parameter("sila", k)
		_jm[i].set_shader_parameter("hori", k * 0.5)

func _sound(tgt: Vector3, bk: bool, dt: float) -> void:
	_cd -= dt
	var d := (tgt - s).length()
	if _cd <= 0.0 and d > 0.75:
		_cd = 0.22
		Sfx.play("vazka_servo", lerpf(-9.0, -2.0, clampf(d - 0.75, 0.0, 1.0)), randf_range(0.92, 1.12))
	if bk and not _brk_was: Sfx.play("vazka_brzda", -1.0)
	_brk_was = bk

func _glow(k: float) -> void:
	for m in _svit: m.set_shader_parameter("emission", (_em[m] as Vector3) * k * _jas)
