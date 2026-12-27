class_name Strela
extends Node3D
## Inkoustová střela obloukem se značkou dopadu, nebo bublina, kterou jde odpálit štětcem.
var L: Level
var a := Vector3.ZERO
var b := Vector3.ZERO
var dur := 1.2
var t := 0.0
var _mk: MeshInstance3D
var _ball: Node3D
var bubble := false
var back := false
var who: Node3D
var vraci := 0             # kolikrát ji boss odpálí zpátky
var vel := Vector3.ZERO
var dead := false
var gone := false
var radius := .55
var height := .9
var stompable := false
func arc(from: Vector3, to: Vector3, d: float) -> void:
	a = from; b = to; dur = d; _ball = Node3D.new(); add_child(_ball); var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .2; s.height = .4; m.mesh = s; m.material_override = Mats.get_mat("hladka", true); m.set_instance_shader_parameter("odstin", Color("3a2d6b")); _ball.add_child(m); _ball.global_position = a; _mk = mark(L, to, .75, Color(.35, .15, .5)); add_child(_mk); _mk.global_position = to + Vector3.UP * .04
static func mark(_l: Level, _p: Vector3, r: float, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(r, r) * 2; m.mesh = q; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/znacka.gdshader"); s.set_shader_parameter("barva", c); m.material_override = s; m.top_level = true; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
## Bublina letí rovně na hrdinu, štětcem se vrátí.
func fly(from: Vector3, v: Vector3, w: Node3D) -> void:
	bubble = true; who = w; vel = v; global_position = from; var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .5; s.height = 1.0; m.mesh = s; var sm := ShaderMaterial.new(); sm.shader = preload("res://shaders/bublina.gdshader"); m.material_override = sm; m.set_instance_shader_parameter("odstin", Color(.4, .3, .7)); add_child(m); var k := MeshInstance3D.new(); var ks := SphereMesh.new(); ks.radius = .24; ks.height = .48; k.mesh = ks; k.material_override = Mats.get_mat("hladka", true); k.set_instance_shader_parameter("odstin", Color("4a3b86")); add_child(k); L.enemies.append(self)
func setup() -> void: pass
func brushed(_h: Hrac) -> void:
	if back or not bubble: return
	back = true; Zvuk.play("skok_houba", 1.4); L.burst(global_position, Color(.7, .9, 1), 10); vel = (who.global_position + Vector3.UP - global_position).normalized() * 11.0
func stomped(_h: Hrac) -> void: pass
func _physics_process(dt: float) -> void:
	t += dt
	if bubble:
		global_position += vel * dt
		if back:
			if is_instance_valid(who) and global_position.distance_to(who.global_position + Vector3.UP) < 1.3:
				if vraci > 0: vraci -= 1; back = false; t = 0.0; who.vratil(); Zvuk.play("skok_houba", 1.0); L.burst(global_position, Color(.7, .9, 1), 14); vel = (L.hrac(global_position).global_position + Vector3.UP * .55 - global_position).normalized() * Hra.diff(4.0, 5.6, 7.0)
				else: who.hit_by_bubble(); _end()
		else:
			var h := L.hrac(global_position); var p := h.global_position + Vector3.UP * .5
			if Game.diff == 0: var w := (p - global_position); w.y = 0; vel = vel.lerp(w.normalized() * vel.length(), dt * .6)
			if global_position.distance_to(p) < .72: h.hurt(global_position); _end()
		if t > 9 or not back and who is Boss and Vector2(global_position.x - who.c.x, global_position.z - who.c.z).length() > who.ar + 1.0: _end()      # minutá bublina hned za arénou praskne, ať se na ni nečeká
		return
	var k := clampf(t / dur, 0, 1); _ball.global_position = a.lerp(b, k) + Vector3.UP * sin(k * PI) * 2.2; _ball.scale = Vector3.ONE * (1 + .15 * sin(t * 20)); (_mk.material_override as ShaderMaterial).set_shader_parameter("k", k)
	if k >= 1.0:
		Zvuk.play("plac_inkoust", 1, -6, b); L.burst(b + Vector3.UP * .1, Color("4a3b86"), 10); for h in L.hraci: var q := h.global_position - b; if absf(q.y) < .9 and Vector2(q.x, q.z).length() < .85: h.hurt(b)
		queue_free()
func _end() -> void: gone = true; dead = true; L.burst(global_position, Color(.6, .6, 1), 10); Zvuk.play("prasknuti", 1, -4); queue_free()
