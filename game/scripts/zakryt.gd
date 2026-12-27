class_name Zakryt
extends Node
## Zkouška výhledu (--zakryt s --bot): během průchodu automatu se dívá od hráče ke kameře a na konci vypíše, co ho zakrývalo a jak dlouho.
## Věci, které se před hráčem rozpíjejí (shader s pruhled()), se nepočítají.
var L: Level
var _i := 0
var _n := 0
var _r := {}
var _tm := {}
var _g := []
var _s := {}
func _init(l: Level) -> void: L = l
func _physics_process(_dt: float) -> void:
	if _i == 30: _slova()
	_i += 1; if _i % 24 or not is_instance_valid(L) or L.player == null or L.player.dead or L.talking: return
	_n += 1; if _n % 8 == 1: _obnov()
	var a := L.player.global_position + Vector3.UP * .75; var o := Vector3.UP * sin(deg_to_rad(38.0)) + Kamera.DIR * cos(deg_to_rad(38.0)); var b := a + o * 20.0
	for e in _g: if is_instance_valid(e[0]) and (e[0].global_transform * e[1]).intersects_segment(a, b) and e[0].is_visible_in_tree(): _zkus(e[0], e[0].mesh, e[0].global_transform, a, b)
## Jen věci v dosahu, které se nerozpíjejí; tráva a malé věci se nepočítají.
func _obnov() -> void:
	_g.clear()
	for g: MeshInstance3D in L.find_children("*", "MeshInstance3D", true, false):
		if g.mesh == null or not g.is_visible_in_tree() or L.player.is_ancestor_of(g) or L.cam.is_ancestor_of(g): continue
		var bx := g.get_aabb(); var w := g.global_transform * bx; if w.size.length() > 90.0 and not g.get_parent() is Teren or w.size.length() < .5 or not w.grow(16.0).has_point(L.player.global_position): continue
		if not _pr(g): _g.append([g, bx])
func _mt(g: MeshInstance3D) -> Material: return g.material_override if g.material_override else g.get_active_material(0)
func _pr(g: MeshInstance3D) -> bool:
	var mt := _mt(g); if not mt is ShaderMaterial or mt.shader == null: return false
	if not _s.has(mt.shader): _s[mt.shader] = "pruhled" in mt.shader.code or "teren" in mt.shader.resource_path
	if not _s[mt.shader]: return false
	var v = mt.get_shader_parameter("vzdy"); var q = g.get_instance_shader_parameter("pruhledne"); return v == null or float(v) < .5 or q != null and float(q) > .5
func _zkus(g: MeshInstance3D, me: Mesh, x: Transform3D, a: Vector3, b: Vector3) -> void:
	if absf(x.basis.determinant()) < 1e-6: return
	var v := x.affine_inverse(); var c := v * a; var d := v * b; if not me.get_aabb().grow(.01).intersects_segment(c, d): return
	if not _tm.has(me): _tm[me] = me.generate_triangle_mesh()
	if _tm[me] == null or (_tm[me] as TriangleMesh).intersect_segment(c, d).is_empty(): return
	var mt := _mt(g); var sh: String = mt.shader.resource_path.get_file() if mt is ShaderMaterial else mt.get_class() if mt else ""
	var u: Node = g; var w := ""
	while u and not u is Vec and u.get_parent() != L and u.get_parent() != null: u = u.get_parent()
	w = u.get_script().get_global_name() if u.get_script() else str(u.name)
	if u is Vec: w += ":" + str(u.p.get("model", ""))
	var k := "%s | %s" % [w, sh]; var e: Array = _r.get_or_add(k, [0, []]); e[0] += 1; if e[1].size() < 6 and (e[1].is_empty() or (e[1][-1] as Vector2).distance_to(Vector2(a.x, a.z)) > 3.0): e[1].append(Vector2(snappedf(a.x, .1), snappedf(a.z, .1)))
func vypis() -> void:
	var s := _r.keys(); s.sort_custom(func(x, y): return _r[x][0] > _r[y][0]); for k in s: print("ZAKRYT %s %5.1f %% %s %s" % [L.id, 100.0 * _r[k][0] / maxi(1, _n), k, _r[k][1]])
## Písmena slov i jejich překlepů nesmí být schovaná v terénu nebo za ním.
func _slova() -> void:
	var o := Vector3.UP * sin(deg_to_rad(38.0)) + Kamera.DIR * cos(deg_to_rad(38.0)); var st := L.get_world_3d().direct_space_state
	for s in L.things: if s is Slovo:
		var w := [str(s.p.slovo), str(s.p.cil)]; for q in s.p.get("tajne", {}).values(): w.append(q[0])
		for t: String in w: for i in t.length(): for d in [-.35, 0.0, .35]: for y in [.15, .8]:
			var a: Vector3 = s._n.global_position + s._n.global_basis.x.normalized() * ((i - (t.length() - 1) * .5) * Slovo.krok(t.length()) + d) + Vector3.UP * y
			var h := st.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + o * 16.0, 1)); var pod := L.is_floor(a.x, a.z) and L.floor_at(a.x, a.z) > a.y
			if pod or not h.is_empty(): print("ZAKRYT %s SLOVO %s písmeno %s (%.1f, %.1f) %s" % [L.id, t, t[i], a.x, a.z, "v zemi" if pod else str(h.collider.get_parent().name)])
