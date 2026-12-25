class_name Bedna
extends Vec
## Bedna 1×1×1 na mřížce. druh: drevo, led (klouže až k překážce), kamen (jen tlačit na dlažbě...stejná jako dřevo, neplave).
var moving := false
var home := Vector3.ZERO
var floating := false
var _b: AnimatableBody3D
func setup() -> void:
	var d: String = p.get("druh", "drevo"); m = model({"drevo": "bedna", "led": "bedna_led", "kamen": "bedna_kamen"}[d]); _b = solid(Vector3(.98, 1.0, .98), Vector3(0, .5, 0)); reach = .45; home = global_position
func can_use(q: Hrac) -> bool: return not moving and not floating and q.is_on_floor() and absf(q.global_position.y - global_position.y) < .5 and q._crate_ahead(q.dir) == self
func _free(c: Vector3) -> bool: return L.crate_free(c, self)
func push(ax: Vector3i, q: Hrac) -> bool:
	if moving or floating or ax == Vector3i.ZERO: return false
	var a := global_position; var g := a + Vector3(ax)
	if not _free(g): return false
	if p.get("druh", "") == "led":
		while _free(g + Vector3(ax)) and L.floor_at(g.x, g.z) > a.y - .3 and a.distance_to(g) < 20: g += Vector3(ax)
	_go(g, .30 if p.get("druh", "") != "led" else .12 * a.distance_to(g) + .1); Zvuk.play("bedna_dopad", 1.3, -14); Game.rumble(.15, 0, .15)
	if p.get("druh", "") != "led": _drag(q, Vector3(ax))
	return true
func pull(ax: Vector3i, q: Hrac) -> bool:
	var a := q.global_position + Vector3(ax)
	if L.floor_at(a.x, a.z) < q.global_position.y - .3 or L.floor_at(a.x, a.z) > q.global_position.y + .2 or not _free(global_position + Vector3(ax)) and global_position.distance_to(q.global_position) > 1.3: return false
	for o in L.things: if o != self and o is Bedna and Vector2(o.global_position.x - a.x, o.global_position.z - a.z).length() < .75 and absf(o.global_position.y - a.y) < .8: return false
	_go(global_position + Vector3(ax), .34); _drag(q, Vector3(ax)); return true
func _drag(q: Hrac, d: Vector3) -> void:
	q._busy = maxf(q._busy, .0); var a := q.global_position; var tw := q.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_method(func(k: float): if not q.dead: q.global_position = Vector3(a.x + d.x * k, q.global_position.y, a.z + d.z * k), 0.0, 1.0, .3)
func _go(g: Vector3, dur: float) -> void:
	moving = true; var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_property(self, "global_position", g, dur)
	tw.tween_callback(func():
		var f: float = L.floor_at(g.x, g.z); var hole: bool = L.hole_at(g.x, g.z); var land := f; var top: float = L.crate_top(g, self)
		if top > f: land = top
		if land > g.y - .05: moving = false; return
		var wet: bool = hole and not is_nan(L.hole_level(g.x, g.z)) and p.get("druh", "") != "kamen"; var tw2 := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		if hole and top <= Level.VOID + 1: land = L.hole_level(g.x, g.z) - .55 if wet else g.y - 9.0
		tw2.tween_property(self, "global_position:y", land, clampf(sqrt(absf(g.y - land)) * .28, .1, .8)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw2.tween_callback(func():
			moving = false
			if hole and not wet and top <= Level.VOID + 1: go_home()
			elif wet and hole: floating = true; Zvuk.play("kanka_skok", .7); L.burst(global_position + Vector3.UP * .6, Color(.8, .95, 1), 16); flag()
			else: Zvuk.play("bedna_dopad"); L.dust(global_position, 6)))
func go_home() -> void:
	global_position = home + Vector3.UP * 4; floating = false; moving = true; var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_property(self, "global_position", home, .6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); tw.tween_callback(func(): moving = false)
func respawn() -> void: if p.get("vracet", false) and global_position.distance_to(home) > .1: go_home()
