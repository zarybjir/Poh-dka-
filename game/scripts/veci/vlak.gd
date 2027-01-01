class_name Vlak
extends Vec
## Vlk proměněný ve vlak. Počátek = střed vagonu, jede po ose x až do p.do. Za ním obří ruka gumuje koleje.
## prekazky = [[x, "nahore" | "dole"], ...]: větev, kterou lokomotiva ohne a ona se vymrští zpátky. Nahoře se dřepí, dole se skáče.
## Jiskra před každou větví řekne, co udělat, a nikdy dřív, než je ta předchozí za vagonem. V Pohádce vlak před větví zastaví a počká, v Dobrodružství zpomalí.
var loko: Node3D
var stoj := []          # stěny vagonu
var bezi := false
var hotovo := false
var gumak: Node3D
var mez := 9.0
var v := 0.0
var _kol := []
var _vet := []
var _um := 0.0
var _cek := 0.0
var _zivy := false
var _x0 := 0.0
var ceka := 0.0           # jak dlouho stojí před větví
var _dal := false          # někdo už udělal, co větev chce: vlak ji projede
func setup() -> void:
	_x0 = global_position.x; enabled = false; m = Node3D.new(); add_child(m); m.visible = false; var q := model("vor", true, m); q.scale = Vector3(1.2, 1, 1.12); loko = model("vlak", true, m); loko.position = Vector3(2.55, -.55, 0)
	for a in [[-.9, -1], [.9, -1], [-.9, 1], [.9, 1]]: var k := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .27; c.bottom_radius = .27; c.height = .14; k.mesh = c; k.material_override = Mats.get_mat("kov", true); Mats.tint(k, Color("d8433c")); k.rotation.x = PI / 2; k.position = Vector3(a[0], -.3, a[1]); m.add_child(k)
	solid(Vector3(2.8, .3, 2.6), Vector3(0, -.15, 0), 1); solid(Vector3(.3, 3, 3), Vector3(1.5, 1.5, 0), 1); solid(Vector3(.3, 3, 3), Vector3(-1.55, 1.5, 0), 1); solid(Vector3(3.2, 3, .3), Vector3(0, 1.5, -1.45), 1); stoj.append(solid(Vector3(3.2, 3, .3), Vector3(0, 1.5, 1.45), 1)); _steny(false)
	var x := global_position.x - 2.0
	while x < float(p.do) + 7.0: var k := Mats.model("koleje"); add_child(k); k.top_level = true; k.global_position = Vector3(x, global_position.y - .62, global_position.z); _kol.append(k); x += 2.0
	for o in p.get("prekazky", []):
		var n := Node3D.new(); add_child(n); n.top_level = true; n.global_position = Vector3(o[0], global_position.y + (.9 if o[1] == "nahore" else .22), global_position.z - 2.6); var d := MeshInstance3D.new(); var c := CylinderMesh.new(); c.bottom_radius = .2; c.top_radius = .11; c.height = 5.2; d.mesh = c; d.material_override = Mats.get_mat("drevo", true); Mats.tint(d, Color("8a5a35")); d.rotation.x = PI / 2; d.position.z = 2.5; n.add_child(d)
		for i in 3: var l := Mats.model("ker_maly" if i else "ker", true); l.scale = Vector3.ONE * [.62, .7, .6][i]; l.position = Vector3([0, .25, -.2][i], -.25, 4.9 - i * .75); n.add_child(l)
		n.rotation.y = 0.0 if Game.diff == 0 else 1.25; _vet.append([n, float(o[0]), o[1], false, [], false])
func _kola() -> Array: return m.get_children().filter(func(k): return k is MeshInstance3D) + range(1, 7).map(func(i): return loko.find_child("kolo_%d" % i, true, false)).filter(func(k): return k != null)
## Vlak bez kol sedí na kolejích, s koly se zvedne.
func kola(o: bool) -> void:
	for k in _kola():
		k.visible = o
		if o: L.kresli(k, 1.0, 0.0, 1.0, false)
	if o: Zvuk.play("kresleni"); L.burst(global_position + Vector3(1.5, 0, 1.0), Color(1, .9, .5), 24, "hvezda")
	create_tween().tween_property(m, "position:y", 0.0 if o else -.26, L.dl(.35)).set_trans(Tween.TRANS_BACK if o else Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
func _steny(o: bool) -> void: for s in stoj: s.collision_layer = 1 if o else 0
func na(h: Hrac) -> bool: var d := h.global_position - global_position; return absf(d.x) < 1.6 and absf(d.z) < 1.6 and d.y > -.4 and d.y < 3.0 and not h.dead
func tick(dt: float) -> void:
	if not on(): return
	if not _zivy: _zivy = true; m.visible = true; m.scale = Vector3(1.3, .1, 1.3); create_tween().tween_property(m, "scale", Vector3.ONE, .7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); Zvuk.play("pist"); L.burst(loko.global_position + Vector3.UP, Color(1, 1, 1), 20, "prach")
	if hotovo: return
	if not bezi:
		var zivi := L.vedouci().filter(func(h): return not h.dead); _cek = _cek + dt if zivi.size() > 0 and zivi.all(func(h): return na(h) and (h.nosic != null or h.is_on_floor())) else 0.0
		if _cek > .35 and not L.talking: _start()
		return
	if L.talking or not L.hraci.any(func(h): return not h.dead): return
	var x := global_position.x; var zb: float = float(p.do) - x; var cil := minf(Hra.diff(2.3, 2.9, 4.0), maxf(.5, zb * 1.1)); var br := 2.6
	var e0: Array = []; for e in _vet: if x < e[1] + .5: e0 = e; break
	if not e0.is_empty():
		var u: float = e0[1] - x
		if not e0[5] and u < 2.3 * maxf(v, 1.6): e0[5] = true; _rekni(e0)
		if Game.diff == 0:
			var hl := L.pesi().filter(func(h): return not h.dead and not h.maly()); _dal = _dal or u < .75 and (ceka > 9.0 or not hl.is_empty() and (hl.any(func(h): return h.velocity.y > 2.0) if e0[2] == "dole" else hl.all(func(h): return h.crouch)))
			if _dal: cil = 3.2; br = 30.0
			elif u > .55: cil = minf(cil, sqrt(2.0 * 2.2 * (u - .5))); br = 9.0
			else: cil = 0.0; br = 30.0; ceka += dt; if fmod(ceka, 3.4) > 3.4 - dt * 1.01: _rekni(e0)
			if u < -.4: _dal = false; ceka = 0.0
		elif Game.diff == 1 and u < 2.6 and u > -.4: cil = minf(cil, 1.9); br = 3.0
	v = move_toward(v, cil, dt * br); var d := v * dt
	global_position.x += d; for h in L.hraci: if na(h): h.global_position.x += d
	for k in m.get_children(): if k is MeshInstance3D: k.rotate_object_local(Vector3.UP, d / .27)
	for i in range(1, 7): var k := loko.find_child("kolo_%d" % i, true, false); if k: k.rotate_object_local(Vector3.BACK, -d / .25)
	loko.position.y = -.55 + absf(sin(x * 2.2)) * .03; loko.rotation.z = sin(x * 1.7) * .012; Zvuk.loop("vlak", .8); L.cam.shake = maxf(L.cam.shake, .06); L.zoom = 31.0
	_um += d
	if _um > .9: _um = 0.0; Fx.burst(L, loko.global_position + Vector3(2.0, 2.4, 0), Color(1, 1, 1), 5, "prach", 1.6, .6)
	# ruka s gumou
	mez = clampf(mez + dt * (-.55 if mez > Hra.diff(6.5, 5.2, 4.4) else .22), 2.0, 11.0); var gx := x - mez; gumak.global_position = gumak.global_position.lerp(Vector3(gx, global_position.y - .5, global_position.z + sin(t * 10.0) * 1.0), 1.0 - exp(-dt * 7.0)); Zvuk.loop("guma", clampf(1.2 - mez * .08, .3, 1.0))
	for k in _kol: if k.visible and k.global_position.x < gx + .6: k.visible = false; L.malba.smaz(k.global_position, 3.4); Fx.burst(L, k.global_position + Vector3.UP * .3, Color("ff9db0"), 10, "prach", 2.6, .2)
	if mez < 2.9 and Game.diff > 0:
		mez = 6.5; Zvuk.play("ruka", 1.3); for h in L.hraci: h.hurt(h.global_position - Vector3(.5, 0, 0))
	for e in _vet:
		if not e[3] and x + 4.4 > e[1]:
			e[3] = true; if Game.diff > 0: create_tween().tween_property(e[0], "rotation:y", 0.0, .8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			else: e[0].rotation.y = .9; create_tween().tween_property(e[0], "rotation:y", 0.0, .6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			Zvuk.play("nitka", .5)
		for h in L.pesi():
			if h in e[4] or h.dead or absf(h.global_position.x - e[1]) > (.34 if e[2] == "nahore" else Hra.diff(.12, .2, .3)): continue
			var y := h.global_position.y - global_position.y
			if (e[2] == "nahore" and not h.crouch and y < .8) or (e[2] == "dole" and y < .34): e[4].append(h); _rana(h, e)
	if zb < .06: _konec()
## Rada k jedné větvi.
func _rekni(e: Array) -> void: L.jiskra_say("guma_2" if e[2] == "nahore" else "vlak_skok")
func _rana(h: Hrac, e: Array) -> void:
	mez -= 1.3; Zvuk.play("au"); e[0].rotation.y = .35; create_tween().tween_property(e[0], "rotation:y", 0.0, .7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); L.burst(h.global_position + Vector3.UP * .7, Color("7fcf5a"), 14, "list")
	if h.um <= 0: h.rig.play("au", .5); h.rig.squash(.3); L.cam.shake = .3
	else: h.hurt(h.global_position + Vector3(.5, 0, 0))
## Návrat ke kašně: vlak, koleje i větve se vrátí na začátek.
func respawn() -> void:
	if not bezi: return
	bezi = false; v = 0.0; mez = 9.0; _cek = 0.0; _um = 0.0; _steny(false); L.zoom = 0.0; global_position.x = _x0; Zvuk.music(Game.WORLDS[L.world])
	if is_instance_valid(gumak): gumak.queue_free()
	for k in _kol: if not k.visible: k.visible = true; L.malba.obnov(k.global_position, 3.4)
	ceka = 0.0; _dal = false
	for e in _vet: e[3] = false; e[4] = []; e[5] = false; e[0].rotation.y = 0.0 if Game.diff == 0 else 1.25
func _start() -> void:
	bezi = true; _steny(true); Zvuk.play("pist"); L.set_flag("vlak_jede", true); gumak = Hon.gumak(); L.add_child(gumak); gumak.global_position = global_position + Vector3(-14, 9, 0); gumak.rotation.y = PI / 2
	Zvuk.music("honicka"); await get_tree().create_timer(1.2, false).timeout; L.jiskra_say("guma_1")
func _konec() -> void:
	hotovo = true; bezi = false; v = 0.0; _steny(false); L.zoom = 0.0; Zvuk.play("pist", .8); flag(); Zvuk.music(Game.WORLDS[L.world]); for h in L.hraci: h.safe = Vector3(global_position.x, global_position.y, global_position.z + 2.6)
	var tw := gumak.create_tween(); tw.tween_property(gumak, "global_position", global_position + Vector3(-3.4, .2, 0), .5); tw.tween_property(gumak, "global_position", global_position + Vector3(-9, 16, -4), 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); tw.tween_callback(gumak.queue_free); L.hud.pas("guma_v", Zvuk.say("guma_v"))
