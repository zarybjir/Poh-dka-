class_name Provoz
extends Node3D
## Přátelský letecký provoz ve volném letu: cvičné okruhy u letiště, formace, letoun, který se k hráči přidá,
## a kondenzační stopy dopravních letadel. Letouny se připraví při načítání a za letu se jen znovu používají.
## Nejsou cílem ani překážkou, hráči se samy vyhýbají.

class Stroj extends Node3D:
	var vel := Vector3.ZERO
	var gone := true      # mimo dohled, neslyší se a nekreslí
	var role := ""        # okruh, host, formace, clen
	var stav := "ceka"    # ceka, let, finale, draha, odlet, spolu
	var kurz := 0.0       # 0 = sever (-Z), kladně doprava
	var sklon := 0.0
	var naklon := 0.0
	var v := 50.0
	var chce_v := 50.0
	var vmax := 120.0
	var i := 0            # bod okruhu
	var cil := Vector3.ZERO
	var t := 0.0          # čas ve stavu
	var mava := -1.0
	var mavnul := -99.0
	var q := Quaternion.IDENTITY
	var uhyb := 0.0       # odklon od cíle kvůli terénu
	var stoupej := -1.0   # nejmenší sklon dráhy, který teren dovolí
	var _dt := 0.0
	var minule := 1e9
	var slot := Vector3.ZERO
	var hrac: Aircraft
	var bude := false     # chce se přidat k hráči
	var blizko := 0.0
	var model: Node3D
	var disky: Array[ShaderMaterial] = []
	var kola := 1.16
	var klid := 0.0       # sklon na zemi
	var stin := true

const G := 9.81
const NAKLON := 0.87

var sim: Sim
var w: World
var reg: Region
var t := 0.0
var stroje: Array[Stroj] = []
var okruh: Array[Vector3] = [] # vzlet, příčná, po větru, zatáčka na přistání
var letiste: Field
var _rng := RandomNumberGenerator.new()
var _host := 14.0
var _form := 40.0
var _stopy: Array[Dictionary] = []

static func ma_smysl(cfg: Dictionary) -> bool:
	return cfg.get("mode", "") == "free" and Game.opt.get("provoz", true)

func setup(s: Sim) -> void:
	sim = s
	w = s.world
	reg = w.region
	_rng.randomize()
	if w.weather.rain < 0.5:
		for f in w.fields:
			if f.deck: continue
			var ms := Time.get_ticks_msec()
			var o := naplanuj(f)
			if Game.args.has("stopa"): print("okruh ", f.name, " ", o, " za ", Time.get_ticks_msec() - ms, " ms")
			if o.is_empty(): continue
			letiste = f
			okruh = o
		if letiste:
			_okruhar("zlin", 0, 0, 2, 1.16, 8.0)
			_okruhar("trojan", 0, 1, 0, 1.95, 0.0)
		_stroj("mb5", "host", 4)
		var ved := _stroj("warhawk", "formace", 0)
		for x: float in [-1.0, 1.0]:
			var c := _stroj("warhawk", "clen", 2 if x > 0.0 else 5)
			c.slot = Vector3(x * 15.0, -0.8, 13.0)
			c.hrac = null
			c.set_meta("ved", ved)
	if not w.moon and w.weather.rain < 0.5 and w.weather.over < 0.3 and w.weather.cover < 0.6 and DisplayServer.get_name() != "headless":
		for k in 2: _stopa(k)

# ---------- příprava ----------

func _stroj(id: String, role: String, barva: int) -> Stroj:
	var x := Stroj.new()
	x.role = role
	add_child(x)
	x.visible = false
	stroje.append(x)
	var e := Planes.info("aircraft", id)
	for p: Dictionary in Planes.PLAYER: if p.m == id: x.vmax = p.vmax
	if DisplayServer.get_name() == "headless" or e.is_empty(): return x
	x.model = Mats.scena(Planes._path("aircraft", e)).instantiate()
	x.add_child(x.model)
	Planes.paint_mats(Mats.convert(x.model, w, {matny = true}), barva)
	var hroty: Array[Node3D] = []
	for n: Node3D in x.model.find_children("*", "Node3D", true, false):
		if String(n.name).begins_with("Wingtip"): hroty.append(n)
		if not String(n.name).begins_with("Propeller"): continue
		var d := Aircraft.disc(n)
		x.disky.append(d)
		n.visible = false
	if w.moon or w.night > 0.3: Aircraft.nav_lights(x.model, hroty)
	_stin(x, false)
	return x

func _okruhar(id: String, barva: int, i: int, bod: int, kola: float, klid: float) -> void:
	var x := _stroj(id, "okruh", barva)
	x.kola = kola
	x.klid = deg_to_rad(klid)
	x.v = 48.0
	x.i = bod
	x.stav = "let"
	x.gone = false
	x.position = okruh[posmod(bod - 1, okruh.size())].lerp(okruh[bod], 0.3 + 0.2 * i)
	_smeruj(x, okruh[bod] - x.position)
	if id == "trojan" and x.model:
		var g: Dictionary = Gear.KIND.p2
		for s: float in [-1.0, 1.0]: Gear.leg(x.model, w, "gear_main", Vector3(g.main[0] * s, g.main[1], g.main[2]), g.bottom + float(g.main[1]), 1.7, 0.38, s)
		Gear.leg(x.model, w, "gear_nose", Vector3(0, g.third[0], g.third[1]), g.bottom + float(g.third[0]), 1.6, 0.30, 1.0)

## Okruh se hledá na obou stranách dráhy v několika velikostech; bere se ten, který má nejvíc místa nad terénem
func naplanuj(f: Field) -> Array[Vector3]:
	var navrhy: Array[Array] = []
	for s: float in [1.0, -1.0]:
		for sir: float in [430.0, 540.0, 650.0, 850.0, 1100.0]:
			for za: float in [150.0, 350.0, 700.0, 1100.0, 1700.0, 2400.0]:
				var a := f.pos + f.dir * (f.length * 0.5 + za)
				var o: Array[Vector3] = [a, a + f.right * s * sir, f.path(1700.0) + f.right * s * sir, f.path(1250.0)]
				var hl := f.pos.y
				o[0].y = hl + 40.0 + za * 0.12
				o[1].y = maxf(hl + 190.0, o[0].y + sir * 0.08)
				o[2].y = maxf(maxf(hl + 210.0, f.path(1700.0).y + 60.0), minf(o[1].y, hl + 330.0))
				o[3].y = f.path(1250.0).y
				var chybi := 0.0
				# zatáčky se letí širší, než je spojnice bodů
				var ven := f.dir * 170.0
				var bok := f.right * s * 110.0
				var sir_: Array[Vector3] = [o[0] + ven, o[1] + ven + bok, o[2] - ven * 0.8 + bok, o[3]]
				for i in 6:
					var z := o if i < 3 else sir_
					for k in 13:
						var q := z[i % 3].lerp(z[i % 3 + 1], k / 12.0)
						chybi = maxf(chybi, reg.obstacle(q.x, q.z) + (75.0 if i < 2 else 40.0) - q.y)
				var sc := chybi + sir * 0.02 + za * 0.01
				# nad kopcem se letí výš, jen o kolik se dá vystoupat
				o[1].y += minf(chybi, 120.0)
				o[2].y += minf(chybi, 120.0)
				if chybi < 260.0: navrhy.append([sc, o])
	navrhy.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for n: Array in navrhy.slice(0, 12):
		if _zkus(f, n[1]): return n[1]
	return [] as Array[Vector3]

## Okruh se nanečisto obletí; vyhoví jen takový, při kterém letoun všude zůstane nad korunami stromů
func _zkus(f: Field, o: Array[Vector3]) -> bool:
	var x := Stroj.new()
	x.role = "okruh"
	x.v = 43.0
	x.chce_v = 48.0
	x.position = f.pos + f.dir * 40.0 + Vector3(0, 3, 0)
	_smeruj(x, f.dir)
	var ok := true
	for i in 3000:
		x.t += 1.0 / 20.0
		var c := o[x.i]
		if Vector2(c.x - x.position.x, c.z - x.position.z).length() < 200.0:
			x.i += 1
			if x.i == o.size(): break
		_ved(x, c, 1.0 / 20.0)
		if (x.t > 12.0 or x.i > 0) and x.position.y - reg.obstacle(x.position.x, x.position.z) < 24.0 or i == 2999:
			ok = false
			break
	x.free()
	return ok

# ---------- let ----------

func step(dt: float) -> void:
	if dt <= 0.0: return
	t += dt
	for x in stroje:
		if x.role == "clen": _clen(x, dt)
		elif x.stav != "ceka": _krok(x, dt)
	_pozvi(dt)
	for x in stroje: _dohled(x)
	for s in _stopy: _leti(s, dt)

func _nejblizsi(p: Vector3) -> Aircraft:
	var b := sim.seats[0].player
	for q in sim.seats:
		if q.player.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p): b = q.player
	return b

func _smeruj(x: Stroj, d: Vector3) -> void:
	x.kurz = atan2(d.x, -d.z)
	x.sklon = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.3, 0.3)
	x.vel = _smer(x.kurz, x.sklon) * x.v
	x.naklon = 0.0
	x.uhyb = 0.0
	x.q = Basis.looking_at(x.vel, Vector3.UP).get_rotation_quaternion()
	x.quaternion = x.q

static func _smer(k: float, s: float) -> Vector3: return Vector3(sin(k) * cos(s), sin(s), -cos(k) * cos(s))

func _krok(x: Stroj, dt: float) -> void:
	x.t += dt
	var p := x.position
	var h := _nejblizsi(p)
	var d := p.distance_to(h.global_position)
	match x.stav:
		"let": # po bodech okruhu
			x.chce_v = 48.0
			x.cil = okruh[x.i]
			var k := Vector2(x.cil.x - p.x, x.cil.z - p.z)
			if k.length() < 200.0:
				if x.i == okruh.size() - 1:
					x.stav = "finale"
					x.t = 0.0
				x.i = (x.i + 1) % okruh.size()
			_ved(x, x.cil, dt)
		"finale": _finale(x, dt)
		"draha": _draha(x, dt)
		"spolu": _spolu(x, dt)
		_:
			if x.bude and x.t > 1.0:
				_spolu(x, dt)
			else:
				if Vector2(x.cil.x - p.x, x.cil.z - p.z).length() < 500.0: x.cil += _smer(x.kurz, 0.0) * 4000.0
				_ved(x, x.cil, dt)
	# setkání s hráčem
	var klidne := x.stav in ["let", "odlet", "spolu"]
	if klidne and d < 420.0 and t - x.mavnul > 45.0 and x.stav != "spolu":
		x.mavnul = t
		x.mava = 0.0
	if x.role == "host" and x.stav == "odlet" and not x.bude and x.t < 60.0:
		x.blizko = x.blizko + dt if d < 280.0 and x.vel.distance_to(h.vel) < 45.0 and _muze(h) else 0.0
		if x.blizko > 1.2: x.bude = true
	if d > x.minule and x.minule < 110.0 and x.stav != "spolu" and DisplayServer.get_name() != "headless":
		x.minule = 1e9
		if x.vel.distance_to(h.vel) > 60.0: Sfx.play3d("flyby", x.global_position, -2.0)
	else: x.minule = d if d > 400.0 or x.minule < 1e8 else 1e9
	if x.mava >= 0.0:
		x.mava += dt
		if x.mava > 2.8: x.mava = -1.0
	x.quaternion = x.q if x.mava < 0.0 else x.q * Quaternion(Vector3.BACK, sin(x.mava / 2.8 * TAU * 2.0) * 0.5 * sin(x.mava / 2.8 * PI))
	for m in x.disky: m.set_shader_parameter("ang", fposmod(t * 41.0, TAU))

## Zatáčení k cíli s náklonem, stoupání a obcházení kopců
func _ved(x: Stroj, cil: Vector3, dt: float) -> void:
	var p := x.position
	var to := cil - p
	var k := atan2(to.x, -to.z)
	x._dt -= dt
	if x._dt <= 0.0:
		x._dt = 0.25
		_teren(x, k)
	var err := wrapf(k + x.uhyb - x.kurz, -PI, PI)
	# před kopcem se smí zatáčet i stoupat ostřeji
	var mez := NAKLON if x.uhyb == 0.0 else 1.27
	var chce := clampf(atan(x.v * clampf(err * 0.7, -0.6, 0.6) / G), -mez, mez)
	var sk := clampf(atan2(to.y, maxf(Vector2(to.x, to.z).length(), 200.0) * 0.8), -0.12, 0.14)
	sk = maxf(sk, x.stoupej)
	# uhnout hráči, který letí proti
	for q in sim.seats:
		var r := q.player.global_position - p
		var rv := q.player.vel - x.vel
		if r.length() > 500.0 or rv.length() < 1.0: continue
		var tc := clampf(-r.dot(rv) / rv.length_squared(), 0.0, 5.0)
		var mi := r + rv * tc
		if mi.length() < 45.0 and tc > 0.0:
			sk = 0.22 if mi.y < 5.0 or x.stoupej > -0.1 else -0.16
			chce = NAKLON * (-1.0 if mi.dot(x.quaternion * Vector3.RIGHT) > 0.0 else 1.0)
	x.naklon += clampf((chce - x.naklon) * 2.2, -1.4, 1.4) * dt
	x.kurz = wrapf(x.kurz + G * tan(x.naklon) / x.v * dt, -PI, PI)
	x.sklon += clampf((sk - x.sklon) * 1.6, -0.16, 0.22 if x.stoupej < 0.2 else 0.5) * dt
	x.v = move_toward(x.v, x.chce_v, (12.0 if x.bude else 3.0) * dt)
	x.vel = _smer(x.kurz, x.sklon) * x.v
	p += x.vel * dt
	var zem := reg.obstacle(p.x, p.z) + 14.0
	if x.role == "okruh" and x.t < 12.0 and x.i == 0: zem -= 14.0 - x.kola - 8.0 # právě vzlétl
	if p.y < zem:
		if p.y < zem - 11.0 and x.role != "okruh" and sim.near_cam(p) > 400.0:
			# mezi štíty nezbylo místo: letoun zmizí za hřebenem dřív, než by jím prolétl
			x.stav = "ceka"
			return
		p.y = maxf(lerpf(p.y, zem, minf(dt * 4.0, 1.0)), zem - 8.0)
	x.position = p
	_postoj(x, Basis.looking_at(_smer(x.kurz, x.sklon + 0.03), Vector3.UP) * Basis(Vector3.BACK, -x.naklon), dt)

func _postoj(x: Stroj, b: Basis, dt: float) -> void: x.q = x.q.slerp(b.get_rotation_quaternion(), 1.0 - exp(-dt * 7.0))

## Volný směr nejblíž k cíli a sklon, který stačí k přeletu terénu před letounem
func _teren(x: Stroj, k: float) -> void:
	var p := x.position
	var best := 1e9
	var rez := 70.0 if x.role != "okruh" else 72.0
	for o: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.15, -1.15, 1.7, -1.7]:
		var dir := _smer(k + o, 0.0)
		var pot := -1.0
		# měří se od místa, kam letoun dotočí
		var d0 := _smer(x.kurz, 0.0)
		var ot := clampf(x.v / 20.0, 2.5, 9.0) * maxf(absf(o), 0.3)
		for s: float in [1.5, 3.0, 5.0, 8.0, 12.0, 17.0]:
			# do otočení letí obloukem
			var q := p + d0.lerp(dir, clampf(s / ot * 0.5, 0.0, 1.0)) * x.v * s
			pot = maxf(pot, atan2(reg.obstacle(q.x, q.z) + rez - p.y, x.v * s))
		var cena := absf(o) + maxf(pot - 0.13, 0.0) * 14.0 + absf(o - x.uhyb) * 0.15
		if cena < best:
			best = cena
			x.uhyb = o
			x.stoupej = minf(pot, 0.38 if x.role == "okruh" else 0.75)
		if o == 0.0 and pot < 0.10 and x.uhyb == 0.0: break

# ---------- letiště ----------

## Hráč přistává, stojí na dráze nebo z ní vzlétá
func _obsazeno() -> bool:
	for q in sim.seats:
		var p := q.player.global_position
		if q.player.gear.field == letiste: return true
		if p.y - letiste.pos.y < 260.0 and Vector2(p.x - letiste.pos.x, p.z - letiste.pos.z).length() < 1700.0: return true
	for x in stroje:
		if x.stav == "draha": return true
	return false

func _finale(x: Stroj, dt: float) -> void:
	var l := letiste.local(x.position)
	var d := letiste.aim() - l.x
	x.chce_v = 40.0
	if d > 160.0 and d < 900.0 and _obsazeno():
		# opakování okruhu
		x.stav = "let"
		x.i = 0
		return
	var c := letiste.path(maxf(d - 260.0, 0.0)) + Vector3(0, x.kola, 0)
	if d < 260.0: c = letiste.pos + letiste.dir * (letiste.aim() + 300.0 - letiste.length * 0.5)
	var to := c - x.position
	var err := wrapf(atan2(to.x, -to.z) - x.kurz, -PI, PI)
	var chce := clampf(atan(x.v * err * 0.9 / G), -0.6, 0.6)
	x.naklon += clampf((chce - x.naklon) * 3.0, -1.2, 1.2) * dt
	x.kurz += G * tan(x.naklon) / x.v * dt
	x.v = move_toward(x.v, x.chce_v, 2.0 * dt)
	var zem := letiste.height(x.position) + x.kola
	var chce_y := maxf(letiste.path(maxf(d, 0.0)).y + x.kola, zem)
	var kles := clampf((chce_y - x.position.y) * 0.8 - (tan(deg_to_rad(letiste.slope)) * x.v if d > 0.0 else 0.0), -7.5, 3.0)
	# podrovnání
	if x.position.y - zem < 9.0 and d < 200.0: kles = maxf(kles, -0.7 - (x.position.y - zem) * 0.35)
	x.sklon = lerpf(x.sklon, atan2(kles, x.v), 1.0 - exp(-dt * 2.5))
	x.vel = _smer(x.kurz, x.sklon) * x.v
	x.position += x.vel * dt
	_postoj(x, Basis.looking_at(_smer(x.kurz, x.sklon + lerpf(0.10, 0.04, clampf(d / 200.0, 0.0, 1.0))), Vector3.UP) * Basis(Vector3.BACK, -x.naklon), dt)
	if x.position.y <= zem + 0.05 and d < 250.0:
		x.stav = "draha"
		x.t = 0.0
		x.position.y = zem
	elif d < -450.0:
		x.stav = "let"
		x.i = 0

## Dosednutí, krátký dojezd a nový vzlet
func _draha(x: Stroj, dt: float) -> void:
	var l := letiste.local(x.position)
	var brzdi := x.t < 5.0 and l.x < letiste.length * 0.5
	x.v = move_toward(x.v, 22.0, 4.0 * dt) if brzdi else x.v + 4.2 * dt
	var kd := atan2(letiste.dir.x, -letiste.dir.z)
	x.kurz += wrapf(kd - clampf(l.z * 0.01, -0.05, 0.05) - x.kurz, -PI, PI) * minf(dt * 1.5, 1.0)
	x.naklon = 0.0
	var leti := not brzdi and x.v > 41.0
	x.sklon = 0.03 if leti else 0.0
	x.vel = _smer(x.kurz, 0.0) * x.v
	x.position += x.vel * dt
	var ocas := x.klid * smoothstep(36.0, 24.0, x.v)
	x.position.y = letiste.height(x.position) + x.kola
	_postoj(x, Basis.looking_at(_smer(x.kurz, ocas + (0.09 if leti else 0.0)), Vector3.UP), dt * 0.6)
	if leti and (x.v > 43.0 or l.x > letiste.length - 40.0):
		x.stav = "let"
		x.i = 0
		x.t = 0.0
		x.sklon = 0.05

# ---------- setkání ----------

## Dá se k hráči připojit?
func _muze(h: Aircraft) -> bool:
	return not h.dead and not h.vis and h.gear.field == null and h.speed > 45.0 and h.speed < 215.0 and int(sim.cfg.get("foes", 0)) == 0 and h.mist < 0.3 and sim.state == "play"

func _pozvi(dt: float) -> void:
	if sim.state != "play": return
	_host -= dt
	_form -= dt
	for x in stroje:
		if x.role == "host" and x.stav == "ceka" and _host <= 0.0:
			var h: Aircraft = sim.seats[_rng.randi() % sim.seats.size()].player
			var pridat := _rng.randf() < 0.6 and _muze(h)
			if _vypust(x, h, pridat): _host = _rng.randf_range(35.0, 80.0)
			else: _host = 4.0
		elif x.role == "formace" and x.stav == "ceka" and _form <= 0.0:
			_form = _rng.randf_range(60.0, 130.0) if _vypust(x, sim.seats[_rng.randi() % sim.seats.size()].player, false) else 5.0

## Letoun se objeví daleko, kde je jen tečkou, a míří poblíž dráhy hráče
func _vypust(x: Stroj, h: Aircraft, pridat: bool) -> bool:
	var fw := Vector3(h.vel.x, 0, h.vel.z)
	fw = fw.normalized() if fw.length() > 8.0 else Vector3.FORWARD
	var hp := h.global_position
	for n in 6:
		var u := _rng.randf_range(0.25, 0.75) * (1.0 if _rng.randf() < 0.5 else -1.0) + (PI if pridat else 0.0)
		var p := hp + fw.rotated(Vector3.UP, u) * (1700.0 if pridat else 3400.0)
		if maxf(absf(p.x), absf(p.z)) > 11500.0: continue
		x.v = clampf(h.speed * (1.15 if pridat else 0.9), 70.0, 130.0)
		var potka := hp + h.vel * (3400.0 / (h.speed + x.v)) + fw.cross(Vector3.UP) * _rng.randf_range(60.0, 130.0) * (1.0 if u > 0.0 else -1.0)
		var smer := (potka if not pridat else hp + h.vel * 6.0) - p
		p.y = hp.y + _rng.randf_range(10.0, 90.0)
		for k in 8:
			var q := p + Vector3(smer.x, 0, smer.z).normalized() * k * 200.0
			p.y = maxf(p.y, reg.obstacle(q.x, q.z) + 120.0 - k * 12.0)
		if p.y > hp.y + 700.0: continue
		x.position = p
		smer.y = 0.0
		_smeruj(x, smer)
		x.cil = p + smer.normalized() * 9000.0
		x.cil.y = maxf(hp.y + 40.0, reg.obstacle(potka.x, potka.z) + 120.0)
		x.chce_v = x.v
		x.stav = "odlet"
		x.t = 0.0
		x.bude = pridat
		x.hrac = h
		x.minule = 1e9
		x.blizko = 0.0
		x.slot = Vector3(24.0 * (1.0 if _rng.randf() < 0.5 else -1.0), 2.0, 5.0)
		return true
	return false

## Let vedle hráče: letoun dohání místo po jeho boku a po chvíli se rozloučí
func _spolu(x: Stroj, dt: float) -> void:
	var h := x.hrac
	if not is_instance_valid(h):
		_odlet(x, false)
		return
	var p := x.position
	var hf := Basis.looking_at(Vector3(h.vel.x, h.vel.y * 0.6, h.vel.z) if Vector2(h.vel.x, h.vel.z).length() > 5.0 else Vector3.FORWARD, Vector3.UP)
	var c := h.global_position + hf * x.slot
	c.y = maxf(c.y, reg.obstacle(c.x, c.z) + 30.0)
	var e := c - p
	var d := e.length()
	if x.stav != "spolu" and d < 45.0:
		x.stav = "spolu"
		x.t = 0.0
		x.mava = 0.0
		x.mavnul = t
		var s := sim.seat_of(h)
		if s: s.hud.message("Letoun se přidal do formace", Style.INK, 4.0)
	if x.stav == "spolu" and (x.t > 38.0 or d > 380.0) or not _muze(h) or (x.stav != "spolu" and x.t > 55.0):
		_odlet(x, x.stav == "spolu" and d < 150.0)
		return
	if x.stav != "spolu" and d > 260.0:
		# zdálky běžným letem kolem kopců, s předstihem na místo, kde hráč bude
		x.chce_v = clampf(h.speed + d * 0.09, 60.0, maxf(x.vmax * 1.3, 215.0))
		_ved(x, c + h.vel * minf(d / 160.0, 6.0) + Vector3(0, clampf(d * 0.15 - 60.0, 0.0, 180.0), 0), dt)
		if x.stoupej > 0.6: _odlet(x, false) # mezi letouny je hřeben
		return
	# rychlost hráče a k ní oprava polohy; zdálky dohání, zblízka jen dorovnává
	var chce := h.vel + e.limit_length(140.0) * (0.55 if d < 140.0 else 0.4)
	chce = chce.limit_length(maxf(x.vmax * 1.3, 215.0))
	for s: float in [0.5, 1.5, 3.0]:
		var dop := p + x.vel * s
		var vys := reg.obstacle(dop.x, dop.z) + 28.0 - p.y
		if vys > x.vel.y * s: chce.y = maxf(chce.y, vys / s)
	var a := ((chce - x.vel) * 1.6).limit_length(38.0)
	x.vel += a * dt
	if x.vel.length() < 32.0: x.vel = x.vel.normalized() * 32.0
	x.position = p + x.vel * dt
	x.position.y = maxf(x.position.y, reg.obstacle(x.position.x, x.position.z) + 6.0)
	x.v = x.vel.length()
	x.kurz = atan2(x.vel.x, -x.vel.z)
	x.sklon = asin(clampf(x.vel.y / x.v, -1.0, 1.0))
	var f := x.vel / x.v
	# náklon jen podle zatáčení do strany, na záda se doprovod nikdy nepřetočí
	var bok := a - f * a.dot(f)
	var up := Vector3.UP * (G + clampf(bok.y * 0.3, -3.0, 6.0)) + Vector3(bok.x, 0, bok.z).limit_length(22.0) * 0.8
	if absf(f.dot(up.normalized())) < 0.97: _postoj(x, Basis.looking_at(f, up), dt * 0.7)
	x.naklon = clampf(atan2(-(x.quaternion * Vector3.RIGHT).y, (x.quaternion * Vector3.UP).y), -NAKLON, NAKLON)

func _odlet(x: Stroj, zamavat: bool) -> void:
	x.stav = "odlet"
	x.bude = false
	x.blizko = 0.0
	x.t = 60.0 # podruhé se už nepřidá
	x.sklon = clampf(x.sklon, -0.3, 0.3)
	x.chce_v = clampf(x.v * 0.9, 65.0, 120.0)
	x.uhyb = 0.0
	x._dt = 0.0
	if zamavat:
		x.mava = 0.0
		x.mavnul = t
	x.cil = x.position + _smer(x.kurz + (0.9 if x.slot.x > 0.0 else -0.9), 0.0) * 6000.0 + Vector3(0, 250, 0)

## Členové formace drží místo za vedoucím, naklánějí se s ním
func _clen(x: Stroj, dt: float) -> void:
	var v: Stroj = x.get_meta("ved")
	x.stav = v.stav
	if v.stav == "ceka": return
	var b := Basis(v.q)
	var k := t * 0.7 + x.slot.x
	x.position = v.position + b * (x.slot + Vector3(sin(k) * 0.5, sin(k * 1.3) * 0.6, cos(k * 0.8) * 0.7))
	x.vel = v.vel
	x.q = v.q * Quaternion(Vector3.BACK, sin(k * 1.1) * 0.03)
	# mávání jde řadou od vedoucího
	var m := v.mava - 0.25 - (0.12 if x.slot.x > 0.0 else 0.0)
	x.quaternion = x.q if v.mava < 0.0 or m < 0.0 else x.q * Quaternion(Vector3.BACK, sin(m / 2.8 * TAU * 2.0) * 0.5 * sin(minf(m / 2.8, 1.0) * PI))
	for q in x.disky: q.set_shader_parameter("ang", fposmod(t * 41.0 + x.slot.x, TAU))

func _dohled(x: Stroj) -> void:
	if x.stav == "ceka":
		x.visible = false
		x.gone = true
		return
	var d := sim.near_cam(x.global_position)
	if x.role != "okruh" and x.role != "clen" and x.t > 6.0 and not x.bude:
		var h := _nejblizsi(x.position)
		if d > 4600.0 or (d > 1800.0 and x.t > 150.0) or (d > 2600.0 and (x.position - h.global_position).dot(h.vel) < 0.0) or maxf(absf(x.position.x), absf(x.position.z)) > 14000.0:
			x.stav = "ceka"
			x.mava = -1.0
	x.visible = d < 6000.0
	x.gone = not x.visible
	if (d < 350.0) != x.stin: _stin(x, d < 350.0)

func _stin(x: Stroj, on: bool) -> void:
	x.stin = on
	if x.model == null: return
	for m: MeshInstance3D in x.model.find_children("*", "MeshInstance3D", true, false):
		if not m.mesh is QuadMesh: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Všechny letouny se jednou vykreslí už za načítací obrazovkou
func warm(at: Vector3) -> void:
	for i in stroje.size():
		stroje[i].set_meta("kde", stroje[i].transform)
		stroje[i].visible = true
		stroje[i].global_position = at + Vector3(i * 9.0 - 25.0, 5.0, 0.0)
		_stin(stroje[i], true)

func ready_() -> void:
	for x in stroje:
		if x.has_meta("kde"): x.transform = x.get_meta("kde")
		_dohled(x)

# ---------- dopravní letadla vysoko na obloze ----------

const DELKA := 26000.0

func _stopa(k: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 49:
		var u := pow(i / 48.0, 1.6)
		for s in 2:
			st.set_uv(Vector2(s, u))
			st.add_vertex(Vector3(0, 0, 45.0 + u * DELKA))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/kondenz.gdshader")
	m.set_shader_parameter("t_noise", w.common.t_noise)
	m.set_shader_parameter("svit", w.amb * 1.0 + w.sun_col * 0.20)
	m.set_shader_parameter("delka", DELKA)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -400, -100), Vector3(800, 800, DELKA + 200))
	var n := Node3D.new()
	add_child(n)
	n.add_child(mi)
	var l := MeshInstance3D.new()
	l.mesh = _dopravni()
	l.material_override = m
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(l)
	var s := {n = n, m = m, v = 0.0}
	_stopy.append(s)
	_nova(s, _rng.randf_range(4000.0, 14000.0) if k == 0 else -_rng.randf_range(16000.0, 30000.0))

## Letoun s rozpětím 60 m, z dálky je vidět jen jako světlý křížek; UV.y = -1 značí trup
static func _dopravni() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Array in [[Vector3(-3, 0, -32), Vector3(3, 0, -32), Vector3(3, 0, 32), Vector3(-3, 0, 32)], [Vector3(0, -3, -32), Vector3(0, 3, -32), Vector3(0, 3, 32), Vector3(0, -3, 32)],
			[Vector3(0, 0, -11), Vector3(30, 0, 9), Vector3(30, 0, 13), Vector3(0, 0, 4)], [Vector3(0, 0, -11), Vector3(-30, 0, 9), Vector3(-30, 0, 13), Vector3(0, 0, 4)],
			[Vector3(0, 0, 23), Vector3(11, 0, 31), Vector3(11, 0, 34), Vector3(0, 0, 31)], [Vector3(0, 0, 23), Vector3(-11, 0, 31), Vector3(-11, 0, 34), Vector3(0, 0, 31)], [Vector3(0, 0, 21), Vector3(0, 13, 32), Vector3(0, 13, 36), Vector3(0, 0, 32)]]:
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(0.5, -1.0))
			st.add_vertex(r[i])
	return st.commit()

func _nova(s: Dictionary, uz: float) -> void:
	var k := _rng.randf() * TAU
	var d := _smer(k, 0.0)
	var c := sim.seats[0].player.global_position
	var bok := d.cross(Vector3.UP) * _rng.randf_range(-7000.0, 7000.0)
	var n: Node3D = s.n
	n.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), Vector3(c.x, _rng.randf_range(9200.0, 11200.0), c.z) + bok + d * (uz if uz != 0.0 else -34000.0))
	s.v = _rng.randf_range(225.0, 255.0)
	s.d = d
	(s.m as ShaderMaterial).set_shader_parameter("sila", _rng.randf_range(0.5, 1.0))
	(s.m as ShaderMaterial).set_shader_parameter("posun", _rng.randf() * 90.0)

func _leti(s: Dictionary, dt: float) -> void:
	var n: Node3D = s.n
	n.global_position += (s.d as Vector3) * float(s.v) * dt
	var c := sim.seats[0].player.global_position
	if (n.global_position - Vector3(c.x, n.global_position.y, c.z)).dot(s.d) > 40000.0 + DELKA: _nova(s, 0.0)
