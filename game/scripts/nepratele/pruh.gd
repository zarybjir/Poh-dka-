class_name Pruh
extends Node3D
## Pruh země, který se rozžhaví a vzplane. a, b = protilehlé rohy.
var L: Level
var t := 0.0
var d := 1.8
var v := Vector2.ONE
var _m: MeshInstance3D
var _mt: StandardMaterial3D
var _pl := []
var _hit := []
static func na(l: Level, stred: Vector3, vel: Vector2, za: float) -> Pruh:
	var q := Pruh.new(); q.L = l; q.d = za; q.v = vel; l.add_child(q); q.global_position = stred; q._m = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(vel.x, .02, vel.y); q._m.mesh = b; q._mt = Fx.glow_mat(Color(1, .35, .1), .9, false); q._mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; q._m.material_override = q._mt; q._m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q._m.position.y = .05; q.add_child(q._m); return q
func hori() -> bool: return t >= d
func uvnitr(q: Vector3, o := 0.0) -> bool: var e := q - global_position; return absf(e.x) < v.x * .5 + o and absf(e.z) < v.y * .5 + o
func _physics_process(dt: float) -> void:
	t += dt; _mt.albedo_color.a = (.18 + .30 * t / d + .12 * sin(t * (6.0 + 10.0 * t / d))) if t < d else .75 * (1.0 - clampf((t - d) / .9, 0, 1))
	if t < d: return
	if _pl.is_empty():
		Zvuk.play("ohen", .7); var n := int(v.x / 1.5)
		for i in n:
			var o := Mats.model("ohniste", true); var f := o.find_child("plamen", true, false) as Node3D; if f: f.get_parent().remove_child(f); f.owner = null; add_child(f); f.position = Vector3((i + .5) * v.x / n - v.x * .5, .0, (.5 if i % 2 else -.5) * v.y * .45); _pl.append(f)
			o.queue_free()
	var k := sin(clampf((t - d) / .9, 0, 1) * PI); for i in _pl.size(): _pl[i].scale = Vector3(1.3, 1.9 + .3 * sin(t * 20.0 + i), 1.3) * maxf(.02, k)
	if k > .35: for h in L.hraci: if not h in _hit and uvnitr(h.global_position, -.15) and absf(h.global_position.y - global_position.y) < 1.2: _hit.append(h); h.hurt(global_position)
	if t > d + .9: queue_free()
