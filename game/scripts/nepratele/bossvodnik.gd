class_name BossVodnik
extends Boss
## Svět 2: vodník se vynořuje na různých místech a hází bubliny, které je třeba štětcem vrátit. p.mista = [[x,z],...]
## 2. dějství: bublinu vrátí zpátky, hraje se jako tenis. 3. dějství: vrací dvakrát a ze země tryská voda.
var _s := 0
var _k := 0
func model() -> String: return "brcal"
func init() -> void: radius = .7; height = 1.9
func nazev() -> String: return "Vodník Brčál"
func veta() -> String: return "bv"
var _bub: Strela
func _leti() -> bool: return is_instance_valid(_bub) and not _bub.dead
func _voda() -> void:
	for i in Hra.diff(3, 4, 6): var q := pl().global_position if i == 0 else c + Vector3(randf_range(-4.2, 4.2), 0, randf_range(-4.2, 4.2)); Vytrysk.na(L, L.floor_pos(q), Hra.diff(1.9, 1.5, 1.2))
func vratil() -> void: rig.play("mavnuti", .4); rig.squash(.25)
func started() -> void: go("hazej")
func act(_dt: float) -> void:
	match st:
		"cekej", "hazej":
			turn(to_pl())
			if faze() > 0 and _leti(): t = 0; return      # dokud se hraje o bublinu, nikam se neponoří
			if faze() == 0 and _k >= Hra.diff(2, 3, 3):      # počká, jestli se mu poslední bublina nevrátí
				if t > .3 and not _leti() or t > 4.0: _k = 0; go("ponor")
				return
			if faze() > 0 and _k >= 2 and t > .3: _k = 0; go("ponor"); return
			if t > (.35 if _k == 0 else Hra.diff(1.25, 1.0, .75)):      # po vynoření hází skoro hned
				t = 0; _k += 1; rig.play("hod", .5); var s := Strela.new(); s.L = L; L.add_child(s); var o := global_position + Vector3.UP * .9 + face * .8; var v := pl().global_position + Vector3.UP * .55 - o; _bub = s; s.vraci = faze(); s.fly(o, v.normalized() * Hra.diff(3.8, 4.8, 5.8), self); Zvuk.play("plivnuti", .8)
				if faze() == 2: _voda()
		"ponor":
			if t < .6: rig.position.y = -2.4 * smoothstep(0, .6, t)
			if t >= .8:
				_s = (_s + 1 + randi() % (p.mista.size() - 1)) % p.mista.size(); global_position = Vector3(p.mista[_s][0], global_position.y, p.mista[_s][1]); L.burst(global_position + Vector3.UP * .3, Color(.6, .9, 1), 20); Zvuk.play("namoceni", .7)
				if Game.diff > 0 and hp <= hpm - 2 and L.enemies.size() < 4: spawn("kanka", pl().global_position + Vector3(2, 0, 2))
				go("vynor")
		"vynor": rig.position.y = -2.4 * (1.0 - smoothstep(0, .45, t)); turn(to_pl(), .5); if t > .5: rig.position.y = 0; go("hazej")
func hit_by_bubble() -> void: if not dead and _inv <= 0: hit()
func brushed(h: Hrac) -> void: h.velocity = -h.dir * 3.0
func hurt_react() -> void: L.set_flag("hl%d" % (hpm - hp), true); _k = 0; rig.play("au", .7); go("ponor"); t = -.5
func outro() -> void:
	for i in 6: L.set_flag("hl%d" % (i + 1), true)      # všechny hrnečky se otevřou a hlasy letí domů
	rig.position.y = 0; rig.pose = "stoj"; if Game.test and not Game.args.has("sceny"): return
	L.scena(global_position + Vector3.UP); L.zoom = 23.0; L.herci["vodnik"] = rig; await L.rekni("brcal_1"); await L.stripek("u23"); rig.pose = "smutny"; await L.rekni("t23_3"); await L.rekni("t23_4"); L.konec_sceny()
