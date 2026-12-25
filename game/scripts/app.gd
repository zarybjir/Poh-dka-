extends Node
## Hlavní uzel: menu, načítání, let, výsledky.

var world: World
var sim: Sim
var hangar: Hangar
var ui: CanvasLayer
var root: Control
var stack: Array[String] = []
var screen: Control
var cur := {}
var loading: Control
var _bar: ColorRect
var _bar_l: Label
var _aq_t := 0.0
var _aq_bad := 0.0
var photo: Photo
var updater: Updater
var fade: ColorRect
var busy := false # probíhá přechod mezi obrazovkami
var _wall := 0.0
var _unfocused := false
var _keep: Array[Resource] = []
var _aq_good := 0.0
var _aq_down := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui = CanvasLayer.new()
	ui.layer = 20
	add_child(ui)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	var fl := CanvasLayer.new()
	fl.layer = 60
	add_child(fl)
	fade = ColorRect.new()
	fade.color = Color(0.02, 0.03, 0.04, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(fade)
	updater = Updater.new()
	add_child(updater)
	get_viewport().get_window().focus_exited.connect(func() -> void:
		_unfocused = true
		if sim and sim.state == "play" and not Game.args.has("bot"): pause())
	get_viewport().get_window().focus_entered.connect(func() -> void: _unfocused = false)
	Input.joy_connection_changed.connect(func(_d: int, on: bool) -> void:
		if not on and Game.using_pad and sim and sim.state == "play": pause())
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if Game.args.has("mission"):
		start(Missions.by_id(Game.args.mission))
		return
	await open_menu()
	if Game.args.has("screen"): go(Game.args.screen)

func _fade(to: float, t := 0.35) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", to, t)
	await tw.finished

func open_menu() -> void:
	_clear_flight()
	get_tree().paused = false
	Sfx.ambience("hangar_room")
	Sfx.music("menu")
	hangar = Hangar.new()
	add_child(hangar)
	hangar.setup()
	stack = ["main"]
	_show()
	for i in 3: await get_tree().process_frame
	_fade(0.0, 0.6)
	updater.confirm()

func _clear_flight() -> void:
	if sim:
		sim.cleanup()
		sim.queue_free()
		sim = null
	if world:
		world.queue_free()
		world = null
	if hangar:
		hangar.queue_free()
		hangar = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: Game.store()

func go(s: String) -> void:
	if busy: return
	stack.append(s)
	_show()

func back() -> void:
	if stack.size() <= 1 or busy: return
	Sfx.play("ui_back")
	stack.pop_back()
	_show()

func _show() -> void:
	if screen: screen.queue_free()
	screen = null
	if stack.is_empty(): return
	var s := stack[-1]
	updater.flying = world != null
	if s == "main":
		if Game.opt.update: updater.check()
		else: updater.cancel()
	screen = Menu.build(s, self)
	root.add_child(screen)
	if hangar: hangar.focus(s)

func _unhandled_input(e: InputEvent) -> void:
	if photo: return
	if sim and sim.state in ["play", "pause"]:
		if e.is_action_pressed("pause"):
			if sim.state == "play": pause()
			elif stack.size() <= 1: resume()
			else: back()
			get_viewport().set_input_as_handled()
			return
		if e.is_action_pressed("photo") and sim.state == "play":
			open_photo()
			get_viewport().set_input_as_handled()
			return
		if e.is_action_pressed("back") and sim.state == "pause":
			if stack.size() <= 1: resume()
			else: back()
			get_viewport().set_input_as_handled()
			return
	elif e.is_action_pressed("back") and stack.size() > 1 and stack[-1] != "result":
		back()
		get_viewport().set_input_as_handled()

func pause() -> void:
	if sim == null or sim.state != "play": return
	sim.state = "pause"
	get_tree().paused = true
	sim.hud.visible = false
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Efekty"), true)
	Sfx.voice.stream_paused = true
	stack = ["pause"]
	_show()

func resume() -> void:
	if busy: return
	Game.resumed = Engine.get_process_frames()
	stack = []
	_show()
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Efekty"), false)
	Sfx.voice.stream_paused = false
	get_tree().paused = false
	sim.hud.visible = true
	sim.state = "play"

func open_photo() -> void:
	stack = []
	_show()
	sim.state = "photo"
	get_tree().paused = true
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Efekty"), true)
	if sim.gauges: sim.gauges.cockpit(false) # fotografie zvenku, pilot musí být celý
	photo = Photo.new()
	add_child(photo)
	photo.setup(sim)
	photo.closed.connect(func() -> void:
		photo.queue_free()
		photo = null
		resume())

func quit_flight() -> void:
	if busy: return
	busy = true
	if sim and cur.get("mode", "") == "endless" and sim.state != "end":
		# předčasně ukončené vlny: rekord i odměna zůstávají
		var id := str(cur.get("id", ""))
		Game.save.best[id] = maxf(Game.save.best.get(id, 0.0), sim.score)
		Game.save.credits += int(sim.score * 0.12)
	Game.store()
	Sfx.voice.stream_paused = false
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Efekty"), false)
	await _fade(1.0)
	await open_menu()
	busy = false

func restart() -> void:
	start(cur)

## Spustí misi nebo jiný režim
func start(m: Dictionary) -> void:
	if busy: return
	busy = true
	cur = m
	get_tree().paused = false
	Sfx.voice.stream_paused = false
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Efekty"), false)
	await _fade(1.0)
	stack = []
	_show()
	_clear_flight()
	Sfx.stop_flight()
	Sfx.ambience("")
	Sfx.music(m.get("music", "flight_alps"))
	_loading(m)
	_fade(0.0, 0.3)
	await get_tree().process_frame
	await get_tree().process_frame
	if m.has("brief"): Sfx.say("brief_" + str(m.brief), true)
	var cfg: Dictionary = m.duplicate(true)
	cfg.quality = Game.opt.quality
	cfg.plane = Game.save.plane if not Game.args.has("plane") else Game.args.plane
	cfg.upgrades = Game.upgrades(cfg.plane)
	world = World.new()
	updater.flying = true
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	var t0 := Time.get_ticks_msec()
	await world.build(cfg, _progress)
	await _progress(0.88, "Načítání zvuků")
	var ps := Planes.stats(cfg.plane, cfg.upgrades)
	await Sfx.finish_loading(ps.get("jet", false), str(ps.get("id", "")))
	await _progress(0.90, "Příprava letounu")
	# modely protivníků předem, aby se hra při jejich příletu nezastavila
	if _keep.is_empty():
		for f: String in _enemy_files({}):
			_keep.append(load(f))
			await get_tree().process_frame
	sim = Sim.new()
	sim.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sim)
	sim.setup(world, cfg)
	sim.over.connect(_over)
	if cfg.get("time_attack", false):
		sim.ghost = Ghost.new()
		sim.add_child(sim.ghost)
		sim.ghost.setup(sim, str(m.id))
	sim.set_process(false)
	await _progress(0.97, "Příprava efektů")
	await _warmup()
	print("načteno za ", Time.get_ticks_msec() - t0, " ms")
	# briefing zůstane viditelný aspoň chvíli
	var minimum := 1500 if Game.args.has("mission") else 4200
	var tip := loading.find_child("Pokracovat", true, false) as Label
	if tip: tip.text = "[%s]  Vzlet" % Game.glyph("accept")
	_bar_l.text = "Připraveno"
	_bar.size.x = 720.0
	while not Game.args.has("mission") and not Input.is_action_just_pressed("accept") and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > minimum + 14000: break
	await _fade(1.0, 0.25)
	loading.queue_free()
	loading = null
	sim.set_process(true)
	sim.state = "intro"
	Game.apply_viewport()
	_aq_t = 0.0; _aq_bad = 1.0; _aq_good = 0.0; _aq_down = false
	busy = false
	Sfx.ambience({"glockner": "winter_wind", "geiranger": "fjord", "zion": "fjord"}.get(cfg.region, "alpine_valley"))
	_fade(0.0, 0.5)
	if Game.args.has("mission"): sim.intro_t = 3.0
	while sim and sim.intro_t < 3.3: await get_tree().process_frame
	if sim:
		sim.mission.begin()
		if _unfocused and not Game.args.has("bot"): pause()

## Modely, které se objeví za letu; s misí jen ty, které v ní jsou
func _enemy_files(m: Dictionary) -> Array[String]:
	var all := {e1 = "", e2 = "", e3 = "", drone = "", bomber = "", airship = "", flak = "", sam = "", target_balloon = "balloon", radar_station = "radar"}
	var txt := JSON.stringify(m)
	var out: Array[String] = []
	for n: String in all:
		var k: String = all[n]
		if not m.is_empty() and k != "" and not txt.contains('"%s"' % k): continue
		if not m.is_empty() and k == "" and not (txt.contains('"waves"') or txt.contains('"spawn"') or txt.contains('"endless"') or txt.contains('"boss"') or txt.contains('"escort"') or txt.contains('"tutorial"')): continue
		var f := "res://models/%s/%s.glb" % ["enemies" if k == "" else "env", n]
		if ResourceLoader.exists(f): out.append(f)
	return out

func _warmup() -> void:
	# předem vykreslí efekty, aby se shadery nepřekládaly během boje
	var p := sim.player.global_position + sim.player.fwd() * 60.0
	sim.cam.global_position = sim.player.global_position + Vector3(0, 3, 0)
	sim.cam.look_at(p)
	var f0: float = Game.opt.vol_sfx
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Efekty"), true)
	sim.fx.explosion(p, 1.0, false)
	sim.fx.flak(p + Vector3(10, 0, 0))
	sim.fx.ground_burst(p + Vector3(-10, 0, 0), 1.0)
	# stopy, raketa, světlice, oheň a protivníci této mise se poprvé vykreslí už tady
	var tmp: Array[Node] = [sim.fx.flare_node(p), sim.fx.missile_node(), sim.fx.warm_trail(p)]
	sim.fx.add_child(tmp[1])
	(tmp[1] as Node3D).global_position = p
	tmp.append_array(sim.fx.burner(tmp[1], Vector3.ZERO, 1.0))
	for m in sim.muzzle: m.visible = true
	for f: String in _enemy_files(cur):
		var e := (load(f) as PackedScene).instantiate() as Node3D
		sim.add_child(e)
		e.global_position = p + sim.player.fwd() * 40.0
		Mats.convert(e, world)
		tmp.append(e)
	sim.hud.warm = true
	world.birds.warm(p)
	world.precip.warm(p)
	sim.combat.fire(p, Vector3(0, 0, 1), 0, 0.0, null, 0.2)
	sim.combat.draw_tracers()
	world.update(sim.cam.global_position, 0.0)
	for i in 6: await get_tree().process_frame
	sim.hud.warm = false
	world.birds.clear()
	if world.precip._bolt: world.precip._bolt.visible = false
	for m in sim.muzzle: m.visible = false
	for n in tmp: if is_instance_valid(n): n.queue_free()
	sim.combat.bp.clear(); sim.combat.bv.clear(); sim.combat.bl.clear(); sim.combat.bt.clear(); sim.combat.bd.clear(); sim.combat.bo.clear()
	sim.shake = 0.0
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Efekty"), false)
	Game.opt.vol_sfx = f0

func _loading(m: Dictionary) -> void:
	loading = Control.new()
	loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(loading)
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.05, 0.065)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading.add_child(bg)
	var pic := "res://ui/%s.webp" % m.get("region", "hallstatt")
	if ResourceLoader.exists(pic):
		var t := TextureRect.new()
		t.texture = load(pic)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		t.modulate = Color(0.62, 0.62, 0.62)
		loading.add_child(t)
	var v := VBoxContainer.new()
	v.position = Vector2(110, 640)
	v.custom_minimum_size.x = 900
	v.add_theme_constant_override("separation", 14)
	loading.add_child(v)
	v.add_child(Style.label(Missions.REGIONS[m.get("region", "hallstatt")].name, 30, Style.ACC))
	v.add_child(Style.label(m.get("name", ""), 84, Style.INK, 600))
	var d := Style.label(m.get("desc", ""), 34, Color(Style.INK, 0.85), 400)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 900
	v.add_child(d)
	var br := ColorRect.new()
	br.color = Color(1, 1, 1, 0.18)
	br.position = Vector2(110, 1100)
	br.size = Vector2(720, 4)
	loading.add_child(br)
	_bar = ColorRect.new()
	_bar.color = Style.ACC
	_bar.position = Vector2(110, 1100)
	_bar.size = Vector2(0, 4)
	loading.add_child(_bar)
	_bar_l = Style.label("Načítání", 26, Style.DIM)
	_bar_l.position = Vector2(110, 1112)
	loading.add_child(_bar_l)
	var k := Style.label("", 34, Style.INK, 600)
	k.name = "Pokracovat"
	k.position = Vector2(870, 1082)
	loading.add_child(k)

func _progress(p: float, s: String) -> void:
	if _bar:
		_bar.size.x = 720.0 * p
		_bar_l.text = s
	await get_tree().process_frame
	await get_tree().process_frame

func _over(r: Dictionary) -> void:
	r.medal = sim.mission.medal(r)
	r.credits = 0
	var sv: Dictionary = Game.save
	sv.stats.flights += 1
	sv.stats.kills += r.kills
	sv.stats.rings += r.get("rings", 0)
	sv.stats.time += r.time
	for k in r.counts: sv.stats.tricks += r.counts[k]
	var id := str(cur.get("id", ""))
	if cur.get("time_attack", false) and r.win:
		r.time = sim.mission.final_t
		r.medal = sim.mission.medal(r)
		r.record = sim.ghost.save_if_best(r.time, sim.mission.splits)
		var b: float = sv.best.get(id, 0.0)
		if b == 0.0 or r.time < b: sv.best[id] = r.time
	elif cur.get("mode", "") == "endless":
		r.wave = sim.mission.wave
		r.record = r.score > sv.best.get(id, 0.0)
		sv.best[id] = maxf(sv.best.get(id, 0.0), r.score)
		r.win = false
	elif r.win and id != "":
		r.record = r.score > sv.best.get(id, 0.0)
		sv.best[id] = maxf(sv.best.get(id, 0.0), r.score)
	var old: int = int(sv.medals.get(id, 0))
	if r.win and id != "":
		if r.medal > old: r.credits += [0, 600, 1000, 1600][r.medal] - [0, 600, 1000, 1600][old]
		sv.medals[id] = maxi(old, r.medal)
		if id == "vycvik": sv.tutorial = true
	r.credits += int(r.score * (0.12 if r.win or cur.get("mode", "") == "endless" else 0.04))
	sv.credits += r.credits
	Game.store()
	if Game.args.has("mission"):
		print("VÝSLEDEK ", r)
	var s0 := sim
	await get_tree().create_timer(3.2).timeout
	if sim == null or sim != s0: return
	cur.result = r
	stack = ["result"]
	_show()
	if r.medal > 0:
		Sfx.play(["", "medal_bronze", "medal_silver", "medal_gold"][r.medal])

func _process(dt: float) -> void:
	# návrat z uspání zařízení: hodiny poskočí
	var now := Time.get_unix_time_from_system()
	if now - _wall > 5.0 and _wall > 0.0 and sim and sim.state == "play" and OS.has_feature("template"): pause()
	_wall = now
	if sim == null or sim.state != "play" or not Game.opt.auto_quality or not OS.has_feature("template"): return
	# automatické rozlišení podle vytížení grafiky; při výkonové rezervě se obraz zase zostří
	_aq_t += dt
	if _aq_t < 5.0: return
	var tgt: float = 1.0 / (Game.opt.fps if Game.opt.fps > 0 else 60)
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) * 0.001
	var load_ := gpu * 1.08 / tgt if gpu > 0.0001 else dt / tgt / 1.12
	_aq_bad = lerpf(_aq_bad, load_, 0.02)
	_aq_good = _aq_good + dt if _aq_bad < 0.74 else 0.0
	var v := get_viewport()
	var top: float = [0.50, 0.59, 0.67, 0.77][Game.opt.quality]
	var s := v.scaling_3d_scale
	var full: int = [20, 28, 40, 56][Game.opt.quality]
	if _aq_bad > 1.0 and world and world.clouds and world.clouds.steps > 22:
		# nejdřív levnější mraky, ostrost obrazu až potom
		world.clouds.steps = 22
		_aq_down = true
	elif _aq_bad > 1.0 and s > 0.51:
		s = maxf(s - 0.05, 0.50)
		_aq_down = true
	elif _aq_good > (30.0 if _aq_down else 8.0) and s < top - 0.01 and gpu > 0.0001: s = minf(s + 0.05, top)
	elif _aq_good > 45.0 and world and world.clouds and world.clouds.steps < full: world.clouds.steps = full
	else: return
	v.scaling_3d_scale = s
	_aq_t = 0.0
	_aq_good = 0.0
	_aq_bad = 0.9
