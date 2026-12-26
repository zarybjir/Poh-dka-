extends Node
## Volnost sestupu k drahám: nejvyšší úhel překážek (st.) podle kurzu pro 1,4 / 2,4 / 4 km. Argument --region=eiger
func _ready() -> void:
	await get_tree().process_frame
	var r := Region.new()
	r.load_region(Game.args.region)
	for f in Field.all(r):
		print(r.id, " ", f.name, " ", f.pos, " kurz ", int(rad_to_deg(atan2(f.dir.x, -f.dir.z))))
		for s: float in [1.0, -1.0]:
			var o := "  směr %+d: " % s
			for a in range(-60, 61, 15):
				var d := (f.dir * s).rotated(Vector3.UP, deg_to_rad(a))
				var m := [0.0, 0.0, 0.0]
				for i in range(1, 41, 2):
					var q := f.pos - f.dir * s * (f.length * 0.5 + 600.0) - d * i * 100.0
					var h := (r.obstacle(q.x, q.z) - f.pos.y + 60.0) / (i * 100.0 + 730.0)
					for k in 3: if i * 100 <= [1400, 2400, 4000][k]: m[k] = maxf(m[k], rad_to_deg(atan(h)))
				o += " %d:%d/%d/%d" % [a, m[0], m[1], m[2]]
			print(o)
	get_tree().quit()
