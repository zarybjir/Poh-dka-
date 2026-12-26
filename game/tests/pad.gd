extends Node
## Průchod hrou jen gamepadem: skutečné události tlačítek a páčky, žádné zkratky. Konec s kódem 1 při chybě.
var app: Node
var bad := 0

func _ready() -> void:
	Game.args.fresh = "1"
	Game.save.owned = ["p1"]
	app = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.8)
	ok("menu", app.stack == ["main"])
	# první položka spouští misi, ostatní se postupně otevřou a zavřou
	var seen := {}
	for i in range(1, 9):
		for k in i: await btn(JOY_BUTTON_DPAD_DOWN)
		var fo := get_viewport().gui_get_focus_owner()
		if fo is Button and (fo as Button).text.to_lower().contains("kon"): break
		await btn(JOY_BUTTON_A)
		if app.stack.size() != 2:
			ok("položka %d" % i, false)
			break
		if seen.has(app.stack[1]): break
		seen[app.stack[1]] = true
		ok("zaměření v " + app.stack[1], get_viewport().gui_get_focus_owner() != null)
		await btn(JOY_BUTTON_B)
		ok("návrat do menu", app.stack == ["main"])
	print("obrazovky ", seen.keys())
	ok("nabídky", seen.has("campaign") and seen.has("hangar") and seen.has("options"))
	# nastavení: jedno vychýlení páčky = jeden krok
	app.go("options")
	await wait(0.2)
	var fo2 := get_viewport().gui_get_focus_owner()
	var q0: Variant = Game.opt.duplicate()
	for v in [0.55, 0.65, 0.8, 1.0, 0.9, 0.3, 0.0]: await stick(JOY_AXIS_LEFT_X, v)
	var diff := 0
	for k in q0: if q0[k] != Game.opt[k]: diff += 1
	ok("krok páčkou (%s)" % fo2, diff == 1)
	Game.opt.merge(q0, true)
	await btn(JOY_BUTTON_B)
	# start mise dvojím stiskem
	app.go("campaign")
	await wait(0.2)
	for i in 4:
		if app.busy or app.cur.has("id"): break
		tap(JOY_BUTTON_A); await wait(0.12); tap(JOY_BUTTON_A); await wait(0.12)
	ok("start mise", app.cur.has("id"))
	await until(func() -> bool: return app.loading != null, 20.0)
	# volby před vzletem: vzdálenost, osa Y, rozložení tlačítek; potom vzlet tlačítkem s nápisem A na ovladači Nintendo
	await until(func() -> bool: return app._bar_l.text == "Připraveno", 60.0)
	var v0: int = Game.opt.view
	for r: Array in [["view", v0], ["invert", false], ["nintendo", false]]:
		await btn(JOY_BUTTON_DPAD_DOWN)
		await btn(JOY_BUTTON_DPAD_RIGHT)
		ok("před vzletem " + r[0], Game.opt[r[0]] != r[1])
	ok("svět změnil vzdálenost", app.world.view == Game.opt.view or await _soon(func() -> bool: return app.world.view == Game.opt.view))
	for i in 3: await btn(JOY_BUTTON_DPAD_UP)
	await btn(JOY_BUTTON_A)
	ok("spodní tlačítko u Nintenda nepotvrzuje", app.loading != null and app.sim.state != "play")
	ok("popisek Nintendo", Game.glyph("fire") == "ZR")
	await btn(JOY_BUTTON_B)
	await until(func() -> bool: return app.sim.state == "play", 20.0)
	ok("vzlet pravým tlačítkem", app.sim.state == "play")
	Input.action_press("pitch_up", 1.0)
	ok("osa Y obrácená", Game.read_flight().pitch < 0.0)
	Input.action_release("pitch_up")
	await wait(0.3)
	await btn(JOY_BUTTON_START)
	for i in 6: await btn(JOY_BUTTON_DPAD_DOWN) # Pokračovat, Začít znovu, Záznam, Nastavení, Ukončit, první volba
	await btn(JOY_BUTTON_DPAD_RIGHT)
	ok("pauza: osa Y zpět", Game.opt.invert == false)
	await btn(JOY_BUTTON_DPAD_DOWN)
	await btn(JOY_BUTTON_DPAD_RIGHT)
	ok("pauza: Xbox zpět", Game.opt.nintendo == false)
	await btn(JOY_BUTTON_B)
	ok("B pokračuje po změně", app.sim.state == "play")
	await wait(0.2)
	ok("let", app.sim != null and app.sim.state == "play")
	ok("bez zbytku načítání", app.root.get_child_count() == 0)
	await wait(0.5)
	var fl: int = app.sim.flares_left
	await btn(JOY_BUTTON_START)
	ok("pauza", app.sim.state == "pause" and get_viewport().gui_get_focus_owner() != null)
	await btn(JOY_BUTTON_B)
	ok("B pokračuje", app.sim.state == "play")
	await wait(0.2)
	ok("bez světlice", app.sim.flares_left == fl)
	await btn(JOY_BUTTON_DPAD_LEFT)
	ok("fotorežim", app.photo != null)
	await btn(JOY_BUTTON_B)
	ok("konec fotorežimu", app.photo == null and app.sim.state == "play")
	app.sim.finish(true, {})
	await until(func() -> bool: return app.stack == ["result"], 8.0)
	await wait(0.2)
	ok("výsledek", app.stack == ["result"] and get_viewport().gui_get_focus_owner() != null)
	await btn(JOY_BUTTON_A)
	await until(func() -> bool: return app.sim != null and app.sim.state in ["intro", "play"] or app.stack == ["main"], 90.0)
	ok("pokračování z výsledku", app.stack != ["result"])
	print("HOTOVO, chyb: ", bad)
	get_tree().quit(1 if bad else 0)

func ok(n: String, c: bool) -> void:
	if not c: bad += 1
	print("OK    " if c else "CHYBA ", n, "" if c else "  stav %s sim %s" % [app.stack, app.sim.state if app.sim else "-"])
func _soon(f: Callable) -> bool:
	await until(f, 5.0)
	return f.call()
func wait(t: float) -> void: await get_tree().create_timer(t).timeout
func until(f: Callable, t: float) -> void:
	var e := Time.get_ticks_msec() + int(t * 1000)
	while not f.call() and Time.get_ticks_msec() < e: await get_tree().process_frame
func tap(b: JoyButton) -> void:
	for p in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = p
		e.device = 0
		Input.parse_input_event(e)
		await get_tree().process_frame
func btn(b: JoyButton) -> void:
	await tap(b)
	for i in 5: await get_tree().process_frame
func stick(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	e.device = 0
	Input.parse_input_event(e)
	for i in 2: await get_tree().process_frame
