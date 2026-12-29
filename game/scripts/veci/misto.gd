class_name Misto
extends Vec
## Místo, kde pomůže postava, která jde s dětmi. kdo = postava, id = příznak po splnění, cil = věc nebo místo, kam postava doběhne, dar = co přinese (model), po = funkce, sam = přiběhne, i když jde s dětmi někdo jiný.
## zajic hrabe, sova přinese věc z výšky, zaba převeze přes vodu, mysak proleze škvírou, permonik rozbije skálu. Bublina ukazuje obličej toho, kdo to umí.
const VZHLED := {"zajic": "hlina", "mysak": "mysi_dira", "permonik": "skala_prasklina"}
var _b: Node3D
var _busy := false
var done := false
func setup() -> void:
	reach = .8; if VZHLED.has(p.kdo): m = model(VZHLED[p.kdo]); m.rotation.y = -.785
	if p.kdo in ["mysak", "permonik"]: solid(Vector3(1.5, 1.4, 1.5), Vector3(0, .7, 0))
	_b = Node3D.new(); add_child(_b); var z := Sprite3D.new(); z.texture = _papir(); z.pixel_size = .0088; z.billboard = BaseMaterial3D.BILLBOARD_ENABLED; z.shaded = false; z.render_priority = 1; _b.add_child(z); _b.position.y = float(p.get("vys", 1.9 if m else 1.5)); var k := _obr("res://ui/ikony/%s.png" % p.kdo, .0042); k.render_priority = 2; _b.add_child(k)
	if L.get_flag(id) or p.has("hotovo") and on("hotovo"): _hotovo(true)
static var _pt: Texture2D
## Papírové kolečko pod obličejem postavy.
static func _papir() -> Texture2D:
	if _pt: return _pt
	var im := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	for y in 128: for x in 128: var d := Vector2(x - 63.5, y - 63.5).length(); im.set_pixel(x, y, Color(.25, .2, .3, clampf(62.5 - d, 0, 1)).lerp(Color(1, .97, .88), clampf(56.0 - d, 0, 1)))
	im.generate_mipmaps(); _pt = ImageTexture.create_from_image(im); return _pt
func _obr(f: String, s: float) -> Sprite3D: var q := Sprite3D.new(); q.texture = load(f); q.pixel_size = s * 200.0 / maxf(1.0, q.texture.get_width()); q.billboard = BaseMaterial3D.BILLBOARD_ENABLED; q.shaded = false; q.modulate = Color(1, 1, 1); return q
func volny() -> bool: return p.kdo in L.volni()
func jde_s_nami() -> bool: return is_instance_valid(L.pruvodce) and L.pruvodce.druh == p.kdo
func can_use(q: Hrac) -> bool: return not done and not _busy and q.held == null and on()
func tick(_dt: float) -> void:
	if not done and p.has("hotovo") and on("hotovo"): done = true; _b.visible = false; return
	if m and p.kdo == "zajic" and p.has("kdyz") and not done: m.visible = on()
	_b.visible = not done and not _busy and on() and near(9.0, 6.0); if not _b.visible: return
	var s := jde_s_nami(); if s and L.ticho() and near(4.0): L.jiskra_say("misto_posli", true)
	_b.scale = Vector3.ONE * (1.0 + (.12 * sin(t * 5.0) if s else 0.0)); (_b.get_child(1) as Sprite3D).modulate = Color.WHITE if s or volny() else Color(.2, .18, .28, .75)
func use(_q: Hrac) -> void:
	if not volny(): nope(); L.jiskra_say("misto_nikdo"); return
	if not jde_s_nami():
		if Game.diff > 0 and not p.get("sam", false): nope(); L.jiskra_say("misto_kdo"); return
		var h := pl().global_position; Pruvodce.prijmi(L, p.kdo, Vector3(h.x, L.floor_at(h.x, h.z), h.z)); L.burst(h + Vector3.UP, Color(1, .95, .8), 16, "hvezda")      # v Pohádce a u první lekce (sam) přiběhne postava sama
	_busy = true; await L.pruvodce.pracuj(self); _busy = false; if not done: _hotovo(false)
func _hotovo(hned: bool) -> void:
	done = true; _b.visible = false; if m: m.visible = false
	for q in get_children(): if q is AnimatableBody3D: q.queue_free()
	if hned: L.set_flag(id, true); return
	flag(); L.solved(self, 8.0, false); Zvuk.play("vyreseno"); if p.has("po"): p.po.call()
