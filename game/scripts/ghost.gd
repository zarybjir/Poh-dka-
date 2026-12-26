class_name Ghost
extends Node3D
## Duch nejlepší jízdy v časovce.

var sim: Sim
var id := ""
var rec := PackedFloat32Array() # t, x, y, z, qx, qy, qz, qw
var old := PackedFloat32Array()
var old_splits: Array = []
var best := 0.0
var _acc := 0.0
var _i := 0
var node: Node3D
var mat: ShaderMaterial

func setup(s: Sim, key: String) -> void:
	sim = s
	id = key
	var p := path()
	if FileAccess.file_exists(p):
		var d: Variant = FileAccess.open(p, FileAccess.READ).get_var()
		if d is Dictionary and d.get("data") is PackedFloat32Array:
			old = d.data
			old_splits = d.splits
			best = d.time
			node = (load(Planes.stats(d.plane, {}).model) as PackedScene).instantiate()
			add_child(node)
			var m := ShaderMaterial.new()
			mat = m
			m.shader = load("res://shaders/ghost.gdshader")
			for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = m
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func path() -> String: return "user://duch_%s.bin" % id

func _process(dt: float) -> void:
	if sim.state != "play": return
	var t := sim.mission.pt
	_acc += dt
	if _acc > 0.1:
		_acc = 0.0
		var p := sim.player.global_position
		var q := sim.player.global_transform.basis.get_rotation_quaternion()
		rec.append_array([t, p.x, p.y, p.z, q.x, q.y, q.z, q.w])
	if node and old.size() >= 16:
		while _i + 2 < old.size() / 8 and old[(_i + 1) * 8] < t: _i += 1
		var a := _i * 8
		var b := a + 8
		var f := clampf((t - old[a]) / maxf(old[b] - old[a], 0.001), 0.0, 1.0)
		var q0 := Quaternion(old[a + 4], old[a + 5], old[a + 6], old[a + 7])
		var q1 := Quaternion(old[b + 4], old[b + 5], old[b + 6], old[b + 7])
		node.global_transform = Transform3D(Basis(q0.slerp(q1, f)), Vector3(old[a + 1], old[a + 2], old[a + 3]).lerp(Vector3(old[b + 1], old[b + 2], old[b + 3]), f))
		# u letadla zmizí, aby nezakrýval výhled; za tmy svítí slaběji
		mat.set_shader_parameter("sila", minf(1.0, 0.5 / sim.world.base_exposure) * smoothstep(12.0, 45.0, node.global_position.distance_to(sim.player.global_position)))

func split_delta(i: int, t: float) -> float:
	return t - float(old_splits[i]) if i < old_splits.size() else NAN

func save_if_best(t: float, splits: Array) -> bool:
	if best > 0.0 and t >= best: return false
	var f := FileAccess.open(path(), FileAccess.WRITE)
	if f: f.store_var({data = rec, splits = splits, time = t, plane = sim.player.stats.id})
	return true
