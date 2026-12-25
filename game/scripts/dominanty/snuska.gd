class_name Snuska
## Drobní pomocníci dominant: poletující částice, provázek, houpání.
static func prach(box: Vector3, pad: float, n := 40, c := Color(2.2, 1.5, .55), vel := .11, druh := "prach") -> GPUParticles3D:
	var q := GPUParticles3D.new(); q.amount = n; q.lifetime = 9.0; q.preprocess = 9.0; q.layers = Odraz.BEZ; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = box; pm.direction = Vector3.DOWN; pm.spread = 14; pm.initial_velocity_min = pad / 12.0; pm.initial_velocity_max = pad / 8.0; pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true; pm.turbulence_noise_strength = .5; pm.turbulence_noise_scale = 2.0; pm.turbulence_influence_min = .03; pm.turbulence_influence_max = .10; pm.color = c; pm.scale_min = .5; pm.scale_max = 1.3; pm.angle_max = 360.0
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(.15, Color.WHITE); g.add_point(.75, Color.WHITE); var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt
	q.process_material = pm; var me := QuadMesh.new(); me.size = Vector2.ONE * vel; me.material = Fx.pmat(druh); q.draw_pass_1 = me; q.visibility_aabb = AABB(-box - Vector3(3, pad + 2, 3), box * 2.0 + Vector3(6, pad + 5, 6)); return q
## Provázek mezi dvěma body: prověšená trubička z příze.
static func provaz(par: Node, a: Vector3, b: Vector3, prov: float, c: Color, r := .025, n := 14) -> Array:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var P := []; for i in n + 1: var k := float(i) / n; P.append(a.lerp(b, k) - Vector3.UP * prov * 4.0 * k * (1.0 - k))
	for i in n:
		var d: Vector3 = (P[i + 1] - P[i]).normalized(); var s := d.cross(Vector3.UP).normalized(); var u := s.cross(d); var K := []; for q: Vector3 in [P[i], P[i + 1]]: for j in 5: var w := j * TAU / 5.0; K.append([q + (s * cos(w) + u * sin(w)) * r, s * cos(w) + u * sin(w)])
		for j in 5: for q in [j, 5 + j, 5 + (j + 1) % 5, j, 5 + (j + 1) % 5, (j + 1) % 5]: st.set_color(c); st.set_normal(K[q][1]); st.add_vertex(K[q][0])
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = Mats.get_mat("hladka", true); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; par.add_child(mi); return P
