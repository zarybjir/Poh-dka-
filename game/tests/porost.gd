extends Node
## Rozmístění porostu bez grafiky: kolik trsů a trojúhelníků vyjde a jak dlouho trvá jeden dílek. --region= --x= --z=
func _ready() -> void:
	var a := Game.args
	Game.save.plane = "p9"
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	app.start(Missions.free_flight(a.get("region", "hallstatt"), "polojasno", 35.0, 200.0, 0))
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	app.sim.set_process(false)
	var t: Trava = app.sim.rybar.trava
	t._sum.noise_type = FastNoiseLite.TYPE_VALUE
	t._sum.fractal_type = FastNoiseLite.FRACTAL_NONE
	t._sum.frequency = 1.0
	#          buňka, dílek, dosah, hustota, druh, trojúhelníků
	var hu := 0.29
	var L := [["tráva", hu, 12, hu * 48.0, Vector4(1.0, 0.42, 0.0, 1.0), 0, 35], ["tráva 2", hu * 2.4, 12, hu * 2.4 * 47.0, Vector4(1.0, 0.36, 0.0, 1.35), 0, 15],
		["kapradi_a", 1.15, 6, 26.0, Vector4(0.02, 0.75, 9.0, 1.15), 1, 784], ["kapradi_b", 2.3, 4, 26.0, Vector4(0.0, 0.8, 11.0, 1.1), 1, 858], ["kapradi_c", 1.4, 5, 22.0, Vector4(0.03, 0.55, 6.0, 1.0), 1, 816], ["stavel_a", 0.34, 10, 9.0, Vector4(0.05, 0.75, 3.0, 1.2), 1, 198],
		["stavel_b", 0.42, 8, 9.0, Vector4(0.10, 0.55, 2.0, 1.2), 1, 160], ["plevel_a", 0.9, 6, 14.0, Vector4(0.45, 0.10, 4.0, 1.0), 1, 503], ["plevel_b", 0.8, 6, 12.0, Vector4(0.35, 0.12, 3.0, 1.0), 1, 441], ["kopriva_a", 1.0, 6, 18.0, Vector4(0.30, 0.35, 13.0, 1.0), 1, 697], ["kopriva_b", 0.9, 6, 14.0, Vector4(0.30, 0.35, 12.0, 1.0), 1, 588]]
	for P: Vector2 in [Vector2(3440, -2786), Vector2(3490, -2800)] if not a.has("x") else [Vector2(float(a.x), float(a.z))]:
		var tr := 0
		var mx := 0
		for l: Array in L:
			var g := {cell = l[1], dilek = l[2], hust = l[4], druh = l[5], s = L.find(l) * 101}
			var s: float = l[1] * l[2]
			var r := int(ceilf(l[3] / s))
			var n := 0
			var us := Time.get_ticks_usec()
			for j in range(-r, r + 1): for i in range(-r, r + 1): n += t._spocti({g = g}, Vector2i(floori(P.x / s) + i, floori(P.y / s) + j), []).n
			us = (Time.get_ticks_usec() - us) / ((2 * r + 1) * (2 * r + 1))
			mx = maxi(mx, us)
			tr += n * int(l[6])
			print("  %-10s dílků %3d  trsů %5d  trojúhelníků %7d  dílek %d µs" % [l[0], (2 * r + 1) * (2 * r + 1), n, n * int(l[6]), us])
		print("%s: trojúhelníků celkem %d, nejdelší dílek %d µs" % [P, tr, mx])
	get_tree().quit()
