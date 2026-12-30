extends Node
# Detektor: propad pod podlahu, visení ve vzduchu, skok o vic nez 1 m, zmizeni/objeveni v zaberu
var l: Level
var _v := {}      # mesh -> podpurne body
var _max := {}
var _pos := {}
var _vis := {}
var _air := {}
var _f := 0
var D := []
func _init() -> void:
	for x in [-1, 0, 1]: for y in [-1, 0, 1]: for z in [-1, 0, 1]: if x or y or z: D.append(Vector3(x, y, z).normalized())
func body(m: MeshInstance3D) -> PackedVector3Array:
	if _v.has(m): return _v[m]
	var o := PackedVector3Array(); if m.mesh:
		var all := PackedVector3Array(); for i in m.mesh.get_surface_count(): all.append_array(m.mesh.surface_get_arrays(i)[0])
		if all.size() > 0:
			for d in D:
				var b := all[0]; var bd := -1e9
				for q in all: var e := q.dot(d); if e > bd: bd = e; b = q
				o.append(b)
	_v[m] = o; return o
func jm(q: Node) -> String:
	var s := ""; var n := q
	while n and n != l:
		if n is Vec: s = "%s#%s(%s)" % [n.get_script().get_global_name(), n.id, n.p.get("model", n.p.get("druh", ""))]; break
		if n is Pruvodce: s = "Pruvodce " + n.druh; break
		if n is Hrac: s = "Hrac"; break
		if n is Jiskra: s = "Jiskra"; break
		if n is Nepritel: s = "Nepritel " + n.druh; break
		n = n.get_parent()
	return s + "/" + q.name if s != "" else str(l.get_path_to(q)) + " " + str((q.get_parent().get_script().get_global_name() if q.get_parent().get_script() else "")) + "/" + (str(q.m.name) if q is Rig else "")
func vid(p: Vector3) -> bool:
	if not _vel: _vel = true; print("## okno ", l.get_viewport().get_visible_rect().size)
	return l.cam.is_position_in_frustum(p) or l.cam.is_position_in_frustum(p + Vector3.UP)
var _vel := false
func p_(s: String) -> void: print("!! %.1f [%.1f %.1f] %s" % [l.time, l.player.global_position.x, l.player.global_position.z, s])
func _process(_dt: float) -> void:
	if l == null or not l.ready_ or not is_instance_valid(l): return
	_f += 1
	var rigs := l.find_children("*", "", true, false).filter(func(q): return q is Rig) if _f % 30 == 1 else _rg.filter(func(q): return is_instance_valid(q))
	_rg = rigs
	for r: Rig in rigs:
		if not r.is_inside_tree(): continue
		var o := r.get_parent(); if o.get_parent() is Predvadec or o is Utikac or String(r.m.name) == "motyl" or o is Hrac or o is Nepritel or o is Boss or o is Jiskra: continue
		var g := r.global_position; var v := r.is_visible_in_tree(); var iv := vid(g)
		if _pos.has(r):
			var d: float = g.distance_to(_pos[r]); if OS.has_environment("DBG") and o is Host and o.hotovo and v and _f % 6 == 0 and l.is_floor(g.x, g.z) == false: p_("host nad dirou %s" % g.snappedf(.01))
			if d > .9 and v and _vis[r] and iv: p_("SKOK %s o %.1f na %s" % [jm(r), d, g.snappedf(.1)])
			if v != _vis[r] and iv and l.time > 1.0: p_("%s %s u %s" % ["OBJEVENI" if v else "ZMIZENI", jm(r), g.snappedf(.1)])
		elif l.time > 1.0 and v and iv: p_("NOVY %s u %s mer %.2f" % [jm(r), g.snappedf(.1), r.scale.x])
		_pos[r] = g; _vis[r] = v
		if not v or not iv: continue
		if o is Host: g.y -= o._y
		var f := l.floor_at(g.x, g.z); var dira := not l.is_floor(g.x, g.z); var pa := l.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP * .5, g + Vector3.DOWN * 3.0, 1)); if pa and (dira or pa.position.y > f): f = pa.position.y; dira = false      # most a jiné pevné věci
		var by := l.base_y(g.x, g.z)
		var s := ""
		if not dira and g.y < f - .12: s = "POD ZEMI %.2f" % (f - g.y)
		elif dira and absf(g.y - by) < .3: s = "NAD DIROU chodi vzduchem"
		elif not dira and g.y > f + .25: s = "VE VZDUCHU %.2f" % (g.y - f)
		if s == "": _air.erase(r); continue
		_air[r] = _air.get(r, 0) + 1; if _air[r] in [4, 60, 240]: p_("%s %s u %s (snimku %d)" % [s, jm(r), g.snappedf(.1), _air[r]])
	if _f % 5: return
	for t in l.things:
		if not is_instance_valid(t) or t is Kulisa or t is Atrakce or t is Brana or t is Hledac or t is Kalamar or t is Muchomurka or t is Nora or t is KresbaDvere or t is Zele: continue
		if t.global_position.distance_to(l.player.global_position) > 16.0: continue
		for m in t.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree() or String(m.name).begins_with("@"): continue
			for q in body(m):
				var w: Vector3 = m.global_transform * q; if not l.is_floor(w.x, w.z): continue
				var sk: float = l.floor_at(w.x, w.z) - w.y; if sk > _max.get(m, .10) + .06: 
					if not _max.has(m) and l.time < 1.5: _max[m] = sk; continue
					_max[m] = sk; p_("PROPAD %.2f %s u %s" % [sk, jm(m), w.snappedf(.1)])
var _rg := []
