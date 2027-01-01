class_name Bedna
extends Vec
## Bedna 1×1×1 na mřížce. Jde tlačit i táhnout. Obarvená bedna dostane vlastnost barvy: r pruží, b klouže, y svítí, g vyroste, o hřeje a taví led, p se vznáší nad dírou.
## Ve více hráčích je kamenná bedna těžká a hýbou s ní dva najednou (ne s někým na stupni Nejmenší).
## druh: drevo, led (klouže až k překážce), kamen (jen tlačit na dlažbě...stejná jako dřevo, neplave).
var moving := false
var home := Vector3.ZERO
var floating := false
var _b: AnimatableBody3D
var bar := ""
var vys := 1.0             # výška, zelená bedna vyroste na dva metry
var _fx: Node3D
var _tlaci := {}           # kdo se do těžké bedny právě opírá: hráč → [čas, směr]
var _rol: Node3D
var _dr: Node3D            # tečky na ledu: kam bedna dojede, když se do ní šťouchne
var _dr_t := 0.0
func tezka() -> bool: return p.get("druh", "") == "kamen" and Game.spoluprace()
func klouze() -> bool: return p.get("druh", "") == "led" or bar == "b"
func paintable() -> bool: return L.ma_paletu() and p.get("druh", "") != "led" and not moving and not floating
func painted(q: Hrac) -> void:
	if q.boj or L.time - _od < .5 or q.color == "" and bar == "": return
	var st := bar; var r := q.smichej(st); _od = L.time
	if r[0] == st: nope(); return
	if not q.vejde(r): nope(); L.jiskra_say("brat_plno"); return
	if st != "": _odbarvi()
	if r[2] != "": q.utrat(r[2])
	if r[1] != "": q.pridej(r[1]); Zvuk.play("vysati", 1.3, -4); L.burst(global_position + Vector3.UP * .8, Hra.c(r[1]), 12)
	if r[0] != "": obarvi(r[0])
var _od := -9.0
func obarvi(c: String) -> void:
	bar = c; Mats.tint(m, Color.WHITE.lerp(Hra.c(c), .75)); Zvuk.play("rozliti", 1.3, -6); L.burst(global_position + Vector3.UP * .8, Hra.c(c), 18); flag_barva(); pop(1.12)
	_fx = Node3D.new(); add_child(_fx)
	match c:
		"g": _vyrost(2.0)
		"y", "o":
			var li := OmniLight3D.new(); li.light_color = Color(1, .86, .45) if c == "y" else Color(1, .55, .2); li.light_energy = 2.4; li.omni_range = 6.0 if c == "y" else 4.0; li.position.y = 1.3; _fx.add_child(li); Mats.glow(m, .7)
			if c == "y": L.lamps.append(self)
			else: Zvuk.play("ohen", 1.0, -4)
		"r": var k := Mats.model("houba_pruzna"); k.scale = Vector3(.55, .3, .55); k.position.y = .92; _fx.add_child(k)
		"p": create_tween().tween_property(m, "position:y", .18, .3).set_trans(Tween.TRANS_BACK)
func _odbarvi() -> void:
	bar = ""; Mats.tint(m, Color.WHITE); Mats.glow(m, 0.0); L.lamps.erase(self); if _fx: _fx.queue_free(); _fx = null
	m.position.y = 0.0; flag_barva(); if vys > 1.0: _vyrost(1.0)
	if L.hole_at(global_position.x, global_position.z): _go(global_position, .05)
## Příznak "<id>_<barva>" pro hádanky.
func flag_barva() -> void: if id != "": for c in Game.SHAPE: L.set_flag("%s_%s" % [id, c], c == bar)
func _vyrost(v: float) -> void:
	var o := vys; vys = v; var cs := _b.get_child(0) as CollisionShape3D; Zvuk.play("stonek_roste", 1.4)
	var na := L.hraci.filter(func(h): return Vector2(h.global_position.x - global_position.x, h.global_position.z - global_position.z).length() < .75 and absf(h.global_position.y - global_position.y - o) < .4)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_method(func(k: float):
		m.scale.y = k; (cs.shape as BoxShape3D).size.y = k; cs.position.y = k * .5
		for h in na: if h.global_position.y < global_position.y + k + .1: h.global_position.y = global_position.y + k + .02; h.velocity.y = maxf(0.0, h.velocity.y), o, v, .4)
## Kdo stojí u klouzavé bedny, vidí, kam by dojela.
func _draha(dt: float) -> void:
	_dr_t -= dt; if _dr_t > 0.0 and not moving: return
	_dr_t = .12; var ax := Vector3i.ZERO
	if not moving and not floating: for h in L.pesi(): if ax == Vector3i.ZERO and not h.dead and h.held == null:
		var d := global_position - h.global_position; if absf(d.y) > .5: continue
		var a := Vector3i(int(signf(d.x)), 0, 0) if absf(d.x) > absf(d.z) else Vector3i(0, 0, int(signf(d.z))); var al := d.dot(Vector3(a)); if al < 1.7 and (d - Vector3(a) * al - Vector3(0, d.y, 0)).length() < .6: ax = a
	var n := 0; var g := global_position; if ax != Vector3i.ZERO: while n < 20 and _free(g + Vector3(ax)) and L.floor_at(g.x, g.z) > global_position.y - .3: g += Vector3(ax); n += 1
	if _dr == null:
		if n == 0: return
		_dr = Node3D.new(); _dr.top_level = true; add_child(_dr)
		for i in 21: var q := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .13; c.bottom_radius = .13; c.height = .02; c.radial_segments = 14; q.mesh = c; q.material_override = Fx.glow_mat(Color(1, .84, .30), 1.3); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _dr.add_child(q)
	for i in 21: var q: Node3D = _dr.get_child(i); q.visible = i < n; q.global_position = global_position + Vector3(ax) * (i + 1) + Vector3.UP * .05; q.scale = Vector3.ONE * (2.6 if i == n - 1 else 1.0)
func tick(_dt: float) -> void:
	if klouze() or _dr: _draha(_dt)
	if bar == "r" and not moving:
		for h in L.pesi():
			var d := h.global_position - global_position
			if Vector2(d.x, d.z).length() < .75 and d.y > .7 and d.y < 1.5 and h.velocity.y <= .5 and not h.dead: h.bounce(11.0); Zvuk.play("skok_houba", 1.15); pop(1.1); Game.rumble(.2, .3, .12)
	if bar == "p" and not moving: m.position.y = .18 + sin(t * 2.0) * .05
	if _rol: _rol.visible = near(4.0, 2.0) and not moving
## Těžká bedna se hne, jen když se do ní stejným směrem opřou dva.
func _unesou(ax: Vector3i, q: Hrac) -> bool:
	if not tezka() or q._jezdec(): return true      # kdo nese kamaráda, má sílu dvou
	_tlaci[q] = [L.time, ax]; for h in _tlaci: if h != q and is_instance_valid(h) and _tlaci[h][1] == ax and L.time - _tlaci[h][0] < .3: return true
	if not L.get_flag("_r_bedna_dva"): L.jiskra_say("bedna_dva", true)
	return false
func setup() -> void:
	var d: String = p.get("druh", "drevo"); m = model({"drevo": "bedna", "led": "bedna_led", "kamen": "bedna_kamen"}[d]); _b = solid(Vector3(.98, 1.0, .98), Vector3(0, .5, 0)); reach = .45; home = global_position
	if tezka(): _rol = Node3D.new(); add_child(_rol); _rol.position.y = 1.9; L.bubble_icon(self, "2", 0.0); var q := get_child(get_child_count() - 1); remove_child(q); _rol.add_child(q)
func can_use(q: Hrac) -> bool: return not moving and not floating and q.is_on_floor() and absf(q.global_position.y - global_position.y) < .5 and q._crate_ahead(q.dir, 1.25) == self
func _free(c: Vector3) -> bool: return L.crate_free(c, self)
func push(ax: Vector3i, q: Hrac) -> bool:
	if moving or floating or ax == Vector3i.ZERO: return false
	var a := global_position; var g := a + Vector3(ax)
	if not _free(g) or not _unesou(ax, q): return false
	if klouze():
		while _free(g + Vector3(ax)) and L.floor_at(g.x, g.z) > a.y - .3 and a.distance_to(g) < 20: g += Vector3(ax)
	_go(g, .30 if not klouze() else .12 * a.distance_to(g) + .1); Zvuk.play("bedna_dopad", 1.3, -14); Game.rumble(.15, 0, .15)
	if not klouze(): _drag(q, Vector3(ax)); _druhy(q, Vector3(ax))
	return true
func pull(ax: Vector3i, q: Hrac) -> bool:
	var a := q.global_position + Vector3(ax)
	if L.floor_at(a.x, a.z) < q.global_position.y - .3 or L.floor_at(a.x, a.z) > q.global_position.y + .2 or not _free(global_position + Vector3(ax)) and global_position.distance_to(q.global_position) > 1.3: return false
	for o in L.things: if o != self and o is Bedna and Vector2(o.global_position.x - a.x, o.global_position.z - a.z).length() < .75 and absf(o.global_position.y - a.y) < .8: return false
	if not _unesou(ax, q): return false
	_go(global_position + Vector3(ax), .34); _drag(q, Vector3(ax)); _druhy(q, Vector3(ax)); return true
## S těžkou bednou jdou oba.
func _druhy(q: Hrac, d: Vector3) -> void: if tezka(): for h in _tlaci: if h != q and is_instance_valid(h) and _tlaci[h][1] == Vector3i(d) and L.time - _tlaci[h][0] < .3: _drag(h, d)
func _drag(q: Hrac, d: Vector3) -> void:
	q._busy = maxf(q._busy, .0); var a := q.global_position; var tw := q.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_method(func(k: float): if not q.dead: q.global_position = Vector3(a.x + d.x * k, q.global_position.y, a.z + d.z * k), 0.0, 1.0, .3)
func _go(g: Vector3, dur: float) -> void:
	moving = true; var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_property(self, "global_position", g, dur)
	tw.tween_callback(func():
		if bar == "p" and L.hole_at(g.x, g.z): moving = false; return
		var f: float = L.floor_at(g.x, g.z); var hole: bool = L.hole_at(g.x, g.z); var land := f; var top: float = L.crate_top(g, self)
		if top > f: land = top
		if land > g.y - .05: moving = false; return
		var wet: bool = hole and not is_nan(L.hole_level(g.x, g.z)) and p.get("druh", "") != "kamen"; var tw2 := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		if hole and top <= Level.VOID + 1: land = L.hole_level(g.x, g.z) - .55 if wet else g.y - 9.0
		tw2.tween_property(self, "global_position:y", land, clampf(sqrt(absf(g.y - land)) * .28, .1, .8)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw2.tween_callback(func():
			moving = false
			if hole and not wet and top <= Level.VOID + 1: go_home()
			elif wet and hole: floating = true; _odpluj(); Zvuk.play("kanka_skok", .7); L.burst(global_position + Vector3.UP * .6, Color(.8, .95, 1), 16); flag()
			else: Zvuk.play("bedna_dopad"); L.dust(global_position, 6)))
## plav = [x, z]: o kolik ji voda po dopadu odnese, aby z ní byl schod uprostřed vody.
func _odpluj() -> void:
	if not p.has("plav"): return
	var g := global_position + Vector3(p.plav[0], 0, p.plav[1]); if L.things.any(func(o): return is_instance_valid(o) and o != self and o is Bedna and o.floating and Vector2(o.global_position.x - g.x, o.global_position.z - g.z).length() < 1.1): return
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(self, "global_position", g, 1.1).set_trans(Tween.TRANS_SINE)
func go_home() -> void:
	global_position = home + Vector3.UP * 4; floating = false; moving = true; var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_property(self, "global_position", home, .6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); tw.tween_callback(func(): moving = false)
func respawn() -> void: if p.get("vracet", false) and global_position.distance_to(home) > .1: go_home()
