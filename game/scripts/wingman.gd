class_name Wingman
extends RefCounted
## Křídelník jednoho hráče: plní rozkazy a po ztrátě se po chvíli vrací. Letí pomocí běžného umělého pilota.

enum {COVER, ATTACK, FORM}
const NAMES := ["kryje", "útočí na cíl", "drží se ve formaci"]
const BACK := 35.0 # za jak dlouho přiletí náhradní letoun

var s: Seat
var a: Aircraft
var p: Pilot
var order := COVER
var target: Node3D # cíl určený rozkazem
var own := true # vlastní letoun navíc; v bitvách se přiděluje letoun ze sestavy týmu
var wait := 0.0
var kills := 0
var _t := 0.0
var _hold := -1.0
var _sent := false
var _hint := 5.0

func setup(q: Seat) -> void:
	s = q
	s.wing = self

## Letoun navíc pro mise, volný let a vlny
func launch(behind := 0.0) -> void:
	var id: String = s.player.stats.id
	var st := Planes.stats(id, {})
	st.name = "Křídelník"
	st.dmg = float(st.dmg) * 0.55
	st.hp = float(st.hp) * 1.15
	st.missiles = mini(int(st.missiles), 2)
	var b := s.player.global_transform.basis
	var at := s.player.global_transform * _off() + b.z * behind
	if behind > 0.0: at.y = maxf(at.y, s.sim.world.region.obstacle(at.x, at.z) + 350.0)
	var x := s.sim.spawn_ai(st, at, s.player.fwd(), s.team, 0.55 + 0.1 * Game.opt.difficulty)
	x.vel = s.player.vel
	x.throttle = s.player.throttle
	Planes.paint_mats(x.mats, (int(Game.save.paint.get(id, 0)) + 2) % Planes.PAINTS.size())
	adopt(x)

func adopt(x: Aircraft) -> void:
	a = x
	a.label = "Křídelník"
	a.set_meta("wing", s)
	p = a.get_meta("pilot")
	p.leader = s.player
	wait = 0.0
	if order == ATTACK and not _ok(target): order = COVER
	_t = 0.0

func alive() -> bool: return a != null and is_instance_valid(a) and not a.dead

func state_text() -> String:
	if alive(): return NAMES[order]
	return "návrat za %d s" % ceili(wait) if wait > 0.0 else "mimo boj"

static func _ok(n: Variant) -> bool: return n != null and is_instance_valid(n) and not n.dead

func _off() -> Vector3:
	var w: float = s.player.stats.get("span", 10.0)
	return Vector3(w * 1.55, -1.5, w * 1.05) if order == FORM else Vector3(w * 4.5, 14.0, w * 6.0)

## Krátký stisk: útok na zaměřený cíl, podruhé návrat ke krytí. Podržení: těsná formace.
func button(on: bool, dt: float) -> void:
	if on:
		if _hold < 0.0:
			_hold = 0.0
			_sent = false
		_hold += dt
		if _hold > 0.42 and not _sent:
			_sent = true
			give(FORM)
	elif _hold >= 0.0:
		_hold = -1.0
		if not _sent: give(COVER if order == ATTACK and (target == s.lock_target or not _ok(s.lock_target)) else ATTACK)

func give(o: int) -> void:
	if not alive():
		s.hud.message("Křídelník: " + state_text())
		Sfx.play("ui_error")
		return
	if o == ATTACK and not _ok(s.lock_target):
		s.hud.message("Křídelník: není určen žádný cíl")
		Sfx.play("ui_error")
		return
	order = o
	target = s.lock_target if o == ATTACK else null
	_t = 0.0
	_hint = -1.0
	Game.save.stats.orders = int(Game.save.stats.get("orders", 0)) + 1
	s.hud.message("Křídelník: " + ("útok na cíl %s" % str(target.label).to_lower() if o == ATTACK else ["kryje velitele", "", "drží se ve formaci"][o]), Style.GRN)
	Sfx.play("ui_select", -4.0, 1.25)

func step(dt: float) -> void:
	if not alive():
		_release()
		if a != null:
			a = null
			wait = BACK if own else 0.0
			s.hud.message("Křídelník ztracen", Style.RED)
		if own and wait > 0.0 and not s.player.dead:
			wait -= dt
			if wait <= 0.0:
				launch(900.0)
				s.hud.message("Křídelník se vrací", Style.GRN)
		return
	if _hint > 0.0:
		_hint -= dt
		if _hint <= 0.0 and int(Game.save.stats.get("orders", 0)) < 3:
			s.hud.message("Křídelník:  [%s] útok na cíl nebo krytí,  podržení: formace" % Game.glyph("wing") if Game.using_pad else "Křídelník:  [1] krytí  [2] útok na cíl  [3] formace", Style.GRN, 8.0)
	_t -= dt
	if _t > 0.0: return
	_t = 0.35
	if order == ATTACK and not _ok(target):
		order = COVER
		target = null
		s.hud.message("Křídelník: cíl zničen, kryje velitele", Style.GRN)
	p.passive = false
	p.form_off = _off()
	p.min_agl = 28.0 if order == FORM else 70.0
	var t: Node3D = null
	match order:
		ATTACK: t = target
		COVER: t = _threat()
	if s.player.dead and t == null: t = s.sim.nearest_target(1 - s.team, a.global_position, 5000.0)
	p.target = t
	p.mode = "attack" if t != null else "form"
	p.assist_fire = s.aim_target() if order == FORM and s._firing else null
	_draw_off()

## Kdo velitele ohrožuje: útočník za ním má přednost, potom nejbližší protivník
func _threat() -> Node3D:
	if not s.weapons: return null
	var best: Node3D = null
	var bd := 2400.0
	var me := s.player.global_position
	for e in s.enemies:
		if e.dead or not e is Aircraft: continue
		var d: Vector3 = e.global_position - me
		var l := d.length()
		var k := l
		var q: Pilot = e.get_meta("pilot") if e.has_meta("pilot") else null
		if q and q.target == s.player: k *= 0.7
		if (e as Aircraft).fwd().dot(-d / maxf(l, 1.0)) > 0.9 and l < 1400.0: k *= 0.4
		if e == s.lock_target and k > 700.0: k *= 1.6 # cíl velitele nechává veliteli
		if e == p.target: k *= 0.8
		if k < bd:
			bd = k
			best = e
	return best

## Napadený protivník se občas začne věnovat křídelníkovi, a velitel tak získá volnost
func _draw_off() -> void:
	if s.sim.mission is Battle: return
	for q in s.sim.pilots:
		if q.a.team == s.team: continue
		if q.target == a:
			if p.target != q.a and randf() < 0.12: q.target = s.sim.prey(q.a.global_position)
		elif q.a == p.target and s.sim.is_seat(q.target) and a.global_position.distance_to(q.a.global_position) < 900.0 and randf() < 0.10: q.target = a

func _release() -> void:
	for q in s.sim.pilots: if q.a.team != s.team and (q.target == null or not is_instance_valid(q.target) or q.target == a): q.target = s.sim.prey(q.a.global_position)
