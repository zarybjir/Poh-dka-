extends "base.gd"
## Ke každé zavřené bráně zkusí dojít i doskočit z několika míst a směrů.
func run() -> void:
	var n := 0
	for q in l.things.duplicate():
		if not (q is Brana) or q.open: continue
		var g: Vector3 = q.global_position; var ax: bool = q.p.get("osa", "x") == "x"; var pr := []
		for s in [1, -1]: for z in [1.2, 1.7, 2.3, 2.9, 3.6]: for sk in [false, true]: for uh in [.5, 0.0]:
			var a: Vector3 = g + (Vector3(-1.4, 0, s * z) if ax else Vector3(s * z, 0, -1.4))
			if not l.is_floor(a.x, a.z) or absf(l.floor_at(a.x, a.z) - g.y) > .5: continue
			l.player.global_position = Vector3(a.x, l.floor_at(a.x, a.z) + .05, a.z); l.player.velocity = Vector3.ZERO; await get_tree().physics_frame; await get_tree().physics_frame
			if sk: l.player.jump()
			for i in 44:
				var w := Vector2(1, s * uh if i < 14 else -s * .5); b._move(Vector3(w.x, 0, w.y) if ax else Vector3(w.y, 0, w.x)); await get_tree().physics_frame
				var d: Vector3 = l.player.global_position - g; var po := d.x if ax else d.z; if po > .7 and d.y > -.3 and l.is_floor(l.player.global_position.x, l.player.global_position.z) and l.player.is_on_floor(): pr.append("z=%.1f %s" % [s * z, "skokem" if sk else "CHUZI"]); break
			b.stop(); n += 1
		print("SKOK ", l.id, " ", q.id, " ", g.snapped(Vector3.ONE * .1), " ", "PROSEL " + str(pr) if pr.size() else "ok")
	print("SKOK ", l.id, " konec ", n)
