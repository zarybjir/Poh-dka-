class_name Zivot
extends Node3D
## Živý svět: porost u cesty se při doteku rozhoupe a cinkne, podél cesty žijí malí obyvatelé, kteří si dětí všímají (dívají se, vyskočí s nimi, uskočí), a po vodě plavou kachňata.
## Nic z toho nepřekáží: obyvatelé stojí mimo cestu a nemají kolizi. Všechno obstará jeden uzel a jen poblíž hráčů, aby se hra nesekala.
const DOHLED := 22.0
## Kdo kde žije: [model, velikost, jak se chová]. zem = poskakuje na místě, let = sedí a před dětmi vzlétne, voda = plave dokola.
const KDO := {
	"les": [["pernicek", .52, "zem"], ["motyl", 2.0, "let"], ["pernicek", .44, "zem"], ["motyl", 1.7, "let"]],
	"mlyn": [["zaba", .55, "zem"], ["motyl", 2.0, "let"], ["mysak", .55, "zem"]],
	"jeskyne": [["permonik", .55, "zem"], ["letavka", .8, "let"]],
	"led": [["snehulak", .55, "zem"], ["kotatko", .9, "zem"]],
	"zamek": [["kniha_ptak", 1.0, "let"], ["mysak", .5, "zem"], ["kniha_ptak", .8, "let"]]}
const VODA := {"les": "kachnatko", "mlyn": "kachnatko"}
const BARVY := ["ff9ad0", "8fd3ff", "ffd76a", "b8a2ff", "9be59a"]
var L: Level
var _ob := []                 # obyvatelé
var _po := {}                 # čtverec 2 × 2 m → [[multimesh, číslo, tvar, druh], …]
var _km := []                 # co se právě houpe: [záznam, čas, osa]
var _ts := 0.0                # prodleva mezi zvuky
var _tk := 0.0
var _ku := {}                 # kulisa → kdy se zhoupla naposled
var _mal: Array[Kulisa] = []
static func zacatek(l: Level) -> void: var z := Zivot.new(); z.L = l; l.add_child(z)
func _ready() -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash(L.id + "zivot")
	for e in L.porost: var b := Vector2i(floori(e[2].origin.x / 2.0), floori(e[2].origin.z / 2.0)); _po.get_or_add(b, []).append(e)
	L.porost = []; for q in L.things: if q is Kulisa and q.p.has("kol") and maxf(q.p.kol[0], q.p.kol[2]) < 1.5: _mal.append(q)
	if L.world < 5 and L.zije: _osidli(r)
	if Game.args.has("zivot"): print("ZIVOT ", _ob.size(), " ", _ob.map(func(o): return [o.typ, o.dom.snappedf(.1)]), " porost ", _po.size(), " stop ", L._spoje.size())
## Obyvatelé stojí těsně vedle cesty ve stejné výšce, zhruba po deseti metrech, nikdy v aréně ani na místě minihry.
func _osidli(r: RandomNumberGenerator) -> void:
	var k: Array = KDO[Game.WORLDS[L.world]]; var mi: Array[Vector2] = []; var n := 0; var keys: Array = L.ter.out.keys(); keys.sort(); var mez := 11.0 if Game.mobil else 7.0
	keys.sort_custom(func(a, b): return hash(a) < hash(b))
	for c: Vector2i in keys:
		var h: float = L.ter.out[c]; var bl := 9.0; var ok := true
		for i in range(-2, 3): for j in range(-2, 3):
			var q = L.ter.cells.get(c + Vector2i(i, j)); if q == null: continue
			bl = minf(bl, Vector2(i, j).length()); var r_: float = h - q[0]; if r_ < -.9 or r_ > (2.7 if i - j <= 0 and j >= 0 else .7): ok = false      # na skalce za cestou je vidět, před ní by překážel
		if not ok or bl < 1.0 or bl > 2.1: continue
		var p := Vector2(c.x + .5, c.y + .5); if mi.any(func(q): return q.distance_to(p) < mez) or L._reserved(p, 1.3) or _obsazeno(p): continue
		if p.distance_to(Vector2(L.start_p.x, L.start_p.z)) < 4.0 or p.x < L.start_p.x and p.y > L.start_p.z: continue      # před kamerou na začátku nikdo nestojí
		mi.append(p); _pridej(k[n % k.size()], Vector3(p.x, h, p.y), r); n += 1
	var v: String = VODA.get(Game.WORLDS[L.world], ""); if v == "": return
	mi.clear()
	for c: Vector2i in L.ter.holes:
		if is_nan(L.ter.holes[c]): continue
		var ok := true; for i in range(-1, 2): for j in range(-1, 2): if not L.ter.holes.has(c + Vector2i(i, j)): ok = false
		var p := Vector2(c.x + .5, c.y + .5); if not ok or mi.any(func(q): return q.distance_to(p) < 8.0) or L._reserved(p, 1.1) or mi.size() > 7: continue
		mi.append(p); for i in (1 if L.world else 2): _pridej([v, .8 - i * .25, "voda"], Vector3(p.x, L.ter.holes[c], p.y), r, i * 1.2)
func _obsazeno(p: Vector2) -> bool:
	var q := Vector3(p.x, 0, p.y)
	for e in L.enemies: if is_instance_valid(e) and Vector2(e.position.x - p.x, e.position.z - p.y).length() < (float(e.p.get("r", 8.0)) + 3.0 if e is Boss else 4.0): return true
	for t in L.things: if t is Hricka and t.p.has("zona") and Rect2(t.p.zona[0], t.p.zona[1], t.p.zona[2] - t.p.zona[0], t.p.zona[3] - t.p.zona[1]).grow(1.0).has_point(p): return true
	return L.things.any(func(t): return (t is Kulisa or t is Npc or t is Slovo) and Vector2(t.position.x - q.x, t.position.z - q.z).length() < maxf(1.6, t.reach + .9))
func _pridej(k: Array, p: Vector3, r: RandomNumberGenerator, faze := 0.0) -> void:
	var u := Node3D.new(); add_child(u); u.global_position = p; var m := Mats.model(k[0], true); u.add_child(m); m.scale = Vector3.ONE * k[1]; u.visible = false; var n := {}
	for q in ["kridlo_l", "kridlo_p", "hlava", "v_ocas", "v_ucho_l", "v_ucho_p"]: var w := m.find_child(q, true, false) as Node3D; if w: n[q] = [w, w.rotation]
	if k[0] == "motyl": Mats.tint(m, Color(BARVY[r.randi() % BARVY.size()]))
	_ob.append({"u": u, "m": m, "n": n, "s": float(k[1]), "typ": k[2], "dom": p, "t": r.randf() * 9.0 + faze, "smer": r.randf() * TAU, "y": 0.0, "vy": 0.0, "cil": p, "kl": 0.0, "f": faze, "hop": 0.0})
func _uz(o: Dictionary, k: String, r: Vector3) -> void: if o.n.has(k): o.n[k][0].rotation = o.n[k][1] + r
func _process(dt: float) -> void:
	if not L.ready_ or L.player == null: return
	_ts -= dt; _tk -= dt; _houpej(dt); if _tk <= 0.0: _tk = .07; _dotek()
	for o in _ob:
		var h := L.hrac(o.u.global_position); var v: Vector3 = h.global_position - o.u.global_position; var d := Vector2(v.x, v.z).length(); var vid := d < DOHLED
		if o.u.visible != vid: o.u.visible = vid
		if not vid: continue
		o.t += dt
		match o.typ:
			"zem": _zem(o, dt, h, v, d)
			"let": _let(o, dt, h, v, d)
			"voda": _voda(o, dt, v, d)
## Poskakuje kolem svého místa. Když je dítě blízko, otočí se za ním, a když dítě vyskočí, vyskočí taky.
func _zem(o: Dictionary, dt: float, h: Hrac, v: Vector3, d: float) -> void:
	var m: Node3D = o.m; o.hop -= dt; var u: Node3D = o.u
	if d < 6.0:
		o.smer = atan2(v.x, v.z)
		if o.y <= 0.0 and h.velocity.y > 3.5 and o.hop <= 0.0: o.vy = 3.4; o.hop = .5
		elif o.y <= 0.0 and d < 4.5 and o.hop <= -2.4: o.vy = 2.6; o.hop = .5      # radostí poskočí i sám
	elif o.y <= 0.0 and o.hop <= -1.8:
		o.hop = .4 + fmod(o.t * 7.3, 1.6); var c: Vector3 = o.dom + Vector3(sin(o.t * 3.1), 0, cos(o.t * 2.3)) * .55; o.cil = c; o.smer = atan2(c.x - u.position.x, c.z - u.position.z); o.vy = 2.0
	if o.y > 0.0 or o.vy > 0.0: o.vy -= 11.0 * dt; o.y = maxf(0.0, o.y + o.vy * dt); if o.y == 0.0: o.vy = 0.0; o.kl = 1.0
	if d >= 6.0 and o.y > 0.0: u.position.x = move_toward(u.position.x, o.cil.x, dt * 1.6); u.position.z = move_toward(u.position.z, o.cil.z, dt * 1.6)
	o.kl = move_toward(o.kl, 0.0, dt * 4.0); m.position.y = o.y; m.rotation.y = lerp_angle(m.rotation.y, o.smer, 1.0 - exp(-dt * 7.0)); var q: float = -.16 * o.kl + clampf(o.vy * .03, -.05, .1) + sin(o.t * 3.0) * .015
	m.scale = Vector3(1.0 - q * .5, 1.0 + q, 1.0 - q * .5) * o.s; m.rotation.z = sin(o.t * 2.1) * .05; _uz(o, "hlava", Vector3(sin(o.t * 1.3) * .06, 0, sin(o.t * 1.9) * .10)); _uz(o, "v_ocas", Vector3(0, sin(o.t * 6.0) * .4, 0))
## Sedí, a když se dítě přiblíží, vzlétne, obletí ho a sedne si zpátky.
func _let(o: Dictionary, dt: float, h: Hrac, v: Vector3, d: float) -> void:
	var m: Node3D = o.m; var u: Node3D = o.u
	if d < 2.6 and o.kl <= 0.0: o.kl = 5.0; o.f = o.t
	o.kl -= dt; var leti: bool = o.kl > 0.0; var c: Vector3 = o.dom + Vector3.UP * .55
	if o.kl > 1.4: var a: float = (o.t - o.f) * 1.7; c = h.global_position + Vector3(cos(a) * 1.7, 1.7 + sin(o.t * 2.6) * .3, sin(a) * 1.7)
	var k := c - u.position; if k.length() > .04: u.position += k * minf(1.0, dt * (2.2 if leti else 1.6)); if Vector2(k.x, k.z).length() > .1: m.rotation.y = lerp_angle(m.rotation.y, atan2(k.x, k.z), minf(1.0, dt * 6.0))
	var w: float = sin(o.t * (21.0 if k.length() > .15 else 3.0)) * (.9 if k.length() > .15 else .5); _uz(o, "kridlo_l", Vector3(0, 0, w)); _uz(o, "kridlo_p", Vector3(0, 0, -w)); m.position.y = sin(o.t * 2.0) * .05
	if o.n.is_empty(): m.scale = Vector3(1.0, 1.0 + w * .25, 1.0) * o.s
## Plave dokola po hladině, u dětí zpomalí a podívá se na ně.
func _voda(o: Dictionary, dt: float, v: Vector3, d: float) -> void:
	var u: Node3D = o.u; var m: Node3D = o.m; if d < 3.2: m.rotation.y = lerp_angle(m.rotation.y, atan2(v.x, v.z), minf(1.0, dt * 4.0)); m.position.y = absf(sin(o.t * 6.0)) * .08; return
	o.kl += dt * .55; var a: float = o.kl - o.f * .55; var c: Vector3 = o.dom + Vector3(cos(a), 0, sin(a)) * .85; var k := c - u.position; u.position += k * minf(1.0, dt * 2.0); m.rotation.y = lerp_angle(m.rotation.y, -a, minf(1.0, dt * 4.0)); m.position.y = sin(o.t * 2.4) * .03; m.rotation.z = sin(o.t * 2.0) * .06
# ---------------------------------------------------------------- dotek
func _dotek() -> void:
	for h in L.hraci:
		if h.dead or h.frozen or Vector2(h.velocity.x, h.velocity.z).length() < 1.2: continue
		var p := h.global_position; var b := Vector2i(floori(p.x / 2.0), floori(p.z / 2.0))
		for i in range(-1, 2): for j in range(-1, 2):
			for e in _po.get(b + Vector2i(i, j), []):
				var q: Vector3 = e[2].origin; if absf(q.y - p.y) > 1.6 or Vector2(q.x - p.x, q.z - p.z).length() > 1.25 or _km.any(func(k): return k[0] == e): continue
				if _km.size() < 14: _km.append([e, 0.0, Vector3(h.velocity.z, 0, -h.velocity.x).normalized()]); _cinkni(e, q)
		for k in _mal:
			if not is_instance_valid(k) or k.m == null or not k.visible: continue
			if absf(k.global_position.y - p.y) < 1.5 and Vector2(k.global_position.x - p.x, k.global_position.z - p.z).length() < k.reach + .62 and L.time - _ku.get(k, -9.0) > 1.6:
				_ku[k] = L.time; var s := k.m.scale; var w := k.create_tween(); w.tween_property(k.m, "scale", s * Vector3(1.07, .91, 1.07), .08); w.tween_property(k.m, "scale", s, .5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); _zvuk(k.global_position)
func _cinkni(e: Array, q: Vector3) -> void:
	var n: String = e[3]; var c := Color("ffd1ec") if L.world == 0 else (Color("cfeaff") if L.world == 3 else (Color("f3e6c8") if L.world == 4 else Color("d8f3b8")))
	if not Game.mobil and _km.size() < 5: Fx.burst(L, q + Vector3.UP * .5, c, 4, "prach" if L.world == 3 else ("list" if n.begins_with("trs") or L.world == 1 else "hvezda"), 1.6, .13)
	_zvuk(q)
## Každý dotek zahraje jiný tichý tón, takže běh porostem zní jako zvonkohra.
var _ton := 0
func _zvuk(q: Vector3) -> void:
	if _ts > 0.0 or L.talking: return
	_ts = .16; _ton = (_ton + 1 + randi() % 2) % 6
	if L.world == 0 or L.world == 2: Zvuk.play("zvonek_%d" % (_ton + 1), 1.5, -20.0, q)
	else: Zvuk.play("krok_%s_%d" % [["trava", "trava", "kamen", "snih", "drevo"][L.world], _ton % 4 + 1], 1.3, -9.0, q)
func _houpej(dt: float) -> void:
	for i in range(_km.size() - 1, -1, -1):
		var k: Array = _km[i]; k[1] += dt; var e: Array = k[0]; var a: float = sin(k[1] * 15.0) * exp(-k[1] * 3.6) * .34; var t: Transform3D = e[2]
		if k[1] > 1.2: (e[0] as MultiMesh).set_instance_transform(e[1], t); _km.remove_at(i); continue
		(e[0] as MultiMesh).set_instance_transform(e[1], Transform3D(Basis(k[2], a) * t.basis, t.origin))
