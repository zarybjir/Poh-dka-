class_name Darek
extends Vec
## Obří dárek přes cestu. Obarvený správnou barvou se rozbalí: víko vyletí, stěny se rozklopí. Příznak id se pamatuje.
var open := false
var _b: AnimatableBody3D
var _ic: Node3D
func setup() -> void:
	m = model("darek_brana"); m.rotation.y = deg_to_rad(p.get("rot", 0.0)); reach = 1.35; _b = solid(Vector3(2.9, 2.4, 2.7), Vector3(0, 1.2, 0)); _ic = L.icon(self, p.barva, 3.3); L.recept(_ic, p.barva)
func paintable() -> bool: return not open
func painted(q: Hrac) -> void:
	if q.color != p.barva: nope(); L.hint_color(p.barva); return
	q.utrat(q.color); rozbal()
func rozbal() -> void:
	open = true; _ic.visible = false; Zvuk.play("rozliti"); Mats.tint(m, Color.WHITE.lerp(Hra.c(p.barva), .55)); var c := global_position + Vector3.UP * 1.5; L.malba.splash(global_position, 12.0)
	var s := create_tween(); s.tween_property(m, "scale", Vector3(1.10, .86, 1.10), .18); s.tween_property(m, "scale", Vector3(.95, 1.12, .95), .16); await s.finished; Zvuk.play("prasknuti", .8); L.cam.shake = .4; L.fountain(c); L.burst(c, Color(1, .9, .5), 40, "hvezda")
	var w := create_tween().set_parallel(); var v := part("viko"); w.tween_property(v, "position:y", 9.0, .9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); w.tween_property(v, "rotation", Vector3(2.0, 1.0, 5.0), .9); w.tween_property(v, "scale", Vector3.ONE * .02, .3).set_delay(.7)
	for i in 4: var q := part("s%d" % i); w.tween_property(q, "rotation", [Vector3(PI * .49, 0, 0), Vector3(0, 0, -PI * .49), Vector3(-PI * .49, 0, 0), Vector3(0, 0, PI * .49)][i], .7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).set_delay(.12)
	_b.collision_layer = 0; flag(); await w.finished; var k := create_tween(); k.tween_interval(1.0); k.tween_property(m, "scale", Vector3(1, .02, 1), .4); k.tween_callback(func(): m.visible = false)
