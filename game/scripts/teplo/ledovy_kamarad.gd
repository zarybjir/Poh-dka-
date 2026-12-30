class_name LedovyKamarad
extends Vec
## Kamarád zmrzlý v kostce ledu i s dárkem. Pár mávnutí led rozbije.
var rig: Rig
var d: Tani
var venku := false
var _n := 0
var _le: MeshInstance3D
func setup() -> void:
	reach = .8; rig = Rig.new(p.druh); add_child(rig); rig.scale = Vector3.ONE * float(p.mer); rig.rotation.y = -.785; rig.pose = "smutny"; m = rig; var g := Mats.model(p.dar, true); rig.add_child(g); g.position = Vector3(0, .55, .55); g.scale = Vector3.ONE * .5 / float(p.mer); _n = Hra.diff(1, 2, 3)
	if p.druh == "snehulak": rig.set_meta("dil", true)
	_le = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1.7, 2.0, 1.7); _le.mesh = b; var s := StandardMaterial3D.new(); s.albedo_color = Color(.78, .94, 1.0, .5); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.roughness = .08; s.rim_enabled = true; s.rim = 1.0; s.emission_enabled = true; s.emission = Color(.18, .34, .5); _le.material_override = s; _le.position.y = 1.0; _le.rotation.y = -.5; add_child(_le); solid(Vector3(1.5, 1.8, 1.5), Vector3(0, .9, 0)); L.burst(global_position + Vector3.UP, Color(.75, .92, 1), 20)
func paintable() -> bool: return not venku and d._st == "hra"
func painted(_q: Hrac) -> void:
	_n -= 1; Zvuk.play("led_taje", 1.3, -3); L.burst(global_position + Vector3.UP, Color(.75, .92, 1), 20); var w := create_tween(); w.tween_property(_le, "scale", Vector3(1.08, .94, 1.08), .06); w.tween_property(_le, "scale", Vector3.ONE * (.86 + .05 * _n), .12); if _n > 0: return
	venku = true; _le.visible = false; Zvuk.play("prasknuti", .8); Zvuk.play("spravne"); L.burst(global_position + Vector3.UP, Color(.8, .95, 1), 40); for c in get_children(): if c is AnimatableBody3D: c.collision_layer = 0
	rig.squash(-.35); rig.pose = "stoj"; await get_tree().create_timer(L.dl(.4), false).timeout; d.dar(self)
func tick(_dt: float) -> void: if not venku: rig.position.x = sin(t * 38.0) * .012
