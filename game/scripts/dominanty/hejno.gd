class_name Hejno
extends MultiMeshInstance3D
## Hejno knih létajících jako ptáci. Krouží po uzavřené křivce, nebo občas přeletí nad cestou (prelet).
var L: Level
var k := Curve3D.new()
var n := 0
var rych := 5.0
var vel := 1.0
var prelet := false       # přelétá přes obraz kolem hráče a vrhá stín
var klid := []            # [x0, x1] kde se nelétá (hledající ruka)
var d := 0.0
var _o := []
var _cas := 3.0
var _mat := ShaderMaterial.new()
const DESKY := ["d83a5a", "3a8ad8", "2fae8e", "9a62e0", "f0a838", "5a68d8", "f0784a"]
func _init(l: Level, pocet: int, velikost: float, rychlost: float, sirka: float, body := []) -> void:
	L = l; n = pocet; vel = velikost; rych = rychlost; prelet = body.is_empty(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Mats.mesh("kniha_ptak").duplicate(); _mat.shader = preload("res://shaders/kniha_ptak.gdshader"); for i in mm.mesh.get_surface_count(): mm.mesh.surface_set_material(i, _mat)
	mm.instance_count = n; multimesh = mm; var r := RandomNumberGenerator.new(); r.seed = pocet * 7 + int(sirka * 10)
	for i in n:
		var v := Vector3(r.randfn(), r.randfn() * .6, 0) * sirka; _o.append([i * vel * r.randf_range(.75, 1.15) * (.62 if prelet else 2.3), v, r.randf_range(.8, 1.25), r.randf() * TAU]); var c := Color(DESKY[r.randi() % 7]).srgb_to_linear(); mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, r.randf()))
	custom_aabb = AABB(Vector3.ONE * -300, Vector3.ONE * 600); if not prelet: _krivka(body, true)
func opar(c: Color) -> Hejno: _mat.set_shader_parameter("opar", c); return self
func _krivka(b: Array, kolem: bool) -> void:
	k.clear_points(); var m := b.size()
	for i in m + (1 if kolem else 0): var t: Vector3 = (b[(i + 1) % m] - b[(i - 1 + m) % m]) * .18 if kolem or (i > 0 and i < m - 1) else Vector3.ZERO; k.add_point(b[i % m], -t, t)
func _process(dt: float) -> void:
	if prelet:
		if _cas > 0.0:
			visible = false; _cas -= dt; var x := L.cam.target.x
			if _cas <= 0.0 and (L.talking or L.cam.pitch < 34.0 or klid.any(func(q): return x > q[0] and x < q[1])): _cas = 1.5
			elif _cas <= 0.0: _start()
			return
		if d > k.get_baked_length() + _o[-1][0] + 2.0: _cas = 11.0; return
	elif not is_visible_in_tree(): return
	d += rych * dt; var l := k.get_baked_length(); if l < 1.0: return
	for i in n:
		var o: Array = _o[i]; var s: float = d - o[0]; s = clampf(s, 0.0, l - .05) if prelet else fposmod(s, l); var t := k.sample_baked_with_rotation(s, true); var f: Vector3 = -t.basis.z; var r := f.cross(Vector3.UP).normalized(); var w: float = L.time * .7 + o[3]
		var p: Vector3 = t.origin + r * (o[1].x + sin(w) * .35 * vel) + Vector3.UP * (o[1].y + sin(w * 1.7) * .25 * vel); var skok: bool = prelet and (s <= 0.0 or s >= l - .06); multimesh.set_instance_transform(i, Transform3D(Basis(r, (r.cross(f)).normalized(), -f).rotated(f, sin(w * .8) * .25).scaled(Vector3.ONE * (.001 if skok else vel * o[2])), p))
## Nová dráha přes obraz: zleva dole doprava nahoru, za hrdinou, aby ho nezakryla. Stín přejede cestu.
func _start() -> void:
	visible = true; d = 0.0; var c := L.cam.target; var r := Kamera.right(); var u := Kamera.up_dir(); var z := 1.0 if randf() < .6 else -1.0
	_krivka([c - r * 13.0 * z - u * 3.0 + Vector3.UP * 4.8, c - r * 4.0 * z - u * .2 + Vector3.UP * 3.4, c + r * 4.0 * z + u * .8 + Vector3.UP * 3.5, c + r * 14.0 * z + u * 4.0 + Vector3.UP * 6.0], false); Zvuk.play("stranka", randf_range(1.15, 1.35), -10)
