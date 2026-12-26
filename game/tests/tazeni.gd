extends Node
## Vyváženost tažení bez létání: hráč vyhrává bitvy se zadanou pravděpodobností.
func _ready() -> void:
	for region: String in Tazeni.MAPS:
		for diff in 3:
			var line := "%-10s %d " % [region, diff]
			for p: float in [0.45, 0.65, 0.85]:
				var won := 0
				var n := 0
				var bad := 0
				for g in 16:
					var d := Tazeni.fresh(region, diff, 1, 1000 + g)
					var r := RandomNumberGenerator.new()
					r.seed = g
					var k := 0
					while int(d.over) == 0 and k < 200:
						k += 1
						var att := Tazeni.reach(d, 0)
						var th := Tazeni.threatened(d)
						if att.is_empty() or th < 0: bad += 1; break
						if int(d.sup) >= 16 + 10 and th >= 0 and d.seen: Tazeni.buy(d, "opevneni", th)
						var i: int = att[r.randi() % att.size()]
						# rozumný hráč: brání velitelství, jinak útočí nejblíž k cíli nebo na zdroj útoku
						if d.seen and th == 0: i = 0
						elif d.seen and int(d.plan.from) in att and r.randf() < 0.6: i = int(d.plan.from)
						elif att.has(d.own.size() - 1): i = d.own.size() - 1
						if Tazeni.fight(d, i).is_empty(): bad += 1; break
						var m := Tazeni.mission(d, i, [])
						if not m.has("battle"): bad += 1
						var w := r.randf() < p
						Tazeni.apply(d, i, w, r.randi() % 8, r.randi() % 4)
						d = JSON.parse_string(JSON.stringify(d)) # uložení a načtení
					won += int(int(d.over) == 1)
					n += k
				line += " | %.0f%% bitev: vítězství %3d %%, bitev %4.1f%s" % [p * 100, won * 100 / 16, n / 16.0, "  CHYBY %d" % bad if bad else ""]
			print(line)
	get_tree().quit()
