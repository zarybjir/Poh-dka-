class_name Tajemstvi
extends Node3D
## Tajemství v krajině: vzkazy v lahvích a zakopané truhly, kamenní mužíci, runové kameny, opuštěné tábory a vraky letadel. Místa vybral tests/mista_pobytu.gd.

const NAZVY := {lahev = "Vzkaz v lahvi", poklad = "Zakopaná truhla", muzik = "Kamenný mužík", runa = "Runový kámen", tabor = "Opuštěný tábor", vrak = "Vrak letadla"}
const POLOMER := {lahev = 0.0, poklad = 0.0, muzik = 0.42, runa = 0.55, tabor = 0.0, vrak = 0.0}
const RUNY := [
	"Voda si pamatuje cestu, kámen jen místo.",
	"Kdo zhasne světlo pod horou, slyší horu dýchat.",
	"Tři noci stál měsíc nad štítem. Čtvrtou sešel k jezeru napít se.",
	"Železo spadlo z nebe a hora ho přijala.",
	"Vlk obchází oheň, medvěd obchází vlka, zima obchází všechny.",
	"Dveře v kameni otevře ten, kdo naslouchá stěně.",
	"Co spí v ledu, nestárne.",
	"Most z bílých nití drží jen noc.",
	"Jelen bílý jako sníh vede k prameni, ne ke stolu.",
	"Zlato leží hluboko, protože je těžké. Vzpomínka také.",
	"Orel vidí údolí, ryba vidí nebe. Obojí je totéž místo.",
	"Kdo kámen přiloží, tomu cesta poděkuje.",
]
const DENIKY := [
	"Den 3. Štola je hlubší, než říkali v hospodě. Mapa končí u druhé křižovatky, dál kreslím sám.",
	"Den 9. Zásoby jsem zavěsil na strom. Ráno pod ním byly stopy velké jako talíř.",
	"Den 2. Ryby berou před bouřkou. Udírna z trámů a provazu drží kouř celé odpoledne.",
	"Den 14. V noci přes údolí letěla koule světla a dopadla za hřeben. Kámen z ní je těžký jako železo.",
	"Den 6. Stěna v jeskyni zněla dutě. Bez krumpáče s ní nepohnu, vrátím se na jaře.",
	"Den 21. Pavouci se světla nebojí, jen čekají, až dohoří. Příště vezmu dvě pochodně.",
	"Den 5. Nad řekou jsem viděl bílého jelena. Nestřílel jsem.",
	"Den 11. Mříž je zamčená a klíč nemám. Někdo ho musel nechat uvnitř.",
	"Den 8. Medvěd v síni nejdřív zařve, potom vyrazí rovně. Kdo ustoupí stranou, má čas na ránu.",
	"Den 17. Z parohů a pavoučího hedvábí by byl luk, jaký tu nikdo nemá. Postup si nechávám u ohně.",
]
const VZKAZY := [
	"Truhlu jsem zakopal pod rozeklaným kamenem. Lopata je nutná, ruce nestačí.",
	"Komu se tenhle list dostane do ruky, ten má víc štěstí než já. Truhla leží, kde je hlína tmavší.",
	"Náklad byl těžký a bouře blízko. Všechno cenné je v zemi, místo je zakreslené.",
	"Pro bratra: hloubka po pás, tři kameny do trojúhelníku.",
]
const ZAZNAMY := [
	"Palubní deník: námraza na křídlech, výška klesá. Přistání na svahu, posádka v pořádku, odchod pěšky do údolí.",
	"Palubní deník: motor vysadil nad hřebenem. Pošta zůstala v trupu, pytle s látkou jsou suché.",
]
var r: Rybar
var w: World
var c: Chodec
var L: Array = []
var _blizko := {}        # index -> {n uzel, x záznam, y}
var _t := 0.0
var _kopu := {}          # index pokladu -> počet hodů lopatou
var _runy_m: ShaderMaterial
var _skryto := false
var _w: Array[Node3D] = []

func setup(x: Rybar) -> void:
	r = x
	w = x.w
	c = x.chodec
	L = Jeskyne.mista(w.region.id).tajemstvi

func _hotovo(x: Dictionary) -> bool: return Pobyt.objeveno("tajemstvi", str(x.id))
## Poklad je na mapě, až když hráč najde lahev
func _znamy(i: int) -> bool: return i in Pobyt.st().get("mapy", {}).get(w.region.id, [])

func pocet() -> Vector2i:
	var n := 0
	for x: Dictionary in L: if _hotovo(x): n += 1
	return Vector2i(n, L.size())

func skryj(ano: bool) -> void:
	_skryto = ano
	visible = not ano

func konec() -> void:
	for i: int in _blizko: if _blizko[i].n: _blizko[i].n.queue_free()
	_blizko.clear()
	_kopu.clear()

func krok(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or _skryto: return
	_t = 0.6
	var zmena := false
	for i in L.size():
		var x: Dictionary = L[i]
		var d := Vector2(float(x.x) - c.p.x, float(x.z) - c.p.z).length()
		if d < 150.0 and not _blizko.has(i) and (x.t != "poklad" or _znamy(i)):
			var y := c.teren(float(x.x), float(x.z))
			var q := {x = x, y = y, n = null}
			if DisplayServer.get_name() != "headless":
				q.n = _postav(x)
				add_child(q.n)
				var g := Vector2(c.teren(float(x.x) + 1.0, float(x.z)) - y, c.teren(float(x.x), float(x.z) + 1.0) - y)
				var nn := Vector3(-g.x, 1.0, -g.y).normalized() if x.t in ["vrak", "poklad", "lahev", "tabor"] else Vector3.UP
				q.n.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, nn)) * Basis(Vector3.UP, _uh(x)), Vector3(float(x.x), y, float(x.z)))
			_blizko[i] = q
			zmena = true
			break
		elif d > 200.0 and _blizko.has(i):
			if _blizko[i].n: _blizko[i].n.queue_free()
			_blizko.erase(i)
			zmena = true
	if zmena: r.tabor._prekazky()

func _uh(x: Dictionary) -> float: return fposmod(float(str(x.id).hash()) * 0.001, TAU)

func zdi() -> Array:
	var o := []
	for i: int in _blizko:
		var x: Dictionary = _blizko[i].x
		var u := _uh(x)
		var zd := []
		var p: float = POLOMER[x.t]
		if p > 0.0: zd = [[-p, -p * 0.7, p, p * 0.7]]
		elif x.t == "tabor": zd = [[1.05, -0.25, 1.75, 0.25], [-1.5, 0.75, -0.9, 1.25]]
		elif x.t == "vrak": zd = [[-0.65, -2.6, 0.65, 3.8]]
		if not zd.is_empty(): o.append({at = Vector2(float(x.x), float(x.z)), cs = Vector2(cos(u), sin(u)), y = _blizko[i].y, zdi = zd, zem = [], rad = 4.2})
	return o

# ---------- vzhled ----------
func _dej(n: Node3D, jm: String, p: Vector3, uh := 0.0, v := 1.0, sklon := 0.0) -> MeshInstance3D:
	var m := Stavby.model(w, jm)
	m.transform = Transform3D(Basis(Vector3.UP, uh) * Basis(Vector3.RIGHT, sklon) * Basis.from_scale(Vector3.ONE * v), p)
	n.add_child(m)
	return m

func _postav(x: Dictionary) -> Node3D:
	var n := Node3D.new()
	var g := RandomNumberGenerator.new()
	g.seed = str(x.id).hash()
	match str(x.t):
		"lahev": _dej(n, "lahev", Vector3(0, 0.04, 0), 0.0, 1.0, 1.25)
		"muzik":
			var y := 0.0
			for i in 7:
				var m := _dej(n, "kamen_a" if g.randf() < 0.5 else "kamen_b", Vector3.ZERO)
				var bb := m.mesh.get_aabb().size
				var v: float = [0.72, 0.60, 0.54, 0.44, 0.36, 0.28, 0.20][i] / maxf(bb.x, bb.z)
				m.transform = Transform3D(Basis(Vector3.UP, g.randf() * TAU) * Basis.from_scale(Vector3(v, v * g.randf_range(0.65, 0.85), v)), Vector3(g.randf_range(-0.03, 0.03), y - 0.03, g.randf_range(-0.03, 0.03)))
				y += bb.y * m.transform.basis.y.length() * 0.80
		"runa":
			var hot := _hotovo(x)
			var m := Stavby.nalez(w, "runa", {})
			m.material_override = Stavby.nalez_mat(w, "runa%d" % int(hot), {runy = (0.9 if hot else 0.28) / maxf(w.base_exposure, 0.3)})
			m.position.y = -0.12
			m.rotation.x = g.randf_range(-0.06, 0.06)
			n.add_child(m)
		"tabor":
			var pr: Dictionary = r.tabor._model_ohne
			if not pr.is_empty(): n.add_child(pr.kruh.duplicate())
			var k := _dej(n, "kufr", Vector3(1.4, 0.0, 0.0), 0.5)
			k.position.y = -k.mesh.get_aabb().position.y - 0.02
			_dej(n, "bedna", Vector3(-1.2, 0, 1.0), 0.3)
			_dej(n, "lopata", Vector3(-1.25, 0.55, 0.62), 0.3, 1.0, -0.25)
			_dej(n, "vedro", Vector3(0.2, 0, -1.3), 1.0)
			_dej(n, "lucerna", Vector3(-1.2, 0.62, 1.0), 0.6)
			# zborcené plátno přes tyč
			var t := SurfaceTool.new()
			t.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in 10: for i in 14:
				var f := func(a: float, b: float) -> Vector3:
					var u := a / 14.0 * 2.0 - 1.0
					var z := b / 10.0 * 2.0 - 1.0
					return Vector3(-0.2 + u * 1.25, maxf(0.62 * (1.0 - absf(z) * 1.15) * (0.75 - 0.45 * u) + 0.05 * sin(u * 7.0 + z * 5.0), 0.015 + 0.012 * sin(u * 13.0) * sin(z * 11.0)), 2.7 + z * 1.15)
				for v: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]: t.add_vertex(f.call(i + v.x, j + v.y))
			t.index()
			t.generate_normals()
			var pl := MeshInstance3D.new()
			pl.mesh = t.commit()
			pl.material_override = Stavby.nalez_mat(w, "platno", {barva = Vector3(0.36, 0.33, 0.24), drsnost = 0.95})
			n.add_child(pl)
		"vrak":
			var id := "warhawk" if str(x.id).ends_with("0") else "trojan"
			var m := (load("res://models/aircraft/%s.glb" % id) as PackedScene).instantiate() as Node3D
			Mats.convert(m, w)
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var ma := mi.get_surface_override_material(i) as ShaderMaterial
					if ma == null: continue
					var y := ma.duplicate() as ShaderMaterial # ožehnutý a zašlý povrch
					y.set_shader_parameter("roughness", 1.0)
					y.set_shader_parameter("soot", 0.55)
					mi.set_surface_override_material(i, y)
					w.register(y)
			m.transform = Transform3D(Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.55, 0))
			n.add_child(m)
			_dej(n, "zasilka", Vector3(2.2, 0, 1.4), 0.7)
			_dej(n, "lekarna", Vector3(1.7, 0.0, 2.4), 0.2)
		"poklad": _kopec(n, 0)
	return n

func _kopec(n: Node3D, faze: int) -> void:
	for q in n.get_children(): q.queue_free()
	var h := Stavby.barva(w, "hlina_t", Color(0.24, 0.165, 0.11), 0.95)
	n.add_child(Stavby._koule(0.62, Vector3(0, -0.03, 0), h, Vector3(1.2, 0.13, 0.9)))
	for i in faze * 2:
		var u := i * 1.3
		n.add_child(Stavby._koule(0.22 + 0.04 * (i % 3), Vector3(cos(u) * 0.95, 0.02, sin(u) * 0.95), h, Vector3(1.2, 0.55, 1.0)))
	if faze == 0:
		for i in 3: _dej(n, "kamen_a", Vector3(cos(i * 2.1) * 0.75, 0.0, sin(i * 2.1) * 0.75), i * 1.0, 1.2)
	if faze >= 3:
		var m := _dej(n, "truhla", Vector3(0, -0.40 + 0.09 * minf(faze, 6.0), 0))
		var v := _dej(n, "truhla_viko", m.position)
		if faze >= 6: v.transform = Transform3D(Basis(Vector3.RIGHT, -1.7), m.position + Vector3(0, 0.42, -0.257) - Basis(Vector3.RIGHT, -1.7) * Vector3(0, 0.42, -0.257))

# ---------- co je na dosah ----------
func cil(o: Vector2, f: Vector2) -> Dictionary:
	if _skryto: return {}
	for i: int in _blizko:
		var x: Dictionary = _blizko[i].x
		if _hotovo(x) and x.t != "runa": continue
		var d := Vector2(float(x.x), float(x.z)) - o
		var dos: float = {vrak = 4.6, tabor = 2.9, poklad = 2.4}.get(x.t, 2.2)
		if d.length() > dos or (d.length() > 1.0 and absf(f.angle_to(d)) > 1.0): continue
		var q := {t = "taj", i = i, x = x, p = Vector3(float(x.x), _blizko[i].y, float(x.z)), akce = str(x.t)}
		match str(x.t):
			"lahev": q.text = "Vytáhnout vzkaz z lahve"
			"muzik": q.text = "Přiložit kámen na mužíka" if Pobyt.mam("kamen") > 0 else "Mužík: chybí kámen k přiložení"
			"runa": q.text = "Přečíst runy"
			"tabor": q.text = "Prohledat opuštěný tábor"
			"vrak": q.text = "Prohledat vrak"
			"poklad":
				var lo := Pobyt.nastroj("lopata")
				q.akce = "" if r.tabor.ruka == "lopata" or not lo else "lopata"
				q.ok = lo
				q.text = "Kopat lopatou" if r.tabor.ruka == "lopata" else ("Vzít lopatu" if lo else "Kyprá hlína: ke kopání je potřeba lopata")
		if x.t == "muzik": q.ok = Pobyt.mam("kamen") > 0
		return q
	return {}

func akce(q: Dictionary) -> void:
	var x: Dictionary = q.x
	var reg := w.region.id
	match str(q.akce):
		"lopata":
			r.tabor._vyber("lopata")
			return
		"":
			return
		"lahev":
			var m: Dictionary = Pobyt.st().get("mapy", {})
			Pobyt.st().mapy = m
			if not m.has(reg): m[reg] = []
			m[reg].append(int(x.cil))
			var p: Dictionary = L[int(x.cil)]
			var d := Vector2(float(p.x) - float(x.x), float(p.z) - float(x.z))
			_text("Vzkaz v lahvi", VZKAZY[absi(str(x.id).hash()) % VZKAZY.size()] + " %s na %s." % [r._m(d.length()), strana(d)])
			Sfx.play("sber_list")
		"muzik":
			if not Pobyt.uber("kamen"):
				Sfx.play("ui_error")
				return
			Sfx.play("sber_kamen")
			Pobyt.st().sila = minf(float(Pobyt.st().sila) + 20.0, 100.0)
			var n := nejblizsi(true)
			if not n.is_empty(): _text("Kamenný mužík", "Mužík ukazuje cestu: %s, %s na %s. Síla +20." % [n.n, r._m(n.d), strana(n.v)])
			else: _text("Kamenný mužík", "Kámen drží. Síla +20.")
		"runa":
			var znovu := _hotovo(x)
			_text("Runový kámen", RUNY[absi(str(x.id).hash()) % RUNY.size()])
			Sfx.play("runa")
			if znovu: return
			var pl := Pobyt.novy_plan() if randf() < 0.45 else ""
			if pl != "": r.hud.zprava("Pod znaky je návod: %s" % Pobyt.nazev(pl), Style.ACC, 6.0)
			else:
				Pobyt.st().zdravi = 100.0
				Pobyt.st().teplo = maxf(float(Pobyt.st().teplo), 80.0)
				r.hud.zprava("Kámen hřeje. Zdraví je plné.", Style.GRN, 5.0)
		"tabor":
			Sfx.play("stavba", -5.0, 1.2)
			_text("Deník z tábora", DENIKY[absi(str(x.id).hash()) % DENIKY.size()])
			r.hud.zprava("Nalezeno: " + Pobyt.nadel(Pobyt.TABOR), Style.GRN, 5.0)
			var pl := Pobyt.novy_plan()
			if pl != "": r.hud.zprava("V deníku je postup: %s" % Pobyt.nazev(pl), Style.ACC, 6.0)
		"vrak":
			Sfx.play("stavba", -3.0, 0.8)
			_text("Vrak letadla", ZAZNAMY[absi(str(x.id).hash()) % ZAZNAMY.size()])
			r.hud.zprava("Nalezeno: " + Pobyt.nadel(Pobyt.VRAK), Style.GRN, 5.0)
			if not "kompas" in Pobyt.st().artefakty: Pobyt.st().artefakty.append("kompas")
	_objev(q.i, x)

func _objev(i: int, x: Dictionary) -> void:
	if Pobyt.objev("tajemstvi", str(x.id)):
		var n := pocet()
		r.hud.zprava("%s   ·   %d / %d v oblasti" % [NAZVY[x.t], n.x, n.y], Style.INK, 4.0)
	if x.t in ["runa", "lahev"] and _blizko.has(i): # runy se rozzáří, lahev zmizí
		if _blizko[i].n: _blizko[i].n.queue_free()
		_blizko.erase(i)
		if x.t == "lahev": _blizko[i] = {x = x, y = 0.0, n = null}
		_t = 0.0
	Game.store()

func _text(nadpis: String, t: String) -> void:
	r.hud.dopis(nadpis, t)
	var z: Array = Pobyt.st().get("texty", [])
	Pobyt.st().texty = z
	if not z.any(func(q: Array) -> bool: return q[1] == t): z.append([nadpis, t])

static func strana(d: Vector2) -> String:
	return ["sever", "severovýchod", "východ", "jihovýchod", "jih", "jihozápad", "západ", "severozápad"][posmod(int(roundf(atan2(d.x, -d.y) / (TAU / 8.0))), 8)]

## Nejbližší neobjevené místo: {n název, d vzdálenost, v směr}
func nejblizsi(bez_nejblizsich := false) -> Dictionary:
	var b := {}
	var bd := 1e9
	for i in L.size():
		var x: Dictionary = L[i]
		if _hotovo(x) or (x.t == "poklad" and not _znamy(i)): continue
		var v := Vector2(float(x.x) - c.p.x, float(x.z) - c.p.z)
		if v.length() < bd and (not bez_nejblizsich or v.length() > 25.0):
			bd = v.length()
			b = {n = NAZVY[x.t].to_lower(), d = bd, v = v}
	for j: Dictionary in Jeskyne.mista(w.region.id).jeskyne:
		var v := Vector2(float(j.x) - c.p.x, float(j.z) - c.p.z)
		if not Pobyt.objeveno("jeskyne", str(j.id)) and v.length() < bd:
			bd = v.length()
			b = {n = "jeskyně", d = bd, v = v}
	return b

## Vyznačený poklad, který ještě není vykopaný
func poklad() -> Dictionary:
	var b := {}
	var bd := 1e9
	for i: Variant in Pobyt.st().get("mapy", {}).get(w.region.id, []):
		var x: Dictionary = L[int(i)]
		var v := Vector2(float(x.x) - c.p.x, float(x.z) - c.p.z)
		if not _hotovo(x) and v.length() < bd:
			bd = v.length()
			b = {d = bd, v = v}
	return b

func kopej(o: Vector2, f: Vector2) -> void:
	for i: int in _blizko:
		var x: Dictionary = _blizko[i].x
		if x.t != "poklad" or _hotovo(x): continue
		var d := Vector2(float(x.x), float(x.z)) - o
		if d.length() > 2.6 or (d.length() > 1.0 and absf(f.angle_to(d)) > 1.0): continue
		var n := int(_kopu.get(i, 0)) + 1
		_kopu[i] = n
		Sfx.play("kopani", 0.0, randf_range(0.92, 1.08))
		r.klepnuti = 0.5
		if _blizko[i].n: _kopec(_blizko[i].n, n)
		if n < 6: return
		Sfx.play("truhla")
		r.hud.jen("Zakopaná truhla: " + Pobyt.nadel(Pobyt.TRUHLA), Style.GRN, 6.0)
		var a := Pobyt.novy_artefakt(str(x.id))
		if a != "": r.hud.zprava("Starožitnost: %s" % Pobyt.ARTEFAKTY[a].n, Style.ACC, 7.0)
		_objev(i, x)
		return
	Sfx.play("kopani", -4.0)
	# lopata u vody a na louce občas odkryje jíl nebo kámen
	if randf() < 0.35: r.hud.zprava("Jíl  +%d" % Pobyt.pridej("jil", 1) if w.region.mask(c.p.x, c.p.z).b > 0.25 else "Kámen  +%d" % Pobyt.pridej("kamen", 1), Style.INK, 1.5)

func warm(at: Vector3) -> void:
	if L.is_empty(): return
	for t: String in NAZVY:
		var n := _postav({t = t, id = "x:%s:0" % t})
		add_child(n)
		n.global_position = at
		_w.append(n)

func ready_() -> void:
	for n in _w: n.queue_free()
	_w.clear()
