class_name Utikac
extends Vec
## Perníček na útěku: vykukuje u cesty, a když se hráč přiblíží, odběhne k dalšímu místu. mista = [[x, z], ...]
## Přes vodu, díru a zavřenou bránu neběží: před ní zmizí v obláčku a vykoukne až dál.
var rig: Rig
var _i := 0
var _bezi := false
func setup() -> void: rig = Rig.new(p.get("model", "pernicek")); add_child(rig); rig.scale = Vector3.ONE * float(p.get("meritko", .75)); rig.global_position = _bod(0); rig.pose = "stoj"
func _bod(i: int) -> Vector3: var q: Array = p.mista[i]; return Vector3(q[0], L.ter.any_height(q[0], q[1]), q[1])
func tick(_dt: float) -> void:
	if _bezi or L.talking: return
	var d := L.hrac(rig.global_position).global_position - rig.global_position; rig.rotation.y = lerp_angle(rig.rotation.y, atan2(d.x, d.z), .08)
	if Vector2(d.x, d.z).length() < p.get("dosah", 3.6): _dal()
func _dal() -> void:
	_bezi = true; _i += 1; rig.squash(-.3); Zvuk.play("skok_1", 1.7, -8); var konec: bool = _i >= p.mista.size() - 1; var a := rig.global_position; var b := _bod(_i); var c := _kam(a, b); var preskok := c.distance_to(b) > .1; var s := maxf(.25, a.distance_to(c) / 5.5); rig.rotation.y = atan2(b.x - a.x, b.z - a.z); rig.pose = "beh"; rig.speed = 1.3
	var w := create_tween(); w.tween_method(func(k: float) -> void: var q := a.lerp(c, k); var h := L.ter.any_height(q.x, q.z); rig.global_position = Vector3(q.x, maxf(lerpf(a.y, c.y, k), h) + absf(sin(k * s * 9.0)) * .16, q.z), 0.0, 1.0, s); await w.finished
	if preskok and not konec: _prach(); rig.visible = false; await get_tree().create_timer(.7, false).timeout; rig.global_position = b; rig.visible = true; _prach()
	rig.pose = "stoj"; rig.speed = 0.0; _bezi = false
	if konec: _prach(); visible = false; set_physics_process(false)
func _prach() -> void: L.burst(rig.global_position + Vector3.UP * .5, Color(1, .8, .5), 10, "prach")
## Kam až se dá z a do b doběhnout po zemi.
func _kam(a: Vector3, b: Vector3) -> Vector3:
	var n := ceili(a.distance_to(b) / .5); var c := a
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n)
		if not L.is_floor(q.x, q.z) or L.things.any(func(t): return is_instance_valid(t) and t is Brana and not t.open and Vector2(t.global_position.x - q.x, t.global_position.z - q.z).length() < 1.9): return c
		c = Vector3(q.x, L.floor_at(q.x, q.z), q.z)
	return b
