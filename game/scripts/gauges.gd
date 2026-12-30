class_name Gauges
extends Node3D
## Budíky v kabině. Ciferníky se jednou vykreslí do atlasu, ručičky kreslí shader podle letových dat.
## Polohy budíků na palubních deskách jsou v models/aircraft/gauges.json.

const CELL := 320
const GRID := Vector2i(4, 3)
const ORDER := ["asi", "alt", "vsi", "rpm", "g", "hdg", "oil", "boost", "clock", "heat", "agl", "mis"]
const SWEEP := 2.36 # polovina rozsahu stupnice v radiánech
const INK := Color(0.93, 0.92, 0.85)
const DIM := Color(0.66, 0.66, 0.62)

static var _pos := {}

var sim: Seat
var p: Aircraft
var mats := {}
var asi_max := 600.0
var _vp: SubViewport
var _units := -1
var _v := {}
var _gmax := 0.0
var _in := false
var _cut: Array[ShaderMaterial] = []
var _skin: Array[ShaderMaterial] = [] # povrch vlastního letadla

func setup(s: Seat, pl: Aircraft) -> void:
	sim = s
	p = pl
	if _pos.is_empty(): _pos = JSON.parse_string(FileAccess.get_file_as_string("res://models/aircraft/gauges.json"))
	var nm := String(p.stats.get("model", "")).get_file().get_basename()
	var list: Array = _pos.get(nm, [])
	# tělo zaměřovače, které v modelu chybí
	for e: Dictionary in _pos.get(nm + "_drzak", []):
		var k := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(e.s[0], e.s[1], e.s[2])
		k.mesh = bx
		k.position = Vector3(e.p[0], e.p[1], e.p[2])
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := StandardMaterial3D.new()
		b.albedo_color = Color(0.03, 0.03, 0.032)
		b.roughness = 0.9
		k.material_override = Mats.make(b, sim.world, {matny = true})
		add_child(k)
	_hide_pilot()
	var sh: Shader = load("res://shaders/gauge.gdshader")
	for e: Dictionary in list:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE * float(e.r) * 2.0
		q.mesh = qm
		var n := Vector3(e.n[0], e.n[1], e.n[2])
		q.position = Vector3(e.p[0], e.p[1], e.p[2]) + n * 0.0015
		q.basis = Basis.looking_at(-n, Vector3.UP)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visibility_range_end = 12.0
		var m := ShaderMaterial.new()
		m.shader = sh
		var i := ORDER.find(e.t)
		if i >= 0: m.set_shader_parameter("cell", Vector2(i % GRID.x, i / GRID.x))
		m.set_shader_parameter("kind", {alt = 1, clock = 1, hdg = 2, att = 3}.get(e.t, 0))
		m.set_shader_parameter("grid", Vector2(GRID))
		m.set_shader_parameter("glow", 0.10 / maxf(sim.world.base_exposure, 0.05))
		sim.world.register(m)
		q.material_override = m
		mats[e.t] = m
		add_child(q)

## Oči jsou obvykle uvnitř pilotovy helmy, která zevnitř není vidět. Kde jsou posunuté mimo ni (stats.eye),
## se v pohledu z kabiny hlava a ramena nevykreslují, jinak by při rozhlížení zasahovaly do obrazu.
func _hide_pilot() -> void:
	_skin = p.skody.mats.duplicate()
	for m: ShaderMaterial in p.mats: if m.shader == Mats._glass: _skin.append(m)
	if not p.stats.has("eye"): return
	var c := p.model.find_child("CockpitCam", true, false) as Node3D
	var body := p.model.find_child("Body", true, false) as MeshInstance3D
	if c == null or body == null: return
	var o := (_rel(body).affine_inverse() * _rel(c)).origin
	for i in body.mesh.get_surface_count():
		var m := body.get_active_material(i) as ShaderMaterial
		if m == null: continue
		m.shader = load("res://shaders/lit_cut.gdshader")
		m.set_shader_parameter("cut", Vector4(o.x, o.y - 0.22, o.z + 0.06, 0.0))
		_cut.append(m)

func _rel(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var q: Node = n
	while q is Node3D and q != p.model:
		t = (q as Node3D).transform * t
		q = q.get_parent()
	return t

func cockpit(on: bool) -> void:
	if on == _in: return
	_in = on
	for m in _skin: m.set_shader_parameter("kabina", on)
	for m in _cut:
		var c: Vector4 = m.get_shader_parameter("cut")
		c.w = 0.36 if on else 0.0
		m.set_shader_parameter("cut", c)

func update(dt: float) -> void:
	if mats.is_empty(): return
	if _units != int(Game.opt.units):
		_units = int(Game.opt.units)
		_faces()
	var ft := _units == 1
	var f := 1.0 - exp(-dt * 7.0)
	var b := p.global_transform.basis.orthonormalized()
	var fw := -b.z
	var kmh := p.speed * 3.6 * (0.54 if ft else 1.0)
	var h := sim.world.region.real(p.global_position.y) * (3.281 if ft else 1.0)
	var vs := p.vel.y * (1.0 if not ft else 1.969) # m/s nebo stovky ft/min
	# setrvačnost ručiček
	_put("asi", Vector4(_scale(_ease("asi", kmh, f) / asi_max), 0, 0, 0))
	_put("alt", Vector4(h / 1000.0 * TAU, h / 10000.0 * TAU, 0, 0))
	_put("vsi", Vector4(-PI / 2.0 + clampf(_ease("vsi", vs, f * 0.6) / (60.0 if not ft else 120.0), -1.0, 1.0) * 2.75, 0, 0, 0))
	var thr := 0.0 if p.dead else clampf(0.22 + 0.66 * p.throttle + (0.10 if p.boosting else 0.0), 0.0, 1.0)
	_put("rpm", Vector4(_scale(_ease("rpm", thr, f * 0.35) + sin(sim.time * 31.0) * 0.0015), 0, 0, 0))
	var g := _ease("g", p.g_load, f)
	_gmax = maxf(_gmax, g)
	_put("g", Vector4(_scale((clampf(g, -4.0, _g_top()) + 4.0) / (_g_top() + 4.0)), 0, _scale((clampf(_gmax, 1.0, _g_top()) + 4.0) / (_g_top() + 4.0)), 1))
	_put("oil", Vector4(_scale(_ease("oil", clampf(p.hp / p.max_hp, 0.0, 1.0), f)), 0, 0, 0))
	_put("boost", Vector4(_scale(_ease("boost", p.boost, f)), 0, 0, 0))
	_put("heat", Vector4(_scale(_ease("heat", sim.heat, f)), 0, 0, 0))
	_put("mis", Vector4(_scale(_ease("mis", float(sim.missiles_left) / _mis_max(), f)), 0, 0, 0))
	if mats.has("agl"):
		var pos := p.global_position
		var agl := maxf(pos.y - sim.world.region.surface(pos.x, pos.z), 0.0) * (3.281 if ft else 1.0)
		# odmocninová stupnice: nejpodrobnější těsně nad zemí
		_put("agl", Vector4(_scale(sqrt(minf(_ease("agl", agl, f), _agl_max()) / _agl_max())), 0, 0, 0))
	var t := float(sim.time)
	_put("clock", Vector4(t / 60.0 * TAU, t / 3600.0 * TAU, 0, 0))
	if absf(fw.y) < 0.995: _v.hdg = atan2(fw.x, -fw.z)
	_put("hdg", Vector4(_v.get("hdg", 0.0), 0, 0, 0))
	_put("att", Vector4(atan2(-b.x.y, b.y.y), rad_to_deg(asin(clampf(fw.y, -1.0, 1.0))) / 40.0, 0, 0))

func _g_top() -> float: return 12.0 if float(p.stats.gmax) < 12.0 else 24.0

func _mis_max() -> float: return float(maxi(sim.missiles_max, 2))

func _agl_max() -> float: return 2500.0 if _units == 1 else 800.0

func _put(k: String, v: Vector4) -> void:
	if mats.has(k): (mats[k] as ShaderMaterial).set_shader_parameter("val", v)

func _ease(k: String, v: float, f: float) -> float:
	_v[k] = lerpf(_v.get(k, v), v, clampf(f, 0.0, 1.0))
	return _v[k]

func _scale(x: float) -> float: return lerpf(-SWEEP, SWEEP, clampf(x, -0.02, 1.03))

# ---------- ciferníky ----------
func _faces() -> void:
	var top := float(p.stats.vmax) * 3.6 * 1.45 * (0.54 if _units == 1 else 1.0)
	asi_max = ceilf(top / 100.0) * 100.0 if top < 1500.0 else ceilf(top / 400.0) * 400.0
	if DisplayServer.get_name() == "headless": return
	if _vp: _vp.queue_free()
	_vp = SubViewport.new()
	_vp.size = GRID * CELL
	_vp.disable_3d = true
	_vp.msaa_2d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Control.new()
	c.size = Vector2(_vp.size)
	c.draw.connect(_draw_all.bind(c))
	_vp.add_child(c)
	add_child(_vp)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(_vp): return
	# kopie s mipmapami, aby se drobné číslice z dálky netřepily
	var im := _vp.get_texture().get_image()
	if im == null or im.is_empty(): return
	im.generate_mipmaps()
	var tx := ImageTexture.create_from_image(im)
	for k: String in mats: (mats[k] as ShaderMaterial).set_shader_parameter("atlas", tx)
	_vp.queue_free()
	_vp = null

func _draw_all(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.016, 0.017, 0.018))
	var ft := _units == 1
	var jet: bool = p.stats.get("jet", false)
	for i in ORDER.size():
		var o := Vector2(i % GRID.x, i / GRID.x) * CELL + Vector2.ONE * CELL * 0.5
		match ORDER[i]:
			"asi":
				var st := 50.0 if asi_max <= 500.0 else (100.0 if asi_max < 1500.0 else 400.0)
				var v0 := float(p.stats.vstall) * 3.6 * (0.54 if ft else 1.0)
				var v1 := float(p.stats.vmax) * 3.6 * (0.54 if ft else 1.0)
				_arc(c, o, v0 / asi_max, v1 / asi_max, Color(0.10, 0.46, 0.16))
				_arc(c, o, v1 / asi_max, minf(v1 * 1.28 / asi_max, 1.0), Color(0.75, 0.50, 0.05))
				_dial(c, o, 0, asi_max, st, st / 5.0, "RYCHLOST", "kt" if ft else "km/h", 1.0, 34 if asi_max / st <= 8 else 29)
			"alt": _ring(c, o, 10, 50, "VÝŠKA", "ft × 100" if ft else "m × 100")
			"clock":
				_ring(c, o, 12, 60, "ČAS LETU", "min")
			"vsi":
				# nula vlevo, stoupání nahoru
				var mx := 120.0 if ft else 60.0
				for k in range(-12, 13):
					var a := -PI / 2.0 + k / 12.0 * 2.75
					_tick(c, o, a, k % 4 == 0)
					if k % 4 == 0: _num(c, o, a, str(int(absf(k / 12.0 * mx))), 34)
				_mid(c, o, "STOUPÁNÍ", "ft/min × 100" if ft else "m/s")
			"rpm":
				if jet:
					_arc(c, o, 0.93, 1.0, Color(0.72, 0.05, 0.03))
					_dial(c, o, 0, 110, 10, 5, "OTÁČKY", "%", 1.0, 32)
				else:
					_arc(c, o, 0.30, 0.86, Color(0.10, 0.46, 0.16))
					_arc(c, o, 0.93, 1.0, Color(0.72, 0.05, 0.03))
					_dial(c, o, 0, 35, 5, 1, "OTÁČKY", "1/min × 100", 1.0, 36)
			"g":
				var gm := float(p.stats.gmax)
				_arc(c, o, (gm + 4.0) / (_g_top() + 4.0), 1.0, Color(0.72, 0.05, 0.03))
				_dial(c, o, -4, _g_top(), 2 if gm < 12.0 else 4, 1 if gm < 12.0 else 2, "PŘETÍŽENÍ", "g", 1.0, 36)
			"hdg":
				for k in 72:
					var a := k * TAU / 72.0
					_tick(c, o, a, k % 2 == 0)
					if k % 6 == 0:
						var s: String = ["S", "3", "6", "V", "12", "15", "J", "21", "24", "Z", "30", "33"][k / 6]
						_rot(c, o, a, s, 46 if k % 18 == 0 else 34)
			"oil":
				_arc(c, o, 0.0, 0.3, Color(0.72, 0.05, 0.03))
				_arc(c, o, 0.6, 1.0, Color(0.10, 0.46, 0.16))
				_dial(c, o, 0, 100, 20, 10, "STAV", "%", 1.0, 40)
			"boost":
				_arc(c, o, 0.0, 0.2, Color(0.72, 0.05, 0.03))
				_dial(c, o, 0, 100, 20, 10, "POSÍLENÍ", "%", 1.0, 40)
			"heat":
				_arc(c, o, 0.75, 1.0, Color(0.72, 0.05, 0.03))
				_dial(c, o, 0, 100, 20, 10, "ZBRANĚ °C", "%", 3.0, 36)
			"mis":
				var mm := _mis_max()
				_dial(c, o, 0, mm, 2.0 if mm > 8.0 else 1.0, 1, "RAKETY", "%", 1.0, 40)
			"agl":
				_arc(c, o, 0.0, sqrt((200.0 if ft else 60.0) / _agl_max()), Color(0.72, 0.05, 0.03))
				var lab: Array = [0, 100, 400, 1000, 2500] if ft else [0, 50, 200, 400, 800]
				for v in ([50, 200, 600, 800, 1500, 2000] if ft else [25, 100, 150, 300, 500, 600, 700]): _tick(c, o, _scale(sqrt(float(v) / _agl_max())), false)
				for v: int in lab:
					_tick(c, o, _scale(sqrt(v / _agl_max())), true)
					_num(c, o, _scale(sqrt(v / _agl_max())), str(v), 34)
				_mid(c, o, "NAD ZEMÍ ft" if ft else "NAD ZEMÍ m", "%")

func _dial(c: Control, o: Vector2, a: float, b: float, major: float, minor: float, name_: String, unit: String, k: float, fs: int) -> void:
	var n := int(round((b - a) / minor))
	var r := int(round(major / minor))
	for i in n + 1:
		var an := lerpf(-SWEEP, SWEEP, float(i) / n)
		_tick(c, o, an, i % r == 0)
		if i % r == 0: _num(c, o, an, str(int(round((a + i * minor) * k))), fs)
	_mid(c, o, name_, unit)

func _ring(c: Control, o: Vector2, n: int, sub: int, name_: String, unit: String) -> void:
	for i in sub: _tick(c, o, i * TAU / sub, i % (sub / n) == 0)
	for i in n:
		var s := str(i) if n == 10 else str(i * 5 if i > 0 else 60)
		if n == 12 and i % 3 != 0: continue
		_num(c, o, i * TAU / n, s, 42)
	_mid(c, o, name_, unit)

func _tick(c: Control, o: Vector2, a: float, big: bool) -> void:
	var d := Vector2(sin(a), -cos(a))
	var R := CELL * 0.5
	c.draw_line(o + d * R * 0.89, o + d * R * (0.76 if big else 0.82), INK if big else DIM, 5.0 if big else 2.5, true)

func _arc(c: Control, o: Vector2, a: float, b: float, col: Color) -> void:
	c.draw_arc(o, CELL * 0.5 * 0.875, lerpf(-SWEEP, SWEEP, a) - PI / 2.0, lerpf(-SWEEP, SWEEP, b) - PI / 2.0, 48, col, 11.0, true)

func _num(c: Control, o: Vector2, a: float, s: String, fs: int) -> void:
	var f := Style.font(600)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var q := o + Vector2(sin(a), -cos(a)) * CELL * 0.5 * (0.60 if fs >= 34 else 0.63)
	c.draw_string(f, q + Vector2(-w * 0.5, fs * 0.34), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)

func _rot(c: Control, o: Vector2, a: float, s: String, fs: int) -> void:
	var f := Style.font(600)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_set_transform(o, a)
	c.draw_string(f, Vector2(-w * 0.5, -CELL * 0.5 * 0.60 + fs * 0.34), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.55, 0.12) if s in ["S", "J", "V", "Z"] else INK)
	c.draw_set_transform(Vector2.ZERO)

func _mid(c: Control, o: Vector2, a: String, b: String) -> void:
	var f := Style.font(500)
	# procentní budíky jsou malé, název proto stojí velkým písmem v mezeře stupnice
	for l: Array in [[a, 0.62, 34, INK]] if b == "%" else [[a, -0.25, 20, DIM], [b, 0.25 if b.begins_with("ft/min") else 0.42, 26, INK]]:
		var w := f.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[2]).x
		c.draw_string(f, o + Vector2(-w * 0.5, CELL * 0.5 * float(l[1]) + 8), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[2], l[3])
