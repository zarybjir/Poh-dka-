class_name Kresby
## Dokreslování: co postavě v pohádce chybí. Klíč je úroveň.
## Obrázky ui/dokresli/<klíč>.jpg (bez té věci) a <klíč>_cele.jpg kreslí tools/kresby/stripky.py. vyrez = střed a zvětšení, stejné jako tam.
## karty = kresby k_*.png, první je správná; barvy = pastelky, první je správná (prázdné = nevybírá se);
## tahy = [body v původním obrázku, uzavřený, od bodu, kolik úseků (záporné = pozpátku)].
const K := {
	"u11": {"co": "kapsa", "vyrez": [384, 462, 2.3], "predloha": "u11", "karty": ["kapsa", "destnik", "balonek"], "barvy": ["b", "g", "r"],
		"tahy": [[[[345, 470], [424, 470], [416, 540], [352, 540]], true, 0, -3], [[[345, 470], [424, 470], [416, 540], [352, 540]], true, 0, 1]]},
	"u12": {"co": "brýle", "vyrez": [380, 326, 2.2], "predloha": "u12", "karty": ["bryle", "bota", "trubka"], "barvy": ["r", "y", "b"],
		"tahy": [[[328, 318, 48], true, 0, -12], [[432, 318, 48], true, 6, 12], [[[374, 316], [386, 316]], false, 0, 1]]},
	"u13": {"co": "kuchařská čepice", "vyrez": [330, 190, 2.3], "predloha": "u13", "karty": ["cepice", "koste", "spicak"], "barvy": [], "barva": "b",
		"tahy": [[[[284, 222], [280, 176], [252, 146], [280, 108], [330, 92], [380, 108], [408, 146], [380, 176], [376, 222]], false, 0, 8], [[[282, 220], [330, 226], [378, 220]], false, 2, -2]]},
	"u22": {"co": "kola", "vyrez": [445, 480, 1.35], "predloha": "v22", "karty": ["kola", "bota", "ryba"], "barvy": ["r", "g", "b"],
		"tahy": [[[200, 532, 58], true, 0, 12], [[490, 532, 58], true, 0, 12], [[690, 532, 58], true, 0, 12]]},
	"u31": {"co": "plamínek", "vyrez": [590, 492, 2.2], "predloha": "l31", "karty": ["plamen", "ryba", "kytka"], "barvy": ["o", "b", "g"],
		"tahy": [[[[594, 446], [622, 498], [614, 542], [590, 554], [566, 542], [558, 500], [578, 478]], true, 0, 3], [[[594, 446], [622, 498], [614, 542], [590, 554], [566, 542], [558, 500], [578, 478]], true, 0, -4]]},
	"u41": {"co": "šála", "vyrez": [350, 370, 2.3], "predloha": "u41", "karty": ["sala", "plavky", "zmrzlina"], "barvy": ["o", "b", "p"], "sirka": 58.0,
		"tahy": [[[[288, 322], [340, 336], [394, 322]], false, 0, 2], [[[380, 334], [402, 400], [392, 450]], false, 0, 2]]},
	"u43": {"co": "srdce", "vyrez": [330, 408, 2.0], "predloha": "u43", "karty": ["srdicko", "budik", "klic"], "barvy": ["r", "b", "y"],
		"tahy": [[[[330, 478], [272, 414.2], [294, 374.8], [330, 402.6], [366, 374.8], [388, 414.2]], true, 3, 3], [[[330, 478], [272, 414.2], [294, 374.8], [330, 402.6], [366, 374.8], [388, 414.2]], true, 3, -3]]}}
static func obr(n: String) -> Texture2D: var f := "res://ui/dokresli/%s" % n; return load(f) if ResourceLoader.exists(f) else null
## Čáry k obtažení v souřadnicích výřezu 900 × 675, body po 6 jednotkách.
static func tahy(k: String) -> Array:
	var v: Array = K[k].vyrez; var o := []
	for q in K[k].tahy:
		var b := PackedVector2Array(); if q[0][0] is Array: for i in q[0]: b.append(Vector2(i[0], i[1]))
		else: for i in 12: b.append(Vector2(q[0][0], q[0][1]) + Vector2.from_angle(i * TAU / 12.0) * float(q[0][2]))
		for i in b.size(): b[i] = (b[i] - Vector2(v[0], v[1])) * float(v[2]) + Vector2(450, 337.5)
		o.append(_rovne(_hladce(b, q[1], q[2], q[3])))
	return o
static func _hladce(b: PackedVector2Array, uz: bool, od: int, n: int) -> PackedVector2Array:
	var m := b.size(); var o := PackedVector2Array(); var g := func(i: int) -> Vector2: return b[posmod(i, m)] if uz else b[clampi(i, 0, m - 1)]
	var s := signi(n)
	for j in absi(n):
		var i := od + j * s
		for h in 14: o.append((g.call(i) as Vector2).cubic_interpolate(g.call(i + s), g.call(i - s), g.call(i + 2 * s), h / 14.0))
	o.append(g.call(od + n)); return o
static func _rovne(b: PackedVector2Array) -> PackedVector2Array:
	var c := Curve2D.new(); c.bake_interval = 6.0; for q in b: c.add_point(q)
	return c.get_baked_points()
