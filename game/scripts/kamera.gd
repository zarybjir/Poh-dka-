class_name Kamera
extends Camera3D
const DIR := Vector3(-.707, 0, .707)
var target := Vector3.ZERO
var dist := 24.5             # běžný odstup, při souboji s bossem se oddálí
var odst := 24.5
var pitch := 38.0
var look := Vector2.ZERO
var shake := 0.0
var focus: Variant = null     # dočasný cíl (ukázka brány)
var naklon := 0.0             # o kolik stupňů se kamera ve scéně skloní k obzoru (záporné = níž)
var _nak := 0.0
var zdvih := 0.0              # o kolik výš míří pohled na vyhlídce
var vyhledy: Array = []       # [střed, poloměr, sklon, odstup, zdvih]
var _p := Vector3.ZERO
var _t := 0.0
func _init() -> void:
	fov = 20; near = 4.0; far = 140.0; cull_mask = 0xFFFFF & ~Odraz.VRSTVA; top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2.ONE; q.mesh = m; q.extra_cull_margin = 16000; q.position.z = -10; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/tus_mobil.gdshader" if Game.mobil else "res://shaders/tus.gdshader"); s.render_priority = -100; q.material_override = s; q.layers = Odraz.BEZ; add_child(q)
func jump_to(p: Vector3) -> void: target = p; _p = p; _vyhled(0.0, true); _place()
var _vy := 0.0
var _boj_t := 0.0             # po souboji výhled ještě chvíli počká, nepřítel na kraji dosahu by jinak kamerou houpal
func _boj(dt: float) -> bool:
	_boj_t = 2.0 if rusi.is_valid() and rusi.call() else maxf(0.0, _boj_t - dt); return _boj_t > 0.0
var rusi := Callable()        # true = teď výhled ne (souboj)
## Vyhlídka: krátký záběr zešikma na krajinu v dálce, na každém místě jen jednou. Potom se kamera sama vrátí nahoru, i když postava stojí.
var zaber := Callable()       # zaber(true) začal, zaber(false) skončil
var smi := Callable()         # smí teď záběr začít a trvat? (ne při rozhovoru)
var hybe := Callable()        # hráč chce hrát dál
var stale := false            # snímky a zkoušky: pohled zůstává, dokud je postava na místě
## stale zapíná i bonusová úroveň, kde je hádanka na obloze
var _zab: Variant = null
var _zab_t := 0.0
const ZABER_MIN := 2.2
const ZABER_MAX := 4.5
func _vyhled(dt: float, hned := false) -> void:
	if vyhledy.is_empty(): return
	var w := 0.0
	if stale:
		for v in vyhledy: var d := Vector2(target.x - v[0].x, target.z - v[0].z).length(); var k := smoothstep(v[1], v[1] * .45, d); if k > w: w = k; _zab = v
		if focus != null or (w > 0.0 and _boj(dt)): w = 0.0
	else:
		if _zab_t <= 0.0 and focus == null and (hned or smi.call()):
			for v in vyhledy: if v.size() < 6 and Vector2(target.x - v[0].x, target.z - v[0].z).length() < v[1] * .7 and not _boj(dt): _zab = v; v.append(true); _zab_t = .0001; if not hned: zaber.call(true)
		if _zab_t > 0.0:
			if hned: w = 1.0
			elif focus != null or not smi.call():
				_zab_t = 0.0; if focus == null: zaber.call(false)
				if _vy < .9 and _zab.size() > 5: _zab.pop_back()      # přerušil ho rozhovor, ukáže se až po něm
			else:
				_zab_t += dt; w = 1.0
				if _zab_t > ZABER_MAX or _zab_t > ZABER_MIN and hybe.call(): _zab_t = 0.0; w = 0.0; zaber.call(false)
	if _zab == null: return
	_vy = w if hned else lerpf(_vy, w, 1.0 - exp(-dt * 1.8)); var e := smoothstep(0.0, 1.0, _vy); pitch = lerpf(38.0, _zab[2], e); zdvih = _zab[4] * e; _od = lerpf(1.0, _zab[3] / 24.5, e)
var _od := 1.0
var _rych := 5.0              # po ukázce se kamera vrací pozvolna
func _process(dt: float) -> void:
	_vyhled(dt); _t += dt; _nak = lerpf(_nak, naklon, 1.0 - exp(-dt * 1.6)); _rych = 2.6 if focus != null else minf(5.0, _rych + dt * 2.0); dist = lerpf(dist, odst, 1.0 - exp(-dt * 1.5)); var g: Vector3 = focus if focus != null else target + right() * look.x * 4.0 + up_dir() * look.y * 4.0
	_p = _p.lerp(g, 1.0 - exp(-dt * _rych)); shake = maxf(0, shake - dt * 1.6); _place()
func _place() -> void:
	var a := deg_to_rad(pitch + _nak); var o := DIR * cos(a) + Vector3.UP * sin(a); var sh := shake * shake * .5
	global_position = _p + Vector3(0, .8 + zdvih, 0) + o * dist * _od + Vector3(sin(_t * 41.0), sin(_t * 53.0), 0) * sh; look_at(global_position - o)
static func right() -> Vector3: return Vector3(.707, 0, .707)
static func up_dir() -> Vector3: return Vector3(.707, 0, -.707)
