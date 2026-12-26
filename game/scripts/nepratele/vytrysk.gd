class_name Vytrysk
extends Node3D
## Kruh na zemi, ze kterého po chvíli vytryskne voda.
var L: Level
var t := 0.0
var d := 1.5
var _mk: MeshInstance3D
var _s: Node3D
var _hit := []
static func na(l: Level, q: Vector3, za: float) -> void: var v := Vytrysk.new(); v.L = l; v.d = za; l.add_child(v); v.global_position = q; v._mk = Strela.mark(l, q, 1.0, Color(.25, .6, 1.0)); v.add_child(v._mk); v._mk.global_position = q + Vector3.UP * .05
func _physics_process(dt: float) -> void:
	t += dt
	if t < d: (_mk.material_override as ShaderMaterial).set_shader_parameter("k", t / d); return
	if _s == null: _s = Fx.column(.8, .1); add_child(_s); _mk.visible = false; Zvuk.play("namoceni", .6, -2); L.burst(global_position + Vector3.UP * .4, Color(.6, .9, 1), 14)
	var h := 2.8 * sin(clampf((t - d) / 1.0, 0, 1) * PI); Fx.set_column(_s, .85, h)
	if h > .5: for q in L.hraci: var e := q.global_position - global_position; if not q in _hit and Vector2(e.x, e.z).length() < .95 and e.y < h: _hit.append(q); q.hurt(global_position)
	if t > d + 1.0: queue_free()
