class_name KresbaDvere
extends Vec
## Dveře nakreslené na skále. Vybarvené (kteroukoli barvou) se dají otevřít a odvedou všechny hráče do skrýše.
## p: kam [x,z] = kde vyjdou, par = příznak dveří, se kterými tvoří pár (ve skrýši jsou otevřené od začátku), natoc = otočení ve stupních (0 = čelem k +z).
const MER := .44
var v := false
var _g: Node3D
var _sel := false
func setup() -> void:
	reach = .7; rotation.y = deg_to_rad(p.get("natoc", 0.0)); m = Node3D.new(); add_child(m); _g = Mats.model("dvere_barevne"); _g.scale = Vector3(MER, .72, MER); m.add_child(_g); L.sketchify(_g, Color(1, .97, .9))
	if p.has("par"): v = true; _g.visible = false; _prava(p.get("barva", "y"))
func _prava(c: String) -> void:
	var d := Mats.model("dvere_barevne", true); d.scale = Vector3(MER, .72, MER); m.add_child(d); var b := d.find_child("barva", true, false); Mats.tint(b if b else d, Hra.c(c).lerp(Color.WHITE, .15)); _g.visible = false; _g = d
func paintable() -> bool: return not v
func painted(q: Hrac) -> void:
	if q.color == "": nope(); L.jiskra_say("bez_barvy"); return
	var c := q.color; q.utrat(c); v = true; _prava(c); L.kresli(_g, .7); Zvuk.play("rozliti"); Zvuk.play("spravne"); L.burst(global_position + Vector3.UP, Hra.c(c), 24, "hvezda"); L.malba.splash(global_position, 9.0); flag(); Game.rumble(.2, .4, .2)
func can_use(_q: Hrac) -> bool: return v and not _sel
func use(_q: Hrac) -> void:
	_sel = true; Zvuk.play("brana", 1.4); await L.prenes(Vector3(p.kam[0], 0, p.kam[1])); _sel = false
