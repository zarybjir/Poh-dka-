class_name Varhany
extends Node3D
## Ledové varhany hrají podle toho, kde hráč stojí: píšťala naproti němu se rozsvítí a tiše zazní.
var L: Level
var m: Node3D
var stred := Vector3.ZERO                      # místo, od kterého se počítá poloha hráče
var osa := Vector3.RIGHT                       # směr, podél kterého píšťaly následují hráče
var sir := 6.0                                 # polovina rozsahu pohybu v metrech
var hl := 0.0                                  # hloubka prostoru, kde varhany slyší
var blizke := false                            # true = vidět jen při běžné kameře
var _p := []                                   # [píšťala, okénko, svit]
var _i := -1
var _t := 0.0
const N := 17
const BARVY := [Color(.35, 1.0, .85), Color(.40, .72, 1.0), Color(.66, .52, 1.0), Color(1.0, .50, .86), Color(1.0, .72, .42)]
func _init(l: Level, mo: Node3D, s: Vector3, o: Vector3, polovina: float, hloubka: float, bl := false) -> void: L = l; m = mo; stred = s; osa = o.normalized(); sir = polovina; hl = hloubka; blizke = bl; l.ter.add_child(self)
func _process(dt: float) -> void:
	if L.player == null: return
	if blizke: m.visible = L.cam.pitch > 33.0 and L.player.global_position.distance_to(stred) < 40.0
	if not m.visible: return
	if _p.is_empty():
		if blizke: for g in m.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # stín píšťal by pruhoval cestu
		for i in N: _p.append([m.find_child("pi_%02d" % i, true, false), m.find_child("ok_%02d" % i, true, false), 0.0])
	_t += dt; var h := L.hrac(stred); var v := h.global_position - stred; v.y = 0.0; var a := v.dot(osa); var bok := (v - osa * a).length(); var f := clampf(a / sir * .5 + .5, 0.0, 1.0) * (N - 1); var tu := bok < hl and absf(a) < sir * 1.15
	var i := roundi(f) if tu else -1
	if i != _i and i >= 0 and _i >= -1:
		Zvuk.play("zvonek_%d" % ([0, 2, 4, 1, 3, 5][i % 6] + 1), .5 if i < 6 else .75 if i < 12 else 1.0, -13); _p[i][2] = 1.0
		if not Game.args.has("bot"): var vr: Vector3 = (_p[i][0] as Node3D).global_position + Vector3.UP * (4.0 + 8.0 * (1.0 - absf(i - 8.0) / 8.0)) * m.scale.x; Fx.burst(L, vr, _bar(i), 5, "hvezda", 3.0, .55)
	_i = i
	for k in N:
		var c: Array = _p[k]; var d := absf(k - f); var g := exp(-d * d * .28) if tu else 0.0; g = maxf(g, .10 + .10 * sin(_t * .8 + k * .5)); c[2] = maxf(lerpf(c[2], g, 1.0 - exp(-dt * 2.2)), 0.0)
		var b := _bar(k); Mats.tint(c[0], Color.WHITE.lerp(b * 1.5, .22 + .55 * c[2])); Mats.glow(c[0], .03 + c[2] * 1.7); Mats.tint(c[1], b.lerp(Color.WHITE, c[2] * .5) * (.55 + .9 * c[2]))
func _bar(k: int) -> Color: var x := float(k) / (N - 1) * 3.999; return (BARVY[int(x)] as Color).lerp(BARVY[int(x) + 1], x - int(x))
