class_name Skody
extends RefCounted
## Viditelné poškození letadla: průstřely, ohořelá místa a odtržené části.

const MAX := 12
static var _pts := {} # model -> [body, normály] na povrchu trupu a křídel

var sim: Sim
var host: Node3D      # letadlo
var body: MeshInstance3D
var mats: Array[ShaderMaterial] = []
var holes: Array[Vector4] = []
var lost := {}        # "L", "R", "F" -> true
var cut := Vector4(1e6, 1e6, 1e6, 0.0) # vlevo, vpravo, výška směrovky a odkud dozadu platí
var ail := {}         # křidélka podle strany
var fin := []         # směrovka
var wings := {}       # samostatná křídla (Rorýs, Vážka), ulomí se celá
var side := 0.0       # klopivý moment chybějícího křídla, + tlačí doprava
var _i := 0
var _pt: Array = []

func setup(s: Sim, h: Node3D, model: Node3D, key: String) -> void:
	sim = s
	host = h
	body = model.find_child("Body", true, false) as MeshInstance3D
	if body == null: return
	for i in body.mesh.get_surface_count():
		var m := (body.get_active_material(i) as ShaderMaterial)
		if m == null: continue
		m = m.duplicate()
		m.shader = load("res://shaders/lit_skoda.gdshader")
		sim.world.register(m)
		sim.world.svetlo_zeme(m)
		body.set_surface_override_material(i, m)
		mats.append(m)
	for n in ["AileronL", "AileronR"]:
		var a := model.find_child(n, true, false) as Node3D
		if a: ail[n[-1]] = a
		var wg := model.find_child("Wing" + n[-1], true, false) as MeshInstance3D
		if wg == null: wg = model.find_child("Wing2" + n[-1], true, false) as MeshInstance3D
		if wg: wings[n[-1]] = wg
	var r := model.find_child("Rudder", true, false) as Node3D
	if r: fin.append(r)
	for n in ["RudderL", "RudderR"]:
		var q := model.find_child(n, true, false) as Node3D
		if q: fin.append(q)
	if not _pts.has(key): _pts[key] = _surface(body.mesh)
	_pt = _pts[key]

## Povrch modelu se čte zpátky z grafické paměti a hra na to čeká, proto už při načítání mise
static func predem(root: Node, key: String) -> void:
	var b := root.find_child("Body", true, false) as MeshInstance3D
	if b and b.mesh and not _pts.has(key): _pts[key] = _surface(b.mesh)

## Náhodná místa na povrchu, rovnoměrně podle plochy
static func _surface(mesh: Mesh) -> Array:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	if mesh.get_surface_count() == 0: return [p, n]
	var a := mesh.surface_get_arrays(0)
	if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null: return [p, n]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
	var nt := ix.size() / 3
	if nt < 10: return [p, n]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var big := 0.0
	for i in 400:
		var t := rng.randi() % nt * 3
		big = maxf(big, (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]]).length())
	for i in 40000:
		if p.size() >= 500: break
		var t := rng.randi() % nt * 3
		var c := (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]])
		if c.length() < big * rng.randf(): continue
		var x := rng.randf()
		var y := rng.randf()
		if x + y > 1.0:
			x = 1.0 - x
			y = 1.0 - y
		p.append(v[ix[t]] + (v[ix[t + 1]] - v[ix[t]]) * x + (v[ix[t + 2]] - v[ix[t]]) * y)
		n.append(-c.normalized())
	return [p, n]

func hit(dmg: float, at: Vector3, by: Node, hp: float) -> void:
	if body == null or _pt.is_empty() or _pt[0].is_empty(): return
	var inv := body.global_transform.affine_inverse()
	var l := inv * at
	var from := Vector3.ZERO
	if by is Node3D and is_instance_valid(by): from = (inv * (by as Node3D).global_position).normalized()
	var p: PackedVector3Array = _pt[0]
	var n: PackedVector3Array = _pt[1]
	var best := 0
	var bd := 1e9
	for k in 40:
		var i := randi() % p.size()
		var d := p[i].distance_to(l) * randf_range(0.7, 1.3) + (2.5 if from != Vector3.ZERO and n[i].dot(from) < 0.0 else 0.0)
		if d < bd:
			bd = d
			best = i
	_hole(p[best], clampf(0.05 + dmg * 0.0095, 0.06, 0.6) * randf_range(0.8, 1.35))
	# těžký zásah nebo rozstřílené křídlo utrhne konec
	var c := p[best]
	var chance := 0.0
	if dmg > 25.0: chance = 0.75
	elif hp < 0.40: chance = 0.10
	elif hp < 0.55: chance = 0.03
	if not wings.is_empty(): chance = 0.0 # nosník křídla vydrží, dokud letoun nepadá
	if randf() < chance and lost.is_empty():
		if absf(c.x) > absf(c.y) * 1.5: lose("R" if c.x > 0.0 else "L")
		elif c.y > 0.6 and not fin.is_empty() and randf() < 0.5: lose("F")

func _hole(p: Vector3, r: float) -> void:
	if sim.rec: sim.rec.wound("hole", [host, p, r])
	if holes.size() < MAX: holes.append(Vector4(p.x, p.y, p.z, r))
	else:
		holes[_i] = Vector4(p.x, p.y, p.z, r)
		_i = (_i + 1) % MAX
	_show()

## Robot zavařuje průstřel; vrátí true, když je hotovo
func mend(i: int, dr: float) -> bool:
	if i < 0 or i >= holes.size(): return true
	holes[i].w -= dr
	var done := holes[i].w < 0.03
	if done: patch(i)
	else: _show()
	return done

func patch(i: int) -> void:
	if i < 0 or i >= holes.size(): return
	if sim.rec: sim.rec.wound("patch", [host, i])
	holes.remove_at(i)
	_i = 0
	_show()

func _show() -> void:
	var a := holes.duplicate()
	a.resize(MAX)
	for i in range(holes.size(), MAX): a[i] = Vector4(0, 0, 0, 0)
	for m in mats:
		m.set_shader_parameter("dira", a)
		m.set_shader_parameter("dir_n", holes.size())

func _tip(s: String) -> float:
	var half := body.get_aabb().size.x * 0.5
	if ail.has(s):
		var a: Node3D = ail[s]
		var ab := (a as MeshInstance3D).get_aabb() if a is MeshInstance3D else AABB()
		return clampf(absf(a.position.x) - ab.size.x * 0.5 - 0.05, half * 0.42, half * 0.85)
	return half * randf_range(0.5, 0.7)

## Odtrhne konec křídla (L, R) nebo vršek směrovky (F) a pustí ho jako trosku
func lose(s: String, fly := true) -> void:
	if body == null or lost.has(s): return
	lost[s] = true
	if sim.rec: sim.rec.wound("lose", [host, s])
	if wings.has(s):
		var wg: MeshInstance3D = wings[s]
		wg.visible = false
		side = (1.0 if lost.has("R") else 0.0) - (1.0 if lost.has("L") else 0.0)
		if fly and sim.near_cam(host.global_position) < 5000.0:
			sim.fx.piece(wg, [wg.get_active_material(0) as ShaderMaterial] as Array[ShaderMaterial], 0, Vector4(1e6, 1e6, 1e6, 0.0), host.get("vel") * 0.86 + wg.global_transform.basis.x * (6.0 if s == "R" else -6.0) + Vector3(0, randf_range(1.0, 6.0), 0))
			sim.fx.plates(wg.global_position, host.get("vel") * 0.85, 12)
		return
	var ab := body.get_aabb()
	match s:
		"L": cut.x = _tip("L")
		"R": cut.y = _tip("R")
		"F":
			cut.z = lerpf(ab.position.y, ab.end.y, 0.70)
			cut.w = lerpf(ab.position.z, ab.end.z, 0.62)
			for f: Node3D in fin: f.visible = false
	if ail.has(s): (ail[s] as Node3D).visible = false
	for m in mats: m.set_shader_parameter("rez", cut)
	side = (1.0 if lost.has("R") else 0.0) - (1.0 if lost.has("L") else 0.0)
	if not fly or sim.near_cam(host.global_position) > 5000.0: return
	var out := {"L": Vector3.LEFT, "R": Vector3.RIGHT, "F": Vector3.UP}
	var d := body.global_transform.basis * (out[s] as Vector3)
	sim.fx.piece(body, mats, {"L": 1, "R": 2, "F": 3}[s], cut, host.get("vel") * 0.86 + d * randf_range(4.0, 11.0) + Vector3(0, randf_range(1.0, 6.0), 0))
	var at := body.global_transform * Vector3(-cut.x if s == "L" else (cut.y if s == "R" else 0.0), cut.z if s == "F" else 0.0, cut.w if s == "F" else 0.0)
	sim.fx.plates(at, host.get("vel") * 0.85, 12)

func reset() -> void:
	holes.clear()
	lost.clear()
	cut = Vector4(1e6, 1e6, 1e6, 0.0)
	side = 0.0
	_i = 0
	for a: Node3D in ail.values(): a.visible = true
	for f: Node3D in fin: f.visible = true
	for g: Node3D in wings.values(): g.visible = true
	for m in mats:
		m.set_shader_parameter("rez", cut)
		m.set_shader_parameter("dir_n", 0)
