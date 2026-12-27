class_name Stopky
extends Vec
## Zvon, který zastaví čas (příznak "stoji"), a další zazvonění ho zase pustí. Na nejvyšší obtížnosti se čas po chvíli rozběhne sám.
## zona [x0,x1] = kde to platí, za = x, za kterým je úsek zdolaný (zapne id). hlavni = tenhle zvon hlídá čas.
var _cd := 0.0
var _tl := 0.0
var _tk := 0.0
var _hl := false
func setup() -> void: m = model("zvonek"); m.scale = Vector3.ONE * 1.35; reach = .5; solid(Vector3(.9, 1.4, .6), Vector3(0, .7, 0)); Mats.tint(part("barva"), Color("ffd23c"))
func paintable() -> bool: return true
func can_use(q: Hrac) -> bool: return q.held == null
func use(_q: Hrac) -> void: _zvon()
func painted(_q: Hrac) -> void: _zvon()
func _zvon() -> void:
	if _cd > 0.0: return
	_cd = .4; var s := not L.get_flag("stoji"); pop(1.3); Zvuk.play("zvonek_6" if s else "zvonek_2", .8); prepni(s)
func prepni(s: bool) -> void:
	L.set_flag("stoji", s); _tl = 9.0 if s and Game.diff == 2 else 0.0; var e := L._env.environment; create_tween().tween_property(e, "adjustment_saturation", .22 if s else 1.05, .35); L.burst(global_position + Vector3.UP * 1.2, Color(.8, .9, 1) if s else Color(1, .85, .4), 18, "hvezda")
	if s: for h in L.hraci: L.burst(h.global_position + Vector3.UP, Color(.8, .9, 1), 4, "prach")
func tick(dt: float) -> void:
	_cd -= dt
	if not p.get("hlavni", false): return
	var u := L.hraci.any(func(h): return h.global_position.x > p.zona[0] and h.global_position.x < p.zona[1]); var st := L.get_flag("stoji")
	if st and not u: prepni(false)
	if not _hl and L.pesi().any(func(h): return h.global_position.x > float(p.za) and h.is_on_floor()): _hl = true; flag()
	if u and not st: _tk -= dt; if _tk <= 0.0: _tk = .55; Zvuk.play("tik", 1.0 if fmod(t, 1.1) < .55 else .82, -7)
	if _tl > 0.0:
		_tl -= dt; if _tl < 3.0 and fmod(_tl, .5) < dt: Zvuk.play("tik", 1.3, -2)
		if _tl <= 0.0 and st: Zvuk.play("zvonek_2", .8); prepni(false)
