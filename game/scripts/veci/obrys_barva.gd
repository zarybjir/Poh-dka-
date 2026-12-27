class_name KVybarveni
extends Vec
## Sada obrysů, z nichž každý chce jinou barvu ze seznamu: která patří kam, je na hráči, žádná se nesmí opakovat.
## model, sada = začátek příznaku "<sada>_<barva>", barvy = ["r", "y", "g"].
var bar := ""
var _od := -9.0
var _k: Node3D
func setup() -> void: m = Node3D.new(); add_child(m); reach = .4; _vzhled()
func _vzhled() -> void:
	if _k: _k.queue_free()
	_k = Mats.model(p.model); m.add_child(_k); _k.scale = Vector3.ONE * float(p.get("meritko", 1.7))
	if bar == "": L.sketchify(_k, Color(1, .97, .88))
	else: Mats.apply(_k); var b := _k.find_child("barva", true, false); Mats.tint(b if b else _k, Hra.c(bar).lerp(Color.WHITE, .12))
func paintable() -> bool: return visible and not L.cond("&".join(p.barvy.map(func(c): return "%s_%s" % [p.sada, c])))
func painted(q: Hrac) -> void:
	if q.boj or L.time - _od < .5: return
	if q.color == "" and bar == "": nope(); L.jiskra_say("bez_barvy"); return
	var c := q.color; var st := bar
	if c != "" and c != st and (not c in p.barvy or L.get_flag("%s_%s" % [p.sada, c])): nope(); L.wrong(self); return
	_od = L.time
	if st != "": q.pridej(st); L.set_flag("%s_%s" % [p.sada, st], false); Zvuk.play("vysati", 1.3, -4)
	bar = "" if c == st else c
	if bar != "": q.utrat(c); L.set_flag("%s_%s" % [p.sada, c], true); Zvuk.play("rozliti", 1.3, -4); L.burst(global_position + Vector3.UP * .5, Hra.c(c), 18)
	_vzhled(); pop(1.2)
