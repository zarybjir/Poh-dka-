class_name Level
extends Node3D
## Základ úrovně: stavba terénu a věcí, příznaky hádanek, rozhovory, průběh.
signal dipped(c: String)
signal priznak(k: String)
const VOID := -1000.0
var id := ""
var world := 0
var title := ""
var styl := {}
var vody := {}            # výška hladiny -> obrys (pro zrcadlo)
var ter := Teren.new()
var malba := Malba.new()
var cam := Kamera.new()
var hud: Hud
var player: Hrac          # první hráč
var hraci: Array[Hrac] = []
var klice := 0
var duchove := []         # obrysy hráčů
var _slunce: DirectionalLight3D
var _mimo := 0.0
var jiskra: Jiskra
var things: Array[Vec] = []
var enemies: Array = []
var beams: Array = []
var beams_dirty := false
var lamps: Array = []
var flags := {}
var checkpoint := Vector3.ZERO
var start_p := Vector3.ZERO
var min_y := 0.0
var time := 0.0
var finished := false
var talking := false
var hint := ""
var hint_nez := ""         # podmínka, po které rada neplatí
var letters := {}
var drops_n := 0
var navic := 0             # srdíčko navíc od plné studánky
var drops_all := 0
var _drops := []
var _drop_i := {}
var _wrong := 0
var vod: Vodic
var zlata: Zlata
var pruvodce: Pruvodce
var _keep_r := []
var _keep := []       # místa bez trávy
var _spoje := []      # stopy od věcí k branám, které otevírají
var porost := []      # rostliny u cesty, které se při doteku rozhoupou: [multimesh, číslo, tvar, druh]
var zije := true      # podél cesty žijí malí obyvatelé (Zivot)
var ready_ := false
var music := ""
var _env: WorldEnvironment
var solve_failed := ""
var herci := {}           # kdo mluví -> Rig na scéně
var zoom := 0.0           # odstup kamery při scéně, 0 = běžný
var _sc := 0
var _preskoc := false
var _opakuje := false      # úroveň začíná znovu jen kvůli výměně hráčů: scény, které už děti viděly, proběhnou hned
var _klic_sc := ""

# ---------------------------------------------------------------- stavba
func build() -> void: pass                       # přepíše úroveň
func solve(_b: Bot) -> void: pass                # postup automatického hráče
## Obdélník podlahy. t: 0 základ, 1 cesta, 2 dlažba
func pole(x: int, z: int, w: int, d: int, h: float, t := 0) -> void:
	for i in w: for j in d: ter.cells[Vector2i(x + i, z + j)] = [h, t]; ter.holes.erase(Vector2i(x + i, z + j))
func kruh(cx: float, cz: float, r: float, h: float, t := 0) -> void:
	for i in range(floori(cx - r), ceili(cx + r) + 1): for j in range(floori(cz - r), ceili(cz + r) + 1): if Vector2(i + .5 - cx, j + .5 - cz).length() <= r: ter.cells[Vector2i(i, j)] = [h, t]; ter.holes.erase(Vector2i(i, j))
## Cesta mění jen povrch existujících buněk. body = [[x,z],...]
func cesta(body: Array, sir := 1.6, t := 1) -> void:
	for k in body.size() - 1:
		var a := Vector2(body[k][0], body[k][1]); var b := Vector2(body[k + 1][0], body[k + 1][1])
		for c in ter.cells: if Geometry2D.get_closest_point_to_segment(Vector2(c.x + .5, c.y + .5), a, b).distance_to(Vector2(c.x + .5, c.y + .5)) < sir * .5 + .2: ter.cells[c][1] = t
func povrch(x: int, z: int, w: int, d: int, t: int) -> void: for i in w: for j in d: if ter.cells.has(Vector2i(x + i, z + j)): ter.cells[Vector2i(x + i, z + j)][1] = t
## Díra: propast (hl = NAN), nebo voda s hladinou hl.
func dira(x: int, z: int, w: int, d: int, hl := NAN) -> void: for i in w: for j in d: var c := Vector2i(x + i, z + j); ter.cells.erase(c); ter.holes[c] = hl
func voda(x: int, z: int, w: int, d: int, hl := -.7) -> void: dira(x, z, w, d, hl)
## Věc na souřadnicích x,z (střed). Výška se bere z terénu, jde ji zadat p.y. Podmínky obtížnosti p.od, p.do.
func dej(c: GDScript, x: float, z: float, p := {}) -> Vec:
	if Game.diff < p.get("od", 0) or Game.diff > p.get("do", 2): return null
	var v: Vec = c.new(); v.L = self; v.p = p; v.id = p.get("id", ""); v.position = Vector3(x, p.get("y", base_y(x, z)), z); things.append(v); _keep.append(Vector2(x, z)); return v
## Ozdoba nebo stavba. V okolí (mimo podlahu) si vezme výšku okolí; plocha = poloměr srovnaného místa, h = jeho výška.
func kulisa(model: String, x: float, z: float, p := {}, druh: GDScript = Kulisa) -> Vec:
	p.model = model; if p.has("plocha"): ter.flats.append([x, z, p.plocha, p.get("h")]); _keep_r.append([Vector2(x, z), p.plocha + 1.5])
	return dej(druh, x, z, p)
func nepritel(druh: String, x: float, z: float, p := {}) -> void:
	if Game.diff < p.get("od", 0) or Game.diff > p.get("do", 2): return
	var e := Nepritel.new(); e.L = self; e.druh = druh; e.p = p; e.position = Vector3(x, p.get("y", floor_at(x, z)), z); enemies.append(e)
## Kapky barvy: řada bodů. kap([[x,z],...]) nebo kap([[x,z,y],...])
func kap(body: Array) -> void: for b in body: _drops.append([Vector3(b[0], (b[2] if b.size() > 2 else base_y(b[0], b[1])) + .45, b[1]), null, false])
func rada_kapek(x0: float, z0: float, x1: float, z1: float, n: int, dy := 0.0) -> void: for i in n: var k := float(i) / maxi(1, n - 1); var x := lerpf(x0, x1, k); var z := lerpf(z0, z1, k); kap([[x, z, base_y(x, z) + dy * sin(k * PI)]])
## Vyhlídka: v okruhu r kamera klesne a ukáže obzor. p: sklon, odstup, zdvih, volno (poloměr bez okolí), klin (jak daleko dozadu nesmí okolí stínit dominantu), luna, nebe (barvy oblohy místo barev světa), hory a hory_od (které vrstvy hor).
var _vyhledy := []
func vyhled(x: float, z: float, r := 8.0, p := {}) -> void: p.merge({"x": x, "z": z, "r": r}); _vyhledy.append(p); ter.vyhledy.append([Vector2(x, z), p.get("volno", r + 6.0), p.get("klin", 0.0)])
## Obří věc na obzoru vyhlídky: vp = metrů vpravo, dal = metrů dozadu, y = výška paty. Vrací uzel k rozhýbání.
func obr(model: String, x: float, z: float, vp: float, dal: float, y: float, mer := 1.0, rot := 0.0) -> Node3D:
	var n := Mats.model(model, true); n.position = Vector3(x, y, z) + Kamera.right() * vp + Kamera.up_dir() * dal; n.rotation.y = deg_to_rad(rot - 45.0); n.scale = Vector3.ONE * mer; ter.add_child(n); obri.append(n); return n
var obri: Array[Node3D] = []
func start(x: float, z: float) -> void: start_p = Vector3(x, floor_at(x, z), z); checkpoint = start_p

# ---------------------------------------------------------------- dotazy na terén
func floor_at(x: float, z: float) -> float: return ter.height(x, z)
func is_floor(x: float, z: float) -> bool: return ter.is_floor(x, z)
## Výška podlahy, nad dírou výška nejbližšího okraje.
func base_y(x: float, z: float) -> float:
	if is_floor(x, z): return floor_at(x, z)
	var b := 0.0; var bd := 1e9; var c := Vector2i(floori(x), floori(z))
	for i in range(-6, 7): for j in range(-6, 7): var q = ter.cells.get(c + Vector2i(i, j)); if q != null: var d := Vector2(c.x + i + .5 - x, c.y + j + .5 - z).length(); if d < bd: bd = d; b = q[0]
	return b
func hole_at(x: float, z: float) -> bool: return ter.holes.has(Vector2i(floori(x), floori(z)))
func hole_level(x: float, z: float) -> float: return ter.holes.get(Vector2i(floori(x), floori(z)), NAN)
func floor_pos(p: Vector3) -> Vector3: return Vector3(p.x, base_y(p.x, p.z), p.z)
func kill_y(p: Vector3) -> float:
	var h := hole_level(p.x, p.z); return h - .75 if not is_nan(h) else propast.get(Vector2i(floori(p.x), floori(p.z)), min_y - 3.0)
var propast := {}          # buňky, ve kterých se bublina objeví dřív než až pod nejnižší podlahou
func surface(p: Vector3) -> String:
	if absf(floor_at(p.x, p.z) - p.y) > .15: return "drevo"
	var t: int = ter.cells.get(Vector2i(floori(p.x), floori(p.z)), [0, 0])[1]
	return [["trava", "kamen", "kamen"], ["trava", "kamen", "kamen"], ["kamen", "snih", "kamen"], ["snih", "kamen", "kamen"], ["kamen", "trava", "kamen"]][world][t]
func slippery(p: Vector3) -> bool: return world == 3 and absf(floor_at(p.x, p.z) - p.y) < .1 and ter.cells.get(Vector2i(floori(p.x), floori(p.z)), [0, 0])[1] == 1
func safe_at(p: Vector3) -> bool:
	for o in [Vector2(.42, 0), Vector2(-.42, 0), Vector2(0, .42), Vector2(0, -.42)]: if absf(floor_at(p.x + o.x, p.z + o.y) - p.y) > .12: return false
	for e in enemies: if is_instance_valid(e) and e.global_position.distance_to(p) < 1.6: return false
	for q in things: if (q is Louze and q.enabled or q is Koule) and q.global_position.distance_to(p) < 1.5: return false
	return true
func clamp_floor(a: Vector3, g: Vector3) -> Vector3:
	var last := a; var n := 12
	for i in range(1, n + 1):
		var q := a.lerp(g, float(i) / n); var h := floor_at(q.x, q.z)
		if h < a.y - 2.5 or h > a.y + 1.1 or hole_at(q.x, q.z) or _za_branou(a, q): break
		last = Vector3(q.x, h, q.z)
	return last
func _za_branou(a: Vector3, q: Vector3) -> bool:
	for t in things:
		if not (t is Brana) or t.open or absf(t.global_position.y - a.y) > 2.0: continue
		var i := 0 if t.p.get("osa", "x") == "x" else 2; var g: Vector3 = t.global_position
		if absf(a[2 - i] - g[2 - i]) < 4.5 and (a[i] < g[i]) != (q[i] < g[i] - .4 * signf(g[i] - a[i])): return true
	return false
## Pevná zem na druhé straně díry, kam bublina přenese toho, komu se skok nedaří. a = kam se vrací, g = kde spadl. Vrací INF, když tam žádná není.
func za_dirou(a: Vector3, g: Vector3) -> Vector3:
	var s := Vector2i(floori(a.x), floori(a.z)); var tu := {s: true}; var f := [s]; var i := 0      # odkud se dá dojít i bez skoku
	while i < f.size() and i < 900:
		var c: Vector2i = f[i]; i += 1
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if not tu.has(c + o) and ter.cells.has(c + o) and absf(ter.cells[c + o][0] - ter.cells[c][0]) < 1.2: tu[c + o] = true; f.append(c + o)
	var r := Vector3.INF; var b := 99.0; var pa := postup(a)
	for c: Vector2i in ter.cells:
		if tu.has(c) or _dal.get(c, 0) <= pa: continue
		var q := Vector3(c.x + .5, ter.cells[c][0], c.y + .5); var d := Vector2(q.x - a.x, q.z - a.z).length()
		if d > 16.0 or absf(q.y - a.y) > 5.0: continue
		d += Vector2(q.x - g.x, q.z - g.z).length() * .5; if d < b and safe_at(q) and not _za_branou(a, q): b = d; r = q
	return r
func crate_top(c: Vector3, me: Vec) -> float:
	var t := VOID
	for q in things: if q is Bedna and q != me and Vector2(q.global_position.x - c.x, q.global_position.z - c.z).length() < .6 and q.global_position.y < c.y - .4: t = maxf(t, q.global_position.y + q.vys)
	return t
func crate_free(c: Vector3, me: Vec) -> bool:
	if not is_floor(c.x, c.z) and not hole_at(c.x, c.z): return false
	if floor_at(c.x, c.z) > c.y + .06: return false
	var q := PhysicsShapeQueryParameters3D.new(); var s := BoxShape3D.new(); s.size = Vector3(.86, .7, .86); q.shape = s; q.transform.origin = c + Vector3(0, .55, 0); q.collision_mask = 1 | 8 | 16
	if me: for ch in me.get_children(): if ch is CollisionObject3D: q.exclude = q.exclude + [ch.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func nearest_enemy(p: Vector3, r: float) -> Node3D:
	var b: Node3D = null
	for e in enemies: if is_instance_valid(e) and not e.dead and e.global_position.distance_to(p) < r: r = e.global_position.distance_to(p); b = e
	return b

# ---------------------------------------------------------------- příznaky
func set_flag(k: String, v: bool) -> void:
	var nova: bool = v and not flags.get(k, false); flags[k] = v; if nova: priznak.emit(k)
func get_flag(k: String) -> bool: return flags.get(k, false)
## "a&b", "a|b", "!a"; & má přednost.
func cond(e: String) -> bool:
	if e == "": return true
	for o in e.split("|"):
		var ok := true
		for q in o.split("&"): if (flags.get(q.trim_prefix("!"), false) as bool) == q.begins_with("!"): ok = false; break
		if ok: return true
	return false

# ---------------------------------------------------------------- spuštění
func prepare() -> void:     # běží ve vlákně
	styl = Styly.S[Game.WORLDS[world]].duplicate(true); styl.svet = Game.WORLDS[world]; Mats.svet = styl.svet; styl.doba = clampi(int(id[2]) - 1, 0, 2); Game.cas("  styl"); build(); Game.cas("  věci"); useky = Useky.new(self); Studanka.postav(self); ter.styl = styl; Game.cas("  úseky"); ter.build(); Game.cas("  terén")
	for c in ter.cells: min_y = minf(min_y, ter.cells[c][0])
	_spoje = Spoj.cesty(self); _scatter(); Game.cas("  porost"); _water(); Game.cas("  voda"); _zmer()
func _ready() -> void:
	Hra.L = self
	_env = WorldEnvironment.new(); _env.environment = Styly.environment(styl); add_child(_env); _slunce = Styly.sun(styl); add_child(_slunce); add_child(ter); add_child(malba); malba.setup(Rect2(ter.bounds))
	hud = Hud.new(); hud.L = self; add_child(hud)
	for i in Game.hraci.size():
		var h := Hrac.new(); h.L = self; h.por = i; h.kdo = Game.hraci[i].h; h.vst = Vstup.new(Game.hraci[i].d); h.position = start_p + Vector3(0, 0, [0, 1.1, -1.1][i]); if not is_floor(h.position.x, h.position.z): h.position = start_p
		h.position.y = floor_at(h.position.x, h.position.z); h.safe = h.position; hraci.append(h)
	player = vedouci()[0]; for h in hraci: add_child(h)
	if hraci.any(func(h): return h.vst.d == "sim"): var st := Stin.new(); st.L = self; st.name = "stin"; add_child(st)
	Game.settings_changed.connect(func():
		for h in hraci:
			h.vst.d = Game.hraci[h.por].d; var m: int = h.po(5, 4, 3) + navic      # změna obtížnosti uprostřed stránky
			if h.is_node_ready() and m != h.max_hearts: h.hearts = clampi(h.hearts + m - h.max_hearts, 1, m); h.max_hearts = m; hud.refresh())
	jiskra = Jiskra.new(); jiskra.L = self; add_child(jiskra); vod = Vodic.new(self); add_child(vod); zlata = Zlata.new(); zlata.L = self; add_child(zlata); jiskra.global_position = start_p + Vector3(-1, 2, 0)
	for t in things:
		if (t is Kulisa or t.p.has("plocha")) and not t.p.has("y"): t.position.y = ter.any_height(t.position.x, t.position.z)
		add_child(t); t.setup()
	for t in things: if t is Melodie or t is Studanka: t.link()
	Spoj.zaloz(self, _spoje); Spoj.obrazky(self)
	for e in enemies: add_child(e); e.setup()
	_make_drops(); add_child(cam); add_child(Odraz.new(self))
	for v: Dictionary in _vyhledy: v.y = v.get("y", base_y(v.x, v.z)); add_child(Obzor.new(self, v)); cam.vyhledy.append([Vector3(v.get("kam_x", v.x), v.y, v.z), v.r, v.get("sklon", 7.0), v.get("odstup", 34.0), v.get("zdvih", 3.6)])
	cam.rusi = func() -> bool: return enemies.any(func(e): return is_instance_valid(e) and not e.dead and e.visible and e.global_position.distance_to(cam.target) < 5.5)
	cam.stale = Game.test and not Game.args.has("ukazky") or id == "u61"; cam.smi = func() -> bool: return not talking and _sc == 0 and not player.dead and not finished
	cam.hybe = func() -> bool: return hraci.any(func(h): return h.vst.pohyb().length() > .3 or h.vst.drzi("skok"))
	cam.zaber = func(o: bool) -> void:      # bonusová honička běží, tam hráče nezastavuje
		if _sc == 0: hud.pruhy(o)
		if not id.begins_with("u6") and (o or not talking): mraz(o)
		if o and not id.begins_with("u6"): await get_tree().create_timer(Kamera.ZABER_MIN, false).timeout; if not talking and cam.focus == null: mraz(false)
	cam.jump_to(start_p); cam.current = true; if cam._zab_t > 0.0: cam.zaber.call(true)
	malba.splash(start_p, 12.0, 14.0, 1.0)
	if styl.get("tma", false): var l := OmniLight3D.new(); l.light_color = Color(1, .85, .6); l.light_energy = 1.3; l.omni_range = 6.5; l.position = Vector3(0, 1.6, 0); player.add_child(l)
	if styl.get("tma", false): for h in hraci.slice(1): var l2 := OmniLight3D.new(); l2.light_color = Color(1, .85, .6); l2.light_energy = .8; l2.omni_range = 5.0; l2.position = Vector3(0, 1.6, 0); h.add_child(l2)
	Zvuk.music(music if music != "" else Game.WORLDS[world]); Zvuk.ambient(Game.WORLDS[world]); hud.refresh(); ready_ = true; Zivot.zacatek(self); Pribeh.kamaradi(self); Pruvodce.zacatek(self); Mazlik.zacatek(self); await Pribeh.pridan(self); _opakuje = Game.has_meta("vymena"); Game.remove_meta("vymena")
	began()
func began() -> void: pass
var useky: Useky
var _ryba := Vector3(-8, -2, 0)     # velryba pod ledem: x, z, úhel
func _process(dt: float) -> void:
	time += dt; _od_reci = _od_reci + dt if ticho() else 0.0
	if not player: return
	for o in obri: o.visible = cam.pitch + cam._nak < 34.0
	if Game.mobil: _slunce.directional_shadow_max_distance = 60.0 if cam.pitch < 34.0 else minf(60.0, cam.dist * 1.8)
	if world == 3 and ter.mat:
		var c := cam.target + Vector3(sin(time * .11) * 5.0, 0, cos(time * .16) * 2.2 - .6); var v := Vector2(c.x - _ryba.x, c.z - _ryba.y); var u := lerp_angle(_ryba.z, v.angle(), 1.0 - exp(-dt * .5)); var r := clampf(v.length() * .5, .8, 6.0); _ryba = Vector3(_ryba.x + cos(u) * r * dt, _ryba.y + sin(u) * r * dt, u); ter.mat.set_shader_parameter("ryba", Vector4(_ryba.x, _ryba.y, u, 12.0))
	if not Game.args.has("odstup"): cam.odst = zoom if zoom > 0.0 else 31.0 if enemies.any(func(e): return is_instance_valid(e) and e is Boss and e.active and not e.dead) else 21.5 if Game.mobil else 24.5
	_sleduj(dt)
	_rozhled(dt)
	if _sc > 0 and Input.is_action_just_pressed("pauza"): _preskoc = true; hud.advance.emit()
	if Input.is_action_just_pressed("napoveda") and not talking and not finished: ask_hint()
	_drops_upd(); if ready_ and not finished: _mapuj(dt)
## Rozhlédnutí pravou páčkou. Páčka, která se v klidu nevrací na střed, by kameru držela stranou: stálá malá výchylka se proto po chvíli odečte. Při hraní dotykem se páčky neposlouchají.
var _klid := Vector2.ZERO
var _drzi := Vector2.ZERO
var _drzi_t := 0.0
func _rozhled(dt: float) -> void:
	if Game.mobil and not Game.pad: cam.look = Vector2.ZERO; return
	var v := player.vst.pohled()      # společnou kamerou se rozhlíží jen hlavní hráč, ostatní jí neuhnou
	if v.distance_to(_drzi) > .06: _drzi = v; _drzi_t = 0.0
	_drzi_t += dt
	if _drzi_t > 2.5 and _drzi.length() < .6: _klid = _drzi
	var u := v - _klid; var d := u.length(); cam.look = u / d * minf(1.0, (d - .3) / .6) if d > .3 else Vector2.ZERO
## Kamera sleduje střed mezi hráči a podle rozestupu se oddálí. Kdo zůstane mimo obraz, toho bublina odnese k ostatním.
func _sleduj(dt: float) -> void:
	var zivi := hraci.filter(func(h): return not h.dead and h.nosic == null)
	if Game.s_malym(): _deti(dt, zivi); zivi = zivi.filter(func(h): return not h.maly())
	_zatoulani(dt, zivi); zivi = zivi.filter(func(h): return not zat.has(h))
	if hraci.size() == 1:
		if not player.dead: cam.target = cam.target.lerp(player.global_position + player.dir * (0.0 if player.frozen else 2.6 if player.skl > 0.0 or player.dlouhy else .8), 1.0 if time < .1 else minf(1, dt * 6.0))
		return
	if zivi.is_empty(): zivi = vedouci()
	var mn := Vector2(1e9, 1e9); var mx := -mn; var y := 0.0
	for h in zivi: var q := Vector2(h.global_position.dot(Kamera.right()), h.global_position.dot(Kamera.up_dir())); mn = mn.min(q); mx = mx.max(q); y += h.global_position.y / zivi.size()
	var c := (mn + mx) * .5; cam.target = cam.target.lerp(Kamera.right() * c.x + Kamera.up_dir() * c.y + Vector3.UP * y, 1.0 if time < .1 else minf(1, dt * 5.0))
	var s := maxf((mx.x - mn.x) / 9.5, (mx.y - mn.y) / 7.3); if not Game.args.has("odstup") and zoom <= 0.0: cam.odst = maxf(cam.odst, 24.5 * clampf(s, 1.0, 1.55))
	if s > 1.64 and _sc == 0 and zivi.size() > 1: _mimo += dt
	else: _mimo = 0.0
	if _mimo > (.8 if _spech() else .35):
		_mimo = 0.0; var l := _pozadu(zivi)
		if _spech(): l.za(parak(l), false)
		else: zat[l] = 0.0; jiskra_pak("zatoulal")
## Kdo vede obraz: všichni, nebo jen starší, když s nimi hraje někdo na stupni Nejmenší.
func vedouci() -> Array: return hraci.filter(func(h): return not h.maly()) if Game.s_malym() else hraci
## Malé dítě obraz neposouvá ani nezdržuje. Sotva z něj zmizí, přenese ho bublina k nejbližšímu staršímu.
var _z_obrazu := {}
const Z_OBRAZU := .6
func _deti(dt: float, zivi: Array) -> void:
	for h in zivi:
		if not h.maly(): continue
		if _sc > 0 or talking or cam.focus != null or v_obraze(h.global_position): _z_obrazu[h] = 0.0; continue
		_z_obrazu[h] = _z_obrazu.get(h, 0.0) + dt; var k := parak(h)
		if _z_obrazu[h] > Z_OBRAZU and k and not k.maly(): _z_obrazu[h] = 0.0; h.za(k, false)
## Je z postavy na místě p něco vidět? (aspoň nohy nebo hlava)
func v_obraze(p: Vector3) -> bool: return cam.is_inside_tree() and (cam.is_position_in_frustum(p + Vector3.UP * .2) or cam.is_position_in_frustum(p + Vector3.UP * 1.0))
## Kdo je vzadu. Kdo řeší hádanku, za tím přijdou ostatní.
func _pozadu(zivi: Array) -> Hrac:
	var hr := zivi.filter(func(h): return not _hraje(h)); if not hr.is_empty() and hr.size() < zivi.size(): hr.sort_custom(func(a, b): return a.aktiv < b.aktiv); return hr[0]
	var l: Hrac = zivi[0]; for h in zivi: if postup(h.global_position) - postup(l.global_position) < (3.0 if h.aktiv < l.aktiv else -3.0): l = h
	return l
## Kdo právě řeší hádanku, toho bublina neodnese, ostatní přinese k němu.
func _hraje(h: Hrac) -> bool: return things.any(func(q): return is_instance_valid(q) and q is Hricka and not q.hotovo and q.on() and q.global_position.distance_to(h.global_position) < 9.0 and h in q.hraji())
## Kdo se zatoulal: hráč → jak dlouho je mimo obraz. Záběr zůstane u ostatních, na kraji je k němu šipka a teprve po chvíli ho bublina přinese zpátky.
var zat := {}
const NAVRAT := 9.0
## Při jízdě, honičce a souboji se na nikoho čekat nedá, tam bublina přiletí hned.
func _spech() -> bool: return enemies.any(func(e): return is_instance_valid(e) and e is Boss and e.active and not e.dead) or things.any(func(q): return is_instance_valid(q) and (q is Vlak or q is Hon or q is Stoupa or q is Cukr or q is Konec) and q.get("bezi") == true)
func _zatoulani(dt: float, zivi: Array) -> void:
	for h in zat.keys():
		if not h in zivi or _sc > 0 and rychle(): zat.erase(h); continue
		var q: Vector3 = h.global_position - cam.target
		if absf(q.dot(Kamera.right())) < 8.2 and absf(q.dot(Kamera.up_dir())) < 6.4: zat.erase(h); continue
		if _sc == 0 and not talking: zat[h] += dt
		if zat[h] > NAVRAT or _spech(): zat.erase(h); var u := hraci.filter(func(q): return q != h and not q.dead and _hraje(q)); var k: Hrac = u[0] if u else parak(h); if k: h.za(k, false)
## Vzdálenost od začátku po podlaze: kdo ji má menší, ten je vzadu.
var _dal := {}
func _zmer() -> void:
	var f := [Vector2i(floori(start_p.x), floori(start_p.z))]; _dal[f[0]] = 0; var i := 0
	while i < f.size():
		var c: Vector2i = f[i]; i += 1
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if not _dal.has(c + o) and (ter.cells.has(c + o) or ter.holes.has(c + o)): _dal[c + o] = _dal[c] + 1; f.append(c + o)
func postup(p: Vector3) -> float: return _dal.get(Vector2i(floori(p.x), floori(p.z)), p.x)
## Kusy země, mezi kterými se dá přejít pěšky nebo obyčejným skokem (mezera 1 m). Mosty, vory a houby se nepočítají. Podle toho karta pozná, že k úkolu ještě nevede cesta.
var _kus := {}
func _kusy() -> void:
	var n := 0
	for s: Vector2i in ter.cells:
		if _kus.has(s): continue
		n += 1; _kus[s] = n; var f := [s]; var i := 0
		while i < f.size():
			var c: Vector2i = f[i]; i += 1
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]: if not _kus.has(c + o) and ter.cells.has(c + o) and absf(ter.cells[c + o][0] - ter.cells[c][0]) < 1.3: _kus[c + o] = n; f.append(c + o)
## Číslo kusu země nejblíž k místu, 0 = nikde blízko žádná není.
func kus(p: Vector3, r := 2) -> int:
	if _kus.is_empty(): _kusy()
	var s := Vector2i(floori(p.x), floori(p.z)); var b := 0; var bd := 1e9
	for x in range(-r, r + 1): for z in range(-r, r + 1): var c := s + Vector2i(x, z); var d := Vector2(x, z).length(); if d < bd and _kus.has(c): bd = d; b = _kus[c]
	return b
## Mapa: kam už hráči došli (čtverce 3 × 3 m, ukládá se), a tajná místa [název, střed, poloměr].
const MRIZ := 3
var tajna := []
var _mt := 0.0
func tajne(n: String, x: float, z: float, r := 1.8) -> void: tajna.append([n, Vector2(x, z), r])
func nalezena() -> Array: return Game.save.tajna.get(id, [])
func _klic(x: float, z: float) -> int: return (floori(x / MRIZ) + 500) * 1000 + floori(z / MRIZ) + 500
func byl_tu(c: Vector2i) -> bool: return _byli.has(_klic(c.x + .5, c.y + .5))
var _byli := {}
func _mapuj(dt: float) -> void:
	_mt += dt; if _mt < .1: return
	_mt = 0.0
	if _byli.is_empty(): for k in Game.save.mapa.get(id, []): _byli[int(k)] = true
	for h in hraci:
		if h.dead: continue
		var p: Vector3 = h.global_position
		for o in [Vector2.ZERO, Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]: var k := _klic(p.x + o.x, p.z + o.y); if not _byli.has(k): _byli[k] = true; Game.save.mapa[id] = _byli.keys()
		for q in tajna: if not q[0] in nalezena() and q[1].distance_to(Vector2(p.x, p.z)) < q[2] and h.is_on_floor(): _nasli(q[0], p)
func _nasli(n: String, p: Vector3) -> void:
	Game.save.tajna.get_or_add(id, []).append(n); Game.store(); Zvuk.play("vyreseno"); burst(p + Vector3.UP * 1.2, Color(1, .88, .4), 30, "hvezda"); got_drops(5, p + Vector3.UP); hud.tajne(nalezena().size(), tajna.size()); jiskra_pak("tajne_1")
## Dveře do skrýše: papír zakryje obraz a všichni hráči vyjdou jinde.
var _nese := false
func prenes(p: Vector3) -> void:
	if _nese: return
	_nese = true; mraz(true); var r := ColorRect.new(); r.color = Color(.97, .93, .84, 0); Ui.full(r); hud.root.add_child(r); var t := create_tween(); t.tween_property(r, "color:a", 1.0, .22); await t.finished
	for h in hraci: var q: Vector3 = p + Vector3([0, .9, -.9][h.por], 0, .2 if h.por else 0.0); h.velocity = Vector3.ZERO; h.global_position = floor_pos(q if is_floor(q.x, q.z) else p) + Vector3.UP * .05; h.safe = floor_pos(p)
	zat.clear(); _mimo = 0.0; cam.jump_to(floor_pos(p)); Zvuk.play("stranka"); await get_tree().create_timer(.15, false).timeout
	_nese = false; mraz(talking); t = create_tween(); t.tween_property(r, "color:a", 0.0, .3); t.tween_callback(r.queue_free)
## Které kroky ukazuje Jiskra a v jakém pořadí. Úroveň s rozcestím si je řadí sama podle toho, kde hráči jsou.
func kroky() -> Array: return Vodic.KROKY.get(id, [])
var volno := false         # úseky se dají projít v libovolném pořadí
## Nejbližší jiný hráč, který není v bublině.
func parak(h: Hrac) -> Hrac:
	var b: Hrac = null; var u := hraci.filter(func(q): return q != h and not q.dead and q.nosic == null and not zat.has(q))
	if u.any(func(q): return not q.maly()): u = u.filter(func(q): return not q.maly())
	for q in u: if (b == null or q.global_position.distance_to(h.global_position) < b.global_position.distance_to(h.global_position)): b = q
	return b
func vidno(p: Vector3) -> bool: var q := p - cam.target; return absf(q.dot(Kamera.right())) < 7.0 and absf(q.dot(Kamera.up_dir())) < 6.0
## Všichni hráči se vrátí ke kašně.
func do_kasny() -> void:
	for t in things: if t is Hon or t is Vlak or t is Stoupa: t.respawn()
	for h in hraci: h._za = null; h.dead = false; h.bubble(checkpoint + Vector3(0, 0, [0, .7, -.7][h.por]), false)
func ke_kasne() -> void:
	for h in hraci: h._za = null; h.dead = false; h.bubble(checkpoint + Vector3(0, 0, [0, .7, -.7][h.por]), true)
## Nejbližší hráč k místu p.
func hrac(p: Vector3) -> Hrac:
	if hraci.size() == 1: return player
	var b: Hrac = null; var bd := 1e9
	for h in hraci: var d := h.global_position - p; var l := Vector2(d.x, d.z).length() + absf(d.y) * 2.0 + (1000.0 if h.dead else 0.0); if l < bd: bd = l; b = h
	return b
## Koho si vybere nepřítel: nejmenších si všímá, až když nikdo starší není poblíž.
func cil(p: Vector3) -> Hrac:
	if hraci.size() == 1: return player
	var b: Hrac = null; var bd := 1e9
	for h in pesi(): var l := h.global_position.distance_to(p) + (1000.0 if h.dead else 0.0) + (6.0 if h.um < 0 else 0.0); if l < bd: bd = l; b = h
	return b if b else player
## Hráči, které nikdo nenese.
func pesi() -> Array[Hrac]:
	var a: Array[Hrac] = []; for h in hraci: if h.nosic == null: a.append(h)
	return a
## Je místo blízko středu obrazu? Co je dál, nemusí se hýbat.
func vidi(p: Vector3, r: float) -> bool: return Vector2(p.x - cam.target.x, p.z - cam.target.z).length() < r
func u(p: Vector3, r: float) -> bool: return hraci.any(func(h): return not h.dead and h.global_position.distance_to(p) < r)
## Stojí někdo v pruhu přes celou cestu? Na rozdíl od kruhu se nedá obejít po kraji.
func v_pruhu(x0: float, x1: float, z0: float, z1: float, y := 0.0) -> bool: return hraci.any(func(h): return not h.dead and h.global_position.x > x0 and h.global_position.x < x1 and h.global_position.z > z0 and h.global_position.z < z1 and absf(h.global_position.y - y) < 1.5)
func mraz(v: bool) -> void: for h in hraci: h.frozen = v
func _physics_process(_dt: float) -> void:
	if beams_dirty or (beams.size() > 0 and Engine.get_physics_frames() % 6 == 0):
		beams_dirty = false; var hit := []; for b in beams: hit += b.trace()
		for t in things: if t is Krystal: t.lit(t in hit)
	things = things.filter(func(q): return is_instance_valid(q)); enemies = enemies.filter(func(q): return is_instance_valid(q) and not q.gone)
func respawned() -> void: _sbirej(true); for t in things: t.respawn()
## Odložené věci, ke kterým se od kašny nedá dostat, se vrátí na své místo.
func _sbirej(vse := false) -> void: for t in things: if t is Nosit and not t.used and not hraci.any(func(h): return h.held == t) and t.enabled and t.global_position.distance_to(t.home) > .3 and (vse or not u(t.global_position, 3.0)): t.go_home()
func to_checkpoint() -> void:
	_sbirej(true)
	for t in things: if t is Nacrt and t.p.has("start") and t.bar != t.p.barva: t.znovu()      # přemalované věci mají zase svou barvu
	for t in things: if t is Bedna and not t.floating and not t.moving and t.global_position.distance_to(t.home) > .1 and not _on_plate(t): t.go_home()
func _on_plate(b: Vec) -> bool:
	for t in things: if t is Deska and t.v and t.global_position.distance_to(b.global_position) < .7: return true
	return false

# ---------------------------------------------------------------- kapky
func _make_drops() -> void:
	var za := .75 if styl.get("tma", false) else .18
	for t in things: if t is Pismeno or t is Srdicko or t is Klic or t is Nosit or t is Truhla: Mats.glow(t, za)
	drops_all = _drops.size(); var me := Mats.mesh("kapka")
	for d in _drops:
		var q := MeshInstance3D.new(); q.mesh = me; q.position = d[0]; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q); q.set_instance_shader_parameter("odstin", Color.from_hsv(fmod(d[0].x * .045 + d[0].z * .03 + 10.0, 1.0), .62, 1.0)); q.set_instance_shader_parameter("zar", za); d[1] = q
func _drops_upd() -> void:
	for h in hraci: _drops_h(h)
func _drops_h(h: Hrac) -> void:
	var p := h.global_position + Vector3(0, .5, 0); var i := 0
	for d in _drops:
		i += 1
		if d[2]: continue
		var v: Vector3 = d[0] - p
		if absf(v.x) > 16 or absf(v.z) > 16: continue
		d[1].position.y = d[0].y + sin(time * 2.6 + i * .7) * .07; d[1].rotation.y = time * 2.0 + i
		if v.length() < (1.25 if Game.diff == 0 else 1.0): d[2] = true; d[1].queue_free(); _streak = _streak + 1 if time - _st < 1.2 else 0; _st = time; got_drops(1, d[0])
var _streak := 0
var _st := 0.0
func got_drops(n: int, pos: Vector3) -> void:
	drops_n += n; Game.save.kapky += n; Zvuk.play("kapka", 1.0 + minf(_streak, 12) * .05, -5); burst(pos, Color.from_hsv(randf(), .6, 1), 5); hud.refresh()
	if drops_n % 50 < n and drops_n >= 50 and hrac(pos).heal(): Zvuk.play("srdicko")
func got_letter(n: int, pos: Vector3, k := "") -> void:
	if k == "": k = id
	letters[(k if k != id else "") + str(n)] = true; var bylo := Zlata.cele(k); var a: Array = Game.save.pismena.get(k, []); if not float(n) in a and not n in a: a.append(n); Game.save.pismena[k] = a; Game.store()
	Zvuk.play("pismeno"); burst(pos, Color(1, .85, .3), 26, "hvezda"); fly_to_hud(pos, "pismeno" if k == id else "slabika_%s_%d" % [k, n], n); hud.refresh(); Game.rumble(.3, .5, .3); zlata.mam(not bylo, k)

func got_page(pos: Vector3, k := "") -> void:
	if k == "": k = id
	if not k in Game.save.stranky: Game.save.stranky.append(k); Game.store()
	Zvuk.play("vytrzena_stranka"); burst(pos, Color(1, .92, .7), 30, "hvezda"); fountain(pos); Game.rumble(.3, .6, .4); hud.nalez_stranky(Game.save.stranky.size())
## Den a noc: světlo se během chvíle promění.
func noc(n: bool) -> void:
	if get_flag("noc") == n: return
	set_flag("noc", n); Zvuk.play("den_noc"); var e := _env.environment; var v: Dictionary = Styly.SV[styl.svet]; var pm: ProceduralSkyMaterial = e.sky.sky_material; var t := create_tween().set_parallel(); var d := dl(.9)
	t.tween_property(_slunce, "light_energy", .75 if n else float(v.e), d); t.tween_property(_slunce, "light_color", Color(.55, .66, 1.0) if n else Color(1.0, .86, .7), d); t.tween_property(e, "ambient_light_energy", .5 if n else float(v.okoli), d); t.tween_property(pm, "sky_top_color", Color(.16, .20, .56) if n else v.nebe, d); t.tween_property(pm, "sky_horizon_color", Color(.24, .22, .50) if n else v.obzor, d); cam.shake = .3
## Tužková tečka na zemi (stopa při obkreslování).
func tecka(q: Vector3) -> void:
	var s := MeshInstance3D.new(); var c := SphereMesh.new(); c.radius = .07; c.height = .05; s.mesh = c; s.material_override = Fx.glow_mat(Color("7a6cf0"), .9, false); add_child(s); s.global_position = q + Vector3.UP * .04; var t := s.create_tween(); t.tween_interval(5.0); t.tween_property(s, "scale", Vector3.ZERO, .4); t.tween_callback(s.queue_free)
# ---------------------------------------------------------------- efekty
func burst(p: Vector3, c: Color, n := 12, kind := "kapka") -> void: Fx.burst(self, p, c, n, kind)
func dust(p: Vector3, n: int) -> void: Fx.burst(self, p + Vector3.UP * .1, {0: Color(.95, .9, .75), 1: Color(.9, .9, .75), 2: Color(.6, .55, .8), 3: Color(1, 1, 1), 4: Color(.8, .75, .9)}[world], n, "prach", 1.8, .34)
func fountain(p: Vector3) -> void: for i in 4: Fx.burst(self, p, Color.from_hsv(i * .25, .65, 1), 12, "hvezda" if i % 2 else "kapka", 6.5, .26)
func stroke(h: Hrac) -> void:
	if Game.args.has("bot"): return
	if Game.stopa() != "": Fx.burst(self, h.global_position + h.dir + Vector3.UP * .7, Color.WHITE if Game.stopa() == "snih" else Color.from_hsv(randf_range(.08, .16) if Game.stopa() == "hvezda" else randf_range(.2, .4), .6, 1), 14, Game.stopa(), 3.0, .3)
	if Game.bonus("duha"): burst(h.global_position + h.dir + Vector3.UP * .6, Color.from_hsv(randf(), .6, 1), 6, "hvezda")
	var s := Tah.new(); add_child(s); s.go(h, Hra.c(h.color) if h.color != "" else Color(1, .97, .85))
func sketchify(n: Node, c: Color) -> void:
	if n is MeshInstance3D:
		var s := ShaderMaterial.new(); s.shader = preload("res://shaders/nacrt.gdshader"); s.set_shader_parameter("barva", c)
		for i in n.mesh.get_surface_count(): n.set_surface_override_material(i, s)
		n.material_override = null if n.mesh.get_surface_count() > 0 else s
	for q in n.get_children(): sketchify(q, c)
func icon(v: Vec, c: String, y: float, small := false) -> Node3D:
	var n := Ikona.new(); v.add_child(n); n.position.y = y; n.setup(Game.SHAPE[c], .55 if small else .75); return n
## Pod ikonou smíchané barvy je vidět, z čeho vznikne: jablko + kapka = obláček.
func recept(ic: Node3D, c: String) -> void:
	if not Game.Z_CEHO.has(c) or Game.diff > 1: return
	for i in 2: var q := Mats.model(Game.SHAPE[Game.Z_CEHO[c][i]], true); q.scale = Vector3.ONE * .62; q.position = Vector3(-.5 if i == 0 else .5, -.78, 0); ic.add_child(q); Mats.glow(q, .35)
	var l := Label3D.new(); l.text = "+"; l.font = Hud.font(); l.font_size = 150; l.outline_size = 40; l.pixel_size = .004; l.outline_modulate = Color(.25, .15, .25); l.position = Vector3(0, -.55, .05); ic.add_child(l)
## Věc se dokreslí (od 0 do 1), nebo ji pero zase odkreslí (od 1 do 0): prázdno, inkoustová linka, náčrt, barva.
func kresli(n: Node3D, dur := .9, od := 0.0, do_ := 1.0, zvuk := true) -> Tween:
	n.visible = true; var g: Array = n.find_children("*", "GeometryInstance3D", true, false); if n is GeometryInstance3D: g.append(n)
	var f := func(k: float) -> void: for q in g: if is_instance_valid(q): q.set_instance_shader_parameter("vznik", k)
	f.call(od); if zvuk: Zvuk.play("kresleni" if do_ > od else "vysati", randf_range(.95, 1.05), -2)
	var t := n.create_tween(); t.tween_method(f, od, do_, dl(dur)); return t
func bubble_icon(v: Node3D, tx: String, y: float) -> void:
	var l := Label3D.new(); l.text = tx; l.font = Hud.font(); l.font_size = 150; l.outline_size = 40; l.pixel_size = .004; l.modulate = Color(1, .85, .3); l.outline_modulate = Color(.25, .15, .25); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = y; l.set_meta("bublina", true); v.add_child(l)
func fly_to_hud(p: Vector3, what: String, cislo := 0) -> void: hud.fly(cam.unproject_position(p), what, cislo)
## Hádanka vyřešená: rozlije barvu; když je cíl daleko, kamera ho ukáže.
func solved(v: Vec, r: float, far: bool) -> void:
	malba.splash(v.global_position, r); Zvuk.play("rozliti", 1.0, -3)
	if far and (not Game.test or Game.args.has("ukazky")) and not player.dead and not talking and not vidno(v.global_position): _ukaz(v.global_position)
## Kamera krátce ukáže místo mimo obraz. Filmové pruhy dají najevo, že se dívá schválně; rozhovor nebo další ukázka ji převezme.
var _uk := 0
func _ukaz(p: Vector3) -> void:
	_uk += 1; var k := _uk; cam.focus = p; mraz(true); hud.pruhy(true); await get_tree().create_timer(1.9, false).timeout
	if k != _uk or not is_inside_tree(): return
	if _sc == 0: cam.focus = null; hud.pruhy(false)
	if not talking: mraz(false)
func wrong(_v: Vec) -> void:
	_wrong += 1
	if _wrong >= Hra.diff(1, 2, 4): _wrong = 0; ask_hint()
func ask_hint() -> void:
	_plati(); if talking or finished: return
	vod.ukaz(true)
	if vod.kde == null: jiskra_say(hint if hint != "" else "jiskra_dal")      # při souboji a honičce Jiskra neodlétá, jen poradí
## Rada, kterou zopakuje tlačítko nápovědy, dokud neplatí nez.
func rada(k: String, nez := "") -> void: hint = k; hint_nez = nez
func _plati() -> void: if hint_nez != "" and cond(hint_nez): rada("")
## Paleta patří jen do úrovní, kde je kde nabrat barvu.
func ma_paletu() -> bool: return _pal if _pal_z else _paletu()
var _pal := false
var _pal_z := false
func _paletu() -> bool: _pal_z = true; _pal = things.any(func(t): return t is Kalisek); return _pal
func upust_barvu(c: String, q: Vector3) -> void:
	if things.any(func(t): return is_instance_valid(t) and t is Pijak and q.x > t.global_position.x and q.x < float(t.p.az)): return      # za pijákem vychází barvy přesně
	if is_floor(q.x, q.z): pridej(BarvaKapka, q.x, q.z, {"barva": c, "y": floor_at(q.x, q.z)})
## Hráč nabral barvu: první kalíšek a první dvojice barev mají nápovědu.
func nabral(h: Hrac) -> void:
	var n := ["r", "b", "y"].filter(func(c): return h.ma(c)).size()
	if n > 1: jiskra_pak("paleta_2")      # počká, až doběhne věta o tom, co se má obarvit
	elif Game.spoluprace() and world > 0: jiskra_say("paleta_spolu", true)
## Dveře pro víc hráčů: otevřené jsou, jen dokud někdo stojí na desce před nimi, nebo za nimi. Jeden podrží, druhý projde a podrží zase jemu.
## smer = kterým směrem se jde: [1, 0], [0, 1], [0, -1]. Desky leží stranou, uprostřed se prochází.
func dvere_spolu(x: float, z: float, smer := [1, 0], p := {}) -> void:
	if not Game.spoluprace(): return
	var n := "sp%d" % roundi(x * 10); var ox: bool = smer[0] != 0; p.osa = "x" if ox else "z"; var w := Vector2(smer[0], smer[1]); var bok := Vector2(absf(w.y), absf(w.x)); var a := Vector2(x, z) - w * 1.7 + bok; var b := Vector2(x, z) + w * 1.7 + bok; var y := base_y(x, z)
	for s in [-1, 1]:
		for k in range(2, 9):
			var q := Vector2(x, z + s * k) if ox else Vector2(x + s * k, z)
			if not is_floor(q.x, q.y) or absf(floor_at(q.x, q.y) - y) > .6: break
			dej(Kulisa, q.x, q.y, {"model": "sud", "kol": [1.0, 1.9, 1.0], "meritko": 1.05})
	p.merge({"kdyz": "%sa|%sb" % [n, n], "natrvalo": false, "id": n, "malba": 6.0}); var g := dej(Brana, x, z, p); g.set_meta("spolu", [dej(Deska, a.x, a.y, {"id": n + "a", "odstin": "ffb0c8"}), dej(Deska, b.x, b.y, {"id": n + "b", "odstin": "ffb0c8"})]); g.set_meta("smer", w); g.set_meta("bok", bok); dej(Napoveda, x - w.x * 2.6, z - w.y * 2.6, {"veta": "dvere_spolu", "nez": n})
func hint_color(c: String) -> void: jiskra_say("barva_" + c)
func toast_color(n: String, a: String, b: String) -> void:
	hud.mix(n, a, b); jiskra_say("mix_" + n, true)
	if Game.diff < 2 and not enemies.any(func(e): return is_instance_valid(e) and e is Boss and e.active): jiskra_pak("umi_" + n)

# ---------------------------------------------------------------- řeč
func jiskra_say(k: String, once := false) -> void:
	if talking or finished: return
	if once: if get_flag("_r_" + k): return; set_flag("_r_" + k, true)
	hud.whisper(k, Zvuk.say(k)); jiskra.hop()
## Nikdo právě nemluví a poslední rada už zazněla celá. Rady na sebe čekají, aby jedna druhou neutnula.
## Je místo právě vidět? S rezervou, ať nic nezmizí na kraji obrazu.
func v_zaberu(p: Vector3) -> bool: return cam.is_inside_tree() and [Vector3.ZERO, Kamera.right() * 1.6, Kamera.right() * -1.6, Vector3.UP, Vector3.UP + Kamera.right(), Vector3.UP - Kamera.right(), Vector3.UP * 2.0].any(func(o): return cam.is_position_in_frustum(p + o))
## Chvilka oddechu mezi radami: dokud od poslední věty neuplyne, další úkol ani rada se neohlásí, ať nejdou jedna hned za druhou.
const ODDECH := 2.5
var _od_reci := 0.0           # jak dlouho už nikdo nemluví (i na začátku stránky je chvilka klidu)
func volno_na_radu() -> bool: return ticho() and (_od_reci > ODDECH or rychle())
func ticho() -> bool: return not talking and not Zvuk.mluvi() and (hud == null or hud._wt <= .8)
## Rada, která si na řadu počká.
func jiskra_pak(k: String) -> void:
	if get_flag("_r_" + k): return
	set_flag("_r_" + k, true); while not volno_na_radu(): await get_tree().process_frame
	if not finished: jiskra_say(k)
## Střípek starého příběhu: dětská kresba a věta, kterou k ní postava řekne. Ukládá se do alba.
func stripek(k: String, who: Node = null) -> void:
	var nova: bool = not Game.save.stripky.has(k)
	if nova: Game.save.stripky.append(k); Game.store()
	scena(who.global_position + Vector3.UP * .4 if who is Node3D else null); hud.karta(k); Zvuk.play("vytrzena_stranka", 1.1); await rekni("st_" + k, who)
	if nova and Game.save.stripky.size() == 1: await rekni("st_prvni")
	hud.karta(""); konec_sceny()
## Rozhovor, během kterého hrdina stojí. Tlačítkem se přeskakuje.
func talk(ids: Array, who: Node = null) -> void:
	if talking: return
	scena((who.global_position + player.global_position) * .5 if who is Vec else null); for k in ids: await rekni(k, who)
	konec_sceny()
# ---------------------------------------------------------------- scény
## Začne scénu: hrdina stojí, kamera se podívá na místo f. Scény se smějí vnořit. Tlačítko pauzy scénu přeskočí.
func scena(f: Variant = null) -> void:
	if _sc == 0: _klic_sc = "%s %s" % [id, (f as Vector3).round()] if f is Vector3 else ""; if _opakuje and _klic_sc != "" and Game.get_meta("sceny", {}).has(_klic_sc): _preskoc = true
	_sc += 1; talking = true; mraz(true); for h in hraci: if h.is_on_floor(): h.velocity = Vector3.ZERO
	if f != null: cam.focus = f
	hud.pruhy(true)
func konec_sceny() -> void:
	_sc = maxi(0, _sc - 1); hud.close_speech(); Zvuk.hush()
	if _sc == 0: talking = false; mraz(false); for h in hraci: h._buf = 0
	if _sc == 0 and _klic_sc != "": var vi: Dictionary = Game.get_meta("sceny", {}); vi[_klic_sc] = true; Game.set_meta("sceny", vi)
	if _sc == 0: cam.focus = null; cam.naklon = 0.0; zoom = 0.0; _preskoc = false; hud.pruhy(false)
func rychle() -> bool: return _preskoc or (Game.test and not Game.args.has("sceny"))
func dl(s: float) -> float: return .02 if rychle() else s
func cekej(s: float) -> void:
	await get_tree().physics_frame; var k := 0.0
	while k < s and not rychle(): await get_tree().process_frame; k += get_process_delta_time()
## Řekne větu. Vypravěč ji píše nahoru na pás papíru, ostatní mluví v bublině.
func rekni(k: String, who: Node = null) -> void:
	var w := Zvuk.who(k); var g: Rig = herci.get(w); if g == null and who is Npc and not w in ["jiskra", "vypravec", "kankal"]: g = who.rig
	var l := 0.0 if rychle() else Zvuk.say(k); if is_instance_valid(g): g.talk = maxf(l, .1)
	if w == "jiskra": jiskra.hop()
	await hud.speak(k, l, false); if is_instance_valid(g): g.talk = 0
## Dva unesení: děti, za které nikdo nehraje, a místo hrajících dětí Perníček a Myšák.
func jini() -> Array:
	var u: Array = Game.save.unos; if u.size() != 2: return _jini()
	var o := []; for q in u: o.append(q if not Game.hraci.any(func(h): return h.h == q) else ["pernicek", "mysak"].filter(func(w): return not w in u and not w in o)[0])
	return o
func _jini() -> Array: return (["anicka", "kubik", "lucinka"].filter(func(q): return not Game.hraci.any(func(h): return h.h == q)) + ["pernicek", "mysak"]).slice(0, 2)
## Postava se zjeví v obláčku inkoustu.
func objev(druh: String, x: float, z: float, y := VOID, kdo := "") -> Rig:
	var r := Rig.new(druh); add_child(r); r.global_position = Vector3(x, y if y > VOID else floor_at(x, z), z); r.rotation.y = -.785; r.scale = Vector3.ONE * .05; r.create_tween().tween_property(r, "scale", Vector3.ONE, dl(.35)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); burst(r.global_position + Vector3.UP * .7, Color("4a3b86"), 18); Zvuk.play("prasknuti", .8); if kdo != "": herci[kdo] = r
	return r
func zmiz(r: Rig) -> void:
	if not is_instance_valid(r): return
	burst(r.global_position + Vector3.UP * .7, Color("4a3b86"), 18); Zvuk.play("prasknuti", 1.1); var t := r.create_tween(); t.tween_property(r, "scale", Vector3.ONE * .03, dl(.2)); t.tween_callback(r.queue_free)
## Postava dojde nebo doskáče na místo.
func dojdi(r: Rig, x: float, z: float, dur: float, skok := 0.0) -> void:
	var a := r.global_position; var g := Vector3(x, floor_at(x, z) if is_floor(x, z) else a.y, z); r.rotation.y = atan2(g.x - a.x, g.z - a.z); r.speed = 1.0; r.pose = "beh" if skok <= 0.0 else "skok"
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); t.tween_method(func(k: float): if is_instance_valid(r): r.global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * skok, 0.0, 1.0, dl(dur)); await t.finished
	if is_instance_valid(r): r.speed = 0.0; r.pose = "stoj"; if skok > 0.0: r.squash(-.25)
## Zkoušky vzhledu (--volej=…): složené zlaté slovo a hravé slovo s písmenem --taj=X.
func zk_zlata() -> void:
	talking = false; if Game.args.has("x"): player.global_position = floor_pos(Vector3(float(Game.args.x), 0, float(Game.args.get("z", "0")))) + Vector3.UP * .05; cam.jump_to(player.global_position)
	await get_tree().create_timer(.4, false).timeout; talking = false; zlata.ceka = true; zlata.dohraj()
func zk_nic() -> void: talking = false
func zk_pauza() -> void: hud.pause()
func zk_mapa() -> void:
	for c: Vector2i in ter.cells: if c.x < 50 or c.y > 0 and c.x < 60: _byli[_klic(c.x, c.y)] = true
	Game.save.tajna[id] = ["rimsa", "zahrada"]; hud.get_tree().paused = true; hud._pause = Control.new(); Ui.full(hud._pause); hud.root.add_child(hud._pause); hud._swap(Mapa.new(self, hud.resume))
func zk_studna() -> void:
	talking = false; Game.save.kapky = 60; Game.save.zapnuto = ["motyl", "kotatko", "dracek"]; Mazlik.zacatek(self); var q := Studanka.new(); q.L = self; q.p = {}; things.append(q); add_child(q); q.global_position = player.global_position + Vector3(1.4, 0, -1.4); q.setup(); q.use(player)
func zk_zatoulal() -> void: talking = false; hraci[1].global_position = floor_pos(player.global_position + Vector3(-19, 0, 0)) + Vector3.UP * .1
func zk_pridan() -> void: talking = false; Pribeh._pridej(self, hraci[1], "pernicek")
func zk_poupata() -> void:
	talking = false; for i in 2: var q := Poupe.new(); q.L = self; q.p = {}; things.append(q); add_child(q); q.global_position = player.global_position + Vector3(-1.4 + i * 2.8, 0, -1.6); q.setup(); if i: q.live(true, "g")
func zk_taj() -> void:
	var s: Slovo = things.filter(func(q): return q is Slovo)[0]; var n: Vec = things.filter(func(q): return q is Nosit and q.key == "pismeno_" + str(Game.args.taj))[0]; talking = false
	player.global_position = floor_pos(s.global_position + Vector3(-1.0, 0, 2.0)) + Vector3.UP * .05; cam.jump_to(player.global_position); s._tajne(n, Game.args.taj)
## Věc přidaná až za hry.
func pridej(c: GDScript, x: float, z: float, p := {}) -> Vec:
	var v := dej(c, x, z, p)
	if v: add_child(v); v.setup()
	return v
## Slovní hádanka: tři obrázky, vrací true při správné odpovědi.
func riddle(k: String, who: Npc) -> bool:
	scena(); var l := Zvuk.say(k); who.rig.talk = l; var ok: bool = await hud.ask(k, Hadanky.H[k], l); Zvuk.hush(); who.rig.talk = 0
	if ok: Zvuk.play("spravne")
	else: Zvuk.play("spatna_barva")
	konec_sceny(); return ok
func finish() -> void:
	if finished: return
	if zlata.ceka or zlata.bezi: zlata.dohraj(); return      # slovo ze slabik se ukáže ještě před koncem
	finished = true; mraz(true); for h in hraci: h.velocity = Vector3.ZERO
	malba.splash(player.global_position, 120.0, 40.0); fountain(player.global_position + Vector3.UP * 2); Zvuk.music("vitezstvi"); Zvuk.play("rozliti")
	var h: Dictionary = Game.save.hotovo.get(id, {}); Game.save.hotovo[id] = {"cas": minf(h.get("cas", 1e9), time), "kapky": maxi(int(h.get("kapky", 0)), drops_n), "z": drops_all, "obt": maxi(int(h.get("obt", 0)), Game.diff)}; Game.store()
	if Game.test: return
	await ended(); await get_tree().create_timer(1.6, false).timeout; hud.results()
func ended() -> void: pass

# ---------------------------------------------------------------- porost a voda
const NIZKE := ["trs_travy", "trs_kytky", "trs_jetel", "kaminky", "papirky", "pusinky", "cukr", "hobliny", "knofliky", "konfety"]
func _scatter() -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash(id); var pos := {}; var big: Array[Vector2] = []; var dil := 12.0 if Game.mobil else 20.0
	var put := func(list: Array, x: float, y: float, z: float, s: float):
		var tot := 0; for e in list: tot += e[1]
		var k := r.randi() % tot; for e in list: k -= e[1]; if k < 0: pos.get_or_add([e[0], floori(x / dil), floori(z / dil)], []).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s * r.randf_range(.82, 1.2)), Vector3(x, y, z))); break
	var keys := ter.out.keys(); keys.sort()
	for c: Vector2i in keys:
		var h: float = ter.out[c]; var near_floor := 99.0; var lower := false
		for i in range(-2, 3): for j in range(-2, 3): var q = ter.cells.get(c + Vector2i(i, j)); if q != null: near_floor = minf(near_floor, Vector2(i, j).length()); if h < q[0] - .2: lower = true
		var tall_ok := not _blocks(c, h) and not ter.ve_vyhledu(c, true) and not ter.vyhledy.any(func(v): var q: Vector2 = Vector2(c) - v[0]; return q.length() < 20.0 and q.y > q.x - 2.0); var p := Vector2(c.x + r.randf_range(.2, .8), c.y + r.randf_range(.2, .8))
		if tall_ok and near_floor > 1.2 and r.randf() < .42 and big.all(func(q): return q.distance_to(p) > 2.3) and not _reserved(p, 2.6): big.append(p); put.call(styl.daleko, p.x, h - .05, p.y, 1.0)
		elif r.randf() < .30 and not _reserved(p, 1.2): put.call(styl.blizko, p.x, h - .02, p.y, 1.0)
		if r.randf() < styl.get("hustota_venku", .5) * (.45 if Game.mobil else 1.0): put.call(styl.trava, c.x + r.randf(), h, c.y + r.randf(), 1.0)
	# v aréně bosse rostou jen nízké věci, aby nezakryly varovné kruhy
	var bo: Boss = get("boss_"); var bs := Vector2(1e6, 0); var nizke: Array = styl.trava.filter(func(q): return q[0] in NIZKE and q[0] != "hobliny")      # hobliny mají barvu ohnivých pruhů
	if bo: bs = Vector2(bo.p.stred[0], bo.p.stred[1]) if bo.p.has("stred") else Vector2(bo.position.x, bo.position.z)
	keys = ter.cells.keys(); keys.sort()
	for c: Vector2i in keys:
		var e: Array = ter.cells[c]; var li: Array = nizke if bo and Vector2(c).distance_to(bs) < float(bo.p.r) + 1.0 else styl.trava
		if e[1] != 0 or r.randf() > styl.get("hustota", .55): continue
		var flat := true; for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if ter.cells.get(c + d, [e[0], 1 if world != 3 else 0])[0] != e[0]: flat = false
		for n in (r.randi() % 3 + 1 if flat else 1):
			var p := Vector2(c.x + r.randf_range(.15, .85), c.y + r.randf_range(.15, .85)); if not _reserved(p, .75) and not li.is_empty(): put.call(li, p.x, e[0], p.y, 1.0)
	for k in pos:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Mats.mesh(k[0]); mm.instance_count = pos[k].size()
		for i in pos[k].size():
			mm.set_instance_transform(i, pos[k][i]); if not k[0] in NIZKE and _u_cesty(pos[k][i].origin): porost.append([mm, i, pos[k][i], k[0]])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; if k[0] in NIZKE: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.layers = Odraz.BEZ
		elif Game.mobil and not styl.daleko.any(func(q): return q[0] == k[0]): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ter.add_child(mi)
func _u_cesty(q: Vector3) -> bool:
	for i in range(-1, 2): for j in range(-1, 2): var c = ter.cells.get(Vector2i(floori(q.x) + i, floori(q.z) + j)); if c != null and absf(c[0] - q.y) < 1.4: return true
	return false
func _reserved(p: Vector2, r: float) -> bool:
	for k in _keep: if k.distance_to(p) < r: return true
	for k in _keep_r: if k[0].distance_to(p) < k[1] + r - 1.2: return true
	return false
## Vysoká věc nesmí stínit výhled: směrem od kamery nesmí být blízko podlaha.
func _blocks(c: Vector2i, h: float) -> bool:
	for i in range(1, 7):
		for w in [-1, 0, 1]:
			var q := c + Vector2i(i, -i) + Vector2i(w, w); var e = ter.cells.get(q)
			if e != null and e[0] < h + 5.0 - i * 1.05: return true
			if ter.holes.has(q): return true
	return false
func _water() -> void:
	var by := {}
	for c in ter.holes: if not is_nan(ter.holes[c]): by.get_or_add(ter.holes[c], {})[c] = true
	var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/voda.gdshader"); var cs: Array = styl.voda; mt.set_shader_parameter("melka", cs[0]); mt.set_shader_parameter("hluboka", cs[1]); mt.set_shader_parameter("vlneni", styl.get("vlneni", 1.0))
	if world == 2: mt.set_shader_parameter("zhne", 1.0); mt.set_shader_parameter("pena", Color(1, .9, .4))
	for h in by:
		_pool(by[h], h, mt)
		if world != 2: for c: Vector2i in by[h]: vody[h] = vody[h].merge(Rect2(c, Vector2.ONE)) if vody.has(h) else Rect2(c, Vector2.ONE)
	if styl.has("more"): var b := ter.bounds.grow(30); _plane(Rect2(b), styl.more, mt)
## Jedna hladina bez překryvů: buňky díry a jejich okolí, okraj stažený o .35 dovnitř břehu.
func _pool(cs: Dictionary, y: float, mt: Material) -> void:
	var g := {}; for c: Vector2i in cs: for dx in [-1, 0, 1]: for dz in [-1, 0, 1]: g[c + Vector2i(dx, dz)] = true
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_normal(Vector3.UP)
	var v := func(x: int, z: int) -> Vector3:
		var o := Vector2.ZERO; var n := 0
		for q in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]: if g.has(Vector2i(x, z) + q): o += Vector2(q) + Vector2(.5, .5); n += 1
		if n == 4: return Vector3(x, y, z)
		return Vector3(x + signf(roundf(o.x * 2.0)) * .35, y, z + signf(roundf(o.y * 2.0)) * .35)
	for c: Vector2i in g:
		var a: Vector3 = v.call(c.x, c.y); var b: Vector3 = v.call(c.x + 1, c.y); var d: Vector3 = v.call(c.x + 1, c.y + 1); var e: Vector3 = v.call(c.x, c.y + 1)
		for q: Vector3 in [a, b, d, a, d, e]: st.set_normal(Vector3.UP); st.add_vertex(q)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mt; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.layers = Odraz.BEZ; ter.add_child(mi)
func _plane(r: Rect2, y: float, mt: Material) -> void:
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = r.size; pm.subdivide_width = mini(80, int(r.size.x)); pm.subdivide_depth = mini(80, int(r.size.y)); mi.mesh = pm; mi.material_override = mt; mi.position = Vector3(r.get_center().x, y, r.get_center().y); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.layers = Odraz.BEZ; ter.add_child(mi)
