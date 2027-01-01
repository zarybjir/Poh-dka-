class_name Taj
## Tajná slova. Každé udělá chvilku legrace a nastaví příznak "taj", na který čeká vytržená stránka.
static func _hotovo(L: Level, p: Vector3) -> void: L.got_drops(12, p + Vector3.UP); L.fountain(p + Vector3.UP); L.set_flag("taj", true)
## KOST → HOST: přijde host, ukloní se a nechá dárek.
static func host(L: Level, x: float, z: float) -> void:
	L.scena(Vector3(x, L.floor_at(x, z), z)); L.zoom = 24.0; var r := L.objev("pernicek", x, z); await L.cekej(.5); r.play("mavnuti", .5); await L.rekni("taj_host"); r.pose = "jasa"; Zvuk.play("potlesk"); await L.cekej(1.0); _dar(L, "host", r.global_position); await L.cekej(.6); L.zmiz(r); L.konec_sceny()
## ROSA → BOSA: boty odletí a dvacet sekund se skáče výš.
static func bosa(L: Level) -> void:
	L.jiskra_say("taj_bosa")
	for h in L.hraci:
		h.bosa = maxf(h.bosa, 22.0); h.bounce(9.0); L.burst(h.global_position, Color(1, .8, .4), 14, "hvezda")
	_dar(L, "bosa", L.player.global_position)
## HORA → KORA: z hory se svlékne kůra.
static func kora(L: Level, x: float, z: float) -> void:
	L.scena(Vector3(x, L.floor_at(x, z), z)); L.cam.shake = .6; Zvuk.play("balvan"); await L.rekni("taj_kora"); for i in 5: L.burst(Vector3(x, L.floor_at(x, z) + 1.0 + i * .3, z), Color(.6, .5, .7), 12, "prach"); await L.cekej(.1)
	_dar(L, "kora", Vector3(x, L.floor_at(x, z), z)); await L.cekej(.6); L.konec_sceny()
## LED → LEV: ledový lev zařve a rozhází kapky.
static func lev(L: Level, x: float, z: float) -> void:
	L.scena(Vector3(x, L.floor_at(x, z), z)); L.zoom = 24.0; var r := L.objev("medved", x, z); L.sketchify(r.m, Color("8fd8ff")); L.cam.shake = .8; Zvuk.play("rev"); r.pose = "jasa"; await L.cekej(.8); await L.rekni("taj_lev"); _dar(L, "lev", r.global_position); await L.cekej(.7); L.zmiz(r); L.konec_sceny()
## HAD → HLAD: had vyplivne, co snědl.
static func hlad(L: Level, x: float, z: float) -> void:
	L.scena(Vector3(x, L.floor_at(x, z), z)); Zvuk.play("rev", 1.5); L.cam.shake = .4; await L.rekni("taj_hlad"); _dar(L, "hlad", Vector3(x, L.floor_at(x, z), z)); await L.cekej(.6); L.konec_sceny()
## NIC → NIT: z nebe se spustí nitka s dárkem.
static func nit(L: Level, x: float, z: float) -> void:
	var y := L.floor_at(x, z); L.scena(Vector3(x, y, z)); var t := Mats.model("truhla", true); L.add_child(t); t.rotation.y = -.785; t.global_position = Vector3(x, y + 13.0, z); var n := Nitky.new(); n.vys = 14.0; n.top_level = true; L.add_child(n); n.pridej(t, Vector3(0, .6, 0), 0); var w := L.create_tween(); w.tween_property(t, "global_position:y", y + .9, L.dl(1.3)).set_trans(Tween.TRANS_SINE); await w.finished; await L.rekni("taj_nit"); n.strihni(3); w = L.create_tween(); w.tween_property(t, "global_position:y", y, L.dl(.2)).set_ease(Tween.EASE_IN); await w.finished; Zvuk.play("truhla"); var k := t.find_child("viko", true, false); if k: L.create_tween().tween_property(k, "rotation:x", -1.9, .5)
	_dar(L, "nit", Vector3(x, y, z)); await L.cekej(.8); n.queue_free(); L.konec_sceny()
## VLK → VLEK: vlk hrdinu povozí dokola.
static func vlek(L: Level, x: float, z: float) -> void:
	L.scena(Vector3(x, L.floor_at(x, z), z)); await L.rekni("taj_vlek"); var a := 0.0; var o := []; for h in L.hraci: o.append(h.global_position)
	while a < TAU and not L.rychle():
		await L.get_tree().physics_frame; a += .045
		for i in L.hraci.size(): var h: Hrac = L.hraci[i]; h.global_position = o[i] + Vector3(cos(a) - 1.0, .5 + absf(sin(a * 4.0)) * .3, sin(a)) * Vector3(1.6, 1, 1.6); h.rig.rotation.y = -a; h.rig.pose = "jasa"
	for i in L.hraci.size(): L.hraci[i].global_position = o[i]
	_dar(L, "vlek", Vector3(x, L.floor_at(x, z), z)); await L.cekej(.5); L.konec_sceny()
## Všechna slova, která se dají vyrobit překlepem: [úroveň, původní, nové]. Album ukazuje, která už děti našly.
const SLOVA := [["u11", "KOST", "HOST"], ["u11", "KOST", "TOST"], ["u12", "ROSA", "BOSA"], ["u12", "ROSA", "VOSA"], ["u21", "LOUKA", "MOUKA"], ["u21", "LOUKA", "LOUTKA"], ["u22", "VLK", "VLEK"], ["u23", "VODA", "SODA"], ["u23", "VODA", "MÓDA"], ["u31", "HORA", "KORA"], ["u31", "HORA", "ZORA"], ["u32", "LÁVA", "KÁVA"], ["u32", "LÁVA", "HLAVA"], ["u32", "LÁVA", "SLÁVA"], ["u41", "LED", "LEV"], ["u41", "LED", "LET"], ["u42", "RYBA", "RÝMA"], ["u43", "KRÁL", "KRAB"], ["u51", "HAD", "HLAD"], ["u51", "HAD", "SAD"], ["u52", "NIC", "NIT"], ["u53", "KONEC", "KONEV"]]
static func holy(s: String) -> String: return s.replace("Á", "A").replace("Ó", "O").replace("Ý", "Y")
static func mam(nove: String) -> bool: return holy(nove) in Game.save.preklepy
static func zapis(_puvodni: String, nove: String) -> void: if not mam(nove): Game.save.preklepy.append(holy(nove)); Game.store()
## Odměna je jen za první pokus, dál už je to pro radost.
static func _dar(L: Level, k: String, p: Vector3) -> void:
	if L.get_flag("_taj_" + k): L.fountain(p + Vector3.UP); return
	L.set_flag("_taj_" + k, true); _hotovo(L, p)
static func _na(L: Level, x: float, z: float) -> Vector3: return Vector3(x, L.floor_at(x, z), z)
static func _vec(L: Level, n: String, p: Vector3, s := 1.0) -> Node3D: var q := Mats.model(n, true); L.add_child(q); q.global_position = p; q.rotation.y = -.785; q.scale = Vector3.ONE * s; L.kresli(q, .6); return q
static func _pryc(L: Level, q: Node3D) -> void: L.kresli(q, .4, 1.0, 0.0).tween_callback(q.queue_free)
static func _oblouk(L: Level, q: Node3D, a: Vector3, b: Vector3, v: float, s: float) -> void: var t := q.create_tween(); t.tween_method(func(k: float): q.global_position = a.lerp(b, k) + Vector3.UP * sin(k * PI) * v, 0.0, 1.0, L.dl(s)); await t.finished
## KOST → TOST: vyskočí jako z topinkovače.
static func tost(L: Level, x: float, z: float) -> void:
	var p := _na(L, x, z); L.scena(p); L.zoom = 22.0; var q := _vec(L, "tost", p, 1.3); Zvuk.play("tik"); await L.cekej(.6); Zvuk.play("skok_houba", 1.3); await _oblouk(L, q, p, p, 3.4, .9); Zvuk.play("dopad"); await L.rekni("taj_tost"); _dar(L, "tost", p); await L.cekej(.4); _pryc(L, q); L.konec_sceny()
## ROSA → VOSA: obletí hráče a odletí.
static func vosa(L: Level) -> void:
	var s := L.player.global_position; L.scena(s + Vector3.UP); L.zoom = 20.0; var q := _vec(L, "vosa", s + Vector3(3, 1.4, 0), 1.1); var kr := q.find_child("kridla", true, false); var a := 0.0; Zvuk.play("netopyr", 1.8); L.hud.whisper("taj_vosa", Zvuk.say("taj_vosa"))
	while a < TAU * 2.0 and not L.rychle(): await L.get_tree().process_frame; a += L.get_process_delta_time() * 3.4; q.global_position = s + Vector3(cos(a) * 2.2, 1.3 + sin(a * 4.0) * .3, sin(a) * 2.2); q.rotation.y = -a - PI * .5; if kr: kr.scale.z = 1.0 + sin(a * 60.0) * .6
	_dar(L, "vosa", s); L.konec_sceny(); var t := q.create_tween(); t.tween_property(q, "global_position", s + Vector3(-9, 9, -9), 1.2); t.tween_callback(q.queue_free)
## HORA → ZORA: nebe zrůžoví a rozlije se barva.
static func zora(L: Level, x: float, z: float) -> void:
	var p := _na(L, x, z); L.scena(p); L.zoom = 34.0; Zvuk.play("den_noc"); var c: Color = L._slunce.light_color; var e: float = L._slunce.light_energy; var t := L.create_tween().set_parallel(); t.tween_property(L._slunce, "light_color", Color(1, .62, .62), L.dl(.8)); t.tween_property(L._slunce, "light_energy", e + 1.6, L.dl(.8)); L.malba.splash(p, 40.0, 14.0); await L.rekni("taj_zora"); for i in 4: L.fountain(p + Vector3((i - 1.5) * 2.0, 1, 0)); await L.cekej(.2)
	_dar(L, "zora", p); t = L.create_tween().set_parallel(); t.tween_property(L._slunce, "light_color", c, L.dl(1.4)); t.tween_property(L._slunce, "light_energy", e, L.dl(1.4)); L.konec_sceny()
## LED → LET: všichni se vznesou, obletí kolečko a přistanou.
static func let_(L: Level) -> void:
	L.scena(L.player.global_position + Vector3.UP * 1.5); L.zoom = 26.0; var o := []; for h in L.hraci: o.append(h.global_position); h.rig.set_meta("poza", "jasa")
	L.hud.whisper("taj_let", Zvuk.say("taj_let")); Zvuk.play("oblacek"); var a := 0.0
	while a < 1.0 and not L.rychle():
		await L.get_tree().physics_frame; a = minf(1.0, a + L.get_physics_process_delta_time() / 4.2); var v := sin(a * PI)
		for i in L.hraci.size(): var h: Hrac = L.hraci[i]; h.global_position = o[i] + Vector3(sin(a * TAU) * 2.0, v * 3.2, (1.0 - cos(a * TAU)) * 1.0) * Vector3(1, 1, -1); h.rig.rotation.y = a * TAU * 2.0
	for i in L.hraci.size(): L.hraci[i].global_position = o[i]; L.hraci[i].rig.remove_meta("poza"); L.hraci[i].rig.squash(-.4)
	Zvuk.play("dopad"); L.dust(o[0], 14); _dar(L, "let", o[0]); await L.cekej(.3); L.konec_sceny()
## HAD → SAD: vyrostou jabloně a spadnou jablka.
static func sad(L: Level, x: float, z: float) -> void:
	var p := _na(L, x, z); L.scena(p + Vector3.UP); L.zoom = 28.0; var s := []; Zvuk.play("stonek_roste")
	for q in [[-1.6, -1.0], [.2, .6], [1.8, -1.2]]: if L.is_floor(x + q[0], z + q[1]): s.append(_vec(L, "strom_jablon", _na(L, x + q[0], z + q[1]), .55)); await L.cekej(.25)
	await L.rekni("taj_sad")
	for i in 6: var j := _vec(L, "jablko", p + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1, 1)), .8); var g := j.global_position; Zvuk.play("bedna_dopad", 1.6, -8); _oblouk(L, j, g + Vector3.UP * 1.8, g, .0, .35); j.create_tween().tween_callback(j.queue_free).set_delay(3.0); await L.cekej(.12)
	_dar(L, "sad", p); await L.cekej(.5); for q in s: _pryc(L, q)
	L.konec_sceny()
## LOUKA → MOUKA: všichni jsou chvíli bílí.
static func mouka(L: Level) -> void:
	L.jiskra_say("taj_mouka"); Zvuk.play("dopad", .8)
	for h in L.hraci: L.burst(h.global_position + Vector3.UP, Color.WHITE, 40, "prach"); L.burst(h.global_position + Vector3.UP * .4, Color.WHITE, 30, "prach"); Mats.flash(h.rig, Color(1, 1, 1, .85)); h.rig.play("au", .5); h.create_tween().tween_method(func(k: float): if is_instance_valid(h.rig): Mats.flash(h.rig, Color(1, 1, 1, k)), .85, 0.0, 6.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_dar(L, "mouka", L.player.global_position)
## LOUKA → LOUTKA: loutka bez nitek si zatančí.
static func loutka(L: Level, x: float, z: float) -> void:
	var p := _na(L, x, z); L.scena(p + Vector3.UP * .5); L.zoom = 21.0; var r := L.objev("pernicek", x, z); var n := Nitky.na(L, r, 3); r.set_meta("nitky", true); r.pose = "nitky"; await L.cekej(.9); n.strihni(9); r.set_meta("nitky", false); r.pose = "jasa"; Zvuk.play("potlesk"); L.hud.whisper("taj_loutka", Zvuk.say("taj_loutka")); var a := 0.0
	while a < TAU * 2.0 and not L.rychle(): await L.get_tree().process_frame; a += L.get_process_delta_time() * 4.0; r.global_position = p + Vector3(cos(a) - 1.0, 0, sin(a)) * .7; r.rotation.y = -a * 2.0
	_dar(L, "loutka", p); L.zmiz(r); n.queue_free(); L.konec_sceny()
## VODA → SODA: bublinky hráče nadnášejí.
static func soda(L: Level) -> void:
	L.jiskra_say("taj_soda"); Zvuk.play("prasknuti", 1.6)
	for h in L.hraci: h.bosa = maxf(h.bosa, 12.0); h.bounce(8.0)
	_dar(L, "soda", L.player.global_position)
	for i in 14:
		if L.rychle(): break
		for h in L.hraci: L.burst(h.global_position + Vector3(randf_range(-.6, .6), .3, randf_range(-.6, .6)), Color(.75, .95, 1.0), 4)
		if i % 3 == 0: Zvuk.play("prasknuti", randf_range(1.6, 2.2), -10)
		await L.get_tree().create_timer(.4, false).timeout
## VODA → MÓDA: každý má na chvíli jiný klobouk.
static func moda(L: Level) -> void:
	L.jiskra_say("taj_moda"); var k: Array = Game.HATS.slice(1)
	for i in 6:
		k.shuffle(); for j in L.hraci.size(): L.hraci[j].rig.hat(k[j]); L.hraci[j].rig.squash(.25); L.burst(L.hraci[j].global_position + Vector3.UP * 1.3, Color.from_hsv(randf(), .6, 1), 8, "hvezda")
		Zvuk.play("kapka", 1.0 + i * .12); if L.rychle(): break
		await L.get_tree().create_timer(.3, false).timeout
		if i == 0: _dar(L, "moda", L.player.global_position)
	var zpet := func() -> void: for h in L.hraci: if is_instance_valid(h): h.rig.hat(Game.cepice(h.kdo))
	if L.rychle(): zpet.call()
	else: L.create_tween().tween_callback(zpet).set_delay(14.0)      # slovo na to nečeká, hned jde zkoušet další písmeno
	if L.rychle(): _dar(L, "moda", L.player.global_position)
## LÁVA → KÁVA: dvacet sekund se běhá rychleji.
static func kava(L: Level) -> void:
	var s := L.player.global_position; var q := _vec(L, "hrnicek", s + Kamera.right() * 1.4, 1.8); L.jiskra_say("taj_kava"); Zvuk.play("rozliti", 1.2)
	for h in L.hraci: h.kava = 20.0; h.rig.squash(.3); L.burst(h.global_position + Vector3.UP, Color(.75, .5, .3), 16)
	_dar(L, "kava", s); await L.get_tree().create_timer(L.dl(2.5), false).timeout; _pryc(L, q)
## LÁVA → HLAVA: každému na chvíli naroste hlava.
static func hlava(L: Level) -> void:
	L.jiskra_say("taj_hlava"); Zvuk.play("oblacek", .8); _dar(L, "hlava", L.player.global_position)
	for h in L.hraci: h.rig.m.create_tween().tween_property(h.rig, "hlava_x", 1.75, L.dl(.6)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	L.create_tween().tween_callback(func(): for h in L.hraci: if is_instance_valid(h): h.rig.m.create_tween().tween_property(h.rig, "hlava_x", 1.0, .4).set_trans(Tween.TRANS_BACK)).set_delay(L.dl(16.0))
	await L.get_tree().create_timer(L.dl(1.0), false).timeout
## LÁVA → SLÁVA: ohňostroj.
static func slava(L: Level) -> void:
	var s := L.player.global_position; L.scena(s + Vector3.UP * 1.5); L.zoom = 27.0; for h in L.hraci: h.rig.set_meta("poza", "jasa")
	Zvuk.play("potlesk"); L.hud.whisper("taj_slava", Zvuk.say("taj_slava"))
	for i in 9: L.fountain(s + Vector3(randf_range(-4, 4), randf_range(2.0, 4.5), randf_range(-3, 3))); Zvuk.play("prasknuti", randf_range(.7, 1.3), -4); await L.cekej(.28)
	_dar(L, "slava", s); for h in L.hraci: h.rig.remove_meta("poza")
	L.konec_sceny()
## RYBA → RÝMA: Vypravěč kýchne a otřese stránkou.
static func ryma(L: Level) -> void:
	L.scena(L.player.global_position + Vector3.UP); Zvuk.play("lavina", 1.6, -4); L.hud.speak("taj_ryma", Zvuk.say("taj_ryma") if not L.rychle() else 0.0, false); await L.cekej(.7); L.cam.shake = 1.0; for h in L.hraci: h.rig.play("au", .5); L.burst(h.global_position + Vector3.UP, Color.WHITE, 30, "snih")
	await L.cekej(2.4); _dar(L, "ryma", L.player.global_position); L.konec_sceny()
## KRÁL → KRAB: král s klepety přeběhne bokem.
static func krab(L: Level, x: float, z: float) -> void:
	var p := _na(L, x, z); L.scena(p + Vector3.UP * .5); L.zoom = 21.0; var r := L.objev("rak", x, z); r.create_tween().tween_property(r, "scale", Vector3.ONE * 1.5, L.dl(.4)); var kr := Mats.model("koruna", true); r.add_child(kr); kr.position.y = r.m.find_children("*", "MeshInstance3D", true, false).reduce(func(a: float, q: MeshInstance3D) -> float: return maxf(a, (r.global_transform.affine_inverse() * q.global_transform * q.get_aabb()).end.y), .4) - .34; kr.scale = Vector3.ONE * .7; L.hud.whisper("taj_krab", Zvuk.say("taj_krab")); var a := 0.0
	while a < TAU * 2.0 and not L.rychle(): await L.get_tree().process_frame; a += L.get_process_delta_time() * 3.6; r.global_position = p + Kamera.right() * sin(a) * 1.3; r.speed = 1.0
	_dar(L, "krab", p); L.zmiz(r); L.konec_sceny()
## KONEC → KONEV: konev zalije podlahu a vyrostou kytky. Vypravěč se málem prozradí.
static func konev(L: Level, x: float, z: float) -> void:
	var p := _na(L, x, z); L.scena(p + Vector3.UP * .6); L.zoom = 22.0; var q := _vec(L, "cajnik", p + Vector3.UP * 1.5, .9); await L.cekej(.5); q.create_tween().tween_property(q, "rotation:z", -.7, L.dl(.4)); var k := []
	for i in 6: var g := _na(L, x + randf_range(-1.6, 1.6), z + randf_range(-1.0, 1.6)); L.burst(q.global_position + Vector3(.5, -.3, .3), Color(.4, .7, 1), 6); if L.is_floor(g.x, g.z): k.append(_vec(L, "kvetina", g, .9)); Zvuk.play("kapka", 1.0 + i * .1); await L.cekej(.2)
	await L.rekni("taj_konev"); _dar(L, "konev", p); _pryc(L, q); L.konec_sceny(); await L.get_tree().create_timer(L.dl(8.0), false).timeout; for v in k: if is_instance_valid(v): _pryc(L, v)
