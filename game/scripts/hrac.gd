class_name Hrac
extends CharacterBody3D
## Hrdina: pohyb, skok, dřep, tlačení a tahání beden, nošení věcí, štětec.
const SPEED := 4.6
const CROUCH := 1.9
const G_UP := 22.0
const G_DN := 30.0
const JUMP := 8.1
var L: Level
var rig: Rig
var hearts := 5
var max_hearts := 5
var color := ""            # barva na štětci
var held: Vec = null       # nesená věc
var keys := 0
var dir := Vector3(1, 0, 0)
var inv := 0.0             # nezranitelnost
var frozen := false
var crouch := false
var dead := false
var safe := Vector3.ZERO
var brush: Node3D
var _coy := 0.0
var _buf := 0.0
var _swing := 0.0
var _swing_hit := []
var _safe_t := 0.0
var _push_t := 0.0
var _grab: Vec = null
var _step := 0.0
var _air := 0.0
var _vy := 0.0
var _col: CollisionShape3D
var _shp: CapsuleShape3D
var _busy := 0.0
var _bub: MeshInstance3D
var ice := false
var wind := Vector3.ZERO
var falls := 0
var hits := 0
var _platv := Vector3.ZERO

func _init() -> void:
	platform_floor_layers = 0; platform_wall_layers = 0; collision_layer = 2; collision_mask = 1 | 8 | 16; floor_snap_length = .25; floor_max_angle = deg_to_rad(50); safe_margin = .02
	_shp = CapsuleShape3D.new(); _shp.radius = .28; _shp.height = 1.0; _col = CollisionShape3D.new(); _col.shape = _shp; _col.position.y = .5; add_child(_col)
func _ready() -> void:
	rig = Rig.new(Game.save.hrdina); add_child(rig); rig.hat(Game.save.cepice)
	brush = Mats.model("stetec", true); (rig.n.dlan_p if rig.n.has("dlan_p") else rig).add_child(brush); set_color("")
	max_hearts = Hra.diff(5, 4, 3); hearts = max_hearts
	_bub = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .85; s.height = 1.7; _bub.mesh = s; var bm := ShaderMaterial.new(); bm.shader = preload("res://shaders/bublina.gdshader"); _bub.material_override = bm; _bub.position.y = .5; _bub.visible = false; _bub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_bub)
func set_color(c: String) -> void:
	color = c; var b := brush.find_child("barva", true, false) if brush else null
	if b: Mats.tint(b, Hra.c(c)); 
	if L and L.hud: L.hud.refresh()

func _process(dt: float) -> void: if brush: brush.rotation.x = lerpf(brush.rotation.x, 2.75 if _swing > 0.0 else 1.6, 1.0 - exp(-dt * 26.0))
func _physics_process(dt: float) -> void:
	inv = maxf(0, inv - dt); _busy = maxf(0, _busy - dt)
	if dead: return
	if Input.is_action_just_pressed("skok"): _buf = .15
	_buf -= dt
	var ctl := not frozen and _busy <= 0.0
	var iv := Input.get_vector("vlevo", "vpravo", "nahoru", "dolu", .2) if ctl else Vector2.ZERO
	var w := Kamera.right() * iv.x - Kamera.up_dir() * iv.y
	if Game.set_.pomoc_smer and iv.length() > .2: w = _assist(w)
	var fl := is_on_floor()
	if fl: _coy = .16 if Game.diff == 0 else .1
	else: _coy -= dt
	# dřep
	var want := ctl and Input.is_action_pressed("drep") and held == null and _grab == null
	if want != crouch and (want or not _low()): _set_crouch(want)
	if _grab: _grab_move(w); return
	# rychlost
	var sp := (CROUCH if crouch else SPEED * (.88 if held else 1.0)); var tv := w * sp; var hv := Vector3(velocity.x, 0, velocity.z)
	var acc := (38.0 if fl else 20.0)
	ice = fl and L.slippery(global_position)
	if ice: acc = 5.0 if iv.length() > .1 else 2.2
	hv = hv.move_toward(tv + (wind if not fl or wind.length() > 1.0 else Vector3.ZERO), acc * dt); velocity.x = hv.x; velocity.z = hv.z
	if w.length() > .15: dir = w.normalized()
	# svislý pohyb
	if _buf > 0 and _coy > 0 and ctl and not (crouch and _low()): jump()
	if not fl:
		if velocity.y > 0 and not Input.is_action_pressed("skok") and _vy > 0: velocity.y -= 26.0 * dt; 
		velocity.y = maxf(-17.0, velocity.y - (G_UP if velocity.y > 0 else G_DN) * dt); _air += dt
	else: _vy = 0
	var pv := velocity.y; move_and_slide()
	if is_on_floor() and _air > .12:
		rig.squash(-clampf(-pv * .02, .05, .25)); Zvuk.play("dopad", randf_range(.95, 1.05), -8 if pv > -9 else -3)
		if pv < -8: L.dust(global_position, 5)
	if is_on_floor(): _air = 0.0
	_push(w, dt, ctl)
	if ctl:
		if Input.is_action_just_pressed("stetec"): swing()
		if Input.is_action_just_pressed("pouzit"): use()
	_swing_upd(dt); _stomp(pv); _anim(iv.length(), dt); _safety(dt)
	RenderingServer.global_shader_parameter_set("g_hrac", Vector4(global_position.x, global_position.y, global_position.z, 4.2)); L.malba.walk(global_position)
	if held: held.global_position = global_position + Vector3(0, 1.12 + rig._y, 0); held.rotation.y = rig.rotation.y

## Směr blízko osy koridoru se přichytí, aby šlo jít rovně i s křížovým ovladačem.
func _assist(w: Vector3) -> Vector3:
	var l := w.length(); var a := atan2(w.z, w.x); var q := roundf(a / (PI / 2)) * PI / 2; var d := angle_difference(a, q); var lim := deg_to_rad(24)
	if absf(d) < lim: a = q
	return Vector3(cos(a), 0, sin(a)) * l
func jump(v := JUMP) -> void:
	velocity.y = v; _vy = v; _buf = 0; _coy = 0; _air = .13; rig.squash(.22); Zvuk.play("skok", randf_range(.95, 1.08), -4); L.dust(global_position, 3)
func bounce(v: float) -> void: velocity.y = v; _vy = 0; _coy = 0; _air = .13; rig.squash(.35)
func _low() -> bool:
	if not crouch: return false
	var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = .24; q.shape = s; q.transform.origin = global_position + Vector3(0, .74, 0); q.collision_mask = 1 | 8; q.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func _set_crouch(c: bool) -> void:
	crouch = c; _shp.height = .57 if c else 1.0; _col.position.y = .285 if c else .5
	if c: Zvuk.play("drep", 1, -8)
# --- bedny
func _push(w: Vector3, dt: float, ctl: bool) -> void:
	if not ctl or held or not is_on_floor() or w.length() < .4 or crouch: _push_t = 0; return
	var b := _crate_ahead(w.normalized())
	if b and b.has_method("push"):
		_push_t += dt; rig.pose = "tlaci"
		if _push_t > .16:
			var ax := _axis(w)
			if b.push(ax, self): _busy = .02
			_push_t = .1
	else: _push_t = 0
func _axis(w: Vector3) -> Vector3i: return Vector3i(signi(roundi(w.x * 100)), 0, 0) if absf(w.x) > absf(w.z) else Vector3i(0, 0, signi(roundi(w.z * 100)))
func _crate_ahead(d: Vector3) -> Vec:
	var ax := Vector3(_axis(d)); 
	for t in L.things:
		if t is Bedna and not t.moving and absf(t.global_position.y - global_position.y) < .6:
			var q: Vector3 = t.global_position - global_position; q.y = 0; var al := q.dot(ax); var side := (q - ax * al).length()
			if al > .4 and al < .5 + .28 + .14 and side < .55: return t
	return null
func _grab_move(w: Vector3) -> void:
	velocity = Vector3.ZERO
	if not Input.is_action_pressed("pouzit") or not is_instance_valid(_grab): _grab = null; return
	rig.pose = "tlaci"; rig.speed = 0
	if _grab.moving: return
	var gd := _axis(_grab.global_position - global_position); rig.rotation.y = lerp_angle(rig.rotation.y, atan2(gd.x, gd.z), .3)
	if w.length() > .5:
		var ax := _axis(w)
		if ax == gd: _grab.push(ax, self)
		elif ax == -gd: _grab.pull(ax, self)
# --- použití věcí
func use() -> void:
	if held:
		var s := _nearest(func(t): return t.accepts(held), 1.7)
		if s: var h := held; drop(false); s.place(h); rig.play("zvedni", .25)
		else: throw()
		return
	var t := _nearest(func(q): return q.can_use(self), 1.6)
	if t:
		var d := t.global_position - global_position; d.y = 0
		if d.length() > .1: dir = d.normalized()
		if t is Bedna: _grab = t; Zvuk.play("bedna_tlaceni", 1.2, -8); return
		rig.play("pouzij", .35); t.use(self)
func _nearest(f: Callable, r: float) -> Vec:
	var best: Vec = null; var bd := r
	for t in L.things:
		if not is_instance_valid(t) or not t.enabled: continue
		var d: Vector3 = t.global_position - global_position
		if absf(d.y) > 1.6: continue
		d.y = 0; var l := d.length() - t.reach - maxf(0, d.normalized().dot(dir)) * .3
		if l < bd and f.call(t): bd = l; best = t
	return best
func pick(t: Vec) -> void:
	held = t; t.picked(); rig.play("zvedni", .3); Zvuk.play("zvednuti")
func drop(thr: bool) -> void:
	var h := held; held = null
	if h: h.dropped(dir, thr)
func throw() -> void: rig.play("hod", .3); Zvuk.play("hod"); drop(true)
# --- štětec
func swing() -> void:
	if held or crouch or _swing > 0: return
	_swing = .36; _swing_hit = []; rig.play("mavnuti", .36); Zvuk.play("stetec", randf_range(.95, 1.1)); L.stroke(self)
	var e := L.nearest_enemy(global_position, 2.2)
	if e: var d := e.global_position - global_position; d.y = 0; if d.length() > .1 and d.normalized().dot(dir) > -.2: dir = d.normalized()
func _swing_upd(dt: float) -> void:
	if _swing <= 0: return
	_swing -= dt
	if _swing > .26 or _swing < .08: return
	for e in L.enemies.duplicate():
		if is_instance_valid(e) and not e in _swing_hit and _in_arc(e.global_position + Vector3(0, .3, 0), 1.45 + e.radius): _swing_hit.append(e); e.brushed(self)
	var best: Vec = null; var bd := 9.0
	for t in L.things:
		if not is_instance_valid(t) or t in _swing_hit or not t.enabled or not t.paintable() or not _in_arc(t.global_position, 1.35 + t.reach): continue
		if _single(t): 
			var q: float = t.global_position.distance_to(global_position)
			if q < bd: bd = q; best = t
		else: _swing_hit.append(t); t.painted(self)
	if best and not _swing_hit.any(func(q): return is_instance_valid(q) and _single(q)): _swing_hit.append(best); best.painted(self)
## Z těchto věcí zasáhne jeden mách jen tu nejbližší.
func _single(q: Object) -> bool: return q is Zvonek or q is Policko or q is Kalisek or q is Vedro
func _in_arc(p: Vector3, r: float) -> bool:
	var d := p - global_position
	if absf(d.y) > 1.7: return false
	d.y = 0; return d.length() < r and (d.length() < .75 or d.normalized().dot(dir) > .15)
func _stomp(pv: float) -> void:
	if pv > -1.0 or inv > 1.2: return
	for e in L.enemies:
		if not is_instance_valid(e) or not e.stompable: continue
		var d: Vector3 = global_position - e.global_position
		if d.y > e.height * .45 and d.y < e.height + .35 and Vector2(d.x, d.z).length() < e.radius + .32: bounce(9.0 if Input.is_action_pressed("skok") else 6.5); inv = maxf(inv, .25); e.stomped(self); return
# --- zranění a návrat
func hurt(from: Vector3, dmg := 1) -> void:
	if inv > 0 or dead or L.finished or frozen: return
	hits += 1; hearts -= dmg; inv = Hra.diff(2.4, 1.8, 1.4); rig.play("au", .45); Zvuk.play("au"); Game.rumble(.4, .6, .2); L.cam.shake = .5; L.hud.refresh()
	var d := global_position - from; d.y = 0; velocity = d.normalized() * 5.0 + Vector3.UP * 5.0; _busy = .22; _vy = 0; _grab = null
	if held: drop(false)
	if hearts <= 0: bubble(L.checkpoint, true)
func fell() -> void:
	falls += 1; Zvuk.play("pad")
	if Game.diff > 0: hearts -= 1; L.hud.refresh()
	if hearts <= 0: bubble(L.checkpoint, true)
	else: bubble(safe, false)
func bubble(to: Vector3, full: bool) -> void:
	if dead: return
	dead = true; _grab = null; velocity = Vector3.ZERO; if held: var h := held; held = null; h.go_home()
	_bub.visible = true; rig.pose = "bublina"; rig.visible = true; _col.disabled = true; Zvuk.play("navrat")
	var a := global_position; a.y = maxf(a.y, L.min_y - .5); var t := create_tween(); var dist := a.distance_to(to); var dur := clampf(dist * .09, .7, 2.2)
	t.tween_method(func(k: float): global_position = a.lerp(to + Vector3(0, .4, 0), smoothstep(0, 1, k)) + Vector3.UP * sin(k * PI) * (1.5 + dist * .06); L.cam.target = global_position, 0.0, 1.0, dur)
	t.tween_callback(func():
		_bub.visible = false; dead = false; _col.disabled = false; inv = 1.5; velocity = Vector3.ZERO; Zvuk.play("prasknuti")
		if full: hearts = max_hearts; L.respawned()
		reset_physics_interpolation(); L.hud.refresh())
func heal() -> bool:
	if hearts >= max_hearts: return false
	hearts += 1; L.hud.refresh(); return true
func _safety(dt: float) -> void:
	_safe_t -= dt
	if is_on_floor() and _safe_t <= 0 and not ice:
		_safe_t = .25
		if L.safe_at(global_position): safe = global_position
	if global_position.y < L.kill_y(global_position): fell()
	if is_on_floor():
		_step += Vector2(velocity.x, velocity.z).length() * dt
		if _step > 1.15: _step = 0; Zvuk.play("krok_" + L.surface(global_position), randf_range(.9, 1.1), -15 if not crouch else -22)
func _anim(i: float, _dt: float) -> void:
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(dir.x, dir.z), .28)
	rig.speed = clampf(Vector2(velocity.x, velocity.z).length() / SPEED, 0, 1) * (1.6 if crouch else 1.0)
	if ice and i < .1: rig.speed = 0
	rig.visible = inv <= 0 or fmod(inv, .2) > .08 or inv > 5
	if _push_t > .05 and _crate_ahead(dir): return
	if L.finished: rig.pose = "jasa"
	elif not is_on_floor() and _air > .06: rig.pose = "nese" if held else ("skok" if velocity.y > 0 else "pad")
	elif crouch: rig.pose = "drep"
	elif held: rig.pose = "nese"
	else: rig.pose = "beh"
	if frozen and not L.finished: rig.speed = 0
