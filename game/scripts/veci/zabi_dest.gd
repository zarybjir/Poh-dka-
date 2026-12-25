class_name ZabiDest
extends Vec
## Prší žáby: každou chvíli jedna spadne na některý leknín, ten se pod ní potopí a žába odskočí. cile = [Plosina, ...]
var cile := []
var _c := 1.5
func tick(dt: float) -> void:
	if not on() or L.talking or not near(float(p.get("dosah", 14.0)), 9.0): return
	_c -= dt; if _c > 0.0 or cile.is_empty(): return
	_c = Hra.diff(3.4, 2.4, 1.6); var q: Plosina = cile[randi() % cile.size()]; var mk := Strela.mark(L, q.global_position, .6, Color(.4, .85, .4)); add_child(mk); mk.top_level = true; mk.global_position = q.global_position + Vector3.UP * .06; var z := Rig.new("zaba"); L.add_child(z); z.pose = "pad"; z.rotation.y = randf() * TAU; z.global_position = q.global_position + Vector3.UP * 11.0
	var tw := z.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_method(func(k: float): if is_instance_valid(q): z.global_position = q.global_position + Vector3.UP * 11.0 * (1.0 - k * k); mk.global_position = q.global_position + Vector3.UP * .06; (mk.material_override as ShaderMaterial).set_shader_parameter("k", k), 0.0, 1.0, 1.25)
	tw.tween_callback(func():
		mk.queue_free(); q.potop(); z.squash(-.4); Zvuk.play("skok_houba", 1.3, 0, q.global_position); L.burst(q.global_position, Color(.6, .9, 1), 14)
		for h in L.hraci: if q.jede(h) or h.global_position.distance_to(z.global_position) < .8: h.bounce(7.5); h.rig.play("au", .3); if Game.diff == 2: h.hurt(z.global_position))
	var a := randf() * TAU; tw.tween_method(func(k: float): if is_instance_valid(q): z.global_position = q.global_position + Vector3(cos(a) * k * 2.6, sin(k * PI) * 2.0 - k * 1.6, sin(a) * k * 2.6), 0.0, 1.0, .7); tw.tween_callback(func(): L.burst(z.global_position, Color(.6, .9, 1), 10); z.queue_free())
