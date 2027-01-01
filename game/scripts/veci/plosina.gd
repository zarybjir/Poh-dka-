class_name Plosina
extends Vec
## Pohyblivá plošina. body = [[x,y,z],...] absolutně, rychlost, cekani, kdyz. jizda = jede jen s hrdinou.
var _pts: Array[Vector3] = []
var _i := 0
var _w := 0.0
var _b: AnimatableBody3D
var _s := Vector3(2, .3, 2)
var _dip := 0.0
var _fw := 1
var _bez := 0.0            # jak dlouho na ní nikdo není
const SZ := {"oblacek": 2.1, "kobliha": 2.0, "prkno": 2.0, "plosina_kamen": 2.0, "lekin": 1.7, "vor": 2.4, "list_plosina": 1.6, "vozik": 1.4, "kniha_plosina": 2.0}
const PALUBA := {"vozik": .97}      # výška paluby nad patou modelu: hráč stojí na ní, ne uvnitř
const KOLEJ := -1.08                 # výška kolejí pod vozíkem, aby na nich kola seděla
func setup() -> void:
	var nm: String = p.get("model", "prkno"); m = Node3D.new(); add_child(m); var q := Mats.model(nm); m.add_child(q); var s: float = SZ.get(nm, 2.0); _s = Vector3(s, .3, s) * Vector3(p.get("meritko", 1.0), 1, p.get("meritko", 1.0)); q.scale = Vector3(p.get("meritko", 1.0), 1, p.get("meritko", 1.0)); q.position.y = -float(PALUBA.get(nm, 0.0))
	_b = AnimatableBody3D.new(); _b.collision_layer = 1; _b.collision_mask = 0; _b.sync_to_physics = false; var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = _s; c.shape = bs; c.position.y = -_s.y * .5; _b.add_child(c); add_child(_b)
	_pts = [global_position]
	for a in p.get("body", []): _pts.append(Vector3(a[0], a[1], a[2]))
var _pot := 0.0
var _smer := 0.0
## Něco těžkého dopadlo: plošina se na chvíli ponoří.
func potop() -> void: var tw := create_tween(); tw.tween_property(self, "_pot", .42, .12); tw.tween_property(self, "_pot", 0.0, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
func riding() -> bool: return L.hraci.any(jede)
func jede(h: Hrac) -> bool:
	var d := h.global_position - global_position; return absf(d.x) < _s.x * .5 + .15 and absf(d.z) < _s.z * .5 + .15 and d.y > -.15 and d.y < .35 and not h.dead and h.is_on_floor()
func tick(dt: float) -> void:
	var js := L.hraci.filter(jede); var r := js.size() > 0; _dip = lerpf(_dip, .07 if r else 0.0, .15); m.position.y = -_dip - _pot + sin(t * 1.6) * .025
	if _pts.size() < 2 or not on(): _b.constant_linear_velocity = Vector3.ZERO; return
	var zpet := false      # kdo z ní cestou spadl, tomu se prázdná vrátí na začátek
	if p.get("jizda", false):
		_bez = 0.0 if r else _bez + dt
		if not r and _w <= 0 and _i == 0:
			if global_position.distance_to(_pts[0]) < .01 or _bez < 1.0: return
			zpet = true
	if _w > 0:
		_w -= dt; return
	var g := _pts[(_i + _fw) % _pts.size()] if not p.get("jizda", false) else _pts[clampi(_i + _fw, 0, _pts.size() - 1)]; if zpet: g = _pts[0]
	var sp: float = p.get("rychlost", 2.0) * Hra.diff(.85, 1.0, 1.15); var o := global_position; global_position = global_position.move_toward(g, sp * dt); var d := global_position - o
	for h in js: h.global_position += d
	if p.get("model", "") == "vozik": var kam := g - global_position; if Vector2(kam.x, kam.z).length() > .05: _smer = PI / 2 if absf(kam.z) > absf(kam.x) else 0.0
	if p.get("model", "") == "vozik": m.rotation.y = lerp_angle(m.rotation.y, _smer, 1.0 - exp(-dt * 7.0))
	for q in L.things: if q is Bedna and absf(q.global_position.x - o.x) < _s.x * .5 and absf(q.global_position.z - o.z) < _s.z * .5 and absf(q.global_position.y - o.y) < .3: q.global_position += d
	if global_position.distance_to(g) < .01 and not zpet:
		if p.get("jizda", false):
			_i = clampi(_i + _fw, 0, _pts.size() - 1); _w = .6
			if _i == _pts.size() - 1: _fw = -1; _w = 2.5
			elif _i == 0: _fw = 1
		else: _i = (_i + 1) % _pts.size(); _w = p.get("cekani", 1.0)
