extends Node
## Dílna: podmínky a ceny vylepšení, vliv na vlastnosti, starší uložená hra a zdolávání s vylepšenou výbavou.
var bad := 0
func ok(c: bool, t: String) -> void:
	print("  " if c else "CHYBA ", t)
	if not c: bad += 1

func _ready() -> void:
	# starší uložená hra bez dílny a vezírku
	Game.save.ryby = {xp = 0, prut = "cestovni", navijak = "n2500", vlasec = "v020", vlastni = ["cestovni", "n2500", "v020", "zizala"], clun = {sonar = 1, motor = 0, podberak = 0}}
	var s := Vybava.st()
	ok(int(s.clun.vezirek) == 0 and int(s.clun.sonar) == 1 and s.dily.is_empty(), "starší uložená hra se doplní")
	ok(is_equal_approx(Vybava.prut().zat, 5.0) and is_equal_approx(Vybava.navijak().brzda, 5.0) and is_equal_approx(Vybava.vlasec().vid, 0.18), "bez vylepšení platí původní hodnoty")
	Game.save.credits = 0
	ok(Vybava.brani("prut", "cestovni", "blank") == "kredity" and not Vybava.vylepsit("prut", "cestovni", "blank"), "bez kreditů to nejde")
	Game.save.credits = 1000000
	var c0: int = Game.save.credits
	var cena := int(Vybava.dalsi("prut", "cestovni", "blank").cena)
	ok(Vybava.vylepsit("prut", "cestovni", "blank") and Game.save.credits == c0 - cena, "první stupeň se koupí za %d kreditů" % cena)
	ok(is_equal_approx(Vybava.prut().zat, 5.6), "nosnost stoupne na 5,6 kg")
	ok(Vybava.brani("prut", "cestovni", "blank") == "uroven", "druhý stupeň čeká na úroveň")
	s.xp = Vybava.potreba(3)
	ok(Vybava.brani("prut", "cestovni", "blank") == "ryby", "druhý stupeň čeká na ulovené ryby")
	for i in 4: Vybava.zapis({druh = "plotice", kg = 0.2, cm = 25.0, oblast = "hallstatt", voda = "x", nastraha = "zizala", technika = "plavana", hloubka = 2.0, doba = 1})
	ok(Vybava.uziti("cestovni") == 4 and Vybava.uziti("n2500") == 4, "ryby se počítají prutu i navijáku")
	ok(Vybava.vylepsit("prut", "cestovni", "blank"), "po čtyřech rybách jde koupit druhý stupeň")
	ok(Vybava.ma("spin_tezky") == false and not Vybava.vylepsit("prut", "spin_tezky", "blank"), "cizí prut vylepšit nejde")
	s.xp = Vybava.potreba(30)
	s.uziti = {cestovni = 50, n2500 = 50}
	for sk: String in Vybava.DILY:
		var id: String = {prut = "cestovni", navijak = "n2500", konec = "konec"}[sk]
		var suma := 0
		for d: String in Vybava.DILY[sk]:
			while true:
				var n := Vybava.dalsi(sk, id, d)
				if n.is_empty() or not Vybava.vylepsit(sk, id, d): break
				suma += int(n.cena)
			ok(Vybava.stupen(sk, id, d) == 3 and Vybava.brani(sk, id, d) == "nejvyssi", "%s %s na nejvyšším stupni" % [id, d])
		print("    zbylé stupně celkem ", suma, " kreditů")
	var p := Vybava.prut()
	var nv := Vybava.navijak()
	ok(is_equal_approx(p.zat, 7.0) and is_equal_approx(p.hod, 42.0 * 1.32) and is_equal_approx(p.cit, 1.4) and is_equal_approx(p.paka, 1.4), "prut má všechny hodnoty vylepšené")
	ok(is_equal_approx(nv.brzda, 7.5) and is_equal_approx(nv.m, 315.0) and is_equal_approx(nv.chod, 0.55), "naviják má všechny hodnoty vylepšené")
	ok(is_equal_approx(Vybava.PRUTY.cestovni.zat, 5.0), "základní tabulka se nezměnila")
	ok(Vybava.vlasec().zub > 0.7 and Vybava.vlasec().vid < 0.11, "návazec chrání vlasec a je méně vidět")
	s.clun.vezirek = 2
	ok(Vybava.cena("treska", 4.0) > Ryby.cena("treska", 4.0), "s vezírkem je za rybu víc kreditů")
	# uložení a načtení přes JSON
	Game.save.ryby = JSON.parse_string(JSON.stringify(Game.save.ryby))
	ok(is_equal_approx(Vybava.prut().zat, 7.0) and Vybava.stupen("navijak", "n2500", "civka") == 3, "po uložení a načtení zůstává vylepšení")
	print("VÝSLEDEK chyb ", bad)
	get_tree().quit(1 if bad else 0)
