class_name Most
extends Vec
## Dřevěný most, který se dokreslí, když platí podmínka. Počátek = začátek mostu, smer x nebo z, delka v metrech (násobky 3).
var v := false
var _seg := []
var _b: AnimatableBody3D
var _gh: Node3D
func setup() -> void:
	var n := maxi(1, roundi(p.get("delka", 3.0) / 3.0)); var l: float = p.get("delka", 3.0); var ax: bool = p.get("osa", "x") == "x"; var hold := Node3D.new(); add_child(hold); if not ax: hold.rotation.y = -PI / 2
	for i in n: var s := Mats.model(p.get("model", "most_drevo")); hold.add_child(s); s.scale.x = l / (n * 3.0); s.position.x = (i + .5) * l / n; _seg.append(s); s.position.y = -6; s.visible = false
	_b = solid(Vector3(l, .4, 2.0) if ax else Vector3(2.0, .4, l), Vector3(l * .5, -.2, 0) if ax else Vector3(0, -.2, l * .5)); _b.collision_layer = 0
	if on(): v = true; _show(true, true)
	elif p.get("nacrt", false):      # dokud není hotový, je na jeho místě vidět náčrt
		_gh = Node3D.new(); hold.add_child(_gh); for i in n: var s := Mats.model(p.get("model", "most_drevo")); s.scale.x = l / (n * 3.0); s.position.x = (i + .5) * l / n; _gh.add_child(s)
		L.sketchify(_gh, Color(1, .97, .88))
func _show(o: bool, now := false) -> void:
	for i in _seg.size():
		var s: Node3D = _seg[i]; s.visible = true; var tw := create_tween()
		if now: s.position.y = 0.0 if o else -6.0; s.visible = o
		else: s.position.y = 0.0; tw.tween_interval(i * .28 + .01); tw.tween_callback(func(): L.kresli(s, .8, 0.0 if o else 1.0, 1.0 if o else 0.0, i % 2 == 0)); s.visible = not o
	if _gh: _gh.visible = not o
	_b.collision_layer = 1 if o else 0
	if not now: Zvuk.play("most")
func tick(_dt: float) -> void:
	var o = on() or (v and p.get("natrvalo", true))
	if o != v: v = o; _show(o); if o: L.solved(self, p.get("malba", 14.0), not near(9.0, 9.0))
