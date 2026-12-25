class_name Dokresli
extends Vec
## Inkoust dokreslí výhled: když hráč poprvé přijde na místo, linky a hned za nimi barvy se rozběhnou do dálky. body = [[metrů vpravo, metrů dozadu, poloměr], ...]
const VYHLED := [[0, 8, 9.0], [-7, 17, 12.0], [7, 18, 12.0], [0, 29, 14.0], [-15, 29, 13.0], [15, 30, 13.0]]
var _je := false
func tick(_dt: float) -> void:
	if _je or L.time < .4 or not near(p.get("dosah", 6.0), 5.0): return
	_je = true; Zvuk.play("skrt", .8, -8)
	for b in p.get("body", VYHLED): _vlna(global_position + Kamera.right() * b[0] + Kamera.up_dir() * b[1], b[2], b[1] * .055)
	await L.cekej(.5); Zvuk.play("rozliti", .8, -8)
func _vlna(q: Vector3, r: float, c: float) -> void:
	var w := create_tween(); w.tween_interval(L.dl(.05 + c)); w.tween_callback(func(): L.malba.linka(q, r + 1.5, 24.0)); w.tween_interval(L.dl(.55)); w.tween_callback(func(): L.malba.splash(q, r, 14.0))
