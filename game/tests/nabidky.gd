extends Node
## Nabídky ovládané skutečnými událostmi gamepadu: jízda nahoru a dolů, přechod z kraje na kraj, stojící kurzor, podržení, návrat zpět.
## --headless --fixed-fps 60; kurzor nad seznamem ověří jen běh s oknem (xvfb)
var bad := 0
var app: Node
func ok(c: bool, t: String) -> void:
	print("  " if c else "CHYBA ", t)
	if not c: bad += 1
func fr(n := 3) -> void: for i in n: await get_tree().process_frame
func btn(b: int) -> void:
	for v in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b as JoyButton
		e.pressed = v
		e.pressure = float(v)
		Input.parse_input_event(e)
		await fr(2)
func axis(v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_Y
	e.axis_value = v
	Input.parse_input_event(e)
	await fr(2)
func stick(v: float) -> void:
	await axis(v)
	await axis(0.0)
func own() -> Control: return get_viewport().gui_get_focus_owner()
func col() -> Array[Node]:
	return own().get_parent().get_children().filter(func(c: Node) -> bool: return c is Button)

func _ready() -> void:
	get_viewport().disable_3d = true # zkoušejí se jen nabídky
	Game.using_pad = true
	Game.save.tutorial = true
	Game.save.owned = ["p1", "p2", "p5", "p6"]
	Game.save.tazeni = Tazeni.fresh("hallstatt", 1, 1, 7)
	app = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	while app.stack.is_empty() or app.fade.color.a > 0.01: await get_tree().process_frame
	for sc: String in ["main", "campaign", "more", "cities", "landings", "race", "endless", "free", "battle", "tazeni", "rybareni", "ryb_vybava", "ryb_dilna", "ryb_atlas", "ryb_ukoly", "hangar", "options"]:
		if sc != "main": app.go(sc)
		await fr(14)
		var l := col()
		var n := l.size()
		# od první položky
		l[0].grab_focus()
		await fr()
		await stick(-1.0)
		ok(own() == l[-1], "%s: z první nahoru na poslední (%d položek)" % [sc, n])
		await stick(1.0)
		ok(own() == l[0], "%s: z poslední dolů na první" % sc)
		var sq: Array = [1]
		for i in n - 1:
			await btn(JOY_BUTTON_DPAD_DOWN)
			if own() != l[i + 1]: sq[0] = 0
		for i in n - 1:
			await btn(JOY_BUTTON_DPAD_UP)
			if own() != l[n - 2 - i]: sq[0] = 0
		var s := l[0].get_parent().get_parent() as ScrollContainer
		ok(sq[0] == 1 and own() == l[0] and (s == null or s.scroll_vertical == 0), "%s: dolů a zpátky nahoru krok po kroku" % sc)
		if s:
			# kurzor stojí nad seznamem, jak ho nechává konzole uprostřed obrazovky
			var m := InputEventMouseMotion.new()
			m.position = s.get_global_rect().get_center()
			m.global_position = m.position
			m.relative = Vector2(4, 0)
			Input.parse_input_event(m)
			if DisplayServer.get_name() != "headless": Input.warp_mouse(get_viewport().get_screen_transform() * m.position) # skutečný kurzor, s oknem
			await fr(12)
			Game.using_pad = true
			l[-1].grab_focus()
			await fr(4)
			var good := true
			for i in n - 1:
				await btn(JOY_BUTTON_DPAD_UP)
				await fr(3)
				if own() != l[n - 2 - i]: good = false
				var r := own().get_global_rect()
				if not s.get_global_rect().grow(2).encloses(r): good = false
			ok(good and own() == l[0], "%s: nahoru i se stojícím kurzorem nad seznamem, výběr vždy vidět" % sc)
		if n > 5:
			await axis(1.0)
			await fr(60 * 5)
			ok(own() == l[-1], "%s: podržená páčka dojede na konec a zastaví se" % sc)
			await axis(0.0)
			await axis(-1.0)
			await fr(60 * 5)
			ok(own() == l[0], "%s: podržená páčka dojede na začátek" % sc)
			await axis(0.0)
		if sc != "main":
			for nin: bool in [false, true]:
				Game.opt.nintendo = nin
				Game.apply_pad()
				await btn(JOY_BUTTON_A if nin else JOY_BUTTON_B)
				await fr(3)
				ok(app.stack == ["main"], "%s: zpět, tlačítka %s" % [sc, "Nintendo" if nin else "Xbox"])
				if app.stack == ["main"] and not nin:
					app.go(sc)
					await fr(6)
			Game.opt.nintendo = false
			Game.apply_pad()
			if app.stack.size() > 1:
				app.back()
				await fr()
	for sc: String in ["credits", "mapa"]:
		app.go(sc)
		await fr(10)
		await btn(JOY_BUTTON_B)
		ok(app.stack == ["main"], sc + ": zpět")
	# výsledek
	app.cur = Missions.prep(Missions.by_id("prvni"))
	app.cur.result = {win = true, score = 100, time = 14.0, kills = 1, tricks = 0, shots = 8, hits = 2, medal = 1, credits = 10, record = false}
	app.stack.assign(["result"])
	app._show()
	await btn(JOY_BUTTON_B)
	ok(app.stack == ["result"], "výsledek: stisk hned po zobrazení ho nepřeskočí")
	app._shown -= 2000
	await btn(JOY_BUTTON_B)
	await fr(120)
	ok(app.stack == ["main"], "výsledek: zpět do nabídky")
	# citlivost
	for c: Array in [["sens", 0.5, "pitch"], ["sens_roll", 0.5, "roll"], ["sens_yaw", 0.5, "yaw"], ["sens_look", 0.5, "look"]]:
		Input.action_press("pitch_up", 1.0)
		Input.action_press("roll_right", 1.0)
		Input.action_press("yaw_right", 1.0)
		Input.action_press("look_right", 1.0)
		var a: Dictionary = Game.read_flight()
		Game.opt[c[0]] = c[1]
		var b: Dictionary = Game.read_flight()
		Game.opt[c[0]] = 1.0
		var x: float = a.look.x if c[2] == "look" else a[c[2]]
		var y: float = b.look.x if c[2] == "look" else b[c[2]]
		ok(absf(x - 1.0) < 0.01 and absf(y - 0.5) < 0.01, "citlivost %s: plná výchylka %.2f -> %.2f" % [c[0], x, y])
	print("VÝSLEDEK chyb ", bad)
	get_tree().quit(1 if bad else 0)
