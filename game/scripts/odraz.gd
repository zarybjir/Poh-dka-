class_name Odraz
extends SubViewport
## Rovinné zrcadlo: druhá kamera pod hladinou vidí svět i oblohu, kterou hlavní kamera nikdy neukáže. Kreslí se jen, když je lesklá plocha blízko.
var L: Level
var cam := Camera3D.new()
var h := 0.0
var _slunce: DirectionalLight3D
var obloha := ShaderMaterial.new()
const VRSTVA := 1 << 9            # jen v zrcadle (věci, které existují pouze v odrazu)
const BEZ := 1 << 10              # nikdy v zrcadle (hladiny, obrysy, tráva)
func _init(l: Level) -> void: L = l
func _ready() -> void:
	transparent_bg = false; msaa_3d = Viewport.MSAA_DISABLED; screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED; render_target_update_mode = SubViewport.UPDATE_DISABLED; positional_shadow_atlas_size = 0
	add_child(cam); cam.near = 1.0; cam.far = 90.0; cam.cull_mask = 1 | VRSTVA; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var e: Environment = Styly.environment(L.styl); var o := Sky.new(); obloha.shader = preload("res://shaders/obloha.gdshader"); var v: Dictionary = Styly.SV[L.styl.svet]; var q: Dictionary = v.get("obloha", {}); obloha.set_shader_parameter("nahore", q.get("nahore", v.nebe)); obloha.set_shader_parameter("dole", q.get("dole", v.obzor)); obloha.set_shader_parameter("mrak", q.get("mrak", Color(1, .96, .92))); obloha.set_shader_parameter("druh", float(q.get("druh", 0)))
	o.sky_material = obloha; o.radiance_size = Sky.RADIANCE_SIZE_32; e.background_mode = Environment.BG_SKY; e.sky = o; e.ssao_enabled = false; e.glow_enabled = false; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = v.nebe.lerp(v.obzor, .5); e.ambient_light_energy = v.okoli * .9; cam.environment = e
	if not Game.mobil: RenderingServer.global_shader_parameter_set("g_zrc_obraz", get_texture())
	_velikost(); RenderingServer.viewport_set_measure_render_time(get_viewport_rid(), not Game.test); get_parent().get_viewport().size_changed.connect(_velikost)
func _velikost() -> void: size = Vector2i(get_parent().get_viewport().get_visible_rect().size * (.36 if int(Game.set_.kvalita) == 1 else .5))
func _exit_tree() -> void: Game.zrcadlo = RID(); RenderingServer.global_shader_parameter_set("g_zrc", Vector4.ZERO)
## Kde má být zrcadlo: led a leštěná podlaha pod hráčem, jinak nejbližší voda.
func _rovina() -> float:
	var p := L.cam.target
	if L.world in [3, 4]:
		var f := L.floor_at(p.x, p.z); if f > -900.0: return f
		return h
	var b := NAN; var bd := 13.0
	for k in L.vody: var r: Rect2 = L.vody[k]; var q := Vector2(p.x, p.z); var d := q.distance_to(q.clamp(r.position, r.end)); if d < bd: bd = d; b = k
	return b
var _kv := -1
func _process(_dt: float) -> void:
	if get_viewport() == null or L.cam == null or int(Game.set_.kvalita) == 0 or Game.mobil: RenderingServer.global_shader_parameter_set("g_zrc", Vector4.ZERO); render_target_update_mode = SubViewport.UPDATE_DISABLED; Game.zrcadlo = RID(); return
	var r := _rovina(); var je := not is_nan(r); if je: h = r
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if je else SubViewport.UPDATE_DISABLED; RenderingServer.global_shader_parameter_set("g_zrc", Vector4(h, 1.0 if je else 0.0, 0, 0))
	Game.zrcadlo = get_viewport_rid() if je else RID()
	if not je: return
	if _kv != int(Game.set_.kvalita): _kv = int(Game.set_.kvalita); _velikost()
	var k := L.cam; var t := k.global_transform; var o := t.origin; o.y = 2.0 * h - o.y; var m := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	cam.global_transform = Transform3D(Basis(m.call(t.basis.x), -m.call(t.basis.y), m.call(t.basis.z)), o); cam.fov = k.fov
