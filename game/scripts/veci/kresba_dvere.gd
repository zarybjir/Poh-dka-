class_name KresbaDvere
extends Vec
## Dveře nakreslené na skále. Vybarvené (kteroukoli barvou) se dají otevřít a odvedou všechny hráče do skrýše.
## p: kam [x,z] = kde vyjdou, par = příznak dveří, se kterými tvoří pár (ve skrýši jsou otevřené od začátku), natoc = otočení ve stupních (0 = čelem k +z).
const MER := .44
var v := false
var _g: Node3D
var _sel := false
func setup() -> void:
	reach = .7; rotation.y = deg_to_rad(p.get("natoc", 0.0)); m = Node3D.new(); add_child(m); _g = Mats.model("dvere_barevne"); _g.scale = Vector3(MER, .72, MER); m.add_child(_g); L.sketchify(_g, Color(1, .97, .9)); if not p.has("par"): _obrys()
	if p.has("par"): v = true; _g.visible = false; _prava(p.get("barva", "y"))
## Tahy pastelkou: rám, dvě výplně, panty a klika, aby bylo na bílé kresbě poznat, že to jsou dveře.
var _ob: Node3D
func _obrys() -> void:
	_ob = Node3D.new(); m.add_child(_ob); var b := AABB(); for q: MeshInstance3D in _g.find_children("*", "MeshInstance3D", true, false): var a := (m.global_transform.affine_inverse() * q.global_transform) * q.get_aabb(); b = a if b.size == Vector3.ZERO else b.merge(a)
	var w := b.size.x * .5 - .10; var h := b.size.y - .10; var z := b.end.z + .02; var x0 := b.get_center().x; var mt := Fx.plna(Color("4a3f63"))
	var cara := func(ax: float, ay: float, bx: float, by: float, s := .07) -> void:
		var q := MeshInstance3D.new(); var k := BoxMesh.new(); var v2 := Vector2(bx - ax, by - ay); k.size = Vector3(v2.length() + s, s, .02); q.mesh = k; q.material_override = mt; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _ob.add_child(q); q.position = Vector3(x0 + (ax + bx) * .5, (ay + by) * .5, z); q.rotation.z = v2.angle() + randf_range(-.02, .02)
	for r in [[-w, .04, w, h, .09], [-w * .62, h * .56, w * .62, h * .88, .05], [-w * .62, h * .12, w * .62, h * .44, .05]]:
		cara.call(r[0], r[1], r[0], r[3], r[4]); cara.call(r[2], r[1], r[2], r[3], r[4]); cara.call(r[0], r[3], r[2], r[3], r[4]); cara.call(r[0], r[1], r[2], r[1], r[4])
	for y in [.22, .78]: cara.call(-w - .02, h * y, -w * .72, h * y, .10)
	var k := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .10; s.height = .20; k.mesh = s; k.material_override = mt; _ob.add_child(k); k.position = Vector3(x0 + w * .80, h * .5, z + .03)
func _prava(c: String) -> void:
	if _ob: _ob.queue_free(); _ob = null
	var d := Mats.model("dvere_barevne", true); d.scale = Vector3(MER, .72, MER); m.add_child(d); var b := d.find_child("barva", true, false); Mats.tint(b if b else d, Hra.c(c).lerp(Color.WHITE, .15)); _g.visible = false; _g = d
func paintable() -> bool: return not v
func painted(q: Hrac) -> void:
	if q.color == "": nope(); L.jiskra_say("bez_barvy"); return
	var c := q.color; q.utrat(c); v = true; _prava(c); L.kresli(_g, .7); Zvuk.play("rozliti"); Zvuk.play("spravne"); L.burst(global_position + Vector3.UP, Hra.c(c), 24, "hvezda"); L.malba.splash(global_position, 9.0); flag(); Game.rumble(.2, .4, .2)
func can_use(_q: Hrac) -> bool: return v and not _sel
func use(_q: Hrac) -> void:
	_sel = true; Zvuk.play("brana", 1.4); await L.prenes(Vector3(p.kam[0], 0, p.kam[1])); _sel = false
