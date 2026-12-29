extends Node
## Najde rovná místa u vody pro zkoušky pobytu: --region=
func _ready() -> void:
	var a := Game.args
	Game.save.plane = "p9"
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	app.start(Missions.free_flight(a.get("region", "hallstatt"), "polojasno", 35.0, 200.0, 0))
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	app.sim.set_process(false)
	var r: Rybar = app.sim.rybar
	var c := r.chodec
	var g := app.world.region as Region
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var n := 0
	var voda := 0
	for i in 60000:
		var x := rng.randf_range(-11000, 11000)
		var z := rng.randf_range(-11000, 11000)
		if g.is_water(x, z):
			voda += 1
			continue
		if not (g.is_water(x + 25, z) or g.is_water(x - 25, z) or g.is_water(x, z + 25) or g.is_water(x, z - 25)): continue
		var h := c.teren(x, z)
		var s := 0.0
		for q: Vector2 in [Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12), Vector2(5, 5), Vector2(-5, -5)]: s = maxf(s, absf(c.teren(x + q.x, z + q.y) - h) / q.length())
		if s > 0.22 or c.ve_zdi(x, z): continue
		var les := 0
		for k in 24: if not c.kmen(x + rng.randf_range(-20, 20), z + rng.randf_range(-20, 20), 1.5).is_empty(): les += 1
		print("místo %d %d  výška %d  sklon %.2f  stromy %d" % [x, z, h, s, les])
		n += 1
		if n >= 8: break
	print("vody %d, míst %d" % [voda, n])
	get_tree().quit()
