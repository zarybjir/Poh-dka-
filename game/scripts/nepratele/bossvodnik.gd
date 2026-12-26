class_name BossVodnik
extends Boss
## Svět 2: vodník se vynořuje na různých místech a hází bubliny, které je třeba štětcem vrátit. p.mista = [[x,z],...]
var _s := 0
var _k := 0
func model() -> String: return "brcal"
func init() -> void: radius = .7; height = 1.9
func started() -> void: go("hazej")
func act(_dt: float) -> void:
	match st:
		"cekej", "hazej":
			turn(to_pl())
			if t > Hra.diff(1.8, 1.3, .9): 
				t = 0; _k += 1; rig.play("hod", .5); var s := Strela.new(); s.L = L; L.add_child(s); var o := global_position + Vector3.UP * .9 + face * .8; var v := pl().global_position + Vector3.UP * .55 - o; s.fly(o, v.normalized() * Hra.diff(3.2, 4.4, 5.6), self); Zvuk.play("plivnuti", .8)
				if _k >= Hra.diff(2, 3, 3): _k = 0; go("ponor")
		"ponor":
			if t < .8: rig.position.y = -2.4 * smoothstep(0, .8, t)
			if t >= 1.4:
				_s = (_s + 1 + randi() % (p.mista.size() - 1)) % p.mista.size(); global_position = Vector3(p.mista[_s][0], global_position.y, p.mista[_s][1]); L.burst(global_position + Vector3.UP * .3, Color(.6, .9, 1), 20); Zvuk.play("namoceni", .7)
				if Game.diff > 0 and hp <= hpm - 2 and L.enemies.size() < 4: spawn("kanka", pl().global_position + Vector3(2, 0, 2))
				go("vynor")
		"vynor": rig.position.y = -2.4 * (1.0 - smoothstep(0, .6, t)); turn(to_pl(), .5); if t > .9: rig.position.y = 0; go("hazej")
func hit_by_bubble() -> void: if not dead and _inv <= 0: hit()
func brushed(h: Hrac) -> void: h.velocity = -h.dir * 3.0
func hurt_react() -> void: rig.play("au", .8); go("ponor"); t = -.6
func outro() -> void:
	rig.position.y = 0; rig.pose = "stoj"; if Game.test and not Game.args.has("sceny"): return
	L.scena(global_position + Vector3.UP); L.zoom = 23.0; L.herci["vodnik"] = rig; await L.rekni("brcal_1"); await L.stripek("u23"); await L.rekni("brcal_2"); await L.rekni("brcal_3"); rig.pose = "spi"; Zvuk.play("dopad"); await L.cekej(.5); await L.rekni("brcal_4"); L.konec_sceny()
