class_name Nepritel
extends Node3D
## Běžní nepřátelé: kanka, letavka, pichlous, plivnik, tlustokanka, kalamarnik. p.trasa = [[x,z],...] hlídka, p.id = příznak po zahnání.
const T := {
	"kanka": {"hp": 1, "r": .34, "h": .6, "v": 2.4, "vid": 5.5, "stomp": true},
	"letavka": {"hp": 1, "r": .38, "h": .5, "v": 2.6, "vid": 7.0, "stomp": true},
	"pichlous": {"hp": 1, "r": .36, "h": .6, "v": 1.5, "vid": 0.0, "stomp": false},
	"plivnik": {"hp": 1, "r": .4, "h": .9, "v": 0.0, "vid": 8.0, "stomp": true},
	"tlustokanka": {"hp": 2, "r": .62, "h": 1.15, "v": 1.8, "vid": 6.0, "stomp": true},
	"kalamarnik": {"hp": 1, "r": .42, "h": .9, "v": 1.9, "vid": 6.0, "stomp": true}}
var L: Level
var p := {}
var druh := "kanka"
var hp := 1
var radius := .35
var height := .6
var stompable := true
var dead := false
var gone := false
var rig: Rig
var d := {}
var t := randf() * 3.0
var home := Vector3.ZERO
var stun := 0.0
var face := Vector3(-1, 0, 0)
var _i := 0
var _hop := -1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _cd := 1.5
var _kn := Vector3.ZERO
var _y := 0.0
var _dive := -1.0
var _warn := 0.0
var _sm := 1.0
var bar := ""             # barva, kterou po zahnání upustí
var _louze := false        # čeká jako louže inkoustu, vynoří se před hráčem
func setup() -> void:
	if L.ma_paletu() and druh != "pichlous": bar = ["r", "b", "y"][posmod(roundi(home.x + global_position.x * 1.7 + global_position.z), 3)]; _kap = Mats.model("kapka", true); Mats.tint(_kap, Hra.c(bar)); Mats.glow(_kap, .35); _kap.scale = Vector3.ONE * .85; add_child(_kap)
	d = T[druh]; hp = d.hp + (1 if Game.diff == 2 and druh in ["tlustokanka", "plivnik"] else 0); radius = d.r; height = d.h; stompable = d.stomp; home = global_position; rig = Rig.new(druh); add_child(rig); _sm = Hra.diff(.68, 1.0, 1.28); _cd = randf_range(.6, 1.6)
	if druh == "letavka": rig.wings(14, .7); _y = 1.25
	elif druh in ["kanka", "tlustokanka", "plivnik"] and not p.get("hned", false) and L.ready_ == false: _louze = true; stompable = false; rig.scale = Vector3(1.55, .035, 1.55)
func _vynor() -> void:
	_louze = false; stun = .55; Zvuk.play("kanka_skok", .7, -5, global_position); L.burst(global_position + Vector3.UP * .2, Color("3a2a8c"), 14)
	var tw := rig.create_tween(); tw.tween_property(rig, "scale", Vector3(.55, 1.75, .55), .16).set_ease(Tween.EASE_OUT); tw.tween_property(rig, "scale", Vector3(1.25, .75, 1.25), .12); tw.tween_property(rig, "scale", Vector3.ONE, .3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); tw.tween_callback(func(): stompable = d.stomp)
var _kap: Node3D
func _process(_dt: float) -> void:
	if _kap: _kap.visible = not _louze and not dead; _kap.position.y = _y + height + .42 + sin(t * 3.0) * .06; _kap.rotation.y = t * 1.6
func pl() -> Hrac: return L.cil(global_position)
func _ok(q: Vector3) -> bool: return absf(L.floor_at(q.x, q.z) - home.y) < .2 and L.is_floor(q.x, q.z) and _clear(q)
func _clear(q: Vector3) -> bool:
	for v in L.things: if (v is Bedna or v is Kasna or v is Kalisek or v is Sokl or v is Paka or (v is Brana and not v.open)) and Vector2(v.global_position.x - q.x, v.global_position.z - q.z).length() < radius + v.reach + .25: return false
	return true
func _physics_process(dt: float) -> void:
	if dead: return
	t += dt; _cd -= dt; stun = maxf(0, stun - dt)
	var v := pl().global_position - global_position; var dy := v.y; v.y = 0; var dist := v.length(); var far := dist > 26.0
	if far: return
	if _louze:
		if dist < Hra.diff(5.2, 4.6, 3.8) and absf(dy) < 2.5: _vynor()
		else: rig.scale.x = 1.55 + sin(t * 2.2) * .08; rig.scale.z = 1.55 + cos(t * 1.9) * .08
		return
	if _kn.length() > .1:
		var q := global_position + _kn * dt
		if _ok(q) or druh == "letavka": global_position = q
		_kn = _kn.lerp(Vector3.ZERO, dt * 7.0)
	var see: bool = dist < d.vid * Hra.diff(.75, 1.0, 1.2) and absf(dy) < 1.8 and not pl().dead and not pl().frozen and Vector2(pl().global_position.x - home.x, pl().global_position.z - home.z).length() < p.get("dosah", 7.0)
	if stun <= 0 and not L.talking:
		match druh:
			"kanka", "tlustokanka": _hopper(dt, see, v, dist)
			"letavka": _flyer(dt, see, v, dist)
			"pichlous": _walk(dt, _patrol(), d.v)
			"plivnik": _spitter(see, v, dist)
			"kalamarnik": _knight(dt, see, v, dist)
	var gy := L.floor_at(global_position.x, global_position.z); if gy < -500: gy = home.y
	if _hop < 0: global_position.y = lerpf(global_position.y, gy + _y, .25)
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(face.x, face.z), .14 if druh != "kalamarnik" else .05)
	if stun > 0: rig.rotation.z = sin(t * 14.0) * .16
	else: rig.rotation.z = lerpf(rig.rotation.z, 0, .2)
	if stun <= 0 and dist < radius + .34 and absf(pl().global_position.y + .4 - global_position.y - height * .4) < height * .5 + .45 and not (stompable and pl().velocity.y < -2.0 and dy > height * .4): pl().hurt(global_position)
func _patrol() -> Vector3:
	if not p.has("trasa"): 
		if _cd <= 0 or global_position.distance_to(_to) < .2 or _to == Vector3.ZERO:
			_cd = randf_range(2, 4)
			for k in 6: var a := randf() * TAU; _to = home + Vector3(cos(a), 0, sin(a)) * randf_range(.5, 2.2); if _ok(_to): break
		return _to
	var g: Array = p.trasa[_i % p.trasa.size()]; var w := Vector3(g[0], global_position.y, g[1]); if Vector2(w.x - global_position.x, w.z - global_position.z).length() < .25: _i += 1
	return w
func _walk(dt: float, g: Vector3, v: float) -> bool:
	var q := g - global_position; q.y = 0; rig.speed = 0
	if q.length() < .12: return false
	face = q.normalized(); var n := global_position + face * v * _sm * dt
	if not _ok(n + face * radius * .6): _i += 1; _to = Vector3.ZERO; return false
	n.y = global_position.y; global_position = n; rig.speed = .7; return true
func _hopper(dt: float, see: bool, v: Vector3, dist: float) -> void:
	var big := druh == "tlustokanka"; var dur := .5 if not big else .75
	if _hop >= 0:
		_hop += dt / dur; var k := minf(_hop, 1.0); var q := _from.lerp(_to, k); q.y = lerpf(_from.y, L.floor_at(_to.x, _to.z), k) + sin(k * PI) * (.55 if not big else .9); global_position = q
		if _hop >= 1.0:
			_hop = -1; rig.squash(-.3); _cd = (.75 if see else 1.3) / _sm * (1.4 if big else 1.0); Zvuk.play("kanka_skok", .7 if big else randf_range(.95, 1.15), -9, global_position)
			if big: L.cam.shake = maxf(L.cam.shake, .25) if dist < 6 else L.cam.shake; L.dust(global_position, 6)
	elif _cd <= 0:
		var g := pl().global_position if see else _patrol(); var q := g - global_position; q.y = 0
		if q.length() < .15: _cd = .5; return
		face = q.normalized(); var to := global_position + face * minf(q.length(), 1.1 if not big else 1.5)
		if not _ok(to + face * .2): _cd = .6; _i += 1; _to = Vector3.ZERO; return
		_from = global_position; _to = to; _hop = 0; rig.squash(.3)
	elif see: face = v.normalized()
func _flyer(dt: float, see: bool, v: Vector3, dist: float) -> void:
	if _dive >= 0:
		_dive += dt / 1.1; var k := _dive; _y = 1.25 - sin(clampf(k, 0, 1) * PI) * 1.05; global_position += face * 4.2 * _sm * dt
		if k >= 1.0: _dive = -1; _cd = Hra.diff(3.4, 2.4, 1.7)
	elif _warn > 0:
		_warn -= dt; face = v.normalized(); _y = lerpf(_y, 1.55, .1)
		if _warn <= 0: _dive = 0; Zvuk.play("netopyr", 1.2, -4, global_position)
	elif see and _cd <= 0 and dist < 5.0: _warn = .55; rig.squash(.25)
	else:
		_y = lerpf(_y, 1.25 + sin(t * 2.4) * .18, .1); var g := home + Vector3(cos(t * .7), 0, sin(t * .9)) * 1.8
		if see and dist > 3.2: g = pl().global_position
		var q := g - global_position; q.y = 0; if q.length() > .2: face = q.normalized(); global_position += face * minf(d.v * _sm, q.length() * 2.0) * dt
func _spitter(see: bool, v: Vector3, dist: float) -> void:
	if see: face = v.normalized()
	if see and _cd <= 0 and dist > 1.2: 
		_cd = Hra.diff(3.6, 2.5, 1.7); rig.squash(.4); var e = pl().global_position + pl().velocity * Vector3(.25, 0, .25) * Hra.diff(0.0, 1.0, 1.6); var f := L.floor_at(e.x, e.z)
		if f > -500: var s := Strela.new(); s.L = L; L.add_child(s); s.arc(global_position + Vector3.UP * .8, Vector3(e.x, f, e.z), Hra.diff(1.5, 1.15, .95)); Zvuk.play("plivnuti", 1, -3, global_position)
func _knight(dt: float, see: bool, v: Vector3, dist: float) -> void:
	if _dive >= 0:
		_dive += dt; var n := global_position + face * 5.2 * _sm * dt
		if not _ok(n + face * .45): _dive = -1; stun = Hra.diff(2.8, 2.1, 1.5); Zvuk.play("stit", .8, 0, global_position); L.dust(global_position, 6); _cd = 1.5
		elif _dive > 1.0: _dive = -1; stun = Hra.diff(1.6, .9, .4); _cd = 1.6
		else: global_position = n; rig.speed = 1.0
	elif _warn > 0:
		_warn -= dt; rig.speed = 0
		if _warn <= 0: _dive = 0
	elif see: 
		face = face.slerp(v.normalized(), minf(1, dt * 2.2 * _sm)).normalized() if face.dot(v.normalized()) > -.98 else v.normalized()
		if _cd <= 0 and dist < 4.5: _warn = Hra.diff(.9, .6, .4); rig.squash(.3)
		elif dist > 1.6: var n = global_position + face * d.v * .6 * _sm * dt; if _ok(n + face * .4): global_position = n; rig.speed = .6
	else: _walk(dt, _patrol(), d.v * .7)
func shielded(h: Hrac) -> bool:
	if druh != "kalamarnik" or stun > 0: return false
	var v := h.global_position - global_position; v.y = 0; return v.normalized().dot(face) > .1
func brushed(h: Hrac) -> void:
	if dead: return
	if _louze: _vynor()
	if shielded(h): Zvuk.play("stit"); h.velocity -= h.dir * 4.0; rig.squash(.2); return
	_kn = (global_position - h.global_position).normalized() * Vector3(1, 0, 1) * 6.0
	if h.color != "" and L.ma_paletu() and not L.enemies.any(func(e): return is_instance_valid(e) and e is Boss and e.active): _barvic = h      # při souboji s bossem by pomocníci překáželi
	damage(h.color)
func stomped(h: Hrac) -> void:
	if druh == "kalamarnik" and stun <= 0: stun = Hra.diff(3.0, 2.2, 1.6); rig.squash(-.5); Zvuk.play("stit", 1.2); return
	rig.squash(-.6); _barvic = null; damage()      # dupnutí kaňku jen rozplácne
var _barvic: Hrac          # kdo ji právě obarvuje: stane se z ní pomocník
func damage(c := "") -> void:
	hp -= 1; stun = maxf(stun, .7); Mats.flash(rig, Color(1, 1, 1, .9)); create_tween().tween_method(func(k: float): if is_instance_valid(rig): Mats.flash(rig, Color(1, 1, 1, k)), .9, 0.0, .25); Game.rumble(.2, .2, .1)
	if hp <= 0: die(c)
	else: Zvuk.play("kanka_zahnana", .8, -4)
func die(c := "") -> void:
	dead = true; Zvuk.play("kanka_zahnana", randf_range(.95, 1.1)); var col := Hra.c(c) if c != "" else Color.from_hsv(randf(), .6, 1.0); L.burst(global_position + Vector3.UP * .4, col, 18); L.malba.splash(global_position, 5.0)
	if p.has("id"): L.set_flag(p.id, true)
	if druh == "tlustokanka":
		for s in [-1, 1]:
			var e := Nepritel.new(); e.L = L; e.druh = "kanka"; var o := Vector3(.7 * s, 0, .3)
			if not _ok(global_position + o): o = Vector3.ZERO
			e.position = Vector3(global_position.x, L.floor_at(global_position.x, global_position.z), global_position.z) + o; L.enemies.append(e); L.add_child(e); e.setup(); e._kn = Vector3(s * 3, 0, 0); e.stun = .8
	if bar != "": L.upust_barvu(bar, global_position)
	if _barvic and druh != "tlustokanka":
		L.got_drops(4, global_position + Vector3.UP * .5); Zvuk.play("spravne", 1.3, -4); Kamarad.novy(L, druh, c, Vector3(global_position.x, L.floor_at(global_position.x, global_position.z) if L.is_floor(global_position.x, global_position.z) else home.y, global_position.z), _barvic); L.jiskra_say("pritel", true); L.jiskra_pak("pritel_" + c); gone = true; queue_free(); return
	L.got_drops(2, global_position + Vector3.UP * .5); var tw := create_tween(); tw.tween_property(rig, "scale", Vector3(1.4, .1, 1.4), .12); tw.tween_callback(func():
		rig.queue_free(); var m := Motyl.new(); L.add_child(m); m.global_position = global_position + Vector3.UP * .4; m.go(col); gone = true; queue_free())
