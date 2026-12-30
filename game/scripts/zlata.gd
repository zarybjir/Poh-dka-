class_name Zlata
extends Node
## Zlaté slabiky: tři v každé úrovni složí jedno slovo. Slovo nad hlavou ožije, chvíli něco dělá a zůstane v knize na kresbě dětského pokoje.
## Slova jsou stopy: patří dětem, které knihu nakreslily, a hráč na to může přijít dřív než příběh.
const SL := {"u11": ["PE", "ŘI", "NA"], "u12": ["MED", "VÍ", "DEK"], "u13": ["PAS", "TEL", "KA"], "u21": ["BA", "TER", "KA"], "u22": ["MA", "ŠIN", "KA"], "u23": ["LO", "DIČ", "KA"], "u31": ["SVĚ", "TÝL", "KO"], "u32": ["MO", "TÝ", "LEK"], "u33": ["KA", "MA", "RÁD"], "u41": ["KA", "KA", "O"], "u42": ["POL", "ŠTÁ", "ŘE"], "u43": ["LAM", "PIČ", "KA"], "u51": ["PO", "HÁD", "KA"], "u52": ["POD", "PI", "SY"], "u53": ["ZA", "ČÁ", "TEK"]}
## Kam věc patří v pokoji: ikona, střed x, y, velikost (kresba má 900 × 675).
const POKOJ := {"u51": ["knizka", 760, 150, 96], "u23": ["lod_papirova", 690, 150, 96], "u31": ["svicen", 840, 128, 110], "u32": ["motyl", 522, 300, 78], "u11": ["perina", 225, 415, 250], "u42": ["polstare", 130, 372, 120], "u12": ["medved", 330, 372, 120], "u41": ["hrnicek", 720, 396, 90], "u43": ["lampa_stolni", 815, 372, 130], "u21": ["baterka", 140, 560, 110], "u22": ["vlak", 470, 575, 190], "u33": ["zajic", 575, 560, 150], "u13": ["pastelka_velka", 650, 570, 100], "u53": ["jiskra", 445, 200, 96]}
const VEC := {"u11": ["perina", 1.0], "u12": ["medved", .5], "u13": ["pastelka_velka", 1.0], "u21": ["baterka", 1.5], "u22": ["vlak", .34], "u23": ["lod_papirova", .9], "u31": ["svicen", 1.0], "u32": ["motyl", 1.3], "u41": ["hrnicek", 1.6], "u42": ["polstare", .8], "u43": ["lampa_stolni", .7], "u51": ["knizka", 2.0]}
var L: Level
var ceka := false             # slovo je celé a čeká na klidnou chvíli
var bezi := false
var _konec := false           # úroveň už skončila, jen se dohraje slovo
static func model(id: String, i: int) -> String: return "slabika_%s_%d" % [id if SL.has(id) else "u11", i]
static func slovo(id: String) -> String: return "".join(SL[id]) if SL.has(id) else ""
static func cele(id: String) -> bool: var a: Array = Game.save.pismena.get(id, []); return range(3).all(func(i): return i in a or float(i) in a)
## Kresba dětského pokoje se vším, co už děti složily.
static func pokoj(s: float, vse := false) -> Control:
	var k := Pribeh.kresba("pokoj", s); var me := s / 900.0
	for id in POKOJ:
		if not (vse or cele(id)): continue
		var q: Array = POKOJ[id]; var i := Ui.icon(q[0], q[3] * me); i.position = Vector2(q[1] - q[3] * .5, q[2] - q[3] * .5) * me; i.set_meta("slovo", id); k.add_child(i)
	if vse or cele("u52"): for j in 3: var i := Ui.icon("pismeno_" + "AKL"[j], 62 * me); i.position = Vector2(66 + j * 62, 214 + [0, -12, 4][j]) * me; i.rotation = [-.12, .05, .14][j]; i.set_meta("slovo", "u52"); k.add_child(i)
	return k
var id := ""                 # které slovo se skládá (v lese jsou tři)
func mam(nove: bool, k: String) -> void:
	if not SL.has(k) or L.get_flag("zlata" + k) or bezi or ceka: return
	if (k == L.id and L.letters.size() == 3 or nove and cele(k)): L.set_flag("zlata" + k, true); id = k; ceka = true
func _klid() -> bool: return L.ready_ and not L.finished and L.ticho() and L._sc == 0 and L.hraci.all(func(h): return not h.dead and h.is_on_floor() and not h.frozen) and not L.vod._klid() and L.nearest_enemy(L.player.global_position, 5.0) == null and L.safe_at(L.player.global_position)
var _k := 0.0
func _process(dt: float) -> void:
	if not ceka or bezi: return
	_k = _k + dt if _klid() else 0.0
	if _k > (.05 if L.rychle() else .7): _hraj()
## Hráč je v cíli: slovo se ukáže ještě před koncem úrovně.
func dohraj() -> void:
	_konec = true; if id == "": id = L.id
	if not bezi: _hraj()
## Místo na zemi vedle hráče, kam se věc vejde.
func _misto(r := 1.9) -> Vector3:
	var s := L.player.global_position
	for q in [Kamera.right(), -Kamera.right(), Kamera.up_dir(), -Kamera.up_dir()]:
		var g: Vector3 = s + q * r; if [Vector3.ZERO, Vector3(.7, 0, 0), Vector3(-.7, 0, 0), Vector3(0, 0, .7), Vector3(0, 0, -.7)].all(func(o): return L.is_floor(g.x + o.x, g.z + o.z) and absf(L.floor_at(g.x + o.x, g.z + o.z) - s.y) < .25): return g
	return s + Kamera.right() * 1.7 + Vector3.UP * .5
func _hraj() -> void:
	ceka = false; bezi = true; var s := L.player.global_position; L.scena(s + Vector3.UP * 1.1); L.zoom = 17.0; var n := Node3D.new(); L.add_child(n); n.global_position = s + Vector3.UP * 2.7; n.rotation.y = -.785
	var u: Array[Node3D] = []; var w := []; var cel := 0.0
	for i in 3: var q := Mats.model(model(id, i), true); q.scale = Vector3.ONE * 1.75; n.add_child(q); u.append(q); var a := _sirka(q); w.append(a); cel += a + (.09 if i else 0.0)
	var x := -cel * .5; var t := create_tween().set_parallel()
	for i in 3: var g := Vector3(x + w[i] * .5, 0, 0); x += w[i] + .09; u[i].position = g + Vector3([-3.6, 0, 3.6][i], [.4, 2.8, .4][i], 0); u[i].rotation.y = [2.6, -2.6, 2.6][i]; t.tween_property(u[i], "position", g, L.dl(.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(L.dl(.14 * i)); t.tween_property(u[i], "rotation:y", 0.0, L.dl(.6)).set_delay(L.dl(.14 * i))
	Zvuk.play("hod", 1.2); await t.finished; Zvuk.play("razitko", 1.15); Zvuk.play("promena", 1.2); L.cam.shake = .3; L.burst(n.global_position, Color(1, .85, .3), 26, "hvezda"); Game.rumble(.3, .5, .3)
	for i in 3: var tw := u[i].create_tween(); tw.tween_property(u[i], "position:y", .28, L.dl(.12)).set_delay(L.dl(.07 * i)); tw.tween_property(u[i], "position:y", 0.0, L.dl(.25)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await L.cekej(.35); var v: Node3D = null; var m := _misto()
	if VEC.has(id): v = Rig.new("medved") if id == "u12" else Mats.model(VEC[id][0], true); L.add_child(v); v.global_position = m; v.rotation.y = -.785; v.scale = Vector3.ONE * float(VEC[id][1]); L.kresli(v, .9)
	_ucinek(v, m); await L.rekni("zl_" + id)
	while not _hotov: await get_tree().process_frame
	L.got_drops(15, s + Vector3.UP); L.malba.splash(s, 16.0); L.fountain(s + Vector3.UP); var k := n.create_tween(); k.tween_property(n, "scale", Vector3.ONE * .02, L.dl(.35)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); k.tween_callback(n.queue_free)
	if is_instance_valid(v) and v.visible: L.kresli(v, .6, 1.0, 0.0).tween_callback(v.queue_free)
	elif is_instance_valid(v): v.queue_free()      # medvídek už jde s dětmi, podruhé se nesmí objevit
	await L.cekej(.5); L.konec_sceny(); bezi = false; if _konec: L.finish()
func _sirka(q: Node3D) -> float:
	var a := AABB(); for c in q.find_children("*", "MeshInstance3D", true, false): a = a.merge(c.get_aabb())
	return a.size.x * q.scale.x
var _hotov := false
func _ucinek(v: Node3D, m: Vector3) -> void:
	_hotov = false
	match id:
		"u11": await _skakej(m)
		"u12": _srdicka(); Pruvodce.prijmi(L, "medved", m, "", .5); v.visible = false
		"u13": await _maluj(v)
		"u21", "u31", "u43": await _svit(v, m)
		"u22", "u23", "u32": await _krouzi(v)
		"u33": await _kamaradi()
		"u41": _srdicka()
		"u42": await _polstare(m)
		"u51": await _kresby()
		"u52": await _podpisy()
		"u53": _srdicka(); for i in 5: L.fountain(L.player.global_position + Vector3.UP * 2.0); await L.cekej(.3)
	_hotov = true
## Peřina: třikrát si na ní děti skočí a pokaždé z ní vyletí kapky.
func _skakej(m: Vector3) -> void:
	var o := []; for h in L.hraci: o.append(h.global_position); h.rig.set_meta("poza", "jasa")
	await L.cekej(.5)
	for i in 3:
		if L.rychle(): break
		var k := 0.0; Zvuk.play("skok", 1.0 + i * .12)
		while k < 1.0:
			await get_tree().physics_frame; k = minf(1.0, k + get_physics_process_delta_time() * 1.9)
			for j in L.hraci.size(): var a: Vector3 = o[j] if i == 0 else m + Vector3.UP * .4; var b: Vector3 = o[j] if i == 2 else m + Vector3.UP * .4; L.hraci[j].global_position = a.lerp(b, k) + Vector3.UP * sin(k * PI) * (1.1 + i * .3)
		if i < 2: L.got_drops(5, m + Vector3.UP); for h in L.hraci: h.rig.squash(.4)
	for j in L.hraci.size(): L.hraci[j].global_position = o[j]; L.hraci[j].rig.remove_meta("poza")
func _srdicka() -> void:
	for h in L.hraci: h.hearts = h.max_hearts; L.burst(h.global_position + Vector3.UP, Color(1, .45, .5), 16, "hvezda")
	Zvuk.play("srdicko"); L.hud.refresh()
## Pastelka: oběhne hráče a kudy projede, tam je hned barva.
func _maluj(v: Node3D) -> void:
	var s := L.player.global_position; var a := 0.0
	while a < TAU * 1.5 and not L.rychle(): await get_tree().process_frame; a += get_process_delta_time() * 4.0; v.global_position = s + Vector3(cos(a), .25 + absf(sin(a * 5.0)) * .12, sin(a)) * Vector3(2.1, 1, 2.1); v.rotation = Vector3(.35, -a, .2); if Engine.get_process_frames() % 6 == 0: L.burst(v.global_position, Color.from_hsv(fmod(a * .2, 1.0), .7, 1.0), 4)
	L.malba.splash(s, 34.0); Zvuk.play("rozliti")
## Baterka, světýlko, lampička: světlo zůstane s hráčem a ukáže, kde je schovaná stránka.
func _svit(v: Node3D, m: Vector3) -> void:
	if v.global_position.y < m.y + .3 and id == "u21": v.global_position.y += .9
	var l := OmniLight3D.new(); l.light_color = Color(1, .86, .5); l.omni_range = 7.5; l.light_energy = 0.0; l.shadow_enabled = false; l.position = Vector3(0, 1.7, 0); L.player.add_child(l); l.create_tween().tween_property(l, "light_energy", 1.6, L.dl(.8)); await L.cekej(1.6)
	for t in L.things: if t is Stranka and t.on() and not t.get_meta("vzato", false) and not L.rychle(): L.cam.focus = t.global_position + Vector3.UP * .5; L.burst(t.global_position + Vector3.UP, Color(1, .9, .5), 20, "hvezda"); Zvuk.play("kapka", 1.7); await L.cekej(1.8); L.cam.focus = L.player.global_position + Vector3.UP * 1.1; await L.cekej(.6)
## Mašinka, lodička a motýlek krouží kolem hráče a sypou kapky.
func _krouzi(v: Node3D) -> void:
	var s := L.player.global_position; var a := 0.0; var d := 0.0
	while a < TAU * 1.6 and not L.rychle():
		await get_tree().process_frame; var dt := get_process_delta_time(); a += dt * 2.6; d += dt; v.global_position = s + Vector3(cos(a) * 2.0, .05 + (1.2 + sin(a * 3.0) * .3 if id == "u32" else absf(sin(a * 4.0)) * .06), sin(a) * 2.0); v.rotation.y = -a if id != "u32" else -a + PI
		if d > .5: d = 0.0; L.got_drops(1, v.global_position + Vector3.UP * .4)
	if id == "u32" and not L.rychle(): for i in 5: var q := Motyl.new(); L.add_child(q); q.global_position = s + Vector3.UP * (1.0 + i * .2); q.go(Color.from_hsv(i * .2, .6, 1.0))
## Kamarád: přiběhnou všichni, komu už děti pomohly.
func _kamaradi() -> void:
	var s := L.player.global_position; var k := Pruvodce.volni().slice(-4); if k.is_empty(): k = ["zajic", "zaba"]
	var r := []; for i in k.size(): var g := s + (Kamera.right() * (1.5 if i % 2 else -1.5) * (1.0 + .5 * (i / 2))) + Kamera.up_dir() * .5 * (i / 2 + 1); if L.is_floor(g.x, g.z) and absf(L.floor_at(g.x, g.z) - s.y) < .3: r.append(L.objev(k[i], g.x, g.z)); await L.cekej(.3)
	for q in r: q.pose = "jasa"
	Zvuk.play("potlesk"); await L.cekej(2.2); for q in r: L.zmiz(q)
## Polštářová bitva: každá kaňka v okolí dostane polštářem.
func _polstare(m: Vector3) -> void:
	var c := L.enemies.filter(func(e): return is_instance_valid(e) and not e is Boss and not e.dead and e.visible and e.global_position.distance_to(m) < 18.0).slice(0, 5)
	for e in c:
		var q := Mats.model("polstare", true); L.add_child(q); q.scale = Vector3.ONE * .45; var t := q.create_tween(); var b: Vector3 = e.global_position; t.tween_method(func(k: float): q.global_position = m.lerp(b, k) + Vector3.UP * (.5 + sin(k * PI) * 2.2); q.rotation = Vector3(k * 7.0, 0, k * 5.0), 0.0, 1.0, L.dl(.55)); Zvuk.play("hod"); await t.finished; L.burst(b + Vector3.UP * .5, Color.WHITE, 24, "prach"); q.queue_free(); if is_instance_valid(e) and not e.dead: e.die("")
	for i in 3: L.burst(m + Vector3.UP * (1.0 + i * .5), Color.WHITE, 16, "prach"); await L.cekej(.2)
## Pohádka: ukáže tři kresby, které děti už našly.
func _kresby() -> void:
	var k: Array = Game.save.stripky.duplicate(); if k.size() < 3: k = ["u11", "u12", "u21"]
	k.shuffle(); for i in 3: L.hud.karta(k[i]); Zvuk.play("stranka", 1.1); await L.cekej(1.3)
	L.hud.karta("")
## Podpisy: tři písmena, kterými začínají jména dětí.
func _podpisy() -> void:
	var s := L.player.global_position; var q := []
	for i in 3: var p := Mats.model("pismeno_" + "AKL"[i], true); L.add_child(p); p.global_position = s + Kamera.right() * (i - 1) * 1.3 - Kamera.up_dir() * .9 + Vector3.UP * .1; p.rotation.y = -.785; p.scale = Vector3.ONE * 1.3; Mats.tint(p, [Color("e8443a"), Color("3a8fe0"), Color("a266d8")][i]); L.kresli(p, .6); q.append(p); await L.cekej(.55)
	await L.cekej(1.0); for p in q: L.kresli(p, .4, 1.0, 0.0).tween_callback(p.queue_free)
