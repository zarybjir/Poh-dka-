class_name Pradlo
extends Vec
## Prádelní šňůra: listy a šaty se houpou ve větru, když kolem někdo projde, rozvlní se víc. kape = kolik uzlů kape.
var _n := []
var _k := 0.0
var _f := 0.0
var _dalsi := 0.0
func setup() -> void: m = model(p.model, true); m.rotation.y = deg_to_rad(p.get("rot", -45.0)); m.scale = Vector3.ONE * float(p.get("meritko", 1.0)); for i in 9: var n := part("list_%d" % i); if n: _n.append(n)
func tick(dt: float) -> void:
	if (L.cam.target - global_position).length() > 22.0: return
	_k = lerpf(_k, 1.0 if near(3.4, 4.0) else 0.0, 1.0 - exp(-dt * 2.4)); _f += dt * (1.6 + _k * 1.0)      # fáze se sčítá: kdyby se rychlost násobila celým časem, listy by při každé její změně divoce přeskočily
	for i in _n.size(): _n[i].rotation = Vector3((.10 + .16 * _k) * sin(_f - i * .7) + .08, 0, .03 * sin(t * 1.1 + i))
	_dalsi -= dt
	if p.has("kape") and _dalsi < 0: _dalsi = randf_range(.7, 1.6); L.burst(_n[0].global_position + Vector3(randf_range(-.3, .3), -1.6, 0), Color(.5, .8, 1), 2, "kapka")
