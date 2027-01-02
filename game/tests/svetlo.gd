extends Node3D
## Snímky světla a vln: --region= --weather= --slunce= --noc --mista=x,z,výška,yaw,pitch;... --out= --tag=
## --sled=N uloží N snímků po 1/30 s, --mer změří čas vykreslení
## Místo „ulice“ najde nejdelší volnou ulici, „voda“ první vodu ze seznamu.
func _ready() -> void:
	var a: Dictionary = Game.args
	RenderingServer.render_loop_enabled = false
	var w := World.new()
	add_child(w)
	var id: String = a.get("region", "newyork")
	var c := {region = id, weather = a.get("weather", "zataženo"), sun_elev = float(a.get("slunce", "28")), sun_az = float(a.get("az", "150")), winter = 0.0, quality = int(a.get("q", "2")), view = 1, night = a.has("noc")}
	await w.build(c)
	w.wtime = float(a.get("t", "0"))
	var r := w.region
	print("expozice ", w.base_exposure)
	var cam := Camera3D.new()
	cam.far = 70000.0
	cam.fov = float(a.get("fov", "62"))
	add_child(cam)
	cam.make_current()
	var n := 0
	for s: String in String(a.mista).split(";"):
		var q := s.split_floats(",")
		if s.begins_with("ulice"):
			var y := deg_to_rad(29.0)
			var f := Vector2(sin(y), -cos(y))
			var bl := 0.0
			var bp := Vector2.ZERO
			for i in 160:
				var o := Vector2(1200, -3200) + Vector2(cos(y), sin(y)) * (i * 6.0 - 480.0)
				var l := 0.0
				while l < 1500.0 and r.roof(o.x + f.x * l, o.y + f.y * l) - r.ground(o.x + f.x * l, o.y + f.y * l) < 6.0: l += 6.0
				if l > bl:
					bl = l
					bp = o
			q = PackedFloat64Array([bp.x, bp.y, s.split_floats(",")[1], 29.0, s.split_floats(",")[2]])
			print("ulice ", bp, " volno ", bl)
		elif s.begins_with("voda"):
			var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://rybareni/dno/vody.json"))[id][int(q[1])]
			q = PackedFloat64Array([v.spot[0], v.spot[1], q[2], q[3], q[4]])
		if s.begins_with("lod,"): # lod,pořadí,odstup,výška,otočení kolem lodi
			var bs: Array = w.props.boats if not r.city else w.city.things.boats
			bs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.look) > float(y.look))
			var b: Dictionary = bs[int(q[1])]
			w.update((b.n as Node3D).global_position, 0.03)
			var bp := (b.n as Node3D).global_position
			var ya := (b.n as Node3D).global_rotation.y + deg_to_rad(q[4])
			var od := Vector3(sin(ya), 0, cos(ya)) * float(q[2])
			b.v = 0.0 if a.has("stoji") else b.v
			q = PackedFloat64Array([bp.x + od.x, bp.z + od.z, q[3], rad_to_deg(atan2(-od.x, od.z)), -rad_to_deg(atan2(float(q[3]) - 6.0, float(q[2])))])
		var p := Vector3(q[0], r.obstacle(q[0], q[1]) + q[2], q[1])
		cam.position = p
		cam.rotation = Vector3(deg_to_rad(q[4]), deg_to_rad(-q[3]), 0)
		RenderingServer.render_loop_enabled = false
		for i in 60:
			w.update(p, 0.03)
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 2:
			w.update(p, 0.016)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s%s_%d.png" % [a.get("out", "/tmp"), a.get("tag", ""), id, n])
		print("snímek ", n, " ", Time.get_ticks_msec())
		if a.has("sled"):
			# po sobě jdoucí snímky: kolik bodů mezi nimi bliká
			for i in int(a.sled):
				w.update(p, 1.0 / 30.0)
				w.wtime += 1.0 / 30.0
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.save_png("%s/%ssled%d_%02d.png" % [a.get("out", "/tmp"), a.get("tag", ""), n, i])
		if a.has("mer"):
			var t0 := 0
			for i in 9:
				if i == 1: t0 = Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
			print("snímek ", n, " trvá ", (Time.get_ticks_usec() - t0) / 8000.0, " ms")
		n += 1
	get_tree().quit()
