class_name Udalosti
extends Node3D
## Události při pobytu na břehu: vždy nejvýš jedna, po několika klidných minutách. Zásilka na padáku, meteorit, stádo na tahu, velká smečka, bílý jelen, otřes, bludička a medvěd u tábora.

const NAZVY := {zasilka = "Zásilka na padáku", meteorit = "Dopad meteoritu", stado = "Stádo na tahu", smecka = "Noc vlků", bily = "Bílý jelen", otres = "Otřes země", bludicka = "Bludička", medved = "Medvěd u tábora"}
var r: Rybar
var w: World
var c: Chodec
var t := 200.0           # do další události
var ted := {}            # právě probíhá: {d druh, p, …}
var _minula := ""
var _rng := RandomNumberGenerator.new()
var _svetlo: OmniLight3D
var _w: Array[Node3D] = []

func setup(x: Rybar) -> void:
	r = x
	w = x.w
	c = x.chodec
	_rng.randomize()
	if DisplayServer.get_name() == "headless": return
	_svetlo = OmniLight3D.new()
	_svetlo.visible = false
	add_child(_svetlo)

func konec() -> void:
	for k: String in ["n", "pn"]: if ted.get(k) and is_instance_valid(ted[k]): ted[k].queue_free()
	ted = {}
	if _svetlo: _svetlo.visible = false

func zdi() -> Array:
	if ted.is_empty() or not ted.get("d", "") in ["zasilka", "otres"] or not ted.get("zem", false): return []
	return [{at = Vector2(ted.p.x, ted.p.z), cs = Vector2(1, 0), y = ted.p.y, zdi = [[-0.5, -0.5, 0.5, 0.5]], zem = [], rad = 1.4}]

## Volné místo na souši ve vzdálenosti a–b
func _misto(a: float, b: float) -> Vector3:
	for i in 40:
		var q := Vector2(c.p.x, c.p.z) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(a, b)
		if maxf(absf(q.x), absf(q.y)) > 11200.0 or w.region.is_water(q.x, q.y) or w.region.normal(q.x, q.y).y < 0.86: continue
		if absf(c.teren(q.x, q.y) - c.p.y) > 70.0 or not c.kmen(q.x, q.y, 1.2).is_empty(): continue
		return Vector3(q.x, c.teren(q.x, q.y), q.y)
	return Vector3.INF

func _mozne() -> Array[String]:
	var o: Array[String] = ["zasilka", "meteorit", "otres"]
	if "jelen" in r.zver.zije: o += ["stado", "bily"] as Array[String]
	if w.moon:
		if "vlk" in r.zver.zije: o.append("smecka")
		if not r.taj.nejblizsi().is_empty(): o += ["bludicka", "bludicka"] as Array[String]
	if "medved" in r.zver.zije and not Pobyt.stavby(w.region.id).is_empty(): o.append("medved")
	o.erase(_minula)
	return o

## Spustí událost; true = našlo se pro ni místo
func spust(d: String) -> bool:
	if DisplayServer.get_name() == "headless" and Game.args.has("bez_udalosti"): return false
	konec()
	match d:
		"zasilka":
			var p := _misto(110.0, 230.0)
			if not p.is_finite(): return false
			ted = {d = d, p = p, y = p.y + 190.0, t = 0.0, zem = false}
			if _svetlo:
				var n := Node3D.new()
				add_child(n)
				n.add_child(Stavby.model(w, "zasilka"))
				var pd := Node3D.new()
				pd.name = "Padak"
				pd.position.y = 0.9
				for k: String in ["padak", "padak_snury"]:
					var m := Stavby.nalez(w, k)
					pd.add_child(m)
				n.add_child(pd)
				ted.n = n
			Sfx.play("letadlo_prelet", -2.0)
			r.hud.zprava("Nad údolím klesá padák se zásilkou", Style.ACC, 6.0)
		"meteorit":
			var p := _misto(120.0, 210.0)
			if not p.is_finite(): return false
			var u := _rng.randf() * TAU
			ted = {d = d, p = p, t = 0.0, od = p + Vector3(cos(u) * 900.0, 1300.0, sin(u) * 900.0), zem = false}
			if _svetlo:
				var n := Node3D.new()
				add_child(n)
				var e := Vector3(9.0, 4.2, 1.4) / maxf(w.base_exposure, 0.3)
				n.add_child(Stavby._koule(1.3, Vector3.ZERO, Stavby.barva(w, "zhavy", Color(1, 0.6, 0.3), 1.0, e)))
				var s := r.sim.fx.puffs(r.sim.fx.m_smoke, 90, 5.0, 1.6, 7.0, 1.0, {one = false, expl = 0.0, alpha = 0.55, box = 1500.0, damp = 0.5})
				s.get_parent().remove_child(s)
				n.add_child(s)
				s.emitting = true
				ted.n = n
			Sfx.play("meteorit", 0.0)
			r.hud.zprava("Po obloze letí ohnivá koule", Style.ACC, 5.0)
		"stado":
			var p := _misto(85.0, 130.0)
			if not p.is_finite(): return false
			ted = {d = d, p = p, t = 0.0}
			var n := 0
			for i in 9:
				var q := Vector2(p.x, p.z) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(2.0, 16.0)
				if r.zver._volno(q, q, 0.8):
					r.zver.pridej("jelen" if i % 4 == 0 else "lan", q, "pase")
					n += 1
			if n == 0: return false
			r.hud.zprava("Údolím táhne stádo, %d kusů" % n, Style.INK, 6.0)
			Sfx.play3d("jelen_troubeni", p, 2.0)
		"bily":
			var p := _misto(70.0, 120.0)
			if not p.is_finite(): return false
			ted = {d = d, p = p, t = 0.0, z = r.zver.pridej("jelen_b", Vector2(p.x, p.z), "pase")}
			r.hud.zprava("Mezi stromy prošel bílý jelen. Potká ho jen málokdo.", Style.ACC, 6.0)
			Sfx.play3d("jelen_troubeni", p, 0.0)
		"smecka":
			ted = {d = d, p = c.p, t = 0.0}
			r.zver.cas.vlk = 14.0
			r.zver.vyti = true
			Sfx.play3d("vlk_vyti", c.p + Vector3(120, 5, 60), 4.0)
			r.hud.zprava("Vytí se ozývá ze všech stran. Dnes je smečka velká.", Style.ACC, 6.0)
		"medved":
			var s: Dictionary = Pobyt.stavby(w.region.id)[0]
			var q := Vector2(s.x, s.z)
			if q.distance_to(Vector2(c.p.x, c.p.z)) > 260.0 or not r.zver.zivi("medved").is_empty(): return false
			for i in 20:
				var u := q + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(16.0, 34.0)
				if u.distance_to(Vector2(c.p.x, c.p.z)) > 26.0 and r.zver._volno(u, u, 1.0):
					ted = {d = d, p = Vector3(u.x, c.teren(u.x, u.y), u.y), t = 0.0, z = r.zver.pridej("medved", u)}
					break
			if ted.is_empty(): return false
			r.hud.zprava("Kolem tábora čichá medvěd. Přilákal ho pach jídla.", Style.ACC, 6.0)
			Sfx.play3d("medved_vrceni", ted.p, 0.0)
		"otres":
			var p := _misto(35.0, 95.0)
			if not p.is_finite(): return false
			ted = {d = d, p = p, t = 0.0, zem = true, hp = 7, id = ["zel_ruda", "med_ruda", "zlato", "krystal"][_rng.randi() % 4]}
			if _svetlo:
				var n := Node3D.new()
				add_child(n)
				var b := Stavby.model(w, "balvan_a")
				var bb := b.mesh.get_aabb().size
				b.scale = Vector3.ONE * 1.7 / maxf(bb.x, maxf(bb.y, bb.z))
				b.position.y = -0.25
				n.add_child(b)
				for i in 3:
					var z := Jeskyne.ruda(w, ted.id)
					var v := Vector3(cos(i * 2.1), 0.55, sin(i * 2.1)).normalized()
					z.transform = Transform3D(Basis(Quaternion(Vector3.UP, v)), Vector3(0, 0.30, 0) + v * 0.52)
					n.add_child(z)
				n.position = p
				ted.n = n
			Sfx.play("zaval", 3.0, 0.7)
			r.hud.zprava("Země se otřásla. Sesuv poblíž odkryl žílu: %s." % Pobyt.nazev(ted.id).to_lower(), Style.ACC, 6.0)
			r.tabor._prekazky()
		"bludicka":
			var n := r.taj.nejblizsi()
			if n.is_empty() or not w.moon: return false
			ted = {d = d, p = c.p + Vector3(n.v.x, 0, n.v.y).normalized() * 14.0 + Vector3(0, 1.3, 0), t = 0.0, kam = Vector2(c.p.x, c.p.z) + (n.v as Vector2), n0 = n.n}
			if _svetlo:
				var e := Vector3(0.9, 2.4, 2.0) / maxf(w.base_exposure, 0.3)
				ted.n = Stavby._koule(0.07, Vector3.ZERO, Stavby.barva(w, "bludicka", Color(0.7, 1, 0.9), 1.0, e))
				add_child(ted.n)
			Sfx.play("runa", -6.0, 1.5)
			r.hud.zprava("Mezi stromy se vznáší světlo a čeká", Style.ACC, 5.0)
	_minula = d
	var s: Dictionary = Pobyt.st().udalosti
	s[d] = int(s.get(d, 0)) + 1
	return true

func krok(dt: float) -> void:
	if ted.is_empty():
		t -= dt * (1.0 if c.jesk == null else 0.0)
		if t <= 0.0:
			t = _rng.randf_range(240.0, 480.0)
			var L := _mozne()
			if not spust(L[_rng.randi() % L.size()]): t = 25.0
		return
	ted.t += dt
	var l := Vector2(ted.p.x - c.p.x, ted.p.z - c.p.z).length()
	match str(ted.d):
		"zasilka":
			if not ted.zem:
				ted.y -= 6.0 * dt
				if ted.y <= ted.p.y:
					ted.zem = true
					Sfx.play3d("pad_tela", ted.p, 2.0)
					if ted.get("n"): # vrchlík se svalí vedle bedny
						var pd := (ted.n as Node3D).get_node("Padak") as Node3D
						var tw := create_tween()
						tw.tween_property(pd, "transform", Transform3D(Basis(Vector3.BACK, 1.45) * Basis.from_scale(Vector3(0.9, 1.0, 1.0)), Vector3(-0.3, 0.35, 0.0)), 1.6)
						tw.tween_property(pd, "scale", Vector3(0.10, 0.9, 1.0), 1.2)
					r.hud.zprava("Zásilka dopadla %s odsud" % r._m(l), Style.INK, 4.0)
					r.tabor._prekazky()
			if ted.get("n"):
				var k: float = maxf(float(ted.y) - ted.p.y, 0.0)
				(ted.n as Node3D).global_transform = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 0.10 * sin(float(ted.t) * 1.3) * minf(k, 1.0)), ted.p + Vector3(w.wind.x * k * 0.12, k, w.wind.z * k * 0.12))
			if ted.t > 900.0 or l > 900.0: konec()
		"meteorit":
			if not ted.zem:
				var k: float = ted.t / 3.4
				var p: Vector3 = (ted.od as Vector3).lerp(ted.p, minf(k, 1.0))
				if ted.get("n"): ted.n.global_position = p
				if _svetlo:
					_svetlo.visible = true
					_svetlo.light_color = Color(1.0, 0.62, 0.3)
					_svetlo.omni_range = 400.0
					_svetlo.light_energy = 6.0 / maxf(w.base_exposure, 0.3)
					_svetlo.global_position = p + Vector3(0, 6, 0)
				if k >= 1.0:
					ted.zem = true
					ted.kusy = 4
					if ted.get("n"): ted.n.queue_free()
					ted.n = null
					if _svetlo:
						_svetlo.visible = false
						r.sim.fx.explosion(ted.p, 1.6, true)
						r.sim.fx.rana(ted.p, 4.5, 1.0)
						var n := Node3D.new()
						add_child(n)
						for i in 4:
							var m := Stavby.model(w, "meteorit")
							var u := i * 1.7
							var q := Vector2(ted.p.x + cos(u) * (0.4 + i * 0.5), ted.p.z + sin(u) * (0.4 + i * 0.5))
							n.add_child(m)
							m.global_transform = Transform3D(Basis(Vector3.UP, u).scaled(Vector3.ONE * (1.4 - i * 0.2)), Vector3(q.x, c.teren(q.x, q.y) + 0.03, q.y))
						ted.n = n
					Sfx.play3d("explosion_big" if not Sfx.files("explosion_big").is_empty() else "explosion", ted.p, 0.0)
					r.klepnuti = 2.6
					r.hud.zprava("Meteorit dopadl %s odsud, v kráteru leží železo z nebe" % r._m(l), Style.ACC, 6.0)
			elif ted.kusy <= 0 or ted.t > 900.0 or l > 900.0: konec()
		"otres":
			if ted.t < 2.8: r.klepnuti = maxf(r.klepnuti, 1.4 * (1.0 - float(ted.t) / 2.8))
			if ted.t > 900.0 or l > 600.0: _uklid_prekazky()
		"stado", "medved": if ted.t > 45.0: konec()
		"bily": if ted.t > 240.0 or ted.z.stav == "mrtvy" or l > 400.0: konec()
		"smecka":
			if ted.t > 15.0 and not ted.has("pr") and not r.zver.zivi("vlk").is_empty():
				ted.pr = true
				var z: Dictionary = r.zver.zivi("vlk")[0]
				for i in 3:
					var q := Vector2(z.p.x, z.p.z) + Vector2.from_angle(i * 2.0) * 5.0
					if r.zver._volno(q, q, 0.5): r.zver.pridej("vlk", q, "krouzi")
			if ted.t > 90.0: konec()
		"bludicka":
			var k: Vector2 = ted.kam - Vector2(ted.p.x, ted.p.z)
			var v := k.normalized() * clampf((16.0 - l) * 0.9, 0.0, 6.0) # vznáší se kousek před hráčem a počká
			if k.length() < 2.5 or ted.t > 600.0 or l > 120.0:
				if k.length() < 2.5: r.hud.zprava("Světlo zhaslo. Místo je tady: %s." % ted.n0, Style.GRN, 5.0)
				konec()
				return
			ted.p.x += v.x * dt
			ted.p.z += v.y * dt
			ted.p.y = lerpf(ted.p.y, c.teren(ted.p.x, ted.p.z) + 1.35 + 0.25 * sin(float(ted.t) * 1.6), 1.0 - exp(-dt * 3.0))
			if ted.get("n"): ted.n.global_position = ted.p
			if _svetlo:
				_svetlo.visible = true
				_svetlo.light_color = Color(0.55, 1.0, 0.85)
				_svetlo.omni_range = 7.0
				_svetlo.light_energy = (0.5 + 0.1 * sin(float(ted.t) * 5.0)) / maxf(w.base_exposure, 0.3)
				_svetlo.global_position = ted.p

func _uklid_prekazky() -> void:
	konec()
	r.tabor._prekazky()

## Šipka na obrazovce: {n text, v směr, d vzdálenost}
func ukazatel() -> Dictionary:
	if ted.is_empty() or not ted.d in ["zasilka", "meteorit", "otres"]: return {}
	var v := Vector2(ted.p.x - c.p.x, ted.p.z - c.p.z)
	return {n = {zasilka = "Zásilka", meteorit = "Meteorit", otres = "Žíla"}[ted.d], v = v, d = v.length()}

func cil(o: Vector2, f: Vector2) -> Dictionary:
	if ted.is_empty() or not ted.get("zem", false): return {}
	var d := Vector2(ted.p.x, ted.p.z) - o
	if d.length() > (3.6 if ted.d == "meteorit" else 2.4) or (d.length() > 1.0 and absf(f.angle_to(d)) > 1.0): return {}
	match str(ted.d):
		"zasilka": return {t = "uda", akce = "zasilka", text = "Otevřít zásilku", p = ted.p}
		"meteorit": return {t = "uda", akce = "meteorit", text = "Sebrat: %s" % Pobyt.nazev("meteorit"), p = ted.p}
		"otres":
			var kr := Pobyt.nastroj("krumpac")
			return {t = "uda", akce = "krumpac" if kr and r.tabor.ruka != "krumpac" else "", ok = kr, text = "%s: %s" % [Pobyt.nazev(ted.id), "rozbít krumpáčem" if kr else "k těžbě je potřeba krumpáč"], p = ted.p}
	return {}

func akce(q: Dictionary) -> void:
	match str(q.akce):
		"zasilka":
			Sfx.play("truhla", -3.0, 1.2)
			r.hud.jen("Zásilka: " + Pobyt.nadel(Pobyt.ZASILKA), Style.GRN, 6.0)
			_uklid_prekazky()
			Game.store()
		"meteorit":
			var k := Pobyt.pridej("meteorit", 1)
			if k == 0:
				r.hud.zprava("Batoh je plný", Style.INK, 2.0)
				return
			ted.kusy -= 1
			if ted.get("n") and ted.n.get_child_count() > 0: ted.n.get_child(ted.n.get_child_count() - 1).free()
			r.hud.zprava("%s  +1   ·   %d" % [Pobyt.nazev("meteorit"), Pobyt.mam("meteorit")], Style.INK, 2.0)
			Sfx.play("sber_kamen")
			Game.store()
		"krumpac": r.tabor._vyber("krumpac")

## Úder krumpáčem do odkryté žíly
func kopni(o: Vector2, f: Vector2, sila: int) -> bool:
	if ted.get("d", "") != "otres": return false
	var d := Vector2(ted.p.x, ted.p.z) - o
	if d.length() > 2.8 or (d.length() > 0.9 and absf(f.angle_to(d)) > 0.8): return false
	ted.hp -= sila
	Sfx.play("krumpac", 0.0, _rng.randf_range(0.9, 1.1))
	r.klepnuti = 0.8
	if int(ted.hp) > 0: return true
	r.hud.zprava("%s  +%d" % [Pobyt.nazev(ted.id), Pobyt.pridej(ted.id, _rng.randi_range(4, 6))], Style.GRN, 3.0)
	_uklid_prekazky()
	Game.store()
	return true

func warm(at: Vector3) -> void:
	if _svetlo == null: return
	var n := Node3D.new()
	for k: String in ["padak", "padak_snury"]: n.add_child(Stavby.nalez(w, k))
	n.add_child(Stavby.model(w, "zasilka"))
	n.add_child(Stavby.model(w, "meteorit"))
	n.add_child(Stavby._koule(0.1, Vector3.ZERO, Stavby.barva(w, "bludicka", Color(0.7, 1, 0.9), 1.0, Vector3(0.9, 2.4, 2.0) / maxf(w.base_exposure, 0.3))))
	add_child(n)
	n.global_position = at
	_w = [n]

func ready_() -> void:
	for n in _w: n.queue_free()
	_w.clear()
