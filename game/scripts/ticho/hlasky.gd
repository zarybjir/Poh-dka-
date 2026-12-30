class_name Hlasky
extends Vec
## Ztracené hlasy plavou po proudu a ukazují cestu dál. body = [[x, z], …] kudy plavou, y = výška hladiny, n = kolik jich je, az = příznak, po kterém tu už žádné nejsou.
const BARVY := ["ff9a5a", "ffd84a", "7ee08a", "6fc8ff", "d79aff"]
var _q := []
var _d := 0.0
var _u := [0.0]
func setup() -> void:
	for i in p.body.size() - 1: _d += Vector2(p.body[i][0], p.body[i][1]).distance_to(Vector2(p.body[i + 1][0], p.body[i + 1][1])); _u.append(_d)
	for i in int(p.get("n", 4)): var h := Mats.model("dusicka", true); add_child(h); h.rotation.y = -.785; Mats.tint(h.find_child("sit", true, false), Color(BARVY[i % 5]).lerp(Color.WHITE, .35)); Mats.glow(h, .4); h.scale = Vector3.ONE * .7; _q.append(h)
func tick(_dt: float) -> void:
	var o: bool = absf(L.cam.target.x - global_position.x) < _d + 14.0 and not (p.has("az") and L.cond(p.az)) and on(); visible = o; if not o: return
	for i in _q.size():
		var k := fposmod(t * .9 + i * _d / _q.size(), _d); var j := 0
		while j < _u.size() - 2 and k > _u[j + 1]: j += 1
		var f: float = (k - _u[j]) / maxf(.01, _u[j + 1] - _u[j]); var a: Array = p.body[j]; var b: Array = p.body[j + 1]; var s := smoothstep(0.0, 1.0, k) * smoothstep(_d, _d - 1.0, k)
		_q[i].global_position = Vector3(lerpf(a[0], b[0], f), float(p.get("y", -.5)) + .12 + sin(t * 2.0 + i * 1.7) * .08, lerpf(a[1], b[1], f) + sin(t * 1.1 + i * 2.3) * .35); _q[i].scale = Vector3.ONE * .7 * maxf(s, .01); _q[i].rotation.z = sin(t * 1.6 + i) * .16
