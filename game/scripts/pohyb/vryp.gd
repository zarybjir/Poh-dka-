class_name Vryp
extends Vec
## Škrabací obrázek: kus cesty schovaný pod černou voskovkou. Mávnutí štětcem ho odhalí, po chvíli zase zčerná. ukaz = Jiskra ho na chvíli odškrábne sama, tajna = obrys není vidět, zivot = násobek doby.
var _b: AnimatableBody3D
var _z := 0.0              # kolik sekund ještě vydrží
var _k := 0.0
var _jis := false           # právě škrábe Jiskra
var _dite := false          # odškrábl ho hráč, ukázka už ho nesmí zkrátit
var _s: ShaderMaterial
func setup() -> void:
	m = Node3D.new(); add_child(m); reach = 1.3; _b = solid(Vector3(2.0, .3, 2.0), Vector3(0, -.15, 0), 1); _b.collision_layer = 0; _s = ShaderMaterial.new(); _s.shader = preload("res://shaders/vryp.gdshader"); _s.set_shader_parameter("tajna", 1.0 if p.get("tajna", false) and Game.diff > 0 else 0.0)
	var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(2.0, .22, 2.0); q.mesh = b; q.position.y = -.11; q.material_override = _s; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(q)
func doba() -> float: return float(pl().po(20.0, 14.0, 9.0)) * float(p.get("zivot", 1.0) if pl().um > 0 else 1.0)
func jede() -> bool: return _z > 0.0
func paintable() -> bool: return _z < doba() - .4
func painted(h: Hrac) -> void:
	if not _jis: _dite = true
	var nov := _z <= 0.0; _z = doba(); _b.collision_layer = 1; Zvuk.play("skrt", randf_range(1.1, 1.3) if nov else 1.5, -3 if nov else -10)
	if nov: for i in 3: L.burst(global_position + (h.global_position - global_position) * .3 + Vector3.UP * .1, Color.from_hsv(fmod(global_position.x * .06 + i * .12, 1.0), .7, 1.0), 6)
func _predved() -> void:
	p.ukaz = false; var j := L.jiskra; j.predvadi = global_position + Vector3.UP * 1.2; await L.cekej(.8)
	for i in 5:
		if _dite or _z > 0.0 and i == 0: break
		j.predvadi = global_position + Vector3(-.7 if i % 2 == 0 else .7, .45, -.7 + i * .35); if i == 1: _jis = true; painted(pl()); _jis = false
		_z = minf(_z, 3.0)
		Zvuk.play("skrt", 1.3 + i * .05, -6); await L.cekej(.2)
	j.predvadi = null
func tick(dt: float) -> void:
	if p.get("ukaz", false) and near(5.5, 3.0) and not L.talking: _predved()
	if _z > 0.0:
		_z -= dt; if _z <= 0.0: _b.collision_layer = 0; Zvuk.play("vysati", .8, -10)
	_k = move_toward(_k, 1.0 if _z > 0.0 else 0.0, dt * 3.5); _s.set_shader_parameter("k", _k); _s.set_shader_parameter("mizi", clampf(1.0 - _z / 1.6, 0.0, 1.0) if _z > 0.0 else 0.0)
func respawn() -> void: _z = 0.0; _b.collision_layer = 0
