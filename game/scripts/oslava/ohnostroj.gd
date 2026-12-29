class_name Ohnostroj
extends Node3D
## Ohňostroj nad dortem: rakety stoupají a rozprsknou se do barevných koulí. trva = sekund.
var L: Level
var stred := Vector3.ZERO
var trva := 14.0
var _c := 0.0
var _r := []
func _process(dt: float) -> void:
	trva -= dt; _c -= dt
	if trva > 0.0 and _c <= 0.0: _c = randf_range(.22, .55); _raketa()
	for q in _r.duplicate():
		q[2] += dt; var k: float = q[2] / q[3]; (q[0] as Node3D).global_position = (q[1] as Vector3) + Vector3.UP * q[4] * (1.0 - (1.0 - k) * (1.0 - k)) + Vector3(sin(k * 9.0) * .12, 0, 0)
		if k >= 1.0: _vybuch(q[0].global_position, q[5]); q[0].queue_free(); _r.erase(q)
	for q in _j.duplicate(): _tik(q, dt); if q[2] > ZIV: q[0].queue_free(); _j.erase(q)
	if trva < -3.0 and _r.is_empty(): queue_free()
func _raketa() -> void:
	var c := Color(Barvicka.BARVY.values().pick_random()).lightened(.15); var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .10; s.height = .26; s.radial_segments = 8; s.rings = 4; m.mesh = s; m.material_override = Fx.plna(c.lightened(.4), 3.0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	var o := stred + Kamera.right() * randf_range(-9.0, 9.0) + Kamera.up_dir() * randf_range(6.0, 16.0); m.global_position = o; _r.append([m, o, 0.0, randf_range(.7, 1.0), randf_range(2.6, 6.0), c]); Zvuk.play("pist", randf_range(1.3, 1.8), -20)
## Koule jisker, které se zpomalí a pomalu padají. Jiskry počítá skript, vykreslí se jedním voláním na výbuch.
func _vybuch(p: Vector3, c: Color) -> void:
	Zvuk.play("prasknuti", randf_range(.5, .8), -4); Zvuk.play("kontrolni_bod", randf_range(1.2, 1.7), -16)
	if Game.args.has("bot"): return
	var n := 54 if Game.mobil else 96; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var q := QuadMesh.new(); q.size = Vector2.ONE; q.material = Fx.pmat("hvezda"); mm.mesh = q; mm.instance_count = n
	var o := []; for i in n: var y := 1.0 - 2.0 * (i + .5) / n; var a := i * 2.39996; var r := sqrt(1.0 - y * y); var v := i % 3 == 0; o.append([Vector3(cos(a) * r, y, sin(a) * r) * (2.0 if v else 3.9) * randf_range(.92, 1.08), .40 if v else .56, randf() * .25]); mm.set_instance_color(i, (Color.WHITE.lerp(c, .45) if v else c).srgb_to_linear() * 1.35)
	var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3.ONE * -7.0, Vector3.ONE * 14.0); add_child(m); m.global_position = p; _j.append([m, o, 0.0]); _tik(_j[-1], .02)
var _j := []
const ZIV := 1.7
func _tik(q: Array, dt: float) -> void:
	q[2] += dt; var t: float = q[2]; var mm: MultiMesh = q[0].multimesh; var k := 1.0 - exp(-t * 3.4)
	for i in q[1].size(): var e: Array = q[1][i]; var s: float = e[1] * clampf((ZIV - e[2] * 2.0 - t) * 2.2, 0.001, 1.0) * (1.0 + .25 * sin(t * 22.0 + i)); mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), (e[0] as Vector3) * k + Vector3.DOWN * t * t * .45))
