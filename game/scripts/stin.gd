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
	for h in L.hraci.slice(1):
		if h.dead: if not _bd.get(h, false): bubliny += 1
		_bd[h] = h.dead; var i: int = _i.get(h, 0); var s: Dictionary = h.vst.sim
		if h.dead: _i[h] = maxi(0, _st.size() - 2); s.smer = Vector2.ZERO; s.skok = false; continue
		var odstup: int = 6 + h.por * 4
		while i < _st.size() - odstup and Vector2(_st[i][0].x - h.global_position.x, _st[i][0].z - h.global_position.z).length() < .45: i += 1
		_i[h] = i; var ma: bool = i < _st.size() - odstup; var d: Vector3 = (_st[i][0] - h.global_position) if ma else Vector3.ZERO; d.y = 0; d = d.limit_length(1.0)
		s.smer = Vector2(d.dot(Kamera.right()), -d.dot(Kamera.up_dir())); s.skok = ma and (_st[i][1] or _st[i][0].y > h.global_position.y + .3) and (not h.is_on_floor() or Engine.get_physics_frames() % 20 < 15)
		s.stetec = Engine.get_physics_frames() % 40 < 3 and L.nearest_enemy(h.global_position, 1.8) != null; s.drep = ma and _st[i].size() > 2 and _st[i][2]
