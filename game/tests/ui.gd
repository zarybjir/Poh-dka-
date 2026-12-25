extends Node
## Snímky rozhraní i letu: --do="main;campaign;wait:3;press:accept;fly:20" --out=dir --pre=nazev
func _ready() -> void:
	var a: Dictionary = Game.args
	Game.using_pad = true
	Game.save.credits = 21500
	Game.save.medals = {kruhy = 3, prvni = 2, prejezd = 1}
	Game.save.owned = ["p1", "p2"]
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	for i in 6: await get_tree().process_frame
	var n := 0
	for s: String in String(a.get("do", "main")).split(";"):
		var c := s.split(":")
		match c[0]:
			"wait": for i in int(c[1]): await get_tree().process_frame
			"press":
				for v in [true, false]:
					var e := InputEventAction.new()
					e.action = c[1]
					e.pressed = v
					Input.parse_input_event(e)
					for i in 2: await get_tree().process_frame
			"fly":
				while app.sim == null or app.sim.state == "intro": await get_tree().process_frame
				app.sim.set_process(false)
				for i in int(float(c[1]) * 60.0): app.sim.advance(1.0 / 60.0)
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
				print("doběhlo ", lim > 0.0)
			"cam":
				app.sim.cam_mode = int(c[1])
				for i in 14: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"near":
				# letoun za prvním velkým cílem nebo protivníkem, vzdálenost v metrech
				var g: Node3D = app.sim.enemies[0]
				for x: Node3D in app.sim.enemies: if x is Capital: g = x
				var d := float(c[1])
				var p := g.global_position + g.global_transform.basis * Vector3(d * 0.75, d * 0.12, d * 0.65)
				app.sim.player.global_transform = Transform3D(Basis.looking_at(g.global_position - p, Vector3.UP), p)
				app.sim.set_process(true)
				for i in 10: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"boom":
				# výbuch před letounem: vzdálenost, velikost, počet snímků do pořízení
				var pl: Node3D = app.sim.player
				app.sim.fx.explosion(pl.global_position - pl.global_transform.basis.z * float(c[1]) + Vector3(18, 6, 0), float(c[2]), false)
				for i in int(c[3]): await get_tree().process_frame
				await _shot(a, n)
				n += 1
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
				for i in 90: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			"menu":
				app.open_menu()
				for i in 20: await get_tree().process_frame
			"pause":
				app.pause()
				for i in 4: await get_tree().process_frame
				await _shot(a, n)
				n += 1
			_:
				if c[0] != "main": app.go(c[0])
				for i in 7: await get_tree().process_frame
				await _shot(a, n)
				n += 1
	get_tree().quit()

func _shot(a: Dictionary, n: int) -> void:
	if DisplayServer.get_name() == "headless":
		print("krok ", n)
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%d.png" % [a.get("out", "/tmp"), a.get("pre", "u"), n])
	print("snímek ", n)
