class_name Rybolov
extends RefCounted
## Kde ryby jsou, jestli berou a jak se brání na vlasci. Bez obrazu, aby šlo všechno zkoušet samostatně.

var w: World
var dno: Dno
var rng := RandomNumberGenerator.new()
var t := 0.0
var doba := 1
var pocasi := 1.0
var _cely := {}
var _seed := 0
var klid := {} # místa, kde se právě chytalo: ryby jsou opatrnější

const BUNKA := 70.0

func setup(world: World, d: Dno, s := -1) -> void:
	w = world
	dno = d
	_seed = s if s >= 0 else randi() % 100000
	rng.seed = _seed * 7919 + 13
	doba = Ryby.doba(w)
	# zamračeno a slabý déšť rybám prospívá, bouře ne
	var rain: float = w.weather.get("rain", 0.0)
	pocasi = 0.92 + 0.22 * float(w.weather.get("over", 0.0)) + 0.12 * minf(rain, 0.6) - 0.35 * maxf(rain - 0.75, 0.0)

# ---------- hejna ----------
## Vhodnost místa pro druh podle hloubky a dna
func _misto(id: String, h: float, pov: String) -> float:
	var d: Dictionary = Ryby.DB[id]
	var a: float = d.hl[0]
	var b: float = d.hl[1]
	var k := 1.0
	if h < a: k = exp(-(a - h) / (1.0 + a * 0.25))
	elif d.vr == "dno" and h > b: k = exp(-(h - b) / (3.0 + b * 0.25))
	elif h > b * 3.0: k = 0.55 # ve volné vodě nad velkou hloubkou je ryb méně
	if not (d.dno as Array).is_empty(): k *= 1.35 if pov in d.dno else 0.6
	return k

func _bunka(cx: int, cz: int) -> Array:
	var key := Vector2i(cx, cz)
	if _cely.has(key): return _cely[key]
	if _cely.size() > 900: _cely.clear()
	var o: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = hash([cx, cz, _seed])
	for i in 3:
		var p := Vector2((cx + r.randf()) * BUNKA, (cz + r.randf()) * BUNKA)
		var h := dno.hloubka(p.x, p.y)
		var u := r.randf()
		var u2 := r.randf()
		var u3 := r.randf()
		var u4 := r.randf()
		if h < 0.8: continue
		var pov := dno.povaha(p.x, p.y)
		var sv := dno.voda(p.x, p.y)
		if sv.is_empty(): sv = {name = "", kind = "jezero", depth = h, area = 0.05}
		# hrany, kameny a rostliny drží ryby, prázdná hlubina ne
		var hust := 0.34 + 0.9 * clampf(dno.sklon(p.x, p.y), 0.0, 0.5) + (0.22 if pov in ["rostliny", "kameny"] else 0.0) - (0.12 if h > 90.0 else 0.0)
		if u > hust: continue
		var l := Ryby.druhy(w.region.id, sv)
		var id := _vyber(l, h, pov, u2)
		if id == "": continue
		var d: Dictionary = Ryby.DB[id]
		var hl: float
		match str(d.vr):
			"dno": hl = maxf(h - 0.4 - u3 * minf(1.6, h * 0.1), 0.3)
			"hladina": hl = minf(0.4 + u3 * 3.2, h * 0.7)
			_: hl = clampf(lerpf(maxf(float(d.hl[0]), 0.8), minf(float(d.hl[1]), h), pow(u3, 1.3)), 0.6, h * 0.94)
		var n := maxi(1, int(round(float(d.h) * (0.35 + 1.1 * u4))))
		o.append({d = id, p = p, h = hl, n = n, f = r.randf() * TAU, id = key * 4 + Vector2i(i, 0), kg = Ryby.vaha(id, r)})
	_cely[key] = o
	return o

func _vyber(l: Array[String], h: float, pov: String, u: float) -> String:
	var s := 0.0
	var ws: Array[float] = []
	for id in l:
		var k := float(Ryby.DB[id].vz) * _misto(id, h, pov)
		if k < 0.02: k = 0.0
		ws.append(k)
		s += k
	if s <= 0.0: return ""
	u *= s
	for i in l.size():
		u -= ws[i]
		if u <= 0.0: return l[i]
	return l[-1]

func poloha(s: Dictionary) -> Vector2:
	return (s.p as Vector2) + Vector2(sin(t * 0.013 + s.f), cos(t * 0.011 + s.f * 1.7)) * 14.0

## Hejna do vzdálenosti r
func hejna(x: float, z: float, r: float) -> Array:
	var o: Array = []
	for cz in range(floori((z - r - 14.0) / BUNKA), floori((z + r + 14.0) / BUNKA) + 1):
		for cx in range(floori((x - r - 14.0) / BUNKA), floori((x + r + 14.0) / BUNKA) + 1):
			for s: Dictionary in _bunka(cx, cz):
				if poloha(s).distance_to(Vector2(x, z)) < r and int(klid.get(s.id, 0)) < s.n: o.append(s)
	return o

# ---------- záběr ----------
## l = {x, z, h (hloubka nástrahy), dno, v (rychlost vedení), tech, na (nástraha), ziva (kývání prutem)}
func chut(id: String, l: Dictionary, hl_hejna := -1.0) -> float:
	var d: Dictionary = Ryby.DB[id]
	var k: float = d.na.get(Vybava.druh(l.na), 0.03)
	var v: float = l.v
	if v < float(d.r[0]): k *= maxf(0.25, 1.0 - (float(d.r[0]) - v) * 1.4)
	elif v > float(d.r[1]): k *= maxf(0.05, 1.0 - (v - float(d.r[1])) * 1.6)
	if l.tech == "vertikal": k *= 0.35 + 0.75 * clampf(float(l.get("ziva", 0.0)), 0.0, 1.0)
	var h: float = l.h
	var hd: float = l.dno
	match str(d.vr):
		"dno": k *= exp(-pow(maxf(hd - h - 0.8, 0.0) / (1.6 + hd * 0.05), 2.0))
		"hladina": k *= exp(-pow(maxf(h - 3.0, 0.0) / 3.5, 2.0))
		_:
			var c := hl_hejna if hl_hejna >= 0.0 else clampf(h, d.hl[0], d.hl[1])
			k *= exp(-pow((h - c) / (2.2 + c * 0.16), 2.0))
	k *= d.cas[doba]
	return k

## Pravděpodobnost záběru za sekundu a podíl druhů
func sance(l: Dictionary) -> Dictionary:
	var o := {sum = 0.0, l = []}
	if float(l.dno) < 0.4: return o
	var vid: float = Vybava.vlasec().vid * [0.55, 1.0, 0.25][doba]
	var opat := 1.0 - 0.45 * vid
	var vab := Vybava.konec("vabeni")
	var at := Vector2(l.x, l.z)
	var R := 26.0
	for s: Dictionary in hejna(l.x, l.z, R):
		var k := chut(s.d, l, s.h) * (1.0 - 0.6 * poloha(s).distance_to(at) / R)
		k *= 0.55 + 0.25 * log(1.0 + float(s.n))
		k *= 1.0 / (1.0 + 0.8 * int(klid.get(s.id, 0)))
		if k > 0.004: o.l.append([k * 0.17, s.d, s])
	var pov: String = l.get("pov", dno.povaha(l.x, l.z))
	var sv := dno.voda(l.x, l.z)
	if sv.is_empty(): sv = {name = "", kind = "jezero", depth = l.dno, area = 0.05}
	for id in Ryby.druhy(w.region.id, sv):
		var k := chut(id, l) * _misto(id, l.dno, pov) * float(Ryby.DB[id].vz)
		if k > 0.004: o.l.append([k * 0.021, id, {}])
	for e: Array in o.l:
		e[0] *= opat * pocasi * vab * float(l.get("trp", 1.0))
		o.sum += e[0]
	var mez := 0.16 * vab
	if o.sum > mez: # víc ryb u nástrahy nezkrátí čekání donekonečna
		var f: float = mez / o.sum
		for e: Array in o.l: e[0] *= f
		o.sum = mez
	return o

## Ryba, která vezme nástrahu; prázdné, když zatím nic
func zaber(l: Dictionary, dt: float) -> Dictionary:
	var s := sance(l)
	if s.sum <= 0.0 or rng.randf() > 1.0 - exp(-s.sum * dt): return {}
	return vyber(s, l)

func vyber(s: Dictionary, l: Dictionary) -> Dictionary:
	var lg := _legenda(l)
	if not lg.is_empty(): return lg
	var u: float = rng.randf() * float(s.sum)
	for e: Array in s.l:
		u -= e[0]
		if u > 0.0: continue
		var id: String = e[1]
		var vel: float = Vybava.NASTRAHY[l.na].vel
		var kg := Ryby.vaha(id, rng, vel - 0.4)
		if not (e[2] as Dictionary).is_empty():
			kg = lerpf(float(e[2].kg), kg, 0.65)
			klid[e[2].id] = int(klid.get(e[2].id, 0)) + 1
		return {druh = id, kg = kg, legenda = "", h = l.h}
	return {}

func _legenda(l: Dictionary) -> Dictionary:
	for g: Dictionary in Ryby.LEGENDY:
		if g.r != w.region.id: continue
		if g.v != "" and dno.jmeno(l.x, l.z) != g.v: continue
		if g.cas != "" and Ryby.DOBY[doba] != g.cas: continue
		if not Vybava.druh(l.na) in g.na: continue
		if l.dno < float(g.hl[0]) or l.dno > float(g.hl[1]) * 1.6: continue
		var had: bool = Vybava.st().legendy.has(g.id)
		if rng.randf() < (0.012 if had else 0.05): return {druh = g.d, kg = g.kg * rng.randf_range(0.93, 1.0) if had else float(g.kg), legenda = g.id, h = l.h}
	return {}

# ---------- zdolávání ----------
class Boj extends RefCounted:
	var r := {}       # druh, kg, legenda
	var d := {}
	var ry: Rybolov
	var p := Vector3.ZERO    # poloha ryby, y je pod hladinou záporné
	var v := Vector3.ZERO
	var hlad := 0.0          # výška hladiny
	var L := 10.0            # odvinutý vlasec
	var T := 0.0             # napětí v kg
	var brzda := 0.5         # nastavení brzdy 0..1
	var stam := 1.0
	var drzi := 1.0          # jak snadno se háček uvolní, lepší háčky méně
	var hak := 1.0           # jak dobře háček drží
	var poskoz := 0.0        # namáhání vlasce
	var F0 := 1.0            # největší tah ryby v kg
	var vm := 2.0            # největší rychlost
	var faze := "vypad"
	var ft := 1.5
	var smer := Vector3.FORWARD
	var strana := 1.0
	var skok := 0.0          # čas ve vzduchu
	var vys := 0.0           # výška nad hladinou při skoku
	var _vy := 0.0
	var uvaz := 0.0
	var uvizla := false
	var volno := 0.0
	var protaceni := 0.0     # rychlost odvíjení přes brzdu
	var hloub := 10.0
	var cas := 0.0
	var L0 := 10.0
	var skoku := 0
	var nejdal := 0.0
	var udalosti: Array[String] = []

	func setup(rl: Rybolov, ryba: Dictionary, at: Vector3, hl: float, delka: float, kvalita: float) -> void:
		ry = rl
		r = ryba
		d = Ryby.DB[r.druh]
		p = at
		hlad = hl
		L = maxf(delka, 0.5)
		L0 = L
		hak = kvalita
		drzi = Vybava.konec("hacek")
		F0 = Ryby.tah(r.druh, r.kg)
		vm = 1.1 + 0.95 * float(d.sila) * pow(float(r.kg), 0.17)
		if r.legenda != "": F0 *= 1.08
		faze = "vypad"
		ft = 1.2 + ry.rng.randf() * 1.2

	func konec_brzdy() -> float: return brzda * brzda * float(Vybava.navijak().brzda)

	## i = {nav: 0..1, volno: bool, prut: Vector2 (x do strany, y zdvih)}, tip = špička prutu, pravo = směr doprava od rybáře
	func step(dt: float, i: Dictionary, tip: Vector3, pravo: Vector3) -> void:
		cas += dt
		udalosti.clear()
		var rl := ry.rng
		var vl := Vybava.vlasec()
		var li := p - tip
		var dist := maxf(li.length(), 0.01)
		var od := li / dist
		hloub = ry.dno.hloubka(p.x, p.z)
		# pružnost: vlasec podle délky a ohyb prutu
		var kk := float(vl.kg) / (0.55 + 0.018 * float(vl.pr) * minf(L, 120.0) + 0.38 * float(Vybava.prut().d))
		var D := konec_brzdy()
		var s := dist - L
		T = maxf(s, 0.0) * kk
		protaceni = 0.0
		if i.volno:
			var pr := minf(maxf(s, 0.0) * 8.0 * dt + 1.2 * dt, 6.0 * dt)
			L += pr
			protaceni = pr / dt if T > 0.05 else 0.0
			T = minf(T, 0.15 * float(vl.kg))
		elif T > D:
			var pr := (T - D) / kk * minf(12.0 * dt, 1.0)
			L += pr
			protaceni = pr / dt
			T = lerpf(T, D, minf(12.0 * dt, 1.0))
		if i.nav > 0.0 and not i.volno:
			var ucin := clampf(1.0 - T / maxf(D * 1.05, 0.05), 0.0, 1.0)
			L = maxf(L - float(Vybava.navijak().v) * float(i.nav) * (0.35 + 0.65 * ucin) * (1.0 + L / 60.0) * dt * (1.0 if T < D * 0.98 else 0.12), 1.4)
		nejdal = maxf(nejdal, L)
		if L > float(Vybava.navijak().m):
			udalosti.append("dosel")
			return
		_ryba(dt, i, od, dist, pravo)
		_vlasec(dt, i, float(vl.kg), float(vl.zub))

	func _faze() -> void:
		var rl := ry.rng
		var st: Array = d.st
		var k := 0.25 + 0.75 * stam
		var hl := -(p.y - hlad)
		var m := {
			skok = float(st[0]) * 1.3 * k * (1.0 if hl < 5.0 else 0.0) * (1.0 if stam > 0.15 else 0.0),
			dolu = float(st[1]) * (0.5 + 0.8 * stam),
			vypad = float(st[2]) * 1.0 * k,
			tah = float(st[3]) * 1.3 * k,
			strana = 0.55, k_lodi = 0.28 + 0.15 * float(st[2]), klid = 0.25 + 1.1 * (1.0 - stam)}
		var sum := 0.0
		for q: String in m: sum += m[q]
		var u := rl.randf() * sum
		for q: String in m:
			u -= m[q]
			if u <= 0.0:
				faze = q
				break
		ft = {skok = 1.6, dolu = 3.2, vypad = 1.5, tah = 4.5, strana = 3.5, k_lodi = 1.9, klid = 2.2}[faze] * rl.randf_range(0.7, 1.4)
		if rl.randf() < 0.55: strana = -strana
		if faze == "vypad" or faze == "tah": udalosti.append("vypad")

	func _ryba(dt: float, i: Dictionary, od: Vector3, dist: float, pravo: Vector3) -> void:
		var rl := ry.rng
		ft -= dt
		if ft <= 0.0 and skok <= 0.0: _faze()
		var hl := hlad - p.y
		var vod := Vector3(od.x, 0, od.z).normalized()
		var bok := vod.cross(Vector3.UP) * strana
		var usil := 0.35 + 0.65 * stam
		var c := vod
		match faze:
			"skok":
				c = (vod * 0.5 + bok * 0.5 + Vector3.UP * 1.6).normalized()
				usil *= 1.15
				if skok <= 0.0 and hl < 0.35:
					skok = 0.01
					skoku += 1
					_vy = clampf(vm * 1.15, 2.2, 5.6) * (0.55 + 0.45 * stam)
					udalosti.append("skok")
			"dolu": c = (vod * 0.55 + bok * 0.3 + Vector3.DOWN * 1.1).normalized()
			"vypad":
				c = (vod * 0.9 + bok * 0.6 + Vector3.DOWN * 0.2).normalized()
				usil *= 1.35
			"tah": c = (vod + bok * 0.35 + Vector3.DOWN * 0.12).normalized()
			"strana":
				c = (bok + vod * 0.25).normalized()
				usil *= 0.75
			"k_lodi":
				c = (-vod + bok * 0.3).normalized()
				usil *= 0.55
			"klid":
				c = (vod * 0.4 + bok * 0.3 + Vector3.DOWN * 0.15).normalized()
				usil *= 0.28
		# tah prutu do strany proti směru ryby ji otáčí a víc unaví
		var tlak: float = -float(i.prut.x) * signf(pravo.dot(bok)) # + proti rybě
		var m := maxf(float(r.kg), 0.15) * 1.9
		if skok > 0.0:
			skok += dt
			_vy -= 9.81 * dt
			vys += _vy * dt
			p += Vector3(v.x, 0, v.z) * dt
			p.y = hlad
			# při skoku se napnutým vlascem háček snadno vytrhne
			if T > 0.35 * F0 and float(i.prut.y) > -0.25: hak -= drzi * dt * 0.32
			if vys <= 0.0 and _vy < 0.0:
				skok = 0.0
				vys = 0.0
				p.y = hlad - 0.4
				ft = 0.0
				stam = maxf(stam - 0.05, 0.0)
				udalosti.append("dopad")
			return
		if uvizla:
			v = Vector3.ZERO
			if T < 0.25 * F0: volno += dt
			else:
				volno = maxf(volno - dt, 0.0)
				if T > 0.8 * F0 and rl.randf() < dt * 0.25: poskoz += 0.35
			if volno > 1.8:
				uvizla = false
				uvaz = 0.0
				volno = 0.0
				faze = "strana"
				ft = 3.0
				udalosti.append("uvolnen")
			return
		var F := F0 * usil
		var a := (c * F - od * T) * 9.81 / m
		var c2 := F0 * 9.81 / m / (vm * vm)
		v += a * dt
		if od.y < -0.6: c2 *= lerpf(0.16, 1.0, stam) # unavená ryba tažená vzhůru klade menší odpor
		v -= v * minf(v.length() * c2 * dt, 0.9)
		p += v * dt
		p.y = clampf(p.y, hlad - maxf(hloub - 0.25, 0.3), hlad - 0.12)
		if ry.dno.hloubka(p.x, p.z) < 0.45: # mělčina ji obrátí zpátky
			p -= v * dt * 1.5
			v = -v * 0.5
			strana = -strana
		# únava
		var prace := clampf(T / F0, 0.0, 1.6)
		var vydrz := 15.0 * float(d.vyt) * pow(float(r.kg), 0.36)
		if prace > 0.12: stam -= dt / vydrz * (0.25 + 1.1 * prace) * (1.0 + 0.45 * float(Vybava.prut().paka) * clampf(tlak, 0.0, 1.0)) * (1.25 if faze in ["vypad", "tah"] else 1.0)
		else: stam += dt * 0.022
		if hloub > 50.0 and v.y > 0.1: stam -= v.y * dt / 110.0 # změna tlaku rybu z hloubky unaví
		stam = clampf(stam, 0.0, 1.0)
		if tlak > 0.4 and T > 0.25 * F0 and rl.randf() < dt * 0.5: strana = -strana
		# úkryt u dna
		var pov := ry.dno.povaha(p.x, p.z)
		if pov in ["rostliny", "kameny", "skala"] and hloub - (hlad - p.y) < 0.8 and faze in ["dolu", "tah", "strana"] and stam > 0.25 and cas > 4.0:
			uvaz += dt * (0.30 if pov == "rostliny" else 0.16) * (0.4 if tlak > 0.4 or float(i.prut.y) > 0.5 else 1.0)
			if uvaz > 1.0:
				uvizla = true
				volno = 0.0
				udalosti.append("uvizla")
		else: uvaz = maxf(uvaz - dt * 0.4, 0.0)

	func _vlasec(dt: float, i: Dictionary, kg: float, zub: float) -> void:
		var x := T / kg
		if x > 0.92: poskoz += (x - 0.86) * dt * 2.4 * float(Vybava.navijak().chod)
		else: poskoz = maxf(poskoz - dt * 0.03, 0.0)
		if x > 1.55 or poskoz > 1.0 or T > float(Vybava.prut().zat) * 1.7:
			udalosti.append("praskl")
			return
		if r.druh in ["stika", "lufara", "barakuda", "makrela_kralovska"] and ry.rng.randf() < dt * 0.0045 * (1.0 - zub):
			udalosti.append("prekousla")
			return
		# povolený vlasec nechá háček vypadnout
		if T < minf(0.05 * F0, 0.12) and skok <= 0.0 and not uvizla:
			volno += dt
			if volno > 1.1: hak -= drzi * dt * 0.09
		elif not uvizla: volno = 0.0
		if T > F0 * 1.6: hak -= drzi * dt * 0.04 * minf(T / F0 - 1.6, 1.5)
		if hak <= 0.0: udalosti.append("vypadla")

	## Ryba u člunu, kterou jde podebrat
	func u_clunu(c: Vector3) -> bool:
		return Vector2(p.x - c.x, p.z - c.z).length() < 3.6 and hlad - p.y < 1.3 and skok <= 0.0 and stam < 0.55 and not uvizla

	func podebrat() -> bool:
		var vel := 1.0 + 0.5 * int(Vybava.st().clun.podberak)
		if stam < 0.22 + 0.06 * vel or ry.rng.randf() < 0.45 * vel * (1.0 - stam): return true
		faze = "vypad"
		ft = 1.6
		hak -= drzi * 0.12
		stam = minf(stam + 0.08, 1.0)
		udalosti.append("vypad")
		return false
