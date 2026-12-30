class_name Hlas
extends Node3D
## Ztracený hlas: světýlko, které Vypravěč někomu vzal a které spadlo do vody. zvuk = efekt, který se ozve, když hlas doletí domů.
var L: Level
var barva := Color.WHITE
var zvuk := "kvak"
var _t := randf() * 9.0
var m: Node3D
static func na(L_: Level, kde: Vector3, c: Color, z := "kvak", mer := 1.0) -> Hlas:
	var q := Hlas.new(); q.L = L_; q.barva = c; q.zvuk = z; L_.add_child(q); q.global_position = kde; q.m = Mats.model("dusicka", true); q.add_child(q.m); q.m.rotation.y = -.785; q.m.scale = Vector3.ONE * .9 * mer; Mats.tint(q.m.find_child("sit", true, false), c.lerp(Color.WHITE, .35)); Mats.glow(q.m, .45); return q
func _process(dt: float) -> void: _t += dt; m.position.y = sin(_t * 2.6) * .07; m.rotation.z = sin(_t * 1.9) * .14
## Doletí obloukem k cíli (místo, nebo funkce, která ho vrátí). Vrací se, až je tam.
func let(kam: Variant, s := 1.0, oblouk := 1.6) -> void:
	var a := global_position; var w := create_tween(); w.tween_method(func(k: float): var g: Vector3 = kam.call() if kam is Callable else kam; global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * oblouk, 0.0, 1.0, maxf(.02, L.dl(s))).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await w.finished
## Hlas se vrátí tomu, komu patří: postava r zase vydá zvuk.
func domu(r: Rig, s := 1.0) -> void:
	await let(func(): return r.global_position + Vector3.UP * .5 if is_instance_valid(r) else global_position, s, 2.2); if not is_instance_valid(r): queue_free(); return
	ozvi(r, zvuk, L); L.burst(global_position, barva, 16, "hvezda"); queue_free()
## Postava vydá svůj zvuk a celá při něm poskočí.
static func ozvi(r: Rig, z: String, L_: Level, vyska := 1.0) -> void: Zvuk.play(z, vyska * randf_range(.96, 1.04) / maxf(.8, r.scale.x), -3, r.global_position); r.squash(.32); r.talk = .3; L_.burst(r.global_position + Vector3.UP * .9 * r.scale.x, Color.from_hsv(randf(), .45, 1), 3, "hvezda")
