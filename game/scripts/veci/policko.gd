class_name Policko
extends Vec
## Plocha políček k vybarvení chůzí. mapa = řádky textu, '#' políčko, 'S' začátek, jeden_tah = na dvojité šlápnutí se vše smaže.
var tiles := {}
var cnt := 0
var done := false
const NIC := Vector2i(999, 999)
var _last := NIC
var _kde := {}            # hráč -> políčko, na kterém stojí
var _ma: Hrac = null
var _sip: MeshInstance3D       # šipka nad začátkem jednoho tahu
func setup() -> void:
	var rows: Array = p.mapa; m = Node3D.new(); add_child(m)
	for j in rows.size():
		for i in rows[j].length():
			if rows[j][i] in ["#", "S"]:
				var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.9, .1, .9); q.mesh = b; q.material_override = Mats.get_mat("hladka", true); q.position = Vector3(i, .03, j); m.add_child(q); Mats.tint(q, Color(.86, .84, .80)); tiles[Vector2i(i, j)] = [q, false]
				if rows[j][i] == "S" and one(): _sip = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .3; c.bottom_radius = .0; c.height = .5; c.radial_segments = 4; _sip.mesh = c; _sip.material_override = q.material_override; _sip.position = Vector3(i, 1.3, j); add_child(_sip); Mats.tint(_sip, Color("ff8f2e"))
func one() -> bool: return p.get("jeden_tah", false) and Game.diff > 0 or p.get("vzdy_tah", false)
func _col(k: Vector2i) -> Color: return Color.from_hsv(fmod((k.x + k.y) * .09, 1.0), .6, 1.0)
func tick(_dt: float) -> void:
	if _sip: _sip.visible = cnt == 0 and not done; _sip.position.y = 1.4 + absf(sin(t * 3.0)) * .3; _sip.rotation.y = t
	if done: return
	for h in L.hraci:
		if one() and is_instance_valid(_ma) and _ma != h: continue      # jeden tah patří tomu, kdo ho začal
		_krok(h)
		if done: return
func _krok(h: Hrac) -> void:
	var d := h.global_position - global_position; var k := Vector2i(roundi(d.x), roundi(d.z)); var inside: bool = tiles.has(k) and absf(d.y) < .4 and h.is_on_floor(); var l: Vector2i = _kde.get(h, NIC)
	if inside and k != l:
		_kde[h] = k; _last = k
		if one(): _ma = h
		if not tiles[k][1]:
			tiles[k][1] = true; cnt += 1; Mats.tint(tiles[k][0], _col(k)); Zvuk.play("kapka", .8 + cnt * .04, -4); _hop(tiles[k][0])
			if cnt == tiles.size(): done = true; Zvuk.play("vyreseno"); flag(); L.fountain(global_position + Vector3(1, 1, 1))
		elif one(): reset()
	elif not tiles.has(k):
		if one() and l != NIC and cnt > 0 and h.is_on_floor(): _last = NIC; reset()
		if h.is_on_floor(): _kde.erase(h); if _ma == h: _ma = null
func _hop(q: Node3D) -> void: var tw := create_tween(); tw.tween_property(q, "position:y", .14, .08); tw.tween_property(q, "position:y", .03, .15)
func reset() -> void:
	if cnt <= 1: 
		if cnt == 1 and tiles.has(_last) and tiles[_last][1]: return
	cnt = 0; Zvuk.play("spatna_barva"); for k in tiles: tiles[k][1] = false; Mats.tint(tiles[k][0], Color(.86, .84, .80))
	if tiles.has(_last): tiles[_last][1] = true; cnt = 1; Mats.tint(tiles[_last][0], _col(_last))
