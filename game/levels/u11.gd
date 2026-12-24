extends Level
## Perníkový les 1: chůze, skok, dřep, štětec, deska s bednou.
func build() -> void:
	title = "Na kraji lesa"
	pole(-3, -3, 11, 6, 0); cesta([[-2, 0], [8, 0]])
	voda(8, -3, 2, 6)
	pole(10, -3, 9, 6, 0); pole(13, -3, 3, 6, .5); cesta([[10, 0], [19, 0]])
	pole(19, -4, 8, 8, 0); cesta([[19, 0], [27, 0]])
	start(0, 0)
	dej(Napoveda, 5.5, 0, {"veta": "jiskra_skok"})
	rada_kapek(2, 0, 7, 0, 4); rada_kapek(8, 0, 10, 0, 3, 1.2)
	nepritel("kanka", 15, 0)
	var b := dej(Bedna, 21.5, -.5, {"id": "b"}); dej(Deska, 24.5, -.5, {"id": "d1"}); dej(Brana, 27, 0, {"kdyz": "d1"})
	pole(27, -3, 14, 6, 0); cesta([[27, 0], [41, 0]])
	dej(Kasna, 30, -1.5)
	dej(Kalisek, 33, 1.8, {"barva": "r"}); dej(Nacrt, 36, 0, {"barva": "r"})
	pole(38, -3, 6, 6, 2.5); dej(Cil, 42, 0)
	set_meta("b", b)
func solve(b: Bot) -> void:
	await b.go(7.2, 0); await b.jump(10.6, 0); await b.go(12, 0); await b.jump(13.6, 0); await b.go(20, 0); await b.push(get_meta("b"), 1, 0, 3); await b.flag("d1"); await b.go(24, 2); await b.go(30, .5)
	await b.at(things.filter(func(q): return q is Kalisek)[0], -1, 0, true); await b.go(34.8, 0); await b.brush(36, 0); await b.wait(.6); await b.bounce(36, 0, 39, 0); await b.go(40, 0, .4); await b.go(42, 0, .8)
