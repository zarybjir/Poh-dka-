extends Node3D
## Snímky krajiny: --region --weather --elev --az --winter --shots="x,z,agl,yaw,pitch;..." --out=dir
func _ready() -> void:
	var a: Dictionary = Game.args
	var w := World.new()
	add_child(w)
	var t0 := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = false
	await w.build({region = a.get("region", "hallstatt"), weather = a.get("weather", "polojasno"), sun_elev = float(a.get("elev", "35")), sun_az = float(a.get("az", "215")), winter = float(a.get("winter", "0")), autumn = float(a.get("autumn", "0")), quality = int(a.get("q", "2")), snow_line = float(a.get("snow", "2700")), night = a.has("noc")})
	RenderingServer.render_loop_enabled = true
	print("build ms ", Time.get_ticks_msec() - t0, " sun_col ", w.sun_col, " amb ", w.amb, " exp ", w.env.tonemap_exposure)
	var cam := Camera3D.new()
	cam.far = 70000.0
	cam.near = 0.5
	cam.fov = float(a.get("fov", "60"))
	add_child(cam)
	cam.make_current()
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if a.has("fsr") else Viewport.SCALING_3D_MODE_BILINEAR
	if a.has("fsr"): get_viewport().scaling_3d_scale = float(a.fsr)
	if a.has("live"):
		await _live(w, cam)
		return
	var i := 0
	for s: String in String(a.get("shots", "0,0,400,0,-10")).split(";"):
		var v := s.split_floats(",")
		var y := w.region.surface(v[0], v[1]) + v[2]
		cam.position = Vector3(v[0], y, v[1])
		cam.rotation = Vector3(deg_to_rad(v[4]), deg_to_rad(-v[3]), 0)
		w.update(cam.position, 0.0) # oko už přizpůsobené
		for k in int(a.get("frames", "6")):
			w.update(cam.position, 0.016)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/v%d.png" % [a.get("out", "/tmp"), i])
		print("shot ", i, " y=", y, " tiles ", w.terrain._keys.size(), " t=", Time.get_ticks_msec())
		i += 1
	get_tree().quit()

## Živý režim: čte příkazy ze souboru, aby se svět nemusel stavět znovu.
func _live(w: World, cam: Camera3D) -> void:
	var f: String = Game.args.live
	var out: String = Game.args.get("out", "/tmp")
	print("live")
	RenderingServer.render_loop_enabled = false
	while true:
		await get_tree().process_frame
		RenderingServer.render_loop_enabled = false
		if not FileAccess.file_exists(f):
			OS.delay_msec(100)
			continue
		RenderingServer.render_loop_enabled = true
		var txt := FileAccess.get_file_as_string(f)
		DirAccess.remove_absolute(f)
		for line in txt.split("\n", false):
			var c := line.split(" ", false)
			match c[0]:
				"rana": # x,z,r,hloubka
					var rv := c[1].split_floats(",")
					w.region.rany.add(rv[0], rv[1], rv[2], rv[3], rv[0])
				"zadne": w.region.rany.clear()
				"quit":
					get_tree().quit()
					return
				"shader":
					for m: ShaderMaterial in w.mats + [w.sky_mat]:
						if c.size() > 1 and not m.shader.resource_path.contains(c[1]): continue
						var p := ProjectSettings.globalize_path(m.shader.resource_path)
						m.shader.code = _inc(FileAccess.get_file_as_string(p), p.get_base_dir())
				"clouds":
					RenderingServer.call_on_render_thread(w.clouds.reload_source.bind(ProjectSettings.globalize_path("res://shaders")))
				"set":
					w.clouds.set(c[1], str_to_var(c[2]))
				"env":
					w.env.set(c[1], str_to_var(c[2]))
				"mat":
					for m: ShaderMaterial in w.mats: m.set_shader_parameter(c[1], str_to_var(c[2]))
				"ptaci": # ptaci DRUH ahead side up
					var q := c[2].split_floats(",") if c.size() > 2 else PackedFloat64Array([120.0, 0.0, 0.0])
					w.birds.spawn(cam.position, -cam.basis.z * 80.0, c[1])
					var fl: Dictionary = w.birds.flocks[-1]
					var bz := cam.basis
					fl.c = cam.position - bz.z * q[0] + bz.x * q[1] + bz.y * q[2]
				"fov":
					cam.fov = float(c[1])
				"mrak": # mrak N: vypíše N míst uprostřed mraků u počátku
					var n := 0
					for r in 60:
						for q in 12:
							var at := Vector3(sin(q * 0.52) * r * 180.0, float(w.weather.base) + float(w.weather.thick) * 0.35, cos(q * 0.52) * r * 180.0)
							if n < int(c[1]) and w.region.surface(at.x, at.z) < at.y - 200.0 and w.in_cloud(at) > 0.75:
								n += 1
								print("mrak ", at, " teplota ", w.mrak.temp(at.y), " proud ", w.mrak.draft(at))
								break
				"bod", "nad": # bod jméno x,y,z,yaw,pitch snímků: absolutní výška, nad: výška nad zemí
					var v := c[2].split_floats(",")
					cam.position = Vector3(v[0], v[1] + (w.region.surface(v[0], v[2]) if c[0] == "nad" else 0.0), v[2])
					cam.rotation = Vector3(deg_to_rad(v[4]), deg_to_rad(-v[3]), 0)
					w.update(cam.position, 0.0)
					w.clouds.kind.w = 1.0 if w.in_cloud(cam.position) > 0.0 else 0.0
					var ms := Time.get_ticks_usec()
					for k in 200: w.in_cloud(cam.position)
					print("hustota ", w.in_cloud(cam.position), "  µs ", (Time.get_ticks_usec() - ms) / 200.0)
					for k in int(c[3]) if c.size() > 3 else 8:
						w.update(cam.position, 0.016)
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, c[1]])
				"shot":
					var v := c[2].split_floats(",")
					var y := w.region.surface(v[0], v[1]) + v[2]
					cam.position = Vector3(v[0], y, v[1])
					cam.rotation = Vector3(deg_to_rad(v[4]), deg_to_rad(-v[3]), 0)
					w.update(cam.position, 0.0) # oko už přizpůsobené
					for k in int(c[3]) if c.size() > 3 else 5:
						w.update(cam.position, 0.016)
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, c[1]])
		FileAccess.open(f + ".done", FileAccess.WRITE).store_string("ok")

func _inc(src: String, dir: String) -> String:
	for n in ["teren_telo", "hladina", "rany", "podzim", "mrak", "terrain_common", "atmo", "lit", "lit_light", "city_common", "city_facade", "traffic"]:
		var t := '#include "%s.gdshaderinc"' % n
		if src.contains(t): src = src.replace(t, _inc(FileAccess.get_file_as_string("%s/%s.gdshaderinc" % [dir, n]), dir))
	return src
