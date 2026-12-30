class_name Zavej
extends Vec
## Hromada sněhu po lavině, ve které někdo je. Každé mávnutí kus odhrne, nakonec zvířátko vyskočí. druh = zvířátko.
var zbyva := 2
var venku := false
var rig: Rig
var _k := 1.0
func setup() -> void:
	reach = .8; m = Node3D.new(); add_child(m); for i in 3: var q := Mats.model("koule_snih", true); m.add_child(q); q.position = Vector3([0.0, .55, -.5][i], [.05, -.12, -.1][i], [0.0, .3, .35][i]); q.scale = Vector3.ONE * [1.15, .7, .75][i]; q.rotation.y = i * 2.0
	zbyva = Hra.diff(1, 2, 2); rig = Rig.new(p.get("druh", "kotatko")); add_child(rig); rig.visible = false; rig.scale = Vector3.ONE * float(p.get("mer", 1.2)); rig.rotation.y = -.785; solid(Vector3(1.3, .8, 1.3), Vector3(0, .4, 0))
func paintable() -> bool: return not venku and L.get_flag("zaveje_hra")
func vodit() -> Dictionary: return {"v": self, "u": "stetec", "tx": "odhrnout"}
func painted(_q: Hrac) -> void:
	zbyva -= 1; Zvuk.play("dopad", 1.3, -5); L.burst(global_position + Vector3.UP * .7, Color(.95, .98, 1), 22, "prach"); var w := create_tween(); w.tween_property(m, "scale", Vector3(1.15, .7, 1.15) * _k, .08); _k *= .72; w.tween_property(m, "scale", Vector3.ONE * _k, .2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if zbyva > 0: return
	venku = true; for c in get_children(): if c is AnimatableBody3D: c.collision_layer = 0
	create_tween().tween_property(m, "scale", Vector3.ONE * .02, .35); rig.visible = true; rig.squash(.4); Zvuk.play("spravne"); Zvuk.play("pip", 1.2, -4); L.burst(global_position + Vector3.UP, Color(1, .9, .6), 16, "hvezda"); flag()
func tick(dt: float) -> void: if not venku and near(9.0, 3.0): m.rotation.z = sin(t * 26.0) * .035 * maxf(0.0, sin(t * 1.7 + position.x)); if fposmod(t + position.x, 2.8) < dt and L.get_flag("zaveje_hra"): Zvuk.play("pip", .9, -13)
