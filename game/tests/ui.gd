extends Node
## Snímky rozhraní i letu: --do="main;campaign;wait:3;press:accept;fly:20" --out=dir --pre=nazev
func _ready() -> void:
	var a: Dictionary = Game.args
	Game.using_pad = true
	Game.save.credits = 21500
	Game.save.medals = {kruhy = 3, prvni = 2, prejezd = 1}
	Game.save.owned = ["p1", "p2", "p6", "p7", "p8", "p9"]
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	if a.has("mission"): RenderingServer.render_loop_enabled = false # načítání se nekreslí, šetří čas
	add_child(app)
	for i in 6: await get_tree().process_frame
	var n := 0
	for s: String in String(a.get("do", "main")).split(";"):
		var c := s.split(":")
		print("povel %s  %.1f s" % [s, Time.get_ticks_msec() / 1000.0])
		match c[0]:
			"wait": for i in int(c[1]): await get_tree().process_frame
			"press":
				for v in [true, false]:
					var e := InputEventAction.new()
					e.action = c[1]
					e.pressed = v
					Input.parse_input_event(e)
					for i in 2: await get_tree().process_frame
			"volny": # volny:oblast,počasí,výška slunce,azimut[,1 = noc]
				var q := c[1].split(",")
				app.start(Missions.free_flight(q[0], q[1], float(q[2]), float(q[3]), 0, q.size() > 4 and q[4] == "1"))
				RenderingServer.render_loop_enabled = false # načítání a úvod letu se nekreslí, šetří čas
				while app.sim == null or app.loading != null: await get_tree().process_frame
				app.sim.set_process(false)
				for i in 3000:
					if app.sim.state != "intro": break
					app.sim.advance(1.0 / 60.0)
				app.sim.set_process(true)
				RenderingServer.render_loop_enabled = true
			"mrak": # mrak:odstup[,poměrná výška ve vrstvě, kurz, sklon]: letoun před nejbližší mrak
				while app.sim == null or app.sim.state == "intro": await get_tree().process_frame
				var q := c[1].split_floats(",")
				var m: Mrak = app.world.mrak
				var pl: Aircraft = app.sim.player
				var hd := deg_to_rad(q[2]) if q.size() > 2 else 0.0
				var dir := Vector3(sin(hd), tan(deg_to_rad(q[3])) if q.size() > 3 else 0.0, -cos(hd)).normalized()
				var at := pl.global_position
				for r in 400:
					var x := Vector3(at.x + sin(r * 0.7) * r * 22.0, m.base + m.thick * (q[1] if q.size() > 1 else 0.35), at.z + cos(r * 0.7) * r * 22.0)
					if m.density(x) > 0.75 and app.world.region.obstacle(x.x, x.z) < x.y - 150.0:
						at = x
						break
				pl.spawn(at - dir * q[0], dir, float(pl.stats.vmax) * 0.8)
				app.sim._cam_rot = pl.global_transform.basis.get_rotation_quaternion()
				print("mrak v ", at, " hustota ", m.density(at), " teplota ", m.temp(at.y))
			"fly":
				# čekání na start se nekreslí, šetří čas
				while app.sim == null or app.loading != null: await get_tree().process_frame
				RenderingServer.render_loop_enabled = false
				while app.sim.state == "intro": await get_tree().process_frame
				RenderingServer.render_loop_enabled = true
				print("let ", Time.get_ticks_msec())
				app.sim.set_process(false)
				for i in int(float(c[1]) * 60.0): app.sim.advance(1.0 / 60.0)
				if c.size() > 2: # jen odehrát, bez snímku
					app.sim.set_process(true)
					RenderingServer.render_loop_enabled = false
					continue
				app.sim.set_process(true)
				for i in 8: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"run":
				# celá mise v běžné smyčce, tedy včetně kamery, HUD a zvuku
				while app.sim == null or app.sim.state != "play": await get_tree().process_frame
				var lim := (float(c[1]) if c.size() > 1 else 600.0) * 30.0
				while is_instance_valid(app.sim) and app.sim.state != "end" and lim > 0.0:
					lim -= 1.0
					await get_tree().process_frame
				for i in 200: await get_tree().process_frame
				print("doběhlo ", lim > 0.0, " vlna ", app.sim.mission.wave if is_instance_valid(app.sim) else -1)
			"side": # rozdělení obrazovky: 0 pod sebou, 1 vedle sebe
				Game.opt.split_side = int(c[1])
				while app.sim == null: await get_tree().process_frame
				app.sim.split.layout()
			"cam":
				app.sim.cam_mode = int(c[1])
				for i in 14: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"mat": # mat:parametr,číslo: přepne vlastnost ve všech materiálech a vyfotí stejný pohled
				var q := c[1].split(",")
				for m: ShaderMaterial in app.world.mats: m.set_shader_parameter(q[0], int(q[1]))
				app.sim.set_process(false)
				for i in 5: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"kam": # kam:x,y,z: kamera v souřadnicích letounu, dívá se na něj
				app.sim.set_process(false)
				var q := c[1].split_floats(",")
				var g: Transform3D = app.sim.player.global_transform
				var at := g * Vector3(q[0], q[1], q[2])
				app.sim.cam.global_transform = Transform3D(Basis.looking_at(g.origin - at, Vector3.UP), at)
				for i in 5: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"breh": # breh:x,z,kurz[,sklon,pořadí stavu]: chodec stojí na břehu a rozhlíží se
				app.sim.set_process(false)
				var q := c[1].split_floats(",")
				var r: Rybar = app.sim.rybar
				if not r.active: r._do_clunu(app.sim.player.global_position, 0.0)
				r.chodec.postav(Vector3(q[0], 0, q[1]), deg_to_rad(q[2]))
				r.yaw = r.chodec.yaw
				r.sklon = deg_to_rad(q[3]) if q.size() > 3 else -0.05
				r._stav("breh")
				if not r.trava.on: r.trava.zapni(true)
				r.trava.krok(r.chodec.p, true)
				RenderingServer.render_loop_enabled = false
				if r.tabor.visible == false: r.tabor.zapni(true)
				r.hud._msgs.clear()
				for i in 40:
					r.tabor.krok(1.0 / 20.0)
					r.render(1.0 / 20.0)
					app.world.update(app.sim.cam.global_position, 0.0)
					if i % 20 == 19: await get_tree().process_frame
				# stromy kolem se staví na pozadí
				for i in 200:
					OS.delay_msec(20)
					app.world.update(app.sim.cam.global_position, 0.0)
					if i > 10 and app.world.forest._jobs.is_empty(): break
				await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"vchod": # vchod:pořadí jeskyně,odstup[,strana ve stupních]: před vchodem v krajině
				app.sim.set_process(false)
				var q := c[1].split_floats(",")
				var r: Rybar = app.sim.rybar
				if not r.active: r._do_clunu(app.sim.player.global_position, 0.0)
				var j: Dictionary = Jeskyne.mista(app.world.region.id).jeskyne[int(q[0])]
				var u := float(j.kam) + (deg_to_rad(q[2]) if q.size() > 2 else 0.0)
				r.chodec.postav(Vector3(float(j.x) - sin(u) * q[1], 0, float(j.z) + cos(u) * q[1]), u)
				r.yaw = u
				r.sklon = 0.0
				r._stav("breh")
				if not r.trava.on: r.trava.zapni(true)
				r.trava.krok(r.chodec.p, true)
				RenderingServer.render_loop_enabled = false
				if r.tabor.visible == false: r.tabor.zapni(true)
				for i in 120:
					r.tabor.krok(0.05)
					r.jesk.krok(0.05)
					r.render(0.05)
					app.world.update(app.sim.cam.global_position, 0.0)
					if i % 20 == 19: await get_tree().process_frame
				for i in 200:
					OS.delay_msec(20)
					app.world.update(app.sim.cam.global_position, 0.0)
					if i > 10 and app.world.forest._jobs.is_empty(): break
				r.hud._msgs.clear()
				await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"jeskyne": # jeskyne:druh,číslo: vstup dovnitř bez snímku
				app.sim.set_process(false)
				var q := c[1].split(",")
				var r: Rybar = app.sim.rybar
				if not r.active: r._do_clunu(app.sim.player.global_position, 0.0)
				r._stav("breh")
				if r.tabor.visible == false: r.tabor.zapni(true)
				var j: Dictionary = Jeskyne.mista(app.world.region.id).jeskyne[0]
				j.druh = q[0]
				j.jm = {krapnik = "Krápníková jeskyně", stola = "Stará štola", led = "Ledová jeskyně"}[q[0]]
				j.n = int(q[1])
				RenderingServer.render_loop_enabled = false
				if r.jesk.uvnitr: await r.jesk.ven(true)
				r.jesk.vstup(j)
				while not r.jesk.uvnitr or r.jesk.nac:
					r.jesk.krok(0.02)
					await get_tree().process_frame
				for z in r.zver.L: if z.n: z.n.queue_free()
				r.zver.L.clear()
			"uvnitr": # uvnitr:x,z,kurz[,sklon] nebo uvnitr:klíč místa (truhla|klic|tajna|sef),odstup,kurz[,sklon]
				var q := c[1].split(",")
				var r: Rybar = app.sim.rybar
				var v := Vector2.ZERO
				var o := 0
				var u := 0.0
				if r.jesk.hl.body.has(q[0]):
					var b: Vector3 = r.jesk._p(r.jesk.hl.body[q[0]])
					u = deg_to_rad(float(q[2]))
					v = Vector2(b.x - sin(u) * float(q[1]), b.z + cos(u) * float(q[1]))
				else:
					u = deg_to_rad(float(q[2]))
					v = Vector2(Jeskyne.KDE.x + float(q[0]), Jeskyne.KDE.z + float(q[1]))
				r.chodec.postav(Vector3(v.x, 0, v.y), u)
				r.yaw = u
				r.sklon = deg_to_rad(float(q[3])) if q.size() > 3 else -0.05
				RenderingServer.render_loop_enabled = false
				for i in 20:
					r.jesk.krok(0.05)
					r.tabor.krok(0.05)
					r.render(0.05)
					app.world.update(app.sim.cam.global_position, 0.05)
				r.hud._msgs.clear()
				await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"nastroje": # všechno nářadí a zásoby
				Pobyt.st().nastroje = Pobyt.NASTROJE.keys()
				for k: String in Pobyt.VECI: Pobyt.pridej(k, 3)
			"tajem": # tajem:typ,odstup: před prvním tajemstvím daného typu
				var q := c[1].split(",")
				var r: Rybar = app.sim.rybar
				for x: Dictionary in r.taj.L:
					if x.t != q[0]: continue
					var u := 0.0
					for z in 12:
						u = z * TAU / 12.0
						var w: World = app.world
						if r.chodec.teren(x.x - sin(u) * float(q[1]), x.z + cos(u) * float(q[1])) < r.chodec.teren(x.x, x.z) + 0.3 and r.chodec.hloubka(x.x - sin(u) * float(q[1]), x.z + cos(u) * float(q[1])) < 0.2: break
					r.chodec.postav(Vector3(x.x - sin(u) * float(q[1]), 0, x.z + cos(u) * float(q[1])), u)
					r.yaw = u
					r.sklon = -0.18
					break
				r.trava.krok(r.chodec.p, true)
				RenderingServer.render_loop_enabled = false
				for i in 60:
					r.taj.krok(0.1)
					r.tabor.krok(0.05)
					r.render(0.05)
					app.world.update(app.sim.cam.global_position, 0.0)
					if i % 20 == 19: await get_tree().process_frame
				for i in 200:
					OS.delay_msec(20)
					app.world.update(app.sim.cam.global_position, 0.0)
					if i > 10 and app.world.forest._jobs.is_empty(): break
				r.hud._msgs.clear()
				await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"ruka": # ruka:nuz|sekera|luk|pochoden[,natažení luku nebo postup máchnutí]
				var q := c[1].split(",")
				var r: Rybar = app.sim.rybar
				for k: String in ["nuz", "sekera", "luk"]: if not Pobyt.nastroj(k): Pobyt.st().nastroje.append(k)
				Pobyt.pridej("sip", 9)
				Pobyt.pridej("pochoden", 1)
				r.tabor._vyber(q[0])
				if q.size() > 1:
					if q[0] == "luk": r.tabor.tetiva = float(q[1])
					else: r.tabor._mach = float(q[1])
				for i in 3:
					r.render(0.05)
					await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"stavba": # stavba:ohen|pristresek|srub,vzdálenost,natočení[,část srubu]: postaví se před chodcem
				var q := c[1].split(",")
				var r: Rybar = app.sim.rybar
				var f := Vector2(sin(r.yaw), -cos(r.yaw)) * float(q[1])
				var d := {t = q[0], x = r.chodec.p.x + f.x, z = r.chodec.p.z + f.y, yaw = deg_to_rad(float(q[2])), hori = 150.0, pec = [{id = "ryba", t = 1.0}, {id = "maso", t = 20.0}], cast = int(q[3]) if q.size() > 3 else 6}
				d.y = r.chodec.teren(d.x, d.z)
				Pobyt.stavby(r.tabor.reg).append(d)
				r.tabor._pridej_stavbu(d)
				RenderingServer.render_loop_enabled = false
				for i in 40:
					r.tabor.krok(1.0 / 20.0)
					r.render(1.0 / 20.0)
					if i % 20 == 19: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"zver": # zver:druh,vzdálenost,strana ve stupních,stav[,natočení][;…]: zvíře před chodcem, bez snímku
				var q := c[1].split(",")
				var r: Rybar = app.sim.rybar
				var u := r.yaw + deg_to_rad(float(q[2]))
				var z := r.zver.pridej(q[0], Vector2(r.chodec.p.x + sin(u) * float(q[1]), r.chodec.p.z - cos(u) * float(q[1])), q[3])
				z.yaw = PI - r.yaw + deg_to_rad(float(q[4]) if q.size() > 4 else 70.0)
				z.krk = 1.0 if q[3] == "pase" else 0.0
				z.vzpor = 1.0 if q[3] == "varuje" else 0.0
				z.v = r.zver.DB[q[0]].v[2] if q[3] in ["utek", "utok"] else 0.0
				for i in 20: r.zver.obraz(0.03)
			"kacej": # kacej:postup v s[,další…]: strom před chodcem padá, snímek po každém čase
				var r: Rybar = app.sim.rybar
				var f := Vector2(sin(r.yaw), -cos(r.yaw))
				var k := []
				for d in range(20, 90):
					for u: float in [0.0, 0.1, -0.1, 0.2, -0.2, 0.3, -0.3]:
						var g := f.rotated(u)
						if k.is_empty(): k = r.chodec.kmen(r.chodec.p.x + g.x * d * 0.2, r.chodec.p.z + g.y * d * 0.2, 0.5)
				if k.is_empty(): print("žádný strom vpředu")
				else: r.tabor._skacej(k, f)
				var t := 0.0
				for q in c[1].split_floats(","):
					while t < q:
						r.tabor._krok_padu(1.0 / 60.0)
						t += 1.0 / 60.0
					r.trava.krok(r.chodec.p)
					r.render(0.05)
					app.world.update(app.sim.cam.global_position, 0.0)
					await get_tree().process_frame
					await _shot(a, n)
					n += 1
			"stranka": # stranka:název[,stisky dolů]: stránka otevřená za hry
				for q: Array in [["klacek", 7], ["kamen", 5], ["vlakno", 9], ["poleno", 3], ["maso", 2], ["bobule", 6]]: if Pobyt.VECI.has(q[0]): Pobyt.pridej(q[0], q[1])
				app.open_page(c[1])
				for i in 20: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"foto": # snímek bez další změny
				await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"oci": # oci:x,z,kurz[,sklon,výška očí,fov]: pohled stojícího člověka
				app.sim.set_process(false)
				var q := c[1].split_floats(",")
				var at := Vector3(q[0], app.world.region.surface(q[0], q[1]) + (q[4] if q.size() > 4 else 1.7), q[1])
				app.sim.cam.near = 0.05
				app.sim.cam.fov = q[5] if q.size() > 5 else 62.0
				app.sim.cam.global_transform = Transform3D(Basis(Vector3.UP, -deg_to_rad(q[2])) * Basis(Vector3.RIGHT, deg_to_rad(q[3]) if q.size() > 3 else 0.0), at)
				for i in 8: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"stroj": # stroj:druh,x,y,z[,stav]: jiné letadlo ve volném letu a kamera v jeho souřadnicích
				app.sim.set_process(false)
				var q := c[1].split(",")
				var pr: Provoz = app.sim.provoz
				var h: Aircraft = app.sim.player
				var x: Provoz.Stroj = pr.stroje.filter(func(k: Provoz.Stroj) -> bool: return k.role == q[0])[0]
				if x.role != "okruh":
					pr._vypust(x, h, x.role == "host")
					if x.stav == "ceka": x.stav = "odlet"
					x.position = h.global_transform * Vector3(24, 3, 5 if x.role == "host" else -60)
					x.kurz = atan2(h.vel.x, -h.vel.z)
					x.vel = h.vel
					x.v = h.speed
				for i in 1500:
					pr.step(1.0 / 60.0) if x.role == "okruh" else app.sim.advance(1.0 / 60.0)
					if i > 90 and (q.size() < 5 or x.stav == q[4]): break
				x.visible = true
				print(x.role, " ", x.stav, " ", x.position, " hráč ", h.global_position)
				var at := x.global_transform * Vector3(float(q[1]), float(q[2]), float(q[3]))
				app.sim.cam.global_transform = Transform3D(Basis.looking_at(x.global_position - at, Vector3.UP), at)
				for i in 5: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"voda": # voda:pořadí vodní plochy[,rychlost,x,z]: letoun na hladině, volitelně na skluzu
				app.sim.set_process(false)
				var q := c[1].split_floats(",")
				var h: Aircraft = app.sim.player
				var g := h.gear as Plovaky
				var l: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://rybareni/dno/vody.json"))[app.world.region.id][int(q[0])]
				var at := Vector3(q[2], 0, q[3]) if q.size() > 3 else Vector3(l.spot[0], 0, l.spot[1])
				g.polozit(at, Vector3(0.5, 0, -1))
				if q.size() > 1 and q[1] > 0.0:
					h.vel = h.fwd() * q[1]
					g.plane = 1.0
					g.kotva = false
					h.throttle = 0.45
				app.sim.seats[0].snap_cam()
				for i in 40: app.sim.advance(1.0 / 60.0)
				for i in 6:
					app.sim.advance(1.0 / 60.0)
					app.sim.render(1.0 / 60.0)
					await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"clun": # clun[:prut:nastraha:technika[:vlasec:navijak]]: přestup do člunu vedle letounu a volba výbavy
				app.sim.set_process(false)
				var r: Rybar = app.sim.rybar
				var h: Aircraft = app.sim.player
				if c.size() > 3:
					var y := Vybava.st()
					y.prut = c[1]
					y.nastraha = c[2]
					y.technika = c[3]
					if c.size() > 4: y.vlasec = c[4]
					if c.size() > 5: y.navijak = c[5]
				var b := RybarBot.new()
				b.setup(app.sim.seats[0])
				app.sim.seats[0].bot = b
				if not r.active: r._do_clunu(h.global_transform * Vector3(-3.0, 0, -0.4), atan2(h.fwd().x, -h.fwd().z))
				r.udice.obnov()
				for i in 30:
					app.sim.advance(1.0 / 60.0)
					app.sim.render(1.0 / 60.0)
			"rybar": # rybar:stav[:sekund navíc[:plán]]: zkušební rybář chytá, dokud nenastane stav, a pak ještě chvíli
				var r: Rybar = app.sim.rybar
				var b := app.sim.seats[0].bot as RybarBot
				if c.size() > 3: b.plan = c[3]
				var t := 0.0
				var ex := float(c[2]) if c.size() > 2 else 0.0
				while t < 900.0 and r.stav != c[1]:
					app.sim.advance(1.0 / 60.0)
					r.render(1.0 / 60.0)
					t += 1.0 / 60.0
				while ex > 0.0 and r.stav == c[1]:
					app.sim.advance(1.0 / 60.0)
					r.render(1.0 / 60.0)
					ex -= 1.0 / 60.0
				for i in 5:
					app.sim.advance(1.0 / 120.0)
					app.sim.render(1.0 / 120.0)
					await get_tree().process_frame
				print("rybář ", r.stav, " po ", t, " ", r.ryba)
				await _shot(a, n)
				n += 1
			"film": # film:druh:kg:časy oddělené +:ven|clun: průběh úlovku v rukou, záporný čas = po puštění
				var r: Rybar = app.sim.rybar
				r.ryba = {druh = c[1], kg = float(c[2]), legenda = "", h = 6.0}
				r.boj = Rybolov.Boj.new()
				r.p = r.clun.global_position
				r._rm = r._ryby.get(c[1])
				if r._rm == null: r._rm = r._model_ryby(c[1])
				r._chycena()
				var t := 0.0
				var od := 0.0
				for cs: String in c[3].split("+"):
					var cil := absf(float(cs))
					if cs.begins_with("-") and od == 0.0:
						od = t
						r._pustit(c[4] == "ven")
					while t - od < cil:
						t += 1.0 / 60.0
						r._t += 1.0 / 60.0
						if od > 0.0:
							r._od_t += 1.0 / 60.0
						r.render(1.0 / 60.0)
					for i in 2: await get_tree().process_frame
					await _shot(a, n)
					n += 1
				r._odlozeno()
			"chyt": # chyt:druh:kg: rovnou karta úlovku
				var r: Rybar = app.sim.rybar
				r.ryba = {druh = c[1], kg = float(c[2]), legenda = "", h = 6.0}
				r.boj = Rybolov.Boj.new()
				r.p = r.clun.global_position
				r._rm = r._ryby.get(c[1])
				if r._rm == null: r._rm = r._model_ryby(c[1])
				r._chycena()
				for i in 90:
					app.sim.advance(1.0 / 60.0) if i > 80 else null
					r.render(1.0 / 60.0)
				for i in 3: await get_tree().process_frame
				await _shot(a, n)
				n += 1
				r._pustit(true)
			"nebe": # nebe:sklon: pohled za kondenzační stopou
				app.sim.set_process(false)
				var pr: Provoz = app.sim.provoz
				var k: Node3D = pr._stopy[0].n
				k.global_transform = Transform3D(Basis.looking_at(Vector3(0.8, 0, -0.6)), app.sim.player.global_position + Vector3(1500, 0, -7000) + Vector3(0, 9000, 0))
				app.sim.cam.look_at(k.global_position + Vector3(-1500, -2500, 0))
				for i in 5: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"ptaci": # ptaci:odstup,výška,sekund po vzletu: sedící hejno před letadlem
				app.sim.set_process(false)
				var q := c[1].split_floats(",")
				var bi: Birds = app.world.birds
				var h: Aircraft = app.sim.player
				bi.clear()
				var ok := false
				var od := h.global_position
				for i in 400:
					var at := od + Vector3(sin(i * 0.7), 0, cos(i * 0.7)) * i * 14.0
					at.y = app.world.region.obstacle(at.x, at.z) + 80.0
					bi._vel = Vector3(sin(i * 1.3), 0, cos(i * 1.3)) * 80.0
					if bi._usad(at):
						ok = true
						break
				if not ok: print("žádné místo pro hejno")
				else:
					var f: Dictionary = bi.flocks[-1]
					var smer := bi._vel.normalized()
					if q[2] > 0.0:
						for i in int(q[2] * 60.0): bi._flock(f, f.c - smer * 60.0 + Vector3(0, 30, 0), 1.0 / 60.0)
					print("hejno ", f.d.span, " voda ", f.voda, " ", f.c, " ", f.stav)
					var cil: Vector3 = f.birds[0].p
					app.sim.cam.global_position = cil - smer * q[0] + Vector3(0, q[1], 0)
					app.sim.cam.look_at(cil)
				for i in 5: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"near":
				# letoun za prvním velkým cílem nebo protivníkem, vzdálenost v metrech
				var g: Node3D = app.sim.enemies[0]
				for x: Node3D in app.sim.enemies: if x is Capital: g = x
				var d := float(c[1])
				var p := g.global_position + g.global_transform.basis * Vector3(d * 0.75, d * 0.12, d * 0.65)
				var bs := Basis.looking_at(g.global_position - p, Vector3.UP)
				app.sim.player.global_transform = Transform3D(bs, p)
				app.sim._cam_rot = bs.get_rotation_quaternion()
				app.sim.set_process(true)
				for i in 3: await get_tree().process_frame
				app.sim.set_process(false)
				for i in 8: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"boom":
				# výbuch před letounem: vzdálenost, velikost, počet snímků do pořízení
				var pl: Node3D = app.sim.player
				app.sim.fx.explosion(pl.global_position - pl.global_transform.basis.z * float(c[1]) + Vector3(18, 6, 0), float(c[2]), false)
				for i in int(c[3]): await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"bitva": # obrazovka po bitvě: režim, vítěz
				app.cur = Missions.battle({mode = c[1], size = 2}, "hallstatt", "polojasno", 30.0, 235.0, false, [])
				var fr_ := PackedStringArray(["Plassen: úsek obsazen", "Protivník chystá útok na úsek Gosau"])
				app.cur.result = {win = true, battle = {mode = c[1], winner = int(c[2]), coop = false, pts = [10.0, 7.0], wave = 6, rows = [{name = "Hráč 1", team = 0, kills = 6, lost = 3, acc = 31.0, score = 4350, time = 143.2, miss = 1, rings = 27}, {name = "Hráč 2", team = 1, kills = 5, lost = 4, acc = 27.0, score = 3600, time = 151.7, miss = 0, rings = 28}]}}
				if c.size() > 3: app.cur.result.front = Array(fr_)
				app.stack.assign(["result"])
				RenderingServer.render_loop_enabled = false
				app._show()
				for i in 14: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true
				for i in 5: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"taz": # taz:oblast,odehraných bitev[,hráčů]: stav tažení a snímky mapy
				var q := c[1].split(",")
				var d := Tazeni.fresh(q[0], 1, int(q[2]) if q.size() > 2 else 1, 77)
				for i in int(q[1]):
					var x := Tazeni.reach(d, 0)
					Tazeni.apply(d, x[i % x.size()], i % 4 != 2, 5, 1)
				if i_(q, 3) == 1: d.over = 1
				d.seen = true
				Game.save.tazeni = d
			"hraci": # výběr ovladačů s dvěma přihlášenými hráči
				var lb: Lobby = app.screen.get_meta("lobby")
				lb.join(0)
				lb.join(-2)
				lb.act(0, "ok")
				lb._go = 1e9
				for i in 5: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"dva": # start pro dva hráče z výběru ovladačů
				var lb: Lobby = app.screen.get_meta("lobby")
				lb.join(0)
				lb.join(-2)
				for q: Dictionary in lb.slots: q.ready = true
				lb._go = 0.1
				while app.sim == null or app.loading != null: await get_tree().process_frame
				print("start pro dva: místa ", app.sim.seats.size(), " týmy ", app.sim.seats.map(func(q: Seat) -> int: return q.player.team), " ", app.cur.name, " úsek ", app.cur.get("front", app.cur.get("taz", "?")))
			"vysledek":
				# obrazovka s výsledkem bez letu: mise, výhra
				var w_ := c[2] == "win"
				app.cur = Missions.prep(Missions.by_id(c[1]))
				app.cur.result = {win = w_, score = 14250, time = 143.27, kills = 12, tricks = 1850, shots = 840, hits = 231, rings = 22, rings_total = 24, place = 1, medal = 3 if w_ else 0, credits = 3310, record = w_, reason = "Letoun zničen nárazem", wave = 7}
				app.stack.assign(["result"])
				app._show()
				for i in 8: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"verze":
				# popisek aktualizace v nabídce: číslo verze, stav (viz Updater.S), stažený podíl
				app.updater.version = int(c[1])
				app.updater.new_version = int(c[1]) + 1
				app.updater.state = int(c[2])
				app.updater.total = 100
				app.updater.done = int(c[3])
				for i in 4: await get_tree().process_frame
			"vzlet":
				# obrazovka před vzletem s volbami, bez načítání mise
				app._loading(Missions.by_id(c[1]))
				app._bar_l.text = "Připraveno"
				app._bar.size.x = 720.0
				app.loading.find_child("Vzlet", true, false).fly_btn.disabled = false
				for i in 14: await get_tree().process_frame
				await _shot(a, n)
				app.loading.queue_free()
				app.loading = null
				n += 1
			"obr":
				RenderingServer.render_loop_enabled = false
				app.stack.assign([c[1]])
				app._show()
				for i in 14: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true
				for i in 5: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"kroky": # kroky:ui_up,9: víc stisků bez kreslení, pak snímek
				RenderingServer.render_loop_enabled = false
				for k in int(c[1].get_slice(",", 1)):
					for v in [true, false]:
						var e := InputEventAction.new()
						e.action = c[1].get_slice(",", 0)
						e.pressed = v
						Input.parse_input_event(e)
						for i in 3: await get_tree().process_frame
				for i in 14: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true
				for i in 5: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"skoda":
				# poškození za letu: zásahy vlastního letounu, sestřel před ním; počet zásahů, čas po sestřelu, odstup
				while app.sim == null or app.loading != null: await get_tree().process_frame
				RenderingServer.render_loop_enabled = false
				while app.sim.state == "intro": await get_tree().process_frame
				var sm: Sim = app.sim
				sm.set_process(false)
				var pl: Aircraft = sm.player
				for i in int(c[1]): pl.hit(pl.max_hp * 0.075, pl.global_transform * Vector3(randf_range(-5, 5), 0.3, randf_range(-3, 4)), null)
				var fo := sm.spawn_plane("fighter", pl.global_transform * Vector3(7, 4, -float(c[3])), pl.global_transform.basis * Vector3(0.45, 0.0, -1), 1, 0.4, pl)
				for i in 6: fo.hit(9.0, fo.global_transform * Vector3(randf_range(-4, 4), 0.3, 0), pl)
				for i in 30: sm.advance(1.0 / 60.0)
				if fo.skody.lost.is_empty(): fo.skody.lose("L")
				fo.kill(fo.global_position)
				RenderingServer.render_loop_enabled = true
				var st_ := int(float(c[2]) * 15.0)
				for i in st_ + 2:
					if i < st_: for k in 2: sm.advance(1.0 / 30.0)
					sm.render(1.0 / 15.0)
					await get_tree().process_frame
				if c.size() > 4:
					# kamera u sestřeleného letounu
					sm.render(0.01)
					sm.cam.global_position = fo.global_position + Vector3(-9, 5, 13).rotated(Vector3.UP, fo.global_rotation.y)
					sm.cam.look_at(fo.global_position, Vector3.UP)
					sm.hud.hidden_ = true
				await _shot(a, n)
				n += 1
			"vrak":
				# trosky na zemi: výška kamery nad vrakem, vzdálenost, počet snímků
				while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
				var sm: Sim = app.sim
				sm.set_process(false)
				var pl: Aircraft = sm.player
				var q := pl.global_position + pl.fwd() * Vector3(1, 0, 1) * 600.0
				for i in 60:
					if sm.world.region.normal(q.x, q.z).y > 0.9 and not sm.world.region.is_water(q.x, q.z) and sm.world.region.mask(q.x, q.z).r < 0.2: break
					q += Vector3(randf_range(-160, 160), 0, randf_range(-160, 160))
				q.y = sm.world.region.surface(q.x, q.z)
				var fo := sm.spawn_plane("fighter", q + Vector3(0, 40, 0), Vector3(1, -0.6, 0.2), 1, 0.4, pl)
				fo.vel = Vector3(60, -30, 10)
				fo.kill(fo.global_position)
				var cp := q + Vector3(-float(c[2]) + 40.0, float(c[1]), float(c[2]) * 0.3)
				for i in int(c[3]):
					RenderingServer.render_loop_enabled = i > int(c[3]) - 12
					if i > 5 and i < int(c[3]) - 12: for k in 4: sm.advance(1.0 / 20.0)
					sm.advance(1.0 / 20.0)
					pl.global_position = cp + Vector3(0, 300, 0)
					pl.god = true
					sm.cam.global_position = cp
					sm.cam.look_at(q + Vector3(45, 6, 5), Vector3.UP)
					sm.world.update(cp, 1.0 / 20.0)
					await get_tree().process_frame
				print("vrak ", fo.gone if is_instance_valid(fo) else true, " dekály ", sm.fx.find_children("*", "Decal", true, false).size())
				await _shot(a, n)
				n += 1
			"snap":
				await _shot(a, n)
				n += 1
			"nizko":
				# rychlý let zadanou výšku nad zemí ve směru letu: výška, počet kroků
				while app.sim == null or app.loading != null: await get_tree().process_frame
				RenderingServer.render_loop_enabled = false
				while app.sim.state == "intro": await get_tree().process_frame
				var a_: Aircraft = app.sim.player
				var hd: Vector3 = a_.fwd()
				hd.y = 0.0
				hd = hd.normalized()
				if c.size() > 4:
					a_.global_position = Vector3(float(c[3]), 0, float(c[4]))
					hd = Vector3(sin(deg_to_rad(float(c[5]))), 0, -cos(deg_to_rad(float(c[5]))))
				app.sim.set_process(false)
				var hh := -1e9
				for i in int(c[2]):
					var q: Vector3 = a_.global_position + hd * float(a_.stats.vmax) / 60.0
					var g_ := maxf(app.sim.world.region.surface(q.x, q.z), app.sim.world.region.surface(q.x + hd.x * 60.0, q.z + hd.z * 60.0)) + float(c[1])
					hh = g_ if hh < -1e8 else lerpf(hh, g_, 0.08)
					q.y = hh
					var bq := Basis.looking_at(hd, Vector3.UP)
					a_.global_transform = Transform3D(bq, q)
					a_.vel = hd * float(a_.stats.vmax)
					app.sim.seats[0]._cam_rot = bq.get_rotation_quaternion()
					app.sim.seats[0]._near_ground(1.0 / 60.0)
					app.sim.seats[0]._camera(1.0 / 60.0)
					app.sim.world.update(app.sim.cam.global_position, 1.0 / 60.0)
					if i > int(c[2]) - 11: RenderingServer.render_loop_enabled = true
					if i > int(c[2]) - 11: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"pris":
				# přistání s botem: vzdálenosti k bodu dotyku, 0 = zastavení; záporná = pohled zboku ve stejné vzdálenosti
				while app.sim == null or app.loading != null: await get_tree().process_frame
				RenderingServer.render_loop_enabled = false
				while app.sim.state == "intro": await get_tree().process_frame
				app.sim.set_process(false)
				var al: Aircraft = app.sim.player
				for dd in c[1].split(","):
					var dist := absf(float(dd))
					for i in 60 * 400:
						app.sim.advance(1.0 / 60.0)
						if app.sim.state != "play": break
						var fl: Field = app.sim.mission._land_field()
						if fl == null: continue
						var ah := fl.aim() - fl.local(al.global_position).x
						if dist > 0.0 and ah < dist and ah > dist - 120.0 and app.sim.seats[0].bot._leg == 1: break
						if dist == 0.0 and al.gear.field and al.speed < 14.0: break
					for i in 90: app.sim.seats[0]._camera(1.0 / 30.0)
					app.sim.set_process(true)
					RenderingServer.render_loop_enabled = true
					for i in 10: await get_tree().process_frame
					app.sim.set_process(false)
					if dd.begins_with("-"):
						var side := al.global_position + al.global_transform.basis.x * 9.0 - al.global_transform.basis.z * 7.0 + Vector3(0, 0.6, 0)
						app.sim.cam.global_transform = Transform3D(Basis.looking_at(al.global_position - side, Vector3.UP), side)
						app.sim.world.update(side, 1.0 / 60.0)
						for i in 4: await get_tree().process_frame
					await _shot(a, n)
					n += 1
					RenderingServer.render_loop_enabled = false
			"faze":
				# přeskočí na další fázi mise
				for e: Node3D in app.sim.enemies.duplicate(): e.queue_free()
				app.sim.enemies.clear()
				app.sim.mission._next()
				for i in 6: await get_tree().process_frame
			"blesk":
				# vzdálenost, počet snímků po úderu
				app.sim.world.precip.strike(app.sim.cam.global_position, float(c[1]))
				for i in int(c[2]): await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"photo":
				app.open_photo()
				for i in int(c[1]) if c.size() > 1 else 6: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"end":
				app.sim.finish(c[1] == "win", {reason = "Zkouška"})
				RenderingServer.render_loop_enabled = false
				for i in 90: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true
				for i in 4: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"menu":
				app.open_menu()
				for i in 20: await get_tree().process_frame
			"fokus":
				var fo := get_viewport().gui_get_focus_owner()
				print("fokus ", app.stack, " ", (fo.tooltip_text if fo is Button and (fo as Button).text == "" else fo.get("text")) if fo else "nic", " ", fo.name if fo else "", " ", fo.global_position if fo else "")
			"zaznam": # zaznam:odkud,sekunda: přehrávání záznamu letu
				var q := c[1].split(",")
				app.open_replay(q[0])
				await get_tree().process_frame
				RenderingServer.render_loop_enabled = false
				if q.size() > 2: app.replay.seek(app.replay.rec.kills[int(q[2])].t - 2.0)
				else: app.replay.seek(app.replay.t0 + float(q[1]))
				for i in 60 if q.size() > 2 else 8: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true
				for i in 6: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"sestrel": # celá mise bez kreslení, pak zpomalený poslední sestřel tak, jak ho ukáže hra
				while app.sim == null or app.loading != null:
					await get_tree().process_frame
				RenderingServer.render_loop_enabled = false
				app.sim.set_process(false)
				# první skutečný sestřel ukončí misi vítězstvím; celá by bez grafické karty trvala dlouho
				while app.sim.state != "end":
					for i in 60:
						app.sim.advance(1.0 / 60.0)
						if app.sim.rec.kills.is_empty(): continue
						for k in 24: app.sim.advance(1.0 / 60.0)
						if app.sim.state != "end": app.sim.finish(true)
						break
					await get_tree().process_frame
					print("odehráno ", app.sim.time, " s, ", Time.get_ticks_msec())
				app.sim.set_process(true)
				print("konec mise ", Time.get_ticks_msec())
				for i in 120: if app.replay == null: await get_tree().process_frame
				print("přehrávání ", Time.get_ticks_msec())
				if app.replay == null:
					print("CHYBA: záběr se nespustil, výhra ", app.cur.get("result", {}).get("win", "?"))
					continue
				var rp: Replay = app.replay
				var kt: float = rp.rec.kills[-1].t
				var real := 0.0
				for x: float in [-1.6, -0.35, 0.06, 0.35, 0.8, 1.6]:
					while is_instance_valid(rp) and rp.t - kt < x:
						if rp.t - kt > x - 0.25 or rp.t > kt - 0.25: RenderingServer.render_loop_enabled = true
						if rp.t > kt - 0.5 and rp.t < kt + 1.0: real += get_process_delta_time()
						await get_tree().process_frame
					if not is_instance_valid(rp): break
					print("sestřel %+.2f s, rychlost %.2f, částice %.2f, kamera od cíle %.0f m" % [rp.t - kt, rp.speed, app.sim.fx.rate, rp.cam.global_position.distance_to(rp.rec.pos(rp.rec.kills[-1].who, rp.t))])
					await _shot(a, n)
					n += 1
				print("1,5 s záznamu trvalo ", real, " s")
				while app.replay != null: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true
				print("po záběru: částice ", app.sim.fx.rate, " stav ", app.sim.state)
				for i in 12: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"pause":
				app.pause()
				for i in 4: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			_: # hangar:p7 otevře hangár rovnou s letounem
				if c[0] == "hangar" and c.size() > 1: Game.save.plane = c[1]
				if c[0] != "main": app.go(c[0])
				for i in 7: await get_tree().process_frame
				await _shot(a, n)
				n += 1
	get_tree().quit()

func _shot(a: Dictionary, n: int) -> void:
	if DisplayServer.get_name() == "headless":
		print("krok ", n)
		return
	if not RenderingServer.render_loop_enabled:
		RenderingServer.render_loop_enabled = true
		for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("kresleno ", Time.get_ticks_msec())
	get_viewport().get_texture().get_image().save_png("%s/%s%d.png" % [a.get("out", "/tmp"), a.get("pre", "u"), n])
	print("snímek ", n)

func i_(q: PackedStringArray, k: int) -> int: return int(q[k]) if q.size() > k else 0
