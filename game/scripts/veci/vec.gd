class_name Vec
extends Node3D
## Základ všech věcí v úrovni. Parametry p přicházejí z Level.dej().
var L: Level
var p := {}
var id := ""
var kdo: Hrac = null      # kdo věc naposledy zvedl
var enabled := true
var reach := 0.0          # poloměr věci, přičítá se k dosahu
var m: Node3D
var t := randf() * 6.0
func setup() -> void: pass
func model(n: String, vzdy := false, par: Node3D = self) -> Node3D: var q := Mats.model(n, vzdy); par.add_child(q); return q
func part(n: String) -> Node3D: return m.find_child(n, true, false) if m else null
func solid(size: Vector3, off := Vector3.ZERO, layer := 8) -> AnimatableBody3D:
	var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = layer; b.collision_mask = 0; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; c.position = off; b.add_child(c); add_child(b); return b
func on(k := "kdyz") -> bool: return L.cond(p.get(k, ""))
func flag(v := true) -> void: if id != "": L.set_flag(id, v)
## Nejbližší hráč.
func pl() -> Hrac: return L.hrac(global_position)
func near(r: float, h := 1.2) -> bool: return u_mne(pl(), r, h)
func u_mne(q: Hrac, r: float, h := 1.2) -> bool: var d := q.global_position - global_position; return absf(d.y) < h and Vector2(d.x, d.z).length() < r and not q.dead
func can_use(_pl: Hrac) -> bool: return false
func use(_pl: Hrac) -> void: pass
func paintable() -> bool: return false
func painted(_pl: Hrac) -> void: pass
func accepts(_h: Vec) -> bool: return false
func place(_h: Vec) -> void: pass
func picked() -> void: pass
func dropped(_d: Vector3, _t: bool) -> void: pass
func go_home() -> void: pass
func respawn() -> void: pass
func tick(_dt: float) -> void: pass
func _physics_process(dt: float) -> void: t += dt; tick(dt)
func pop(s := 1.25, dur := .35) -> void:
	if m == null: return
	var tw := create_tween(); tw.tween_property(m, "scale", Vector3.ONE * s, dur * .3).set_trans(Tween.TRANS_QUAD); tw.tween_property(m, "scale", Vector3.ONE, dur * .7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func nope() -> void:
	Zvuk.play("spatna_barva")
	if m: var tw := create_tween(); for i in 4: tw.tween_property(m, "position:x", .08 * (1 if i % 2 else -1), .05); tw.tween_property(m, "position:x", 0.0, .05)
