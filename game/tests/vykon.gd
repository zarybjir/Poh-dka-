extends Node3D
## Měření času skriptů za letu: --region= --x= --z= --yaw= --agl= --v= --n=
## Bez vykreslování mezi kroky, takže výsledek nezávisí na grafice.
func _ready() -> void:
	var a: Dictionary = Game.args
	var w := World.new()
	add_child(w)
	await w.build({region = a.get("region", "eiger"), weather = a.get("weather", "polojasno"), sun_elev = 24.0, sun_az = 122.0, winter = float(a.get("winter", "0")), quality = int(a.get("q", "2")), view = int(a.get("view", "2")), night = a.has("noc")})
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var p := Vector3(float(a.get("x", "-4700")), 0, float(a.get("z", "5200")))
	var yaw := deg_to_rad(float(a.get("yaw", "5")))
	var f := Vector3(sin(yaw), 0, -cos(yaw))
	var dt := 1.0 / 60.0
	if a.has("okraj"): # náhodné místo u osluněného okraje lesa
		seed(int(a.okraj))
		for i in 200000:
			p = Vector3(randf_range(-9000, 9000), 0, randf_range(-9000, 9000))
			var e := p + Vector3(sin(yaw), 0, -cos(yaw)) * 140.0
			if w.region.mask(p.x, p.z).r < 0.1 and w.region.mask(e.x, e.z).r > 0.6 and w.region.sun_at(e + Vector3(0, w.region.ground(e.x, e.z) + 5.0, 0)) > 0.9 and not w.region.is_water(p.x, p.z): break
		print("místo ", p)
	p.y = w.region.surface(p.x, p.z) + float(a.get("agl", "50"))
	cam.position = p
	cam.rotation.y = -yaw
	w.update(p, 0.0)
	for i in 90: w.update(p, 0.016)
	if a.has("stromy"):
		# týž pohled s plochými a s plnými stromy, pro porovnání jejich barvy
		var c1 := Vector3(float(a.get("x", "0")), 0, float(a.get("z", "0")))
		if a.has("hledej"):
			# první okraj lesa na slunci
			seed(int(a.hledej))
			for i in 200000:
				c1 = Vector3(randf_range(-9000, 9000), 0, randf_range(-9000, 9000))
				var e := c1 + Vector3(0, 0, -160)
				if w.region.mask(c1.x, c1.z).r < 0.1 and w.region.mask(e.x, e.z).r > 0.7 and w.region.sun_at(e + Vector3(0, w.region.ground(e.x, e.z) + 5.0, 0)) > 0.9: break
		c1.y = w.region.surface(c1.x, c1.z) + float(a.get("agl", "40"))
		cam.far = 70000.0
		cam.fov = float(a.get("fov", str(cam.fov)))
		cam.position = c1
		for v in [3, 0, 2]:
			var t0 := Time.get_ticks_usec()
			w.set_view(v)
			w.update(c1, 0.0)
			print("VYKON změna vzdálenosti na ", v, " ms ", (Time.get_ticks_usec() - t0) / 1000.0, " dílů porostu ", w.cover_._parts.size())
			await get_tree().process_frame
		w.cover_.visible = false
		for yw: String in String(a.stromy).split(","):
			cam.rotation = Vector3(deg_to_rad(float(a.get("pitch", "-8"))), -deg_to_rad(float(yw)), 0)
			for k in 2:
				w.forest.dist.x = [1.0, 420.0][k]
				for m in [w.forest.m1, w.forest.m2]: m.set_shader_parameter("dist", w.forest.dist)
				w.forest.mm_mat.set_shader_parameter("thr", w.forest.dist.x)
				w.wtime = 0.0
				for i in 2:
					w.update(c1, 0.001)
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [a.get("out", "/tmp/stromy"), yw, k])
		get_tree().quit()
		return
	if a.has("prelet"):
		await _prelet(w, cam, a)
		return
	if a.has("tempo"):
		_tempo(w)
		return
	if a.has("zakryt"):
		await _zakryt(w, cam, int(a.zakryt))
		return
	if a.has("gpu"):
		# jen vykreslování: spouštět s --gpu-profile
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		get_viewport().scaling_3d_scale = 0.67
		cam.far = 70000.0
		cam.fov = float(a.get("fov", str(cam.fov)))
		cam.rotation.x = deg_to_rad(float(a.get("pitch", "-4")))
		# --bez=porost,les,stiny: v jednom běhu postupně vypíná vrstvy a měří každý stav
		if a.has("jen"):
			w.sun.shadow_enabled = false
			w.cover_.mats.clear()
			w.cover_.visible = false
			w.forest.ok = false
			w.forest.visible = false
			for k in w.forest._inst: RenderingServer.instance_set_visible(w.forest._inst[k][0], false)
		for b: String in ["vše"] + Array(String(a.get("bez", "")).split(",", false)):
			if w.city and not b == "dva":
				match b:
					"domy": for q: Array in w.city._far: if q[3] in City.REACH: RenderingServer.instance_set_visible(q[0], false)
					"silnice": w.city.m_road.shader = load("res://shaders/_nic.gdshader")
					"body": w.city.m_pts.shader = load("res://shaders/_nic.gdshader")
					"auta": w.city.traffic.visible = false
					"veci": w.city.things.visible = false
					"zem": (w.terrain.mat as ShaderMaterial).set_shader_parameter("quality", 0)
					"odraz": w.city.m_bld.set_shader_parameter("quality", 1)
					"relief": w.city.m_bld.set_shader_parameter("quality", 0)
					"stiny": w.sun.shadow_enabled = false
			else: match b:
				"porost":
					w.cover_.mats.clear()
					w.cover_.visible = false
				"odrazy": (w.terrain.mat as ShaderMaterial).set_shader_parameter("quality", 0)
				"site": for c in w.forest._cells.values(): for n in c: n.layers = 0
				"stiny": w.sun.shadow_enabled = false
				"les":
					w.forest.ok = false
					w.forest.visible = false
					for k in w.forest._inst: RenderingServer.instance_set_visible(w.forest._inst[k][0], false)
				"teren":
					for r in w.terrain._pool: RenderingServer.instance_set_visible(r, false)
				"steny":
					if w.steny:
						for r in w.steny._rid: RenderingServer.instance_set_visible(r, false)
						w.steny._blok.clear()
			if b.begins_with("dosah"): # dosah stínů stromů v mapě stínů
				w.forest.sh_dist = float(b.substr(5))
				w.forest._last = Vector3(1e9, 0, 0)
				for m in [w.forest.m1, w.forest.m2]: m.set_shader_parameter("sh_dist", w.forest.sh_dist)
			if b.begins_with("vsechny"): Game.args["vsechny_stiny"] = "1"
			if b.begins_with("usporne"): Game.args.erase("vsechny_stiny")
			if b == "domky": w.buildings.visible = false
			if b == "rekvizity": w.props.visible = false
			if b == "dva": w.sun.directional_shadow_max_distance = 39.0
			print("STAV ", b)
			# --bez=shA,shB,shA,shB: střídá verze shaderu terénu (shaders/_A.gdshader), aby kolísání stroje nezkreslilo srovnání
			if b.begins_with("sh"): (w.terrain.mat as ShaderMaterial).shader = load("res://shaders/_%s.gdshader" % b.substr(2))
			if b.begins_with("les") and b.length() > 3:
				for m: ShaderMaterial in [w.forest.m1, w.forest.m2]: m.shader = load("res://shaders/_%s.gdshader" % b)
			if b.begins_with("lod"):
				w.terrain.set_lod(float(b.substr(3)))
				w.update(cam.position, 0.0)
			for i in int(a.get("n", "5")):
				w.update(cam.position, 0.0 if a.has("snimky") else 0.016)
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
			print("ZAKRYTO terén ", w.terrain.hidden_n, "/", w.terrain._keys.size(), " les ", w.forest.hidden_n, "/", w.forest._inst.size())
			var vr := get_viewport().get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(vr, true)
			var cp := 1e9
			for i in (0 if a.has('snimky') else 4):
				await get_tree().process_frame
				if i > 0: cp = minf(cp, RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu())
			print("PROCESOR ms ", cp, " dlaždic lesa ", w.forest._inst.size(), " stromových dílů ", w.forest._cells.size(), " terén ", w.terrain._keys.size())
			if a.has("snimky"):
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a.out, b])
			print("KONEC ", b, " trojúhelníky ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " volání ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		print("VYKON trojúhelníky ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " volání ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " paměť MB ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6), " textury ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6))
		if a.has("out"): get_viewport().get_texture().get_image().save_png(a.out)
		get_tree().quit()
		return
	if a.has("sim"):
		await _boj(w)
		return
	var t := {}
	var add := func(k: String, c: Callable) -> void:
		var t0 := Time.get_ticks_usec()
		c.call()
		if not t.has(k): t[k] = PackedFloat32Array()
		t[k].append((Time.get_ticks_usec() - t0) / 1000.0)
	for i in int(a.get("n", "600")):
		p += f * float(a.get("v", "120")) * dt
		p.y = lerpf(p.y, w.region.surface(p.x, p.z) + float(a.get("agl", "50")), 0.05)
		if w.city: OS.delay_msec(12)
		cam.position = p
		w.wtime += dt
		add.call("oko", func() -> void: w._adapt(w.eyes[0], p, dt))
		add.call("terén", func() -> void: w.terrain.update_cam(p))
		add.call("les", func() -> void: w.forest.update_cam(p))
		add.call("porost", func() -> void: w.cover_.update_cam(p))
		if w.city:
			add.call("doprava", func() -> void: w.city.traffic.update_cam(p, false))
			add.call("věci", func() -> void: w.city.things.update_cam(p))
			add.call("město", func() -> void: w.city.update_cam(p))
		add.call("ostatní", func() -> void:
			w.precip.update_cam(p, dt)
			if not w.city: w.props.step(dt)
			w.birds.step(p, dt))
		add.call("celé", func() -> void: w.update(p, dt))
	_vypis(t)
	for k: String in (["doprava", "věci", "město", "celé"] if w.city else ["les", "porost", "celé"]):
		var o: Array = range(t[k].size())
		o.sort_custom(func(x: int, y: int) -> bool: return t[k][x] > t[k][y])
		print("VYKON nejdelší ", k, " ", o.slice(0, 6).map(func(x: int) -> String: return "%d: %.1f" % [x, t[k][x]]))
	get_tree().quit()

## Nízký přelet: snímky po sekundě letu ze skutečné rychlosti, svět se mezitím posouvá po snímcích
func _prelet(w: World, cam: Camera3D, a: Dictionary) -> void:
	cam.far = 70000.0
	var yaw := deg_to_rad(float(a.get("yaw", "0")))
	var d := Vector3(sin(yaw), 0, -cos(yaw))
	var c := Vector3(float(a.get("x", "0")), 0, float(a.get("z", "0")))
	var v := float(a.get("v", "100"))
	c.y = w.region.surface(c.x, c.z) + float(a.get("agl", "40"))
	var ms := PackedFloat32Array()
	var rz := {}
	for s in int(a.get("n", "4")):
		if s == 1: ms.clear()
		for i in 60 if s > 0 else 20:
			c += d * v / 60.0
			c.y = lerpf(c.y, w.region.surface(c.x + d.x * 60.0, c.z + d.z * 60.0) + float(a.get("agl", "40")), 0.05)
			var t0 := Time.get_ticks_usec()
			if a.has("rozpad"):
				for q: Array in [["terén", w.terrain], ["les", w.forest], ["porost", w.cover_]]:
					var t1 := Time.get_ticks_usec()
					if q[1].has_method("update_cam"): q[1].update_cam(c)
					elif q[1].has_method("update"): q[1].update(c)
					rz[q[0]] = maxf(rz.get(q[0], 0.0), (Time.get_ticks_usec() - t1) * 0.001)
			w.update(c, 1.0 / 60.0)
			ms.append((Time.get_ticks_usec() - t0) * 0.001)
			OS.delay_msec(12)
		cam.position = c
		cam.rotation = Vector3(deg_to_rad(float(a.get("pitch", "-8"))), -yaw, 0)
		for f in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if ms.size() > 5:
			var o := ms.duplicate()
			o.sort()
			if not rz.is_empty(): print("VYKON nejvíc ms ", rz)
			rz.clear()
			print("VYKON příprava snímku na procesoru ms: polovina ", snappedf(o[o.size() / 2], 0.01), " setina ", snappedf(o[int(o.size() * 0.99)], 0.01), " nejvíc ", snappedf(o[-1], 0.01), " čeká ", w.forest.get("_thin").size() if w.forest.get("_thin") != null else -1)
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a.get("out", "/tmp/prelet"), s])
	print("VYKON přelet hotov")
	get_tree().quit()

## Řízení plynulosti na vymyšlených kartách: g = doba grafiky při plném rozlišení
func _tempo(w: World) -> void:
	Game.args["pace"] = "1"
	for g0: float in [8.0, 14.0, 17.0, 19.0, 22.0, 26.0, 32.0, 45.0]:
		for rep in 2:
			var p := Pace.new()
			p.begin(w, "zk%d" % int(g0))
			var t := 0.0
			while t < 120.0:
				var gg: float = g0 * 0.001 * (0.3 + 0.7 * pow(p.s / Pace.top(), 2.0)) * (0.94 if p.steps <= 22 else 1.0)
				var lim := 1.0 / p.fps if p.fps > 0 else 0.0083
				var m := maxf(gg * 1.03, lim)
				p.decide(m, minf(maxf(gg, lim * 0.55), m)) # čip při rezervě zpomalí
				t += 2.0
				p._time = t
			print("TEMPO grafika ", g0, " ms, let ", rep + 1, ": rozlišení %.2f mraky %d limit %d, změn %d " % [p.s, p.steps, p.fps, p._changes.size()], p._changes)
			p._all.resize(200)
			p._all.fill(0.016)
			p.finish()
	print(FileAccess.get_file_as_string(Pace.LOG))
	get_tree().quit()

## Ověření zákrytu: stejný pohled s vynechanými díly a bez vynechání musí dát stejný obraz
func _zakryt(w: World, cam: Camera3D, n: int) -> void:
	w.we.compositor = null
	w.birds.visible = false
	cam.far = 70000.0
	seed(int(Game.args.get("seed", "5")))
	var bad := 0
	for q in n:
		var c := Vector3(randf_range(-9000, 9000), 0, randf_range(-9000, 9000))
		var agl: float = [40.0, 120.0, 400.0][q % 3]
		var yaw := randf() * TAU
		var v := Vector3(sin(yaw), randf_range(-0.3, 0.5), -cos(yaw)).normalized() * 150.0
		c.y = w.region.surface(c.x, c.z) + agl
		var look := yaw + randf_range(-1.2, 1.2)
		var i := 0
		while i < 45 or not w.horizon.ready_:
			c += v / 60.0
			c.y = maxf(c.y, w.region.surface(c.x, c.z) + 15.0)
			w.update(c, 1.0 / 60.0)
			OS.delay_msec(4)
			i += 1
		while w._zakryt < 4: w.update(c, 0.0001) # zákryt se promítá postupně ve čtyřech snímcích
		cam.position = c
		cam.rotation = Vector3(randf_range(-0.25, 0.1), -look, 0)
		var im: Array[Image] = []
		# první dva snímky jsou stejné a ukážou, kolik bodů se mezi snímky mění samo
		for k in 3:
			if k == 2:
				w.horizon.ready_ = false
				w.terrain.apply_hidden()
				if w.steny:
					w.steny._skryt.clear()
					w.steny.update_cam(c, Vector3.INF, true)
				w.forest.apply_hidden()
			for f in 2: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			im.append(get_viewport().get_texture().get_image())
			if k == 0: print("ZAKRYTO terén ", w.terrain.hidden_n, "/", w.terrain._keys.size(), " les ", w.forest.hidden_n, "/", w.forest._inst.size())
		var df := [0, 0]
		for y in im[0].get_height(): for x in im[0].get_width():
			for k in 2:
				var d := im[1].get_pixel(x, y) - im[k * 2].get_pixel(x, y)
				if absf(d.r) + absf(d.g) + absf(d.b) > 0.06: df[k] += 1
		if df[1] > df[0] * 1.05 + 20:
			bad += 1
			for k in 2: im[k + 1].save_png("%s/zakryt_%s_%d_%d.png" % [Game.args.get("out", "/tmp"), w.region.id, q, k])
		print("VYKON pohled ", q, " výška ", agl, " rozdílných bodů ", df[1], ", samovolně ", df[0])
	print("VYKON pohledů s rozdílem ", bad, " z ", n)
	get_tree().quit()

## Boj s letadly: čas logiky, přípravy obrazu a palubních údajů
func _boj(w: World) -> void:
	var cfg := {region = w.region.id, bot = true, start = [-4700, 5200, 500, 5], plane = "p1", phases = [{t = "kill", text = "Boj", waves = [[{type = "fighter", n = 4}, {type = "drone", n = 4}]]}]}
	var s := Sim.new()
	add_child(s)
	s.setup(w, cfg)
	var ts := Time.get_ticks_usec()
	await Sfx.finish_loading(false, "p1")
	print("VYKON zvuky ms ", (Time.get_ticks_usec() - ts) / 1000)
	s.hud.warm = true
	s.hud.c.queue_redraw()
	for i in 3: await get_tree().process_frame
	s.hud.warm = false
	for k in 3:
		ts = Time.get_ticks_usec()
		s.mission.spawn_group({type = "fighter", n = 1})
		print("VYKON přílet jednoho letadla ms ", (Time.get_ticks_usec() - ts) / 1000.0)
	var at := s.player.global_position + s.player.fwd() * 80.0
	for q: Array in [["ptáci", w.birds.warm.bind(at)], ["hejno", w.birds.spawn.bind(at, Vector3(0, 0, -80))], ["blesk", w.precip.strike.bind(at)], ["stopa", s.fx.warm_trail.bind(at)], ["jiskra", s.fx.spark.bind(at)], ["výbuch", s.fx.explosion.bind(at, 1.0, false)], ["výbuch 1.6", s.fx.explosion.bind(at, 1.6, false)], ["země", s.fx.explosion.bind(at, 2.2, true)], ["flak", s.fx.flak.bind(at)], ["zásah země", s.fx.ground_hit.bind(at, false)], ["světlice", s.combat.drop_flare.bind(at, Vector3.ZERO)], ["raketa", s.combat.fire_missile.bind(at, Vector3(0, 0, -200), null, s.player, 0)], ["oheň", s.fx.burner.bind(s.player, Vector3.ZERO, 1.0)], ["zvuk kovu", Sfx.play3d.bind("bullet_hit_metal", at)], ["zvuk zbraně", Sfx.gun3d.bind(s.player)], ["motor cizí", Sfx.engine.bind(s.player, 0.016, s.seats[0])], ["vysílačka", Sfx.say.bind("target_destroyed", true)], ["trik", Sfx.play.bind("trick_ok", 0.0, 1.0)]]:
		for k in 2:
			ts = Time.get_ticks_usec()
			(q[1] as Callable).call()
			var ms := (Time.get_ticks_usec() - ts) / 1000.0
			if ms > 1.0: print("VYKON %s %d. ms %.1f" % [q[0], k + 1, ms])
	s.mission.begin()
	s.set_process(false)
	s.hud.set_process(false)
	var t := {logika = PackedFloat32Array(), obraz = PackedFloat32Array(), svět = PackedFloat32Array(), hud = PackedFloat32Array(), kresba = PackedFloat32Array()}
	var kr := [0]
	for q in s.hud.c.draw.get_connections():
		var f: Callable = q.callable
		s.hud.c.draw.disconnect(f)
		s.hud.c.draw.connect(func() -> void:
			var t1 := Time.get_ticks_usec()
			f.call()
			t.kresba.append((Time.get_ticks_usec() - t1) / 1000.0))
	for i in 900:
		var t0 := Time.get_ticks_usec()
		s.advance(1.0 / 60.0)
		var t1 := Time.get_ticks_usec()
		# stejné kroky jako Sim.render, měřené zvlášť
		var u := [Time.get_ticks_usec()]
		for e in s.enemies + s.allies:
			if e is Aircraft and not e.gone: (e as Aircraft).visual(1.0 / 60.0)
		u.append(Time.get_ticks_usec())
		s.combat.draw_tracers()
		u.append(Time.get_ticks_usec())
		s.seats[0]._camera(1.0 / 60.0)
		u.append(Time.get_ticks_usec())
		s.world.update(s.cam.global_position, 1.0 / 60.0)
		u.append(Time.get_ticks_usec())
		s.seats[0]._near_ground(1.0 / 60.0)
		u.append(Time.get_ticks_usec())
		Sfx.engine(s.player, 1.0 / 60.0, s.seats[0])
		u.append(Time.get_ticks_usec())
		for k in 6:
			var nm: String = ["letadla", "střely", "kamera", "krajina", "blízkost", "motory"][k]
			if not t.has(nm): t[nm] = PackedFloat32Array()
			t[nm].append((u[k + 1] - u[k]) / 1000.0)
		var t2 := Time.get_ticks_usec()
		w.update(s.cam.global_position, 0.0)
		var t3 := Time.get_ticks_usec()
		s.hud._process(1.0 / 60.0)
		var t4 := Time.get_ticks_usec()
		t["logika"].append((t1 - t0) / 1000.0)
		t["obraz"].append((t2 - t1) / 1000.0)
		t["svět"].append((t3 - t2) / 1000.0)
		t["hud"].append((t4 - t3) / 1000.0)
		if t3 - t0 > 6000: print("VYKON zásek snímek %d logika %.1f obraz %.1f svět %.1f stav %s poslední zvuk %s" % [i, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, s.mission.progress.replace("\n", " "), Sfx.last if "last" in Sfx else ""])
		if i % 60 == 0: await get_tree().process_frame
	_vypis(t)
	get_tree().quit()

func _vypis(t: Dictionary) -> void:
	for k: String in t:
		var s: PackedFloat32Array = t[k].duplicate()
		s.sort()
		var sum := 0.0
		for x in s: sum += x
		print("VYKON %-8s průměr %6.2f  medián %6.2f  95%% %6.2f  max %6.2f ms" % [k, sum / s.size(), s[s.size() / 2], s[int(s.size() * 0.95)], s[-1]])
