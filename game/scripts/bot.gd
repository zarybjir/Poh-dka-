class_name Bot
extends Node
## Automatický hráč: ovládá hru skutečnými akcemi vstupu a prochází úroveň podle Level.solve().
var L: Level
var fail := ""
var log_ := false
func p() -> Hrac: return L.player
func pos() -> Vector3: return p().global_position
## Bot špatně bojuje, proto si dobíjí srdíčka; počet dobití je ve výsledku.
var dobito := 0
func tick() -> void:
	for h in L.hraci: if not h.dead and h.hearts < 2 and not Game.args.has("naostro"): h.hearts = h.max_hearts; dobito += 1
	await get_tree().physics_frame
	if Game.args.has("stopa") and L.time >= float(Game.args.stopa) and Engine.get_physics_frames() % 6 == 0: print("res://stopa %.1f  %.2f %.2f %.2f v%.1f %s %s" % [L.time, pos().x, pos().y, pos().z, p().velocity.y, "Z" if p().is_on_floor() else "-", p().color + str(L.hraci.slice(1).map(func(h): return "%.1f %.1f %.1f %s%s" % [h.global_position.x, h.global_position.y, h.global_position.z, "Z" if h.is_on_floor() else "-", "X" if h.dead or h.frozen else ""])) + str(L.flags)])
func _move(w: Vector3) -> void:
	var x := w.dot(Kamera.right()); var y := w.dot(Kamera.up_dir())
	for a in [["vpravo", x], ["vlevo", -x], ["nahoru", y], ["dolu", -y]]:
		if a[1] > .01: Input.action_press(a[0], minf(1.0, a[1]))
		else: Input.action_release(a[0])
func stop() -> void: _move(Vector3.ZERO)
func tap(a: String) -> void: Input.action_press(a); await tick(); await tick(); Input.action_release(a); await tick()
func bad(m: String) -> void: if fail == "": fail = "%s (hrac %.1f %.1f %.1f, cas %.0f)" % [m, pos().x, pos().y, pos().z, L.time]; print("BOT SELHAL ", L.id, ": ", fail)
func _fight() -> bool:
	for e in L.enemies:
		if not is_instance_valid(e) or e.dead or e is Boss or e is KankaKlam: continue
		var d: Vector3 = e.global_position - pos(); if absf(d.y) > 1.7: continue
		d.y = 0; var l: float = d.length()
		if l < 1.75 + e.radius and p()._swing <= 0 and p().held == null and not p().crouch:
			if e is Nepritel and e.shielded(p()):
				if p().is_on_floor(): _move(d.normalized()); await tap("skok")
				for i in 40:
					_move((e.global_position - pos()).normalized() if is_instance_valid(e) else Vector3.ZERO); await tick()
					if p().is_on_floor(): break
				return true
			_move(d.normalized() * .5); await tick(); stop(); await tap("stetec"); return true
	return false
## Jde přímo na místo. Za pohybu zahání nepřátele.
func go(x: float, z: float, tol := .22, tmax := 14.0) -> void:
	if fail != "": return
	var t := 0.0; var falls := p().falls; var stuck := 0.0; var last := pos()
	while true:
		var d := Vector3(x, 0, z) - pos(); d.y = 0
		if d.length() < tol and not p().dead and (not p().ice or Vector2(p().velocity.x, p().velocity.z).length() < .7): break
		if p().dead: await tick(); t += .016; continue
		if await _fight(): pass
		var s := clampf(d.length() * 2.2, .28, 1.0)
		if p().ice: _move(((d * 1.7).limit_length(3.6) - p().velocity * Vector3(1, 0, 1)).limit_length(1.0))     # na ledě brzdí předem
		else: _move(d.normalized() * s)
		await tick(); t += get_physics_process_delta_time(); if vzdej and pos().distance_to(last) > 2.5: stop(); return      # bublina ho odnesla
		stuck = stuck + 1 if pos().distance_to(last) < .004 else 0.0; last = pos()
		if stuck > (260.0 if p().ice else 24.0):
			stuck = 0.0; var bok := Vector3(-d.z, 0, d.x).normalized()
			if not L.is_floor(pos().x + bok.x, pos().z + bok.z): bok = -bok
			if L.is_floor(x, z) and (L.floor_at(x, z) > pos().y + .3):      # stupínek přeskočí
				_move(d.normalized()); Input.action_press("skok"); for i in 22: await tick()
			Input.action_release("skok"); _move(bok); for i in 22: await tick()      # stojí o překážku: ukročí stranou
		if t > tmax: stop(); bad("nedošel na %.1f %.1f, rychlost %s, vstup %s, led %s" % [x, z, p().velocity, p().frozen, p().ice]); return
	stop(); for i in 3: await tick()
func path(b: Array) -> void: for q in b: await go(q[0], q[1])
## Skok s dopadem na x,z.
var leze := false         # na stonku rozhodne o novém pokusu climb()
var vzdej := false        # po pádu se nevrací na místo odrazu, rozhodne postup úrovně
func jump(x: float, z: float, tol := .6, tmax := 3.0, na: Node3D = null) -> void:
	if fail != "": return
	var ck := 0; while L._sc > 0 and ck < 2400: ck += 1; await tick()      # během scény se nehýbe
	if p().um < 0 and na == null:      # nejmenší jen drží směr, skáče se samo
		var cas := 0.0; var stoji := 0.0; var od := pos()
		while cas < 9.0:
			var v := Vector3(x, 0, z) - pos(); v.y = 0; _move(v.normalized() * clampf(v.length() * 2.6, 0, 1)); await tick(); cas += .0167
			if v.length() < tol and p().is_on_floor(): stop(); return
			stoji = stoji + .0167 if pos().distance_to(od) < .4 else 0.0
			if stoji == 0.0: od = pos()
			if stoji > .7: stoji = 0.0; Input.action_press("skok"); await tick(); await tick(); Input.action_release("skok")
		bad("nejmenší nedošel na %.1f %.1f" % [x, z]); return
	for att in 4:
		var s := pos(); var d := Vector3(x, 0, z) - s; d.y = 0; _move(d.normalized()); await tick(); Input.action_press("skok"); var t := 0.0; await tick(); await tick()
		while t < tmax:
			if na: x = na.global_position.x; z = na.global_position.z
			d = Vector3(x, 0, z) - pos(); d.y = 0; _move(d.normalized() * clampf(d.length() * 2.6, 0, 1)); await tick(); t += .0167
			if t > .4: Input.action_release("skok")
			if p().dead or ((p().is_on_floor() or p()._op > 0.0) and t > .15): break
		Input.action_release("skok"); stop(); while p().dead: await tick()
		for i in 4: await tick()
		if Vector2(pos().x - x, pos().z - z).length() < tol + .25 or na and p().is_on_floor() and absf(pos().y - na.global_position.y) < .3 and Vector2(pos().x - x, pos().z - z).length() < 1.1: return
		if vzdej and (Vector2(pos().x - s.x, pos().z - s.z).length() > 3.0 or att == 3): return
		if Vector2(pos().x - s.x, pos().z - s.z).length() > 1.2 or pos().y < s.y - .5:
			if leze: return
			await go(s.x, s.z)
	bad("nedoskočil na %.1f %.1f" % [x, z])
## Odraz od pružicí houby na x1,z1 a dopad na x2,z2.
func bounce(x1: float, z1: float, x2: float, z2: float, tmax := 9.0) -> void:
	if fail != "": return
	var t := 0.0; var up := false
	while true:
		var g := Vector3(x2, 0, z2) if up else Vector3(x1, 0, z1); var d := g - pos(); d.y = 0; _move(d.normalized() * clampf(d.length() * 2.6, 0, 1)); await tick(); t += .0167
		if not up and p().is_on_floor() and d.length() < 1.9: Input.action_press("skok")
		elif t > .3: Input.action_release("skok")
		if p().velocity.y > 8.5: up = true; Input.action_release("skok")
		if up and p().is_on_floor() and p().velocity.y < 1.0:
			if Vector2(pos().x - x2, pos().z - z2).length() < 1.1: break
			up = false; await go(x1 - (x2 - x1) * .4, z1 - (z2 - z1) * .4, .5)
		if p().dead: up = false
		if t > tmax: bad("odraz na %.1f %.1f" % [x2, z2]); break
	Input.action_release("skok"); stop(); for i in 3: await tick()
func throw_down() -> void: if p().held: await tap("pouzit"); await wait(.6)
## Nemá-li s kým bojovat, vrací se do středu arény.
func _vrat_se(v: Vec) -> void: var d := (v.global_position - pos()) * Vector3(1, 0, 1); _move(d.normalized() * .7 if d.length() > 1.5 else Vector3.ZERO); await tick()
func face(x: float, z: float) -> void: var d := Vector3(x, 0, z) - pos(); d.y = 0; _move(d.normalized() * .5); await tick(); await tick(); stop(); await tick()
func brush(x: float, z: float) -> void:
	if fail != "": return
	for i in 20: if p()._swing > 0: await tick()
	var dd := Vector2(x - pos().x, z - pos().z)
	if dd.length() > 1.5:
		var g := Vector2(x, z) - dd.normalized() * 1.4; var t := 0.0
		while t < 3.0 and Vector2(g.x - pos().x, g.y - pos().z).length() > .2: _move(Vector3(g.x - pos().x, 0, g.y - pos().z).limit_length(1.0)); await tick(); t += .0167   # náčrt už mohl ožít při odhánění kaňky a stát v cestě
	if L.things.any(func(t): return t is Nacrt and t.done and t.bar == t.p.barva and Vector2(t.global_position.x - x, t.global_position.z - z).length() < .7): return      # už je vybarvený
	stop(); await face(x, z); var c := _chce(x, z)
	if c != "" and p().color != c:
		if not p().ma(c): await _dober(c, Vector2(x, z)); return
		await vyber(c)
	await tap("stetec"); await wait(.4)
	if c != "" and _chce(x, z) != "" and _dob < 14: _dob += 1; await brush(x, z)      # zásah nebo úhyb mách přerušil
## Jedno mávnutí barvou c (nebo prázdnou skleničkou c) po věci v: barvu z ní vezme, nebo ji přidá.
func uprav(v: Vec, c: String) -> void:
	if fail != "": return
	var st: String = v.bar; var q := v.global_position; var a := {"p": 2.0, "g": 1.7}.get(st, 1.2) as float; var w := Vector2.INF
	for o: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]:
		var e := Vector2(q.x, q.z) + o * a; if L.is_floor(e.x, e.y) and absf(L.floor_at(e.x, e.y) - q.y) < .3 and e.distance_to(Vector2(pos().x, pos().z)) < w.distance_to(Vector2(pos().x, pos().z)): w = e
	if w == Vector2.INF: var e := Vector2(pos().x - q.x, pos().z - q.z); w = Vector2(q.x, q.z) + e.limit_length(a + .2)
	await go(w.x, w.y, .3)
	if not p().ma(c) and not p().prijme(c):      # má plno: barvu převezme kamarád, který má místo
		for h in L.hraci: if h != p() and h.prijme(c): var z: Dictionary = h.zas; h.zas = p().zas; p().zas = z; h.set_color(h.zas.keys()[0]); p().set_color(""); break
	for i in 6:
		if fail != "" or v.bar != st: return
		for k in 20: if p()._swing > 0: await tick()
		if i > 0: for k in 8: _move((v.global_position - pos()) * Vector3(1, 0, 1)); await tick()      # o krok blíž
		stop()
		await face(v.global_position.x, v.global_position.z); if p().color != c: p().vyber(c)
		await tick(); await tap("stetec"); await wait(.6)
	if v.bar == st: bad("nejde upravit %s barvou %s, paleta %s" % [st, c, p().zas])
## Barva, kterou potřebuje věc na x,z.
func _chce(x: float, z: float) -> String:
	for t in L.things:
		if (t is Nacrt and t.bar != t.p.barva or t is Brana and not t.open or t is Npc and not t.done) and t.p.has("barva") and Vector2(t.global_position.x - x, t.global_position.z - z).length() < .7 and absf(t.global_position.y - pos().y) < 1.7: return t.p.barva
	return ""
## Krátkým stiskem otevře paletu, zamíří na barvu c a páčku pustí.
func vyber(c: String) -> void:
	for i in 4:
		if p().color == c or fail != "" or p().dead: break
		stop(); await until(func(): return not p().frozen, 30.0, "paleta za rozhovoru"); await tap("paleta"); for k in 9: await tick()
		var v := Vector2.from_angle(Hrac.uhel(Hrac.KOLO.find(c)))
		for k in 9:
			for a in [["vpravo", v.x], ["vlevo", -v.x], ["nahoru", -v.y], ["dolu", v.y]]: if a[1] > .01: Input.action_press(a[0], a[1])
			await tick()
		stop(); for k in 3: await tick()
	if p().color != c: bad("paleta %s %s %s pal %.2f" % [c, p().color, p().zas, p().pal])
var _dob := 0
## Barva došla: vrátí se k nejbližším kalíškům a zpátky.
func _dober(c: String, k: Vector2) -> void:
	_dob += 1
	if _dob > 14: bad("nemá barvu " + c); return
	var o := pos(); await namichej(c); await go(o.x, o.z, .4); if fail == "" and p().ma(c): await brush(k.x, k.y)
func _kal(c: String) -> Vec:
	var k: Vec = null
	for v in L.things: if v is Kalisek and v.p.barva == c and absf(v.global_position.y - pos().y) < 1.5 and (k == null or v.global_position.distance_to(pos()) < k.global_position.distance_to(pos())): k = v
	if k == null: bad("chybí kalíšek " + c)
	return k
## Místo u věci, kde se dá stát.
func _strana(v: Vec) -> Vector2:
	var q := v.global_position; var b := Vector2(q.x, q.z + 1.1); var bd := 1e9
	for o: Vector2 in [Vector2(0, 1.1), Vector2(0, -1.1), Vector2(-1.1, 0), Vector2(1.1, 0)]:
		var w := Vector2(q.x, q.z) + o; var l := Vector2(pos().x, pos().z).distance_to(w)
		if L.is_floor(w.x, w.y) and absf(L.floor_at(w.x, w.y) - q.y) < .3 and l < bd and not L.things.any(func(t): return t != v and (t is Kalisek or t is Sokl) and Vector2(t.global_position.x, t.global_position.z).distance_to(w) < .7): bd = l; b = w
	return b
## Počká, až ostatní dojdou po stopě.
var preneseno := 0
func _spolu() -> void:
	var t := 0.0; var ok := func() -> bool: return L.hraci.all(func(h): return h == p() or not h.dead and h.is_on_floor() and h.global_position.distance_to(pos()) < 4.2)
	while t < 9.0 and not ok.call(): stop(); await tick(); t += .0167
	if ok.call(): return
	# stín neumí nastoupit na jedoucí plošinu, zkouška ho přenese a započítá to
	for h in L.hraci.slice(1): if h.global_position.distance_to(pos()) > 4.2: preneseno += 1; h.global_position = pos() + Vector3(0, .1, 0); h.velocity = Vector3.ZERO; stin().volno(h)
	await wait(.4)
func stin() -> Stin: return L.get_node_or_null("stin")
## Nabere, co chybí, a vybere barvu c. Ve více hráčích si druhý nabere druhou barvu a plácnou si.
## Namočí štětec rovnou v kalíšku barvy c, i když se dá namíchat.
func namoc(c: String) -> void:
	if fail != "": return
	if not p().ma(c): var k := _kal(c); if k: var w := _strana(k); await go(w.x, w.y); await face(k.global_position.x, k.global_position.z); await tap("stetec"); await wait(.4)
	await vyber(c)
func namichej(c: String, zbyva := 2) -> void:
	if fail != "": return
	if p().ma(c): await vyber(c); return
	await until(func(): return p().is_on_floor(), 3.0, "na zemi"); var z: Array = Game.Z_CEHO.get(c, [c])
	if z.size() == 1 or not Game.spoluprace():
		for q in z:
			if p().ma(q): continue
			var k := _kal(q); if k == null: return
			var w := _strana(k); await go(w.x, w.y); await face(k.global_position.x, k.global_position.z); await tap("stetec"); await wait(.4)
		if p().ma(c): await vyber(c)
		return
	var h := L.hraci[1]; var a := _kal(z[0]); var b := _kal(z[1]); if a == null or b == null: return
	await _spolu()
	if L.things.any(func(t): return is_instance_valid(t) and t is Pijak and (h.global_position.x - t.global_position.x) * (pos().x - t.global_position.x) < 0.0):      # ať nepřejde piják až s barvou
		stin().posli(h, pos().x + .8, pos().z); await until(func(): return stin().hotov(h), 8.0, "druhý hráč přes piják")
	for i in 4:
		if h.ma(z[1]) and p().ma(z[0]): break
		var wb := _strana(b)
		if not h.ma(z[1]): stin().posli(h, wb.x, wb.y, "stetec", b.global_position.x, b.global_position.z)
		if not p().ma(z[0]): var wa := _strana(a); await go(wa.x, wa.y); await face(a.global_position.x, a.global_position.z); await tap("stetec"); await wait(.4)
		await until(func(): return stin().hotov(h), 20.0, "druhý hráč u kalíšku " + z[1])
	if p().ma(z[0]): await vyber(z[0])
	# sejdou se stranou od věcí
	var m := Vector2(pos().x, pos().z); var bd := 1e9
	for i in range(-4, 5):
		for j in range(-4, 5):
			var q := Vector2(floorf(pos().x) + .5 + i, floorf(pos().z) + .5 + j); if not L.is_floor(q.x, q.y) or absf(L.floor_at(q.x, q.y) - pos().y) > .2: continue
			var n := 9.0; for t in L.things: if t.enabled and not t is Napoveda: n = minf(n, Vector2(t.global_position.x, t.global_position.z).distance_to(q) - t.reach)
			var s := q.distance_to(Vector2(pos().x, pos().z)) - minf(n, 2.6) * 4.0; if s < bd: bd = s; m = q
	var bo := .8 if L.is_floor(m.x + 1.4, m.y) and absf(L.floor_at(m.x + 1.4, m.y) - pos().y) < .2 else -.8; stin().posli(h, m.x + bo, m.y); await go(m.x, m.y); await until(func(): return stin().hotov(h), 15.0, "sraz")
	for i in 3: if not p().ma(c): await tap("pouzit"); await wait(.5)
	stin().volno(h)
	if not p().ma(c) and zbyva > 0: await wait(1.0); await namichej(c, zbyva - 1); return      # druhý si mezitím při boji namočil štětec jinam
	if not p().ma(c): bad("plácnutí %s: %s a %s, druhý %s, vzdál %.1f" % [c, p().zas, h.zas, h.global_position, p().global_position.distance_to(h.global_position)])
	else: await vyber(c)
## Přestřihne postavě nitky nebo jí vrátí barvu a počká, až domluví.
func osvobod(n: Npc, dx := 0.0, dz := 1.15) -> void:
	for i in 8: if fail == "" and not n.done: await go(n.global_position.x + dx, n.global_position.z + dz); await brush(n.global_position.x, n.global_position.z)
	await flag(n.id, 30.0); await until(func(): return not L.talking, 40.0)
## Čeká a drží při tom desku: když hráče něco odstrčí, vrátí se na ni.
func _drz(a: Vec, f: Callable, co: String) -> void:
	var t0 := L.time
	while fail == "" and not f.call():
		if L.time - t0 > 25.0: bad("vypršelo: " + co); return
		if Vector2(pos().x - a.global_position.x, pos().z - a.global_position.z).length() > .5 and not p().dead: await go(a.global_position.x, a.global_position.z)
		else: await tick()
## Dveře, které drží deska: jeden stojí na desce a druhý projde.
func dvere(x: float, z: float) -> void:
	if fail != "" or not Game.spoluprace(): return
	var g: Brana = null; for t in L.things: if t is Brana and t.has_meta("spolu") and Vector2(t.global_position.x - x, t.global_position.z - z).length() < 1.0: g = t
	if g == null: bad("nejsou dveře spolu"); return
	var a: Vec = g.get_meta("spolu")[0]; var b: Vec = g.get_meta("spolu")[1]; var w: Vector2 = g.get_meta("smer"); var o: Vector2 = Vector2(x, z) - g.get_meta("bok") * .7
	await go(a.global_position.x, a.global_position.z); await until(func(): return g.open, 5.0, "dveře"); await _spolu()
	for h in L.hraci.slice(1):
		var i := 0; var kon: Vector2 = Vector2(b.global_position.x, b.global_position.z) if h == L.hraci[1] else o + w * 2.7
		for q in [o - w * 1.7, o + w * 1.7, kon]: i += 1; stin().posli(h, q.x, q.y); await _drz(a, func(): return stin().hotov(h), "hráč u dveří, krok %d" % i)
	for q in [o - w * 1.7, o + w * 1.7, o + w * 2.8]: await go(q.x, q.y, .3)
	for h in L.hraci.slice(1): stin().volno(h)
func use(x: float, z: float) -> void:
	if fail != "": return
	await face(x, z); await tap("pouzit"); await wait(.35)
## Dojde k věci (z dané strany) a použije ji. off = odkud.
func at(v: Vec, dx := -1.0, dz := 0.0, brush_ := false) -> void:
	if v == null: return
	var q := v.global_position; await go(q.x + dx, q.z + dz); if brush_: await brush(q.x, q.z)
	else: await use(q.x, q.z)
func wait(s: float) -> void: var n := int(s * 60); for i in n: await tick()
func until(f: Callable, tmax := 20.0, m := "čekání") -> void:
	if fail != "": return
	var t := 0.0
	while not f.call():
		await tick(); t += .0167; await _fight()
		if t > tmax: bad("vypršelo: " + m); return
func flag(k: String, tmax := 12.0) -> void: await until(func(): return L.cond(k), tmax * (5.0 if Game.args.has("sceny") else 1.0), "příznak " + k)
## Tlačí bednu z místa (stojí za ní) n polí směrem dx,dz.
var _zn := 0
func push(b: Vec, dx: int, dz: int, n := 1) -> void:
	if fail != "" or b == null: return
	for i in n:
		var s := b.global_position; var te: bool = b is Bedna and b.tezka(); var st := 0.0; var t := 0.0
		if te:
			st = signf((pos().z - s.z) * absf(dx) + (pos().x - s.x) * absf(dz)); if st == 0.0: st = 1.0
			await _spolu(); var ko := pos(); stin().posli(L.hraci[1], ko.x + .6 * absf(dz) - dx * .6, ko.z + .6 * absf(dx) - dz * .6); await until(func(): return stin().hotov(L.hraci[1]), 12.0, "druhý k prvnímu"); stin().posli(L.hraci[1], s.x - dx * .95 - absf(dz) * .3 * st, s.z - dz * .95 - absf(dx) * .3 * st, "tlac", dx, dz); await until(func(): return stin().hotov(L.hraci[1]), 12.0, "druhý k bedně %s" % L.hraci[1].global_position)
		await go(s.x - dx * .95 + absf(dz) * .3 * st, s.z - dz * .95 + absf(dx) * .3 * st, .12)
		while b.global_position.distance_to(s) < .3 and t < 4.0: _move(Vector3(dx, 0, dz)); await tick(); t += .0167
		stop(); if te: stin().volno(L.hraci[1])
		if t >= 4.0 and te and _zn < 3: _zn += 1; await wait(1.0); await push(b, dx, dz, 1); _zn = 0; continue      # druhého zdržel nepřítel
		if t >= 4.0: bad("bedna nejde tlačit z %.1f %.1f" % [s.x, s.z]); return
		await until(func(): return not b.moving, 5.0, "bedna"); await wait(.05)
## Přitáhne bednu o n polí směrem dx,dz (stojí před ní a couvá).
func pull(b: Vec, dx: int, dz: int, n := 1) -> void:
	if fail != "" or b == null: return
	var s := b.global_position; await go(s.x + dx * .95, s.z + dz * .95, .12); await face(s.x, s.z); await tap("pouzit"); if p()._grab != b: bad("bedna nejde chytit"); return
	for i in n: var o := b.global_position; var t := 0.0; while b.global_position.distance_to(o) < .3 and t < 4.0: _move(Vector3(dx, 0, dz)); await tick(); t += .0167
	stop(); await until(func(): return not b.moving, 5.0, "tažení"); await tap("pouzit"); await wait(.1); if b.global_position.distance_to(s) < n - .3: bad("bedna nejde táhnout")
## Vyleze po listech stonku a skočí na x,z.
func climb(n: Vec, x: float, z: float) -> void:
	if fail != "": return
	var q := n.global_position; var d: Vector3 = n._smer(); var k: float = n._gh() * Nacrt.SCHODY
	for pokus in 3:
		await go(q.x - d.x * .5, q.z - d.z * .5, .35); await go(q.x + d.x * (k - .4), q.z + d.z * (k - .4), .4, 12.0)
		if pos().y > q.y + n._gh() - .4: await go(x, z); return
	bad("nevyšel po listech")
## Vyjede na gejzíru a skočí na x,z.
func lift(n: Vec, x: float, z: float) -> void:
	if fail != "": return
	var q := n.global_position; var h: float = n.p.get("h", 3.0)
	for pokus in 3:            # nepřítel ho může z gejzíru shodit
		var d := (pos() - q) * Vector3(1, 0, 1); d = d.normalized() * 1.7; await go(q.x + d.x, q.z + d.z); if fail != "": return
		await until(func(): return n._b.position.y < .5 or pos().y > q.y + h - .3, 12.0, "gejzír")
		if pos().y < q.y + .5: await jump(q.x, q.z, .3)
		var t := 0.0
		while pos().y <= q.y + h - .15 and t < 5.0: await tick(); t += get_physics_process_delta_time()
		if t < 5.0: break
		if pokus == 2: bad("gejzír nahoře"); return
	await jump(x, z)
## Svezení na plošině typu jízda: naskočí a počká na konec.
func ride(v: Vec, x: float, z: float) -> void:
	if fail != "": return
	await jump(v.global_position.x, v.global_position.z, .4); var e: Vector3 = v._pts[-1]; await until(func(): return v.global_position.distance_to(e) < .1, 60.0, "jízda"); await jump(x, z)
## Dojde k plošině, počká, až bude blízko (x0,z0), a skočí na ni; pak počká na místo (x1,z1) a skočí na (x,z).
func hop_on(v: Vec, x0: float, z0: float, x1: float, z1: float, x: float, z: float) -> void:
	if fail != "": return
	await until(func(): return Vector2(v.global_position.x - x0, v.global_position.z - z0).length() < .35, 40.0, "plošina"); await jump(v.global_position.x, v.global_position.z, .5, 3.0, v); await until(func(): return Vector2(v.global_position.x - x1, v.global_position.z - z1).length() < .35, 40.0, "plošina 2"); await jump(x, z)
## Vezme věc a položí ji na sokl nebo postavě (stojí u ní ze strany dx,dz).
func carry(v: Vec, cesta_: Array, s: Vec, dx := 0.0, dz := 1.1, ko: Vec = null, kz := 0.0) -> void:
	for pokus in 6:
		if fail != "": return
		var q := v.global_position; var i0 := 0; var bd := 1e9
		for i in cesta_.size():
			var l := Vector2(cesta_[i][0] - q.x, cesta_[i][1] - q.z).length()
			if pokus > 0 and l < bd: bd = l; i0 = i
		var sz := 1.0 if absf(L.floor_at(q.x, q.z + 1.35) - q.y) < .3 else -1.0
		if p().held != v: await go(q.x - .1, q.z + sz, .35); await use(v.global_position.x, v.global_position.z)
		if p().held != v: await wait(.5); continue
		for i in range(i0, cesta_.size()):
			if p().held != v: break
			if cesta_[i].size() > 2: await gap(ko, kz)
			await go(cesta_[i][0], cesta_[i][1], .35)
		if p().held != v: continue      # upustil ji po zásahu
		await go(s.global_position.x + dx, s.global_position.z + dz)
		if p().held != v: continue
		await use(s.global_position.x, s.global_position.z); await wait(.4)
		if v.used or not v.enabled: return
	bad("nedonesl věc")
## Počká, až valící se věc projede přes čáru z a vzdaluje se.
func gap(v: Vec, z: float) -> void:
	if fail != "" or v == null: return
	var last := [v.global_position.z]
	await until(func(): var q: float = v.global_position.z; var ok := absf(q - z) > absf(last[0] - z) and absf(q - z) > 1.2; last[0] = q; return ok, 15.0, "koule")
## Namíchá barvu c.
func mix(c: String, _ka := {}, _dz := 1.1) -> void: await namichej(c)
## Otáčí zrcadlem, dokud nemá natočení a.
func turn(z: Vec, a: int, dx := 0.0, dz := 1.2) -> void:
	if fail != "" or z == null: return
	await go(z.global_position.x + dx, z.global_position.z + dz)
	for i in 8:
		if z.a == a: return
		await use(z.global_position.x, z.global_position.z)
	if z.a != a: bad("zrcadlo")
## Dojde k houbám a zopakuje melodii.
func melody(m: Melodie) -> void:
	if fail != "" or m == null: return
	await go(m.global_position.x, m.global_position.z + 2.0, .6); var k := 0
	while not m.done and fail == "":
		k += 1
		if k > 5: bad("melodie"); return
		await until(func(): return not m.p.get("_prvni", true) or m.done, 4.0, "ukázka"); await until(func(): return not m.playing, 15.0, "konec ukázky")
		for n in m.seq():
			if m.playing: break
			var z: Vec = m.bells[n]; await go(z.position.x, z.position.z + 1.0); await until(func(): return m.i == 0 or not m.playing, 15.0); await brush(z.position.x, z.position.z)
		await wait(1.0)
func crouch(on: bool) -> void:
	if on: Input.action_press("drep")
	else: Input.action_release("drep")
	await wait(.15)
func paint_with(c: String) -> void: p().set_color(c)     # jen pro ladění
func release() -> void: for a in ["vlevo", "vpravo", "nahoru", "dolu", "skok", "drep", "stetec", "pouzit", "paleta"]: Input.action_release(a)
## Obecná strategie na bosse.
func boss(b: Boss, tmax := 240.0) -> void:
	if fail != "": return
	var t0 := L.time
	while fail == "" and is_instance_valid(b) and not b.dead:
		if L.time - t0 > tmax: bad("boss"); return
		if p().dead or p().frozen: await tick(); continue
		var out := (b.c - pos()) * Vector3(1, 0, 1)
		if out.length() > b.ar + 1.0: _move(Vector3(0, 0, signf(out.z)) if absf(out.z) > .5 else Vector3(signf(out.x), 0, 0)); await tick(); continue
		var d := b.global_position - pos(); d.y = 0
		var ut := _utek()
		if ut != Vector3.ZERO: _move(ut); await tick(); continue
		if b is BossVodnik:
			var s: Strela = null; for e in L.enemies: if is_instance_valid(e) and e is Strela and not e.back: s = e
			if s and s.global_position.distance_to(pos()) < 2.0: _move((s.global_position - pos()).normalized() * .5); await tick(); stop(); await tap("stetec")
			elif await _fight(): pass
			else: var g := L.floor_pos(b.c); var q: Vector3 = Vector3(b.p.stred[0], 0, b.p.stred[1]) - pos(); q.y = 0; _move(q.limit_length(1.0) if q.length() > .5 else Vector3.ZERO); await tick()
			continue
		if b is BossDrak:
			if p().held: 
				if d.length() > 4.2: _move(d.normalized()); await tick()
				else: await face(b.global_position.x, b.global_position.z); await tap("pouzit"); await wait(.5)
			else:
				var n: Nosit = null; for v in L.things: if v is Nosit and v.enabled and v.key == "krystal" and (n == null or v.global_position.distance_to(pos()) < n.global_position.distance_to(pos())): n = v
				if n:
					var e := n.global_position - pos(); e.y = 0
					if e.length() > 1.0: _move(e.normalized()); await _dodge(); await tick()
					else: await face(n.global_position.x, n.global_position.z); await tap("pouzit"); await wait(.2)
				else: _move(-d.normalized() if d.length() < 4.5 else d.cross(Vector3.UP).normalized() * .7); await _dodge(); await tick()
			continue
		var need := "" 
		if b is BossKral and b.faze() == 2:
			if not (p().color == "b" or p().color == "" and p().saje == "b"): p().vyber("b"); await tick()
		elif b is BossKral: need = "o"
		if b is BossKankal: need = b.want
		if need != "" and p().color != need: await _mix(need); continue
		if b.weak > .4:
			if d.length() > b.radius + .75: _move(d.normalized()); await tick()
			else: await face(b.global_position.x, b.global_position.z); await tap("stetec"); await wait(.3)
		else:
			if await _fight(): continue
			var side := d.cross(Vector3.UP).normalized(); var g := side * .8 - d.normalized() * (1.0 if d.length() < 4.0 else -.1); var o := pos() + g.normalized() * .8; if o.distance_to(b.c) > b.ar - 1.0 or not L.is_floor(o.x, o.z): g = (b.c - pos()) * Vector3(1, 0, 1) + side * 2.0
			_move(g.normalized()); await _dodge(); await tick()
	stop(); await wait(.5)
## Kam utéct z pruhu, který vzplane, nebo z kruhu, ze kterého vytryskne voda.
func _utek() -> Vector3:
	var pr := L.get_children().filter(func(v): return v is Pruh)
	if pr.any(func(v): return v.uvnitr(pos(), .3)):
		for i in range(1, 14):
			for s in [-1, 1]: var q := pos() + Vector3(0, 0, s * i * .5); if L.is_floor(q.x, q.z) and not pr.any(func(v): return v.uvnitr(q, .3)): return Vector3(0, 0, s)
	for v in L.get_children():
		if v is Vytrysk: var q: Vector3 = pos() - v.global_position; q.y = 0; if q.length() < 1.3: return q.normalized() if q.length() > .1 else Vector3.RIGHT
	return Vector3.ZERO
func _dodge() -> void:
	for v in L.get_children():
		if is_instance_valid(v) and v is Vlna:
			var q: Vector3 = pos() - v.global_position; q.y = 0; var gap: float = q.length() - v.r
			if gap > 0 and gap < v.v * .24 and p().is_on_floor():
				Input.action_press("skok")
				for i in 12: await tick()
				Input.action_release("skok")
func _mix(c: String) -> void:
	if p().ma(c): await vyber(c); return
	if Game.spoluprace() and Game.Z_CEHO.has(c): await namichej(c); return
	var nxt := ""; for q in Game.Z_CEHO.get(c, [c]): if not p().ma(q): nxt = q
	var k := _kal(nxt); if k == null: return
	var d := k.global_position - pos(); d.y = 0
	if d.length() > 1.3: _move(d.normalized()); await _dodge(); await tick()
	else: await face(k.global_position.x, k.global_position.z); await tap("stetec"); await wait(.25)
## Přeběhne od úkrytu k úkrytu, když je stín ruky dost daleko a neblíží se.
## Cukr, káva, limonáda: jde se, jen když jsou oči zavřené.
func cukr(c: Cukr, body: Array) -> void:
	for q in body:
		var t0 := L.time
		while fail == "" and Vector2(q[0] - pos().x, q[1] - pos().z).length() > .4:
			if L.time - t0 > 60.0: bad("cukr"); return
			if c.zavrene() and not p().frozen: _move(Vector3(q[0] - pos().x, 0, q[1] - pos().z).normalized())
			else: stop()
			await tick()
		stop()
func hledac(h: Hledac, body: Array, drep := false) -> void:
	for q in body:
		if fail != "": return
		var c := Vector2(q[0], q[1]); var last := [1e9]; var r: float = h.r + .6
		await until(func():
			var s := Vector2(h._cil.x, h._cil.z); var a := Vector2(pos().x, pos().z); var d := s.distance_to(Geometry2D.get_closest_point_to_segment(s, a, c)); var bliz: bool = d < last[0] - .001; last[0] = d
			return not h.bezi or d > r + (4.6 if bliz else .4), 40.0, "ruka")
		if drep and q != body[-1]: await go(q[0] - 1.7, q[1], .3); await crouch(true); await go(q[0], q[1], .3, 20.0)
		else: await go(q[0], q[1], .3)
		if drep and q != body[-1]:
			await until(func(): return not h.bezi or absf(h._cil.x - pos().x) > r + 2.0 and Vector2(h._cil.x - q[0] - 1.6, h._cil.z - q[1]).length() > r + 1.4, 40.0, "ruka"); await go(q[0] + 1.7, q[1], .3, 20.0); await crouch(false)
## Uteče po trase honičky.
func hon(h: Hon) -> void:
	for i in range(1, h.body.size()): await go(h.body[i].x, h.body[i].z, .7)
func vlak(v: Vlak) -> void:
	await until(func(): return v.m.visible, 10.0); await wait(.5); await jump(v.global_position.x, v.global_position.z, .5); stop(); var dr := false
	var cek := 0.0
	while cek < 5.0 and not L.hraci.all(func(h): return h.dead or v.na(h)): await tick(); cek += .0167
	for h in L.hraci.slice(1): if not h.dead and not v.na(h): preneseno += 1; h.global_position = pos() + Vector3(0, .1, 0); h.velocity = Vector3.ZERO; stin().volno(h)
	while fail == "" and not v.hotovo:
		var c := false
		for e in v._vet:
			var d: float = e[1] - pos().x
			if e[2] == "nahore" and d < 1.8 and d > -.6: c = true
			if e[2] == "dole" and d > .1 and (d < v.v * .32 + .1 or v.ceka > .2 and d < .9) and p().is_on_floor(): await tap("skok")
		if c != dr: dr = c; await crouch(c)
		await tick()
		if v.bezi == false and not v.hotovo and v._cek <= 0.0: await go(v.global_position.x, v.global_position.z, .5); stop()
	if dr: await crouch(false)
## Přestřihá nitky visícímu kamarádovi.
func visi(v: Visici) -> void:
	await until(func(): return v._tu, 10.0); await wait(3.2)
	for i in 6: if not v.done: await at(v, 0, 1.0, true); await wait(.4)
	await flag(v.id); await until(func(): return not L.talking, 60.0)
## Finále: uhýbá rukám a padajícím písmenům, zaseknutou ruku šlehne.
func ruce(k: Konec) -> void:
	var t0 := L.time
	while fail == "" and k.bezi:
		if L.time - t0 > 240.0: bad("ruce"); return
		if p().dead or p().frozen: await tick(); continue
		var c: RukaBoj = null; for r in k.ruce: if not r.dead and r.st == "zasek": c = r
		if c:
			var d := c.global_position - pos(); d.y = 0
			if d.length() > 1.7: _move(d.normalized()); await _dodge(); await tick()
			else: await face(c.global_position.x, c.global_position.z); await tap("stetec"); await wait(.25)
		else:
			var g := Vector3.ZERO; for r in k.ruce: if not r.dead: var d: Vector3 = pos() - r._g; d.y = 0; if d.length() < 3.4: g += d.normalized()
			var s := (k.c - pos()) * Vector3(1, 0, 1); g += s.normalized() * clampf(s.length() / 5.0, 0, 1.4); _move(g.limit_length(1.0)); await _dodge(); await tick()
	stop(); await wait(.3)
