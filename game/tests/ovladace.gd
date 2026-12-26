extends Node
## Zkouška ovladačů pro dva hráče: přihlášení, výměna, samostatné řízení, odpojení a změna v pauze.
var app: Node
var bad := 0

func ok(c: bool, t: String) -> void:
	print("ok     " if c else "CHYBA  ", t)
	if not c: bad += 1

func fr(n := 3) -> void: for i in n: await get_tree().process_frame

func btn(d: int, b: JoyButton, hold := false) -> void:
	for v: bool in ([true] if hold else [true, false]):
		var e := InputEventJoypadButton.new()
		e.device = d
		e.button_index = b
		e.pressed = v
		Input.parse_input_event(e)
		await fr(2)

func axis(d: int, a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = d
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	await fr(2)

func key(k: Key, v: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = v
	Input.parse_input_event(e)
	await fr(2)

func _ready() -> void:
	app = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await fr(8)
	Game.opt.duo = {n = 1, mode = 0, coop = 0, size = 1, ai = 1, goal = 2, r = 0, w = 1, t = 3}
	app.go("battle")
	await fr()
	app.go("lobby")
	await get_tree().create_timer(0.4, true, false, true).timeout
	var l: Lobby = app.screen.get_meta("lobby")
	await btn(5, JOY_BUTTON_A)
	ok(l.slots[0].dev == 5, "první stisk na ovladači 5 obsadí hráče 1")
	await btn(2, JOY_BUTTON_A)
	ok(l.slots[1].dev == 2, "druhý ovladač obsadí hráče 2")
	await btn(7, JOY_BUTTON_A)
	ok(l.slots[0].dev == 5 and l.slots[1].dev == 2 and not l.slots[0].ready, "třetí ovladač nic nezmění")
	var p0: String = l.slots[0].plane
	await btn(5, JOY_BUTTON_DPAD_RIGHT)
	ok(l.slots[0].plane != p0 and l.slots[1].plane == "p2", "ovladač mění jen kartu svého hráče")
	await axis(2, JOY_AXIS_LEFT_Y, 1.0)
	await axis(2, JOY_AXIS_LEFT_Y, 0.0)
	await axis(2, JOY_AXIS_LEFT_Y, 1.0)
	await axis(2, JOY_AXIS_LEFT_Y, 0.0)
	await btn(2, JOY_BUTTON_DPAD_RIGHT)
	ok(l.slots[1].invert and not l.slots[0].invert, "osa Y se obrátí jen hráči 2")
	for i in 2: await btn(2, JOY_BUTTON_DPAD_DOWN)
	await btn(2, JOY_BUTTON_DPAD_RIGHT)
	ok(l.slots[0].dev == 2 and l.slots[1].dev == 5, "výměna míst")
	await btn(5, JOY_BUTTON_B)
	ok(l.slots[1].dev == Lobby.NONE, "B uvolní místo")
	await key(KEY_ENTER, true)
	await key(KEY_ENTER, false)
	ok(l.slots[1].dev == -2, "klávesnice obsadí volné místo")
	await btn(2, JOY_BUTTON_A)
	ok(l.slots[0].ready, "potvrzení hráče 1")
	await key(KEY_ENTER, true)
	await key(KEY_ENTER, false)
	var lim := Time.get_ticks_msec() + 40000
	while (app.sim == null or app.sim.state != "play") and Time.get_ticks_msec() < lim:
		if app.loading and app.loading.find_child("Vzlet", true, false) and not app.loading.find_child("Vzlet", true, false).fly_btn.disabled: await btn(2, JOY_BUTTON_A)
		await fr(1)
	ok(app.sim != null and app.sim.state == "play", "bitva začala")
	if app.sim == null: return _end()
	var a: Seat = app.sim.seats[0]
	var b: Seat = app.sim.seats[1]
	ok(a.dev == 2 and b.dev == -2 and a.team == 0 and b.team == 1, "ovladače a týmy sedí")
	await fr(8)
	await axis(2, JOY_AXIS_LEFT_X, 1.0)
	await axis(2, JOY_AXIS_LEFT_Y, 1.0)
	await fr(3)
	ok(a.player.in_roll > 0.8 and absf(b.player.in_roll) < 0.01, "páčka řídí jen hráče 1")
	ok(a.player.in_pitch < -0.8, "obrácená osa Y platí za letu")
	await axis(2, JOY_AXIS_LEFT_X, 0.0)
	await axis(2, JOY_AXIS_LEFT_Y, 0.0)
	await key(KEY_A, true)
	await fr(3)
	ok(b.player.in_roll < -0.8 and absf(a.player.in_roll) < 0.01, "klávesnice řídí jen hráče 2")
	await key(KEY_A, false)
	var f0 := a.flares_left
	var f1 := b.flares_left
	await btn(2, JOY_BUTTON_B)
	await fr(3)
	ok(a.flares_left == f0 - 1 and b.flares_left == f1, "světlice odpálí jen hráč 1")
	await axis(7, JOY_AXIS_LEFT_X, 1.0)
	await fr(3)
	ok(absf(a.player.in_roll) < 0.01 and absf(b.player.in_roll) < 0.01, "nepřiřazený ovladač neřídí nic")
	await axis(7, JOY_AXIS_LEFT_X, 0.0)
	Input.joy_connection_changed.emit(2, false)
	await fr(6)
	ok(app.sim.state == "pause" and app.stack[-1] == "lobby", "odpojení zastaví hru a otevře výběr")
	await get_tree().create_timer(0.4, true, false, true).timeout
	l = app.screen.get_meta("lobby")
	await btn(7, JOY_BUTTON_A)
	ok(l.slots[0].dev == 7, "náhradní ovladač převezme místo")
	await btn(7, JOY_BUTTON_A)
	await key(KEY_ENTER, true)
	await key(KEY_ENTER, false)
	await get_tree().create_timer(0.9, true, false, true).timeout
	ok(app.stack == ["pause"] and a.dev == 7 and b.dev == -2, "návrat do pauzy s novým přiřazením")
	app.resume()
	await fr(8)
	await axis(7, JOY_AXIS_LEFT_X, 1.0)
	await fr(3)
	ok(a.player.in_roll > 0.8, "nový ovladač řídí")
	await btn(7, JOY_BUTTON_START)
	ok(app.sim.state == "pause", "pauza z ovladače hráče")
	_end()

func _end() -> void:
	print("ovladače: chyb ", bad)
	get_tree().quit(bad)
