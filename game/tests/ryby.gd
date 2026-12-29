extends Node
## Rybolov bez obrazu: hloubky, hejna, čekání na záběr a zdolávání různě dobrým hráčem. --region=hallstatt --boj [--dil=0..3]
func _ready() -> void:
	var a := Game.args
	var rid: String = a.get("region", "hallstatt")
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	app.start(Missions.free_flight(rid, "polojasno", float(a.get("sun", "30")), 200.0, 0, a.has("noc")))
	while app.sim == null or app.loading != null: await get_tree().process_frame
	app.sim.set_process(false)
	var w: World = app.world
	var d := Dno.new()
	d.setup(w.region)
	var rl := Rybolov.new()
	rl.setup(w, d, 5)
	for v: Dictionary in d.vody.slice(0, int(a.get("vod", "2"))):
		var x: float = v.spot[0]
		var z: float = v.spot[1]
		var n := {}
		var hm := 0.0
		for i in 400:
			var q := Vector2(x + randf_range(-900, 900), z + randf_range(-900, 900))
			hm = maxf(hm, d.hloubka(q.x, q.y))
		for s: Dictionary in rl.hejna(x, z, 700.0): n[s.d] = int(n.get(s.d, 0)) + 1
		print(v.name, " hloubka v místě ", snappedf(d.hloubka(x, z), 0.1), " okolí do ", int(hm), " ", d.povaha(x, z), " hejna ", n)
		if a.has("cekani"):
			for tn: Array in [["zizala", "plavana", 2.5, 0.0], ["zizala", "polozena", -1.0, 0.0], ["trpytka", "privlac", 2.0, 0.8], ["plandavka", "vlaceni", 6.0, 1.4], ["guma", "privlac", -0.7, 0.6], ["pilker", "vertikal", -2.0, 0.8]]:
				var sum := 0.0
				var dr := {}
				var c := 0
				for i in 24:
					var q := Vector2(x + randf_range(-500, 500), z + randf_range(-500, 500))
					var h := d.hloubka(q.x, q.y)
					if h < 1.0: continue
					var l := {x = q.x, z = q.y, dno = h, h = clampf(tn[2] if tn[2] > 0.0 else h + float(tn[2]) + 1.0, 0.3, h), v = tn[3], tech = tn[1], na = tn[0], ziva = 0.8}
					var s := rl.sance(l)
					sum += s.sum
					c += 1
					for e: Array in s.l: dr[e[1]] = float(dr.get(e[1], 0.0)) + e[0]
				var o := []
				for k: String in dr: o.append([snappedf(dr[k] / maxf(sum, 1e-6), 0.01), k])
				o.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
				print("   ", tn[1], " ", tn[0], ": průměrné čekání ", int(c / maxf(sum, 1e-4)), " s  ", o.slice(0, 5))
	if a.has("boj"):
		var du := int(a.get("dil", "0")) # stupeň všech vylepšení v dílně
		for sk: String in Vybava.DILY:
			for id: String in ["konec"] if sk == "konec" else (Vybava.PRUTY if sk == "prut" else Vybava.NAVIJAKY).keys():
				var x := {}
				for q: String in Vybava.DILY[sk]: x[q] = du
				Vybava.st().dily[id] = x
		var sest := {lehka = ["cestovni", "n2500", "v020"], stredni = ["spin_tezky", "n4000", "p014"], morska = ["jig", "n8000", "p025"], tezka = ["troling", "multi", "p045"]}
		var v: Dictionary = d.vody[0]
		for c: Array in [["plotice", 0.2, "lehka"], ["pstruh_duhovy", 1.0, "lehka"], ["stika", 3.0, "lehka"], ["stika", 9.0, "stredni"], ["kapr", 8.0, "stredni"], ["treska", 6.0, "morska"], ["halibut", 60.0, "tezka"], ["plachetnik", 48.0, "tezka"], ["halibut", 60.0, "lehka"], ["zlak", 12.0, "stredni"]]:
			for um in 3:
				var ok := 0
				var cas := 0.0
				var pr := {}
				for k in 12:
					var q: Array = sest[c[2]]
					var st := Vybava.st()
					st.prut = q[0]
					st.navijak = q[1]
					st.vlasec = q[2]
					var b := Rybolov.Boj.new()
					var hl := w.region.water_level(v.spot[0], v.spot[1])
					var c0 := Vector3(v.spot[0], hl + 1.6, v.spot[1])
					var od := Vector3(18, -3.0 - (12.0 if c[0] in ["treska", "halibut"] else 0.0), 6)
					b.setup(rl, {druh = c[0], kg = c[1], legenda = ""}, c0 + od, hl, od.length() + 1.0, [0.6, 0.8, 1.0][um])
					var konec := ""
					# um 0: jen navíjí a brzdu nechá, um 1: povolí při výpadu, um 2: hlídá i sklon a stranu
					b.brzda = [0.7, 0.62, 0.62][um]
					if um == 2: b.brzda = sqrt(clampf(0.72 * Vybava.nosnost() / float(Vybava.navijak().brzda), 0.05, 1.0))
					while b.cas < 420.0 and konec == "":
						var i := {nav = 1.0, volno = false, prut = Vector2(0, 0.3)}
						if um >= 1 and b.T > 0.8 * Vybava.nosnost(): i.nav = 0.0
						if um == 2:
							if b.faze in ["vypad", "tah"] and b.stam > 0.3: i.nav = 0.2
							i.prut = Vector2(0, -0.8) if b.skok > 0.0 else Vector2(0.0, 0.4)
							if b.uvizla: i.volno = true
						b.step(1.0 / 60.0, i, c0 + Vector3(1.5, 1.0, 0.5), Vector3.BACK)
						for u in b.udalosti: if u in ["praskl", "vypadla", "prekousla", "dosel"]: konec = u
						if konec == "" and b.u_clunu(c0) and b.stam < 0.4 and b.podebrat(): konec = "úlovek"
					if konec == "úlovek":
						ok += 1
						cas += b.cas
					else: pr[konec] = int(pr.get(konec, 0)) + 1
				print("%-14s %5.1f kg %-8s hráč %d: %2d/12 úlovků, průměr %3d s, ztráty %s" % [c[0], c[1], c[2], um, ok, int(cas / maxf(ok, 1)), pr])
	get_tree().quit()
