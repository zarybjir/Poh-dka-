class_name Stin
extends Node
## Zkouška hry pro víc hráčů: další hráči jdou po stopě prvního a skáčou tam, kde skočil on.
var L: Level
var _st := []
var _i := {}
var _ted := false
var bubliny := 0
var _bd := {}
func _physics_process(_dt: float) -> void:
	var p := L.player
	if not p.dead and (_st.is_empty() or _st[-1][0].distance_to(p.global_position) > .3): _st.append([p.global_position, p._vy > 0 and p._air < .3 or not p.is_on_floor(), p.crouch])
	if Game.args.has("vez") and L.hraci.size() > 1: _zkus_vezt()
	for h in L.hraci.slice(1):
		if h.nosic: h.vst.sim = {"skok": _uk.has(h) and Engine.get_physics_frames() % 10 < 3}; continue
		if h.dead: if not _bd.get(h, false): bubliny += 1
		_bd[h] = h.dead; var i: int = _i.get(h, 0); var s: Dictionary = h.vst.sim
		if _uk.has(h) and not h.dead: _ukol(h, s); continue
		if i < _st.size() and h.global_position.distance_to(_st[i][0]) > 5.0:      # noře nebo dveře přenesly všechny: stopu chytí tam, kde je mu nejblíž
			var b := 1e9; for k in range(maxi(0, _st.size() - 200), _st.size()): var l: float = _st[k][0].distance_to(h.global_position); if l < b: b = l; i = k
		if h.dead: _i[h] = maxi(0, _st.size() - 2); s.smer = Vector2.ZERO; s.skok = false; continue
		var odstup: int = 6 + h.por * 4
		while i < _st.size() - odstup and Vector2(_st[i][0].x - h.global_position.x, _st[i][0].z - h.global_position.z).length() < .45: i += 1
		_i[h] = i; var ma: bool = i < _st.size() - odstup; var d: Vector3 = (_st[i][0] - h.global_position) if ma else Vector3.ZERO; d.y = 0; d = d.limit_length(1.0)
		s.smer = Vector2(d.dot(Kamera.right()), -d.dot(Kamera.up_dir())); s.skok = ma and (_st[i][1] or _st[i][0].y > h.global_position.y + .3) and (not h.is_on_floor() or Engine.get_physics_frames() % 20 < 15)
		s.stetec = Engine.get_physics_frames() % 40 < 3 and L.nearest_enemy(h.global_position, 1.8) != null; s.drep = ma and _st[i].size() > 2 and _st[i][2]
## Zkouška --vez: první hráč nese druhého, kdykoli nemá druhý vlastní úkol.
func _zkus_vezt() -> void:
	var a := L.player; var b := L.hraci[1]
	if b.nosic == null and not _uk.has(b) and a._kam == null and not a.held and a.is_on_floor() and b.is_on_floor() and a.global_position.distance_to(b.global_position) < 1.6: a.vezmi(b); neseni += 1
var neseni := 0
# --- úkoly spolupráce: hráč dojde na místo a mávne nebo použije věc
var _uk := {}
func posli(h: Hrac, x: float, z: float, akce := "", tx := 0.0, tz := 0.0) -> void: _uk[h] = {"g": Vector3(x, 0, z), "a": akce, "k": Vector3(tx, 0, tz), "hotovo": false, "f": 0}
func hotov(h: Hrac) -> bool: return not _uk.has(h) or _uk[h].hotovo
func volno(h: Hrac) -> void:
	_uk.erase(h); h.vst.sim = {}; var b := 1e9
	for i in range(maxi(0, _st.size() - 200), _st.size()): var l: float = _st[i][0].distance_to(h.global_position); if l < b: b = l; _i[h] = i
func _ukol(h: Hrac, s: Dictionary) -> void:
	var u: Dictionary = _uk[h]; var d: Vector3 = u.g - h.global_position; d.y = 0; s.skok = false; s.drep = false; s.stetec = L.nearest_enemy(h.global_position, 1.8) != null and Engine.get_physics_frames() % 40 < 3; s.pouzit = false; s.paleta = false
	var na := func(v: Vector3) -> void: s.smer = Vector2(v.dot(Kamera.right()), -v.dot(Kamera.up_dir()))
	if u.a == "tlac":
		na.call(u.k.normalized() if d.length() < .5 or u.f > 0 else (d * 2.2).limit_length(1.0))
		if d.length() < .42: u.f += 1; u.hotovo = true
	elif d.length() > .2 and u.f == 0: na.call((d * 2.2).limit_length(1.0)); s.skok = h.is_on_wall() and Engine.get_physics_frames() % 40 < 15
	elif u.a == "" or u.hotovo: s.smer = Vector2.ZERO; u.hotovo = true
	else:
		u.f += 1; var v: Vector3 = u.k - h.global_position; v.y = 0; na.call(v.normalized() * .5 if u.f < 4 else Vector3.ZERO); s[u.a] = u.f > 8 and u.f < 12; if u.f > 34: u.hotovo = true
