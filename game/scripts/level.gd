class_name Level
extends Node3D
## Základ úrovně: stavba terénu a věcí, příznaky hádanek, rozhovory, průběh.
signal dipped(c: String)
const VOID := -1000.0
var id := ""
var world := 0
var title := ""
var styl := {}
var ter := Teren.new()
var malba := Malba.new()
var cam := Kamera.new()
var hud: Hud
var player: Hrac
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
var letters := {}
var drops_n := 0
var drops_all := 0
var _drops := []
var _drop_i := {}
var _wrong := 0
var _stuck := 0.0
var _keep_r := []
var _keep := []       # místa bez trávy
var ready_ := false
var music := ""
var _env: WorldEnvironment
var solve_failed := ""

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
func kulisa(model: String, x: float, z: float, p := {}) -> Vec:
	p.model = model; if p.has("plocha"): ter.flats.append([x, z, p.plocha, p.get("h")]); _keep_r.append([Vector2(x, z), p.plocha + 1.5])
	return dej(Kulisa, x, z, p)
func nepritel(druh: String, x: float, z: float, p := {}) -> void:
	if Game.diff < p.get("od", 0) or Game.diff > p.get("do", 2): return
	var e := Nepritel.new(); e.L = self; e.druh = druh; e.p = p; e.position = Vector3(x, p.get("y", floor_at(x, z)), z); enemies.append(e)
## Kapky barvy: řada bodů. kap([[x,z],...]) nebo kap([[x,z,y],...])
func kap(body: Array) -> void: for b in body: _drops.append([Vector3(b[0], (b[2] if b.size() > 2 else base_y(b[0], b[1])) + .45, b[1]), null, false])
func rada_kapek(x0: float, z0: float, x1: float, z1: float, n: int, dy := 0.0) -> void: for i in n: var k := float(i) / maxi(1, n - 1); var x := lerpf(x0, x1, k); var z := lerpf(z0, z1, k); kap([[x, z, base_y(x, z) + dy * sin(k * PI)]])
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
func floor_pos(p: Vector3) -> Vector3: return Vector3(p.x, floor_at(p.x, p.z), p.z)
func kill_y(p: Vector3) -> float:
	var h := hole_level(p.x, p.z); return h - .75 if not is_nan(h) else min_y - 3.0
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
		if h < a.y - 2.5 or h > a.y + 1.1 or hole_at(q.x, q.z): break
		last = Vector3(q.x, h, q.z)
	return last
func crate_top(c: Vector3, me: Vec) -> float:
	var t := VOID
	for q in things: if q is Bedna and q != me and Vector2(q.global_position.x - c.x, q.global_position.z - c.z).length() < .6 and q.global_position.y < c.y - .4: t = maxf(t, q.global_position.y + 1.0)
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
func set_flag(k: String, v: bool) -> void: flags[k] = v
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
	styl = Styly.S[Game.WORLDS[world]].duplicate(true); build(); ter.styl = styl; ter.build()
	for c in ter.cells: min_y = minf(min_y, ter.cells[c][0])
	_scatter(); _water()
func _ready() -> void:
	Hra.L = self
	_env = WorldEnvironment.new(); _env.environment = Styly.environment(styl); add_child(_env); add_child(Styly.sun(styl)); add_child(ter); add_child(malba); malba.setup(Rect2(ter.bounds))
	hud = Hud.new(); hud.L = self; add_child(hud)
	player = Hrac.new(); player.L = self; player.position = start_p; player.safe = start_p; add_child(player)
	jiskra = Jiskra.new(); jiskra.L = self; add_child(jiskra); jiskra.global_position = start_p + Vector3(-1, 2, 0)
	for t in things:
		if t is Kulisa and not t.p.has("y"): t.position.y = ter.any_height(t.position.x, t.position.z)
		add_child(t); t.setup()
	for t in things: if t is Melodie: t.link()
	for e in enemies: add_child(e); e.setup()
	_make_drops(); add_child(cam); cam.jump_to(start_p); cam.current = true
	malba.splash(start_p, 12.0, 14.0, 1.0)
	if styl.get("tma", false): var l := OmniLight3D.new(); l.light_color = Color(1, .85, .6); l.light_energy = 1.3; l.omni_range = 6.5; l.position = Vector3(0, 1.6, 0); player.add_child(l)
	Zvuk.music(music if music != "" else Game.WORLDS[world]); Zvuk.ambient(Game.WORLDS[world]); hud.refresh(); ready_ = true; began()
func began() -> void: pass
func _process(dt: float) -> void:
	time += dt
	if not player: return
	if not player.dead: cam.target = cam.target.lerp(player.global_position + player.dir * (.8 if not player.frozen else 0.0), 1.0 if time < .1 else minf(1, dt * 6.0))
	cam.look = Input.get_vector("pohled_l", "pohled_p", "pohled_d", "pohled_n", .25)
	if Input.is_action_just_pressed("napoveda") and not talking and not finished: ask_hint()
	_drops_upd()
	if Game.diff == 0 and hint != "" and not talking: _stuck += dt; if _stuck > 75: _stuck = 0; ask_hint()
func _physics_process(_dt: float) -> void:
	if beams_dirty or (beams.size() > 0 and Engine.get_physics_frames() % 6 == 0):
		beams_dirty = false; var hit := []; for b in beams: hit += b.trace()
		for t in things: if t is Krystal: t.lit(t in hit)
	things = things.filter(func(q): return is_instance_valid(q)); enemies = enemies.filter(func(q): return is_instance_valid(q) and not q.gone)
func respawned() -> void: for t in things: t.respawn()
func to_checkpoint() -> void: for t in things: if t is Bedna and not t.floating and not t.moving and t.global_position.distance_to(t.home) > .1 and not _on_plate(t): t.go_home()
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
	var p := player.global_position + Vector3(0, .5, 0); var i := 0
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
	if drops_n % 50 < n and drops_n >= 50 and player.heal(): Zvuk.play("srdicko")
func got_letter(n: int, pos: Vector3) -> void:
	letters[str(n)] = true; var a: Array = Game.save.pismena.get(id, []); if not float(n) in a and not n in a: a.append(n); Game.save.pismena[id] = a; Game.store()
	Zvuk.play("pismeno"); burst(pos, Color(1, .85, .3), 26, "hvezda"); fly_to_hud(pos, "pismeno"); hud.refresh(); Game.rumble(.3, .5, .3)

# ---------------------------------------------------------------- efekty
func burst(p: Vector3, c: Color, n := 12, kind := "kapka") -> void: Fx.burst(self, p, c, n, kind)
func dust(p: Vector3, n: int) -> void: Fx.burst(self, p + Vector3.UP * .1, {0: Color(.95, .9, .75), 1: Color(.9, .9, .75), 2: Color(.6, .55, .8), 3: Color(1, 1, 1), 4: Color(.8, .75, .9)}[world], n, "prach", 1.8, .34)
func fountain(p: Vector3) -> void: for i in 4: Fx.burst(self, p, Color.from_hsv(i * .25, .65, 1), 12, "hvezda" if i % 2 else "kapka", 6.5, .26)
func stroke(h: Hrac) -> void:
	if Game.args.has("bot"): return
	var s := Tah.new(); add_child(s); s.go(h, Hra.c(h.color) if h.color != "" else Color(1, .97, .85))
func sketchify(n: Node, c: Color) -> void:
	if n is MeshInstance3D:
		var s := ShaderMaterial.new(); s.shader = preload("res://shaders/nacrt.gdshader"); s.set_shader_parameter("barva", c)
		for i in n.mesh.get_surface_count(): n.set_surface_override_material(i, s)
		n.material_override = null if n.mesh.get_surface_count() > 0 else s
	for q in n.get_children(): sketchify(q, c)
func icon(v: Vec, c: String, y: float, small := false) -> Node3D:
	var n := Ikona.new(); v.add_child(n); n.position.y = y; n.setup(Game.SHAPE[c], .55 if small else .75); return n
func bubble_icon(v: Vec, tx: String, y: float) -> void:
	var l := Label3D.new(); l.text = tx; l.font = Hud.font(); l.font_size = 150; l.outline_size = 40; l.pixel_size = .004; l.modulate = Color(1, .85, .3); l.outline_modulate = Color(.25, .15, .25); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = y; l.set_meta("bublina", true); v.add_child(l)
func fly_to_hud(p: Vector3, what: String) -> void: hud.fly(cam.unproject_position(p), what)
## Hádanka vyřešená: rozlije barvu; když je cíl daleko, kamera ho ukáže.
func solved(v: Vec, r: float, far: bool) -> void:
	malba.splash(v.global_position, r); Zvuk.play("rozliti", 1.0, -3); _stuck = 0
	if far and not Game.test and not player.dead: cam.focus = v.global_position; player.frozen = true; await get_tree().create_timer(1.9).timeout; cam.focus = null; if not talking: player.frozen = false
func wrong(_v: Vec) -> void:
	_wrong += 1
	if _wrong >= Hra.diff(2, 4, 99): _wrong = 0; ask_hint()
func ask_hint() -> void: _stuck = 0; jiskra_say(hint if hint != "" else "jiskra_dal")
func hint_color(c: String) -> void: jiskra_say("barva_" + c)
func toast_color(n: String, a: String, b: String) -> void: hud.mix(n, a, b); jiskra_say("mix_" + n, true)

# ---------------------------------------------------------------- řeč
func jiskra_say(k: String, once := false) -> void:
	if talking or finished: return
	if once: if get_flag("_r_" + k): return; set_flag("_r_" + k, true)
	hud.whisper(k, Zvuk.say(k)); jiskra.hop()
## Rozhovor, během kterého hrdina stojí. Tlačítkem se přeskakuje.
func talk(ids: Array, who: Node = null) -> void:
	if talking: return
	talking = true; player.frozen = true; player.velocity = Vector3.ZERO; if who is Vec: cam.focus = (who.global_position + player.global_position) * .5
	for k in ids:
		var l := Zvuk.say(k); if who is Npc and Zvuk.who(k) != "jiskra": who.rig.talk = l
		await hud.speak(k, l, false)
	hud.close_speech(); Zvuk.hush(); if who is Npc and is_instance_valid(who): who.rig.talk = 0
	cam.focus = null; talking = false; player.frozen = false; player._buf = 0
## Slovní hádanka: tři obrázky, vrací true při správné odpovědi.
func riddle(k: String, who: Npc) -> bool:
	talking = true; player.frozen = true; var l := Zvuk.say(k); who.rig.talk = l; var ok: bool = await hud.ask(k, Hadanky.H[k], l); Zvuk.hush(); who.rig.talk = 0
	if ok: Zvuk.play("spravne")
	else: Zvuk.play("spatna_barva")
	talking = false; player.frozen = false; player._buf = 0; return ok
func finish() -> void:
	if finished: return
	finished = true; player.frozen = true; player.velocity = Vector3.ZERO; malba.splash(player.global_position, 120.0, 40.0); fountain(player.global_position + Vector3.UP * 2); Zvuk.music("vitezstvi"); Zvuk.play("rozliti")
	var h: Dictionary = Game.save.hotovo.get(id, {}); Game.save.hotovo[id] = {"cas": minf(h.get("cas", 1e9), time), "kapky": maxi(int(h.get("kapky", 0)), drops_n), "z": drops_all, "obt": maxi(int(h.get("obt", 0)), Game.diff)}; Game.store()
	if Game.test: return
	await ended(); await get_tree().create_timer(1.6).timeout; hud.results()
func ended() -> void: pass

# ---------------------------------------------------------------- porost a voda
func _scatter() -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash(id); var pos := {}; var big: Array[Vector2] = []
	var put := func(list: Array, x: float, y: float, z: float, s: float):
		var tot := 0; for e in list: tot += e[1]
		var k := r.randi() % tot; for e in list: k -= e[1]; if k < 0: pos.get_or_add([e[0], floori(x / 20.0), floori(z / 20.0)], []).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s * r.randf_range(.82, 1.2)), Vector3(x, y, z))); break
	var keys := ter.out.keys(); keys.sort()
	for c: Vector2i in keys:
		var h: float = ter.out[c]; var near_floor := 99.0; var lower := false
		for i in range(-2, 3): for j in range(-2, 3): var q = ter.cells.get(c + Vector2i(i, j)); if q != null: near_floor = minf(near_floor, Vector2(i, j).length()); if h < q[0] - .2: lower = true
		var tall_ok := not _blocks(c, h); var p := Vector2(c.x + r.randf_range(.2, .8), c.y + r.randf_range(.2, .8))
		if tall_ok and near_floor > 1.2 and r.randf() < .42 and big.all(func(q): return q.distance_to(p) > 2.3) and not _reserved(p, 2.6): big.append(p); put.call(styl.daleko, p.x, h - .05, p.y, 1.0)
		elif r.randf() < .30 and not _reserved(p, 1.2): put.call(styl.blizko, p.x, h - .02, p.y, 1.0)
		if r.randf() < styl.get("hustota_venku", .5): put.call(styl.trava, c.x + r.randf(), h, c.y + r.randf(), 1.0)
	keys = ter.cells.keys(); keys.sort()
	for c: Vector2i in keys:
		var e: Array = ter.cells[c]
		if e[1] != 0 or r.randf() > styl.get("hustota", .55): continue
		var flat := true; for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if ter.cells.get(c + d, [e[0], 1 if world != 3 else 0])[0] != e[0]: flat = false
		for n in (r.randi() % 3 + 1 if flat else 1):
			var p := Vector2(c.x + r.randf_range(.15, .85), c.y + r.randf_range(.15, .85)); if not _reserved(p, .75): put.call(styl.trava, p.x, e[0], p.y, 1.0)
	for k in pos:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Mats.mesh(k[0]); mm.instance_count = pos[k].size()
		for i in pos[k].size(): mm.set_instance_transform(i, pos[k][i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; if k[0] in ["trs_travy", "trs_kytky", "trs_jetel", "kaminky", "papirky"]: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ter.add_child(mi)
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
	var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/voda.gdshader"); var cs: Array = styl.voda; mt.set_shader_parameter("melka", cs[0]); mt.set_shader_parameter("hluboka", cs[1])
	if world == 2: mt.set_shader_parameter("zhne", 1.0); mt.set_shader_parameter("pena", Color(1, .9, .4))
	for h in by:
		_pool(by[h], h, mt)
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
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mt; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ter.add_child(mi)
func _plane(r: Rect2, y: float, mt: Material) -> void:
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = r.size; pm.subdivide_width = mini(80, int(r.size.x)); pm.subdivide_depth = mini(80, int(r.size.y)); mi.mesh = pm; mi.material_override = mt; mi.position = Vector3(r.get_center().x, y, r.get_center().y); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ter.add_child(mi)
