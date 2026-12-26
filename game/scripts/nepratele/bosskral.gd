class_name BossKral
extends Boss
## Svět 4: ledový král se rozjede po ledu, narazí do sloupu a omráčí se. Zranit ho jde oranžovou (ohnivou) barvou.
var _d := Vector3.ZERO
var _n := 0
var _mk: MeshInstance3D
func model() -> String: return "rampouch"
func init() -> void: radius = 1.0; height = 2.5; barvou = true
func act(dt: float) -> void:
	match st:
		"cekej":
			turn(to_pl(), .06); if t > Hra.diff(1.5, 1.1, .8): go("rampouchy" if _n % 3 == 1 else "miri"); _n += 1
		"rampouchy":
			if t > .5 and t - dt <= .5:
				rig.play("pouzij", .6)
				for i in Hra.diff(2, 4, 6): shot(pl().global_position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)) * (1.0 if i > 0 else 0.0), Hra.diff(1.7, 1.4, 1.1))
			if t > 1.8: go("cekej")
		"miri": turn(to_pl(), .12); rig.rotation.z = sin(t * 40.0) * .04; if t > Hra.diff(1.2, .85, .6): _d = face; go("jede"); Zvuk.play("led_klouzani")
		"jede":
			global_position += _d * Hra.diff(6.0, 8.0, 10.0) * dt; rig.rotation.y += dt * 9.0; Zvuk.loop("led_klouzani", .8); var v := global_position - c; v.y = 0
			if v.length() > ar - 1.1 and v.dot(_d) > 0: global_position = c + v.normalized() * (ar - 1.1); L.cam.shake = .9; Zvuk.play("boss_dopad"); L.dust(global_position, 14); weak = Hra.diff(9.0, 6.0, 4.2); rig.pose = "spi"; go("unava")
		"unava": pass
func accept(h: Hrac) -> bool:
	if h.color == "o": return true
	Zvuk.play("spatna_barva"); L.jiskra_say("boss4_barva"); return false
func weak_end() -> void: rig.pose = "stoj"; rig.rotation.z = 0; go("cekej")
func hurt_react() -> void:
	weak_end()
	if Game.diff > 0: spawn("kanka", c)
	t = -.8
## Spadl na něj lustr.
func lustr() -> void: if not dead and _inv <= 0.0: weak = 0.0; hit()
func outro() -> void:
	rig.pose = "smutny"; if Game.test and not Game.args.has("sceny"): return
	L.scena(global_position + Vector3.UP); L.zoom = 24.0; L.herci["kral_led"] = rig; await L.rekni("ramp_1"); await L.rekni("ramp_2"); await L.rekni("ramp_3"); rig.pose = "spi"; Zvuk.play("dopad"); L.cam.shake = .4; await L.cekej(.5); await L.rekni("ramp_4"); L.konec_sceny()
