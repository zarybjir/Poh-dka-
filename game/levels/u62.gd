extends Level
## Bonus: Velká honička. Obří guma maže cestu, trať je pokaždé jiná a pořád se zrychluje.
var us := []            # [x0, šířka, z středu, výška]
var ho: Hon
func build() -> void:
	title = "Velká honička"; var r := RandomNumberGenerator.new(); r.seed = 7 if Game.test else randi()
	pole(-4, -4, 12, 8, 0); start(-1, 0); us.append([-4.0, 12.0, 0.0, 0.0, 8.0]); var x := 8; var z := 0; var y := 0.0; var tr_ := [[-3, 0], [6, 0]]
	while x < 330:
		var me := r.randi_range(0, 3) if x > 20 else 0; var d := r.randi_range(7, 12); var nz := clampi(z + r.randi_range(-2, 2), -4, 4); var s := 6 if x < 120 else 5
		if me > 1: var m := 1 if Game.diff == 0 else 2; dira(x, mini(z, nz) - 4, m, 9); x += m
		elif me == 1 and x > 40: y += 1.0 if y < 2.5 else -1.0
		pole(x, nz - s / 2, d, s, y); us.append([float(x), float(d), nz + (0.0 if s % 2 == 0 else .5), y, float(s)]); var zc: float = us[-1][2]; tr_.append([x + 1, zc]); tr_.append([x + d - 1, zc]); rada_kapek(x + 1.5, zc, x + d - 2, zc, 3)
		if x > 70 and r.randf() < .35: nepritel(["kanka", "letavka", "pichlous"][r.randi() % 3], x + d * .5, zc + r.randf_range(-1.5, 1.5), {"trasa": [[x + 2, zc - 1.2], [x + d - 2, zc + 1.2]]})
		if x > 30 and r.randf() < .3: dej(Srdicko, x + d * .5, zc - 1.6)
		x += d; z = nz
	ho = dej(Hon, 0, 0, {"druh": "guma", "trasa": tr_, "start": [5.0, 0.0, 2.6], "rychlost": 3.6, "zrychl": Hra.diff(.004, .008, .012), "id": "guma", "chycen": _chycen, "po": func(): _chycen(player)}); dej(Cil, x - 2, z, {"kdyz": "nikdy"})
	kr = Kresleni.new(self); kr.ho = ho; kr.vyjev(-1.6, 0); kr.trat(us); vyhled(-1.6, 0, 4.4, {"sklon": 3.0, "zdvih": 4.2, "hory": 0, "volno": 36.0})
var kr: Kresleni
func began() -> void: jiskra_say("honicka_1")
## Došla srdíčka všem: běh končí a počítá se.
func ke_kasne() -> void:
	if finished: return
	for h in hraci: h._za = null; h.dead = true
	_chycen(player)
func _chycen(h: Hrac) -> void:
	if finished: return
	finished = true; mraz(true); var m := int(maxf(0.0, h.global_position.x)); var novy: bool = m > int(Game.save.honicka); Game.save.honicka = maxi(m, int(Game.save.honicka)); Zvuk.play("guma"); cam.shake = .8; burst(h.global_position + Vector3.UP * .5, Color("ff9db0"), 24, "prach"); h.rig.visible = false; Game.store()
	if Game.test: return
	await get_tree().create_timer(1.1, false).timeout; hud.honicka(m, int(Game.save.honicka), novy)
func solve(b: Bot) -> void:
	await b.go(5, 0)
	for i in range(1, us.size()):
		if finished: return
		var a: Array = us[i - 1]; var c: Array = us[i]; var z: float = clampf(c[2], a[2] - 1.6, a[2] + 1.6); await b.go(a[0] + a[1] - .6, z, .35); if finished: return
		if c[0] > a[0] + a[1] + .1 or c[3] > a[3]: await b.jump(c[0] + 1.0, z, .8)
		else: await b.go(c[0] + 1.0, z, .8)
	await b.go(us[-1][0] + us[-1][1] - 1.0, us[-1][2], .8)
