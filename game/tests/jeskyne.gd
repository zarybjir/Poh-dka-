extends "res://tests/pobyt.gd"
## Jeskyně bez grafiky: vstup, klíč, mříž, skrytá komora, žíly, šéf, truhla a návrat; každou cestu projde skutečná chůze. --druh= --n=
var j: Jeskyne

## Vzdálenosti po volných buňkách mřížky 0,5 m od zadané buňky
func _pole(z0: int) -> PackedInt32Array:
	var D := PackedInt32Array()
	D.resize(j._mx * j._mz)
	D.fill(1 << 20)
	var fr := [z0]
	D[z0] = 0
	var i := 0
	while i < fr.size():
		var o: int = fr[i]
		i += 1
		if o % j._mx in [0, j._mx - 1] or o < j._mx or o >= j._mx * (j._mz - 1): continue
		for q: int in [o - 1, o + 1, o - j._mx, o + j._mx]:
			if D[q] <= D[o] + 1 or j.volno(j._lo.x + (q % j._mx) * 0.5, j._lo.z + (q / j._mx) * 0.5) < 0.30: continue
			D[q] = D[o] + 1
			fr.append(q)
	return D

## Chodec dojde k dosažitelné buňce nejblíž cíli; když žádná není blízko, cesta neexistuje
func dojdi(cil: Vector3, blizko := 1.4, mez := 9000) -> bool:
	var ix := func(p: Vector3) -> int: return clampi(int(roundf((p.z - j._lo.z) * 2.0)), 0, j._mz - 1) * j._mx + clampi(int(roundf((p.x - j._lo.x) * 2.0)), 0, j._mx - 1)
	var od := -1
	var nej := 1e9
	for dz in range(-2, 3): for dx in range(-2, 3): # volná buňka u nohou
		var q: int = ix.call(c.p) + dz * j._mx + dx
		var v := Vector2(j._lo.x + (q % j._mx) * 0.5, j._lo.z + (q / j._mx) * 0.5)
		var d := v.distance_to(Vector2(c.p.x, c.p.z))
		if d < nej and j.volno(v.x, v.y) >= 0.30 and j.videt(Vector2(c.p.x, c.p.z), v, 0.2):
			nej = d
			od = q
	if od < 0:
		print("   stojí mimo volnou plochu ", c.p - Jeskyne.KDE)
		return false
	var D := _pole(od)
	var z0 := -1
	nej = 1e9
	for dz in range(-6, 7): for dx in range(-6, 7):
		var q: int = ix.call(cil) + dz * j._mx + dx
		if q < 0 or q >= D.size() or D[q] >= 1 << 20: continue
		var d := Vector2(j._lo.x + (q % j._mx) * 0.5 - cil.x, j._lo.z + (q / j._mx) * 0.5 - cil.z).length()
		if d < nej:
			nej = d
			z0 = q
	if z0 < 0 or nej > maxf(blizko, 1.4) + 0.6: return false
	D = _pole(z0)
	for k in mez:
		if Vector2(c.p.x - cil.x, c.p.z - cil.z).length() < maxf(blizko, nej + 0.35): return true
		var x := int(roundf((c.p.x - j._lo.x) * 2.0))
		var z := int(roundf((c.p.z - j._lo.z) * 2.0))
		var b := Vector2.ZERO
		var bd := 1 << 20
		for dz in range(-2, 3): for dx in range(-2, 3):
			var q := (z + dz) * j._mx + x + dx
			if q >= 0 and q < D.size() and D[q] < bd and j.videt(Vector2(c.p.x, c.p.z), Vector2(j._lo.x + (x + dx) * 0.5, j._lo.z + (z + dz) * 0.5), 0.2):
				bd = D[q]
				b = Vector2(j._lo.x + (x + dx) * 0.5 - c.p.x, j._lo.z + (z + dz) * 0.5 - c.p.z)
		if b.length() > 0.05:
			r.yaw = atan2(b.x, -b.y)
			c.yaw = r.yaw
		Pobyt.st().zdravi = 100.0
		krok(1, {y = -1.0})
	var K := c.p - Jeskyne.KDE
	print("   zaseknutý ", K, " volno ", j.volno(c.p.x, c.p.z), " zem ", j.zem(c.p.x, c.p.z), " strop ", j.strop(c.p.x, c.p.z), " hloubka ", j.hloubka(c.p.x, c.p.z), " cíl ", cil - Jeskyne.KDE, " krok k ", D[int(roundf((c.p.z - j._lo.z) * 2.0)) * j._mx + int(roundf((c.p.x - j._lo.x) * 2.0))])
	return false

const VST := {a = false, b = false, xb = false, lb = false, rb = false, up = false, dn = false, rt = 1.0, lt = 0.0, rt_ = true}
func sekej(n: int) -> void:
	for i in n * 45:
		t.ovladej(1.0 / 60.0, VST)
		krok(1)

func ov(ok: bool, co: String) -> void: super.ov(ok, "%s   [%.0f s]" % [co, Time.get_ticks_msec() / 1000.0])

func pust() -> void:
	for z in r.zver.L: if z.n: z.n.queue_free()
	r.zver.L.clear()

func _ready() -> void:
	var a := Game.args
	Game.save.plane = "p9"
	Game.save.erase("pobyt")
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(app)
	await get_tree().process_frame
	app.start(Missions.free_flight("hallstatt", "polojasno", 35.0, 200.0, 0))
	while app.sim == null or app.loading != null or app.sim.state == "intro": await get_tree().process_frame
	app.sim.set_process(false)
	r = app.sim.rybar
	t = r.tabor
	c = r.chodec
	j = r.jesk
	r._do_clunu(app.sim.player.global_position, 0.0)
	r._stav("breh")
	t.zapni(true)
	for z: Dictionary in Jeskyne.mista("hallstatt").jeskyne.slice(0, 1):
		z.druh = a.get("druh", "krapnik")
		z.n = int(a.get("n", "1"))
		print("== ", z.jm, " ", z.druh, " ", z.n)
		var u := float(z.kam)
		var S := Vector2(sin(u), -cos(u))
		Pobyt.st().nastroje = ["nuz", "sekera", "sekera_z", "krumpac"]
		Pobyt.st().veci = {}
		postav(Vector2(z.x, z.z) - S * 2.0, u)
		krok(50)
		ov(j._venek != null and j.blizko.id == z.id, "vchod stojí v krajině")
		krok(160, {y = -1.0})
		var pr := Vector2(c.p.x - float(z.x), c.p.z - float(z.z)).dot(S)
		ov(pr < 1.2, "skrz vchod se nedá projít do skály (%.2f)" % pr)
		postav(Vector2(z.x, z.z) - S * 1.2, u)
		krok(10)
		t._zamer()
		ov(t.cil.get("akce", "") == "vstup", "vchod nabízí vstup: %s" % t.cil.get("text", ""))
		t.akce()
		while not j.uvnitr or j.nac: await get_tree().process_frame
		ov(j.uvnitr and c.jesk == j and c.p.x > 14000.0, "hráč je uvnitř %s" % c.p)
		var nep := r.zver.L.size()
		ov(nep >= 3, "obyvatel: %d" % nep)
		pust()
		krok(30)
		ov(j.k_vychodu(c.p) < 8.0, "východ %.0f m" % j.k_vychodu(c.p))
		if a.has("rychle"): # jen vstup a návrat
			j.ven()
			await cekej(1.2)
			ov(not j.uvnitr and not r.w.pod_zemi, "rychlý návrat")
			continue
		# klíč
		var kl: Dictionary = {}
		for x in j.veci: if x.id == "klic_j": kl = x
		ov(not kl.is_empty() and dojdi(kl.p), "cesta ke klíči")
		await get_tree().process_frame
		if not kl.is_empty(): j._seber(kl)
		ov(not dojdi(j._p(j.hl.body.sef)), "mříž drží")
		await get_tree().process_frame
		var mr: Dictionary = j.bloky.filter(func(q: Dictionary) -> bool: return q.t == "mriz")[0]
		ov(dojdi(mr.p, 2.0), "cesta k mříži")
		await get_tree().process_frame
		r.yaw = atan2(mr.p.x - c.p.x, -(mr.p.z - c.p.z))
		t._zamer()
		ov(t.cil.get("akce", "") == "odemkni", "nabídka: %s" % t.cil.get("text", ""))
		await get_tree().process_frame
		t.akce()
		# skrytá komora
		var za: Dictionary = j.bloky.filter(func(q: Dictionary) -> bool: return q.t == "zatka")[0]
		ov(dojdi(za.p, 2.2), "cesta k duté stěně")
		await get_tree().process_frame
		r.yaw = atan2(za.p.x - c.p.x, -(za.p.z - c.p.z))
		c.yaw = r.yaw
		t._vyber("krumpac")
		sekej(6)
		ov(not j.bloky.any(func(q: Dictionary) -> bool: return q.t == "zatka"), "stěna povolila")
		await get_tree().process_frame
		ov(dojdi(j._p(j.hl.body.tajna)), "cesta do skryté komory")
		await get_tree().process_frame
		# žíly
		var nz := j.zily.size()
		var ok := 0
		for zi: Dictionary in j.zily.duplicate():
			if not dojdi(zi.p, 2.2):
				print("   nedostupná žíla ", zi.i, " ", zi.p - Jeskyne.KDE)
				continue
			r.yaw = atan2(zi.p.x - c.p.x, -(zi.p.z - c.p.z))
			c.yaw = r.yaw
			sekej(5)
			if not zi in j.zily: ok += 1
			await get_tree().process_frame # delší výpočet bez snímku se pak dohání velmi dlouho
		ov(ok >= nz - 1, "vytěženo žil %d z %d: %s" % [ok, nz, Pobyt.st().veci])
		await get_tree().process_frame
		var nv := j.veci.size()
		var d := 0
		for x: Dictionary in j.veci.duplicate():
			if dojdi(x.p, 1.8): d += 1
			await get_tree().process_frame
		ov(d == nv, "dostupné věci %d z %d" % [d, nv])
		await get_tree().process_frame
		# šéf
		ov(dojdi(j._p(j.hl.body.sef), 7.0), "cesta do doupěte")
		await get_tree().process_frame
		var sp: Vector3 = j._p(j.hl.body.sef)
		var b := r.zver.pridej(Jeskyne.SEF[z.druh], Vector2(sp.x, sp.z), "ceka")
		b.klic = "sef"
		t._vyber("sekera")
		var stavy := {}
		Pobyt.st().zdravi = 100.0
		var ran := 0
		var zd := 100.0
		for i in 60 * 90:
			var v := Vector2(b.p.x - c.p.x, b.p.z - c.p.z)
			r.yaw = atan2(v.x, -v.y)
			c.yaw = r.yaw
			if v.length() < 2.6 and i > 900: t.ovladej(1.0 / 60.0, VST)
			krok(1)
			stavy[b.stav] = int(stavy.get(b.stav, 0)) + 1
			if float(Pobyt.st().zdravi) < zd - 5.0: ran += 1
			Pobyt.st().zdravi = 100.0
			zd = 100.0
			if b.stav == "mrtvy": break
		ov(b.stav == "mrtvy", "šéf poražen; ran hráči %d, stavy %s" % [ran, stavy])
		await get_tree().process_frame
		ov(stavy.has("vypad") and ran > 0, "šéf útočí výpadem")
		await get_tree().process_frame
		krok(90)
		ov(j.volno(b.p.x, b.p.z) > 0.0, "šéf neskončil ve skále")
		await get_tree().process_frame
		print("   ", r.zver.porcuj(b))
		pust()
		ov(dojdi(j._p(j.hl.body.truhla), 1.6), "cesta k truhle")
		await get_tree().process_frame
		r.yaw = atan2(j.truhla.p.x - c.p.x, -(j.truhla.p.z - c.p.z))
		krok(6)
		t._zamer()
		ov(t.cil.get("akce", "") == "truhla", "nabídka: %s" % t.cil.get("text", ""))
		await get_tree().process_frame
		t.akce()
		krok(100)
		ov(j.stav().get("truhla", false) and Pobyt.st().artefakty.size() > 0, "truhla otevřená, starožitnosti %s, postupy %s" % [Pobyt.st().artefakty, Pobyt.st().plany])
		await get_tree().process_frame
		ov(dojdi(Jeskyne.KDE + Vector3(0, 0, 0.6), 0.8), "cesta ven")
		await get_tree().process_frame
		r.yaw = 0.0
		c.yaw = 0.0
		krok(8)
		t._zamer()
		ov(t.cil.get("akce", "") == "ven", "nabídka: %s" % t.cil.get("text", ""))
		t.akce()
		await cekej(1.2)
		ov(not j.uvnitr and c.jesk == null and absf(c.p.x) < 12000.0 and not r.w.pod_zemi, "zpět v krajině")
	# vyčerpání uvnitř vrátí hráče do člunu
	if true:
		j.vstup(Jeskyne.mista("hallstatt").jeskyne[0])
		while not j.uvnitr or j.nac: await get_tree().process_frame
		Pobyt.st().zdravi = 0.0
		krok(2)
		await cekej(3.0)
		ov(r.stav == "jizda" and not j.uvnitr and c.jesk == null, "po vyčerpání v člunu, stav %s" % r.stav)
	print("CHYB: ", chyb)
	get_tree().quit(1 if chyb else 0)
