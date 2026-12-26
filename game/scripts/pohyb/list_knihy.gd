class_name ListKnihy
extends Vec
## Knihy: listy se otočí při každém skoku. s = 0 nebo 1, otevřená je vždy jen jedna polovina. prvni = začátek řady.
## Ve více hráčích by si je hráči otáčeli pod nohama, proto se tam otáčejí samy a předem zašustí.
const TAKT := 3.2
var _b: AnimatableBody3D
var _otv := false
var _d := 0.0
var _u := 0.0
var _s: ShaderMaterial
func setup() -> void:
	add_to_group("listy"); m = Node3D.new(); add_child(m); m.position.z = -1.1; _s = ShaderMaterial.new(); _s.shader = preload("res://shaders/list.gdshader"); _s.set_shader_parameter("strana", float(p.s)); _s.set_shader_parameter("sem", global_position.x)
	var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(2.16, .12, 2.16); q.mesh = b; q.position = Vector3(0, -.06, 1.1); q.material_override = _s; m.add_child(q)
	_b = solid(Vector3(2.2, .26, 2.2), Vector3(0, -.13, 0), 1); _otv = L.strana == p.s; _b.collision_layer = 1 if _otv else 64; _u = 0.0 if _otv else 1.0; reach = 1.0
func takt() -> bool: return L.hraci.size() > 1
func tick(dt: float) -> void:
	var o: bool = L.strana == p.s
	if o != _otv: _otv = o; _d = 0.0 if o else (1.0 if takt() else .10); if o: _b.collision_layer = 1
	if not _otv and _b.collision_layer == 1:
		_d -= dt; if _d <= 0.0: _b.collision_layer = 64
	var var_ := 0.0; if takt(): var z := TAKT - L.list_t; var_ = clampf(1.0 - z / .6, 0.0, 1.0) * .12
	_u = lerpf(_u, (var_ if _otv else 1.0 - var_) if _d <= 0.0 or _otv else .12, 1.0 - exp(-dt * 16.0)); m.rotation.x = -_u * 1.95; m.position.y = -.35 * _u
	if p.get("prvni", false): _ridi(dt)
## První list řady hlídá, aby se začínalo ze správné strany, a ve více hráčích udává takt.
var _cek := 0.0
func _ridi(dt: float) -> void:
	if takt():
		if near(26.0, 9.0) and L.list_kdo == self or L.list_kdo == null: L.list_kdo = self
		if L.list_kdo == self:
			if not near(26.0, 9.0): L.list_kdo = null; return
			L.list_t += dt; if L.list_t > TAKT: L.list_t = 0.0; L.otoc()
		return
	var h := pl(); var ceka: bool = h.is_on_floor() and L.strana == p.s and h.um <= 0 and near(3.6, 1.0) and L.is_floor(h.global_position.x, h.global_position.z); _cek = _cek + dt if ceka else 0.0
	if _cek > .5: _cek = 0.0; L.otoc()
