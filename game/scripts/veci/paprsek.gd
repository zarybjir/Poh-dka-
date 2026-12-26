class_name Paprsek
extends Vec
## Zdroj světelného paprsku. smer = [dx, dz]. kdyz = svítí jen při splnění podmínky.
var _segs: Array[MeshInstance3D] = []
var _on := false
func setup() -> void: m = model("zdroj_paprsku"); solid(Vector3(.8, 1.2, .8), Vector3(0, .6, 0)); m.rotation.y = atan2(p.smer[0], p.smer[1]); L.beams_dirty = true; L.beams.append(self)
func tick(_dt: float) -> void: var o := on(); if o != _on: _on = o; L.beams_dirty = true
func trace() -> Array:
	var hit := []; for s in _segs: s.visible = false
	if not on(): return hit
	var o := global_position + Vector3(0, .85, 0); var d := Vector3(p.smer[0], 0, p.smer[1]).normalized(); var last: Vec = self; var n := 0; var bar := ""
	var kand := L.things.filter(func(q): return is_instance_valid(q) and (q is Zrcadlo or q is Krystal or q is Paprsek or q is Bedna or q is Brana))
	for b in 14:
		var g := o; var st: Vec = null; var l := 0.0
		while l < 40.0 and st == null:
			l += .1; g = o + d * l
			if L.floor_at(g.x, g.z) > g.y + .05: break
			for q in kand:
				if q == last: continue
				if (q is Zrcadlo or q is Krystal or q is Paprsek or (q is Bedna and not q.floating and absf(q.global_position.y - g.y + .85) < .9) or (q is Brana and not q.open)) and Vector2(q.global_position.x - g.x, q.global_position.z - g.z).length() < (.12 if q is Zrcadlo or q is Krystal else .5): st = q; break
		_seg(n, o, g, bar); n += 1
		if st is Krystal and st.p.get("barva", bar) == bar: hit.append(st)
		if st is Zrcadlo:
			var nn: Vector3 = st.normal(); if d.dot(nn) > -.05: break
			d = d.bounce(nn).normalized(); if st.bar != "": bar = st.bar if bar == "" or bar == st.bar else Game.MIX.get(bar + st.bar, st.bar)
			o = Vector3(st.global_position.x, o.y, st.global_position.z); last = st
		else: break
	return hit
func _seg(i: int, a: Vector3, b: Vector3, bar := "") -> void:
	while _segs.size() <= i:
		var mi := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .07; c.bottom_radius = .07; c.height = 1.0; c.radial_segments = 8; c.rings = 1; mi.mesh = c; mi.material_override = Fx.glow_mat(Color(1, .9, .45), 2.2); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.top_level = true; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(mi); _segs.append(mi)
	var s := _segs[i]; s.visible = true; if s.get_meta("bar", "") != bar: s.set_meta("bar", bar); s.material_override = Fx.glow_mat(Color(1, .9, .45) if bar == "" else Hra.c(bar).lerp(Color.WHITE, .15), 2.2)
	var v := b - a; s.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, v.normalized())) * Basis.from_scale(Vector3(1, v.length(), 1)), (a + b) * .5)
