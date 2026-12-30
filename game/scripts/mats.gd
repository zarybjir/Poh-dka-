class_name Mats
## Převod materiálů z GLB na vlastní shader se stíny hor.

static var _lit: Shader
static var _glass: Shader

## Modely letadel a cílů, drží se po celý let. Uvolněný model by se při příletu dalšího protivníka četl z disku znovu.
static var _sceny := {}
static func scena(p: String) -> PackedScene:
	if not _sceny.has(p): _sceny[p] = load(p)
	return _sceny[p]
static func uvolni() -> void: _sceny.clear()

static func convert(root: Node, w: World, opts := {}) -> Array[ShaderMaterial]:
	if _lit == null:
		_lit = load("res://shaders/lit.gdshader")
		_glass = load("res://shaders/glass.gdshader")
	var cache := {}
	var out: Array[ShaderMaterial] = []
	var list := root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D: list.append(root)
	for mi: MeshInstance3D in list:
		if mi.mesh == null: continue
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s)
			if src is ShaderMaterial: continue
			if not cache.has(src):
				cache[src] = make(src as BaseMaterial3D, w, opts)
				out.append(cache[src])
			mi.set_surface_override_material(s, cache[src])
	return out

static func make(b: BaseMaterial3D, w: World, opts := {}) -> ShaderMaterial:
	if _lit == null:
		_lit = load("res://shaders/lit.gdshader")
		_glass = load("res://shaders/glass.gdshader")
	var m := ShaderMaterial.new()
	var n := b.resource_name.to_lower() if b else ""
	var gl := n.contains("glass") or (b and b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA)
	m.shader = _glass if gl else _lit
	m.resource_name = n
	if b:
		if b.albedo_texture: m.set_shader_parameter("t_a", b.albedo_texture)
		m.set_shader_parameter("col", b.albedo_color)
		if b.normal_enabled and b.normal_texture:
			m.set_shader_parameter("t_n", b.normal_texture)
			m.set_shader_parameter("nscale", b.normal_scale)
		var mr := b.metallic_texture if b.metallic_texture else b.roughness_texture
		if mr: m.set_shader_parameter("t_mr", mr)
		m.set_shader_parameter("metallic", b.metallic)
		m.set_shader_parameter("roughness", b.roughness)
		if b.ao_enabled and b.ao_texture: m.set_shader_parameter("ao_strength", 1.0)
		if b.vertex_color_use_as_albedo: m.set_shader_parameter("vc", 1.0)
		if b.emission_enabled:
			m.set_shader_parameter("emission", Vector3(b.emission.r, b.emission.g, b.emission.b) * b.emission_energy_multiplier)
			m.set_shader_parameter("t_e", b.emission_texture if b.emission_texture else _white())
	for k in opts: m.set_shader_parameter(k, opts[k])
	if w: w.register(m)
	if w and gl: w.svetlo_zeme(m)
	return m

static var _w: ImageTexture
static func _white() -> Texture2D:
	if _w == null:
		var i := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		i.fill(Color.WHITE)
		_w = ImageTexture.create_from_image(i)
	return _w
