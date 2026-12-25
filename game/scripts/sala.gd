class_name Sala
extends MeshInstance3D
## Volný konec pletené šály: řetízek bodů ve světě, který vlaje za dítětem a leží na zemi.
const N := 11
const D := .052
var kde: Node3D
var barva := Color.WHITE
var b := PackedVector3Array()
var v := PackedVector3Array()
var _m := ArrayMesh.new()
var _t := randf() * 9.0
static var _mt: Material
func _ready() -> void:
	top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mesh = _m; extra_cull_margin = 2.0; transform = Transform3D.IDENTITY
	material_override = Mats.get_mat("vlna.plocha", true)
func krok(dt: float) -> void:
	if not is_inside_tree() or not kde.is_inside_tree(): return
	visible = kde.is_visible_in_tree(); var k := kde.global_transform; var o := k.origin; var m := k.basis.get_scale().y; var d := D * m; var zad := -k.basis.z.normalized(); var bok := k.basis.x.normalized()
	if b.is_empty() or b[0].distance_to(o) > 2.0 * m:
		b.clear(); v.clear(); for i in N: b.append(o + (bok * .3 + zad * .5 + Vector3.DOWN * .6).normalized() * d * i); v.append(Vector3.ZERO)
	_t += dt; dt = clampf(dt, .001, .034); var os: Vector3 = o - k.basis.x * .07 - k.basis.z * .0; var zem := kde.get_parent_node_3d().get_parent_node_3d().global_position.y + .025 * m
	var st := b.duplicate(); b[0] = o
	for i in range(1, N):
		var q := float(i) / N; var vl := (zad * .9 + bok * .55) * (1.1 + sin(_t * 1.3) * .5) + Vector3(sin(_t * 3.1 + i * .7), sin(_t * 2.3 + i * .9) * .6, cos(_t * 2.7 + i * .8)) * 1.7 * q
		v[i] += (Vector3.DOWN * 5.2 + vl * 1.9) * m * dt; v[i] *= exp(-dt * 3.4); b[i] += v[i] * dt
	for it in 4:
		for i in range(1, N):
			var e := b[i] - b[i - 1]; var l := maxf(e.length(), .0001); var p := e * ((l - d) / l)
			if i == 1: b[i] -= p
			else: b[i] -= p * .55; b[i - 1] += p * .45
			var h := b[i] - os; h.y = 0.0; var r := .135 * m; if h.length() < r and b[i].y > zem and b[i].y < o.y + .1 * m: b[i] += h.normalized() * (r - h.length()) * .5
			b[i].y = maxf(b[i].y, zem)
	for i in range(1, N): v[i] = ((b[i] - st[i]) / dt).limit_length(14.0)
	if is_visible_in_tree(): _sit(m, bok)
func _sit(m: float, bok: Vector3) -> void:
	var V := PackedVector3Array(); var NO := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var I := PackedInt32Array(); var w0 := bok
	var pr := [Vector2(-1, -.3), Vector2(-1, .3), Vector2(-.55, 1), Vector2(.55, 1), Vector2(1, .3), Vector2(1, -.3), Vector2(.55, -1), Vector2(-.55, -1)]
	for i in N:
		var t := (b[mini(i + 1, N - 1)] - b[maxi(i - 1, 0)]).normalized(); var w := (w0 - t * w0.dot(t)).normalized(); if not w.is_finite() or w == Vector3.ZERO: w = t.cross(Vector3.UP).normalized()
		w0 = w; var n := w.cross(t); var s := (.052 if i > 0 else .030) * m * (1.0 + .10 * sin(i * 1.9)); var tl := .015 * m; var c := barva if i < N - 3 or i == N - 2 else Color(1, .97, .90)
		for q: Vector2 in pr: V.append(b[i] + w * q.x * s + n * q.y * tl); NO.append((w * q.x * .5 + n * q.y).normalized()); C.append(c.srgb_to_linear()); U.append(Vector2(q.x * .05, i * D))
	for i in N - 1: for j in 8: var a := i * 8 + j; var e := i * 8 + (j + 1) % 8; I.append_array([a, a + 8, e, e, a + 8, e + 8])
	var z := (N - 1) * 8; for j in range(1, 7): I.append_array([z, z + j + 1, z + j])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = V; ar[Mesh.ARRAY_NORMAL] = NO; ar[Mesh.ARRAY_COLOR] = C; ar[Mesh.ARRAY_TEX_UV] = U; ar[Mesh.ARRAY_INDEX] = I
	_m.clear_surfaces(); _m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
