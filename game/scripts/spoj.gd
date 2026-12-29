class_name Spoj
extends MultiMeshInstance3D
## Stopa z teček po zemi: vede od věci (deska, zvonky, podstavec…) k bráně nebo mostu, které otevírá. Dítě hned vidí, co k čemu patří.
## Nad zavřenou bránou visí obrázek té věci, po vyřešení zmizí.
const S4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
var _mt: ShaderMaterial
## Cesty všech stop v úrovni: [příznak, cíl, body]. Počítá se už při stavbě, aby na stopě nerostla tráva.
static func cesty(L: Level) -> Array:
	var o := []
	for t in L.things:
		if not (t is Brana or t is Most or t is Plosina) or not t.p.has("kdyz") or t.has_meta("spolu") or t.p.get("bez_stopy", false): continue
		for k in str(t.p.kdyz).replace("|", "&").split("&"):
			for v in L.things:
				if v == t or v.id != k or v.id == "" or v is Brana or v is Plosina or v.position.distance_to(t.position) > 34.0: continue
				var b := _cesta(L, v.position, t.position); if b.size() > 1: o.append([k, t, v, b])
				break
	if Game.diff < 2: for t in L.things:      # a od věci, která se někam nese, tam, kam patří
		var chce: String = t.klic() if t is Slovo and t.p.has("cil") and t.p.cil != t.p.slovo and not t.p.get("srazit", false) else str(t.p.get("chce", "")) if t is Sokl or t is Npc else ""
		if t is Slovo and not t.p.has("kus") and chce != "":
			var a: String = t.p.slovo; var b: String = t.p.cil; var i := 0
			while i < mini(a.length(), b.length()) and a[i] == b[i]: i += 1
			if i < b.length(): chce = "pismeno_" + b[i]
		if t.id == "" or chce in ["", "-"] or t.p.get("bez_stopy", false): continue
		for v in L.things:
			if not v is Nosit or v.p.has("kdyz") or str(v.p.get("klic", v.p.get("model", "jablko"))) != chce or v.position.distance_to(t.position) > 34.0: continue
			var b := _cesta(L, v.position, t.position); if b.size() > 1: o.append([t.id, t, v, b])
			break
	for c in o: for q: Vector3 in c[3]: L._keep.append(Vector2(q.x, q.z))
	return o
static func zaloz(L: Level, c: Array) -> void: for q in c: var s := Spoj.new(); L.add_child(s); s._postav(L, q[0], q[3])
static func _bu(q: Vector3) -> Vector2i: return Vector2i(floori(q.x), floori(q.z))
## Nejkratší cesta po podlaze, přes díru jen když to jinak nejde (tam tečky chybějí).
static func _cesta(L: Level, a: Vector3, b: Vector3) -> PackedVector3Array:
	var s := _bu(a); var g := _bu(b); var d := {s: 0.0}; var z := {}; var f: Array[Vector2i] = [s]; var o := PackedVector3Array(); var n := 0
	while not f.is_empty() and n < 6000:
		n += 1; var i := 0; for j in range(1, f.size()): if d[f[j]] < d[f[i]]: i = j
		var c := f[i]; f.remove_at(i); if c == g: break
		for q: Vector2i in S4:
			var e := c + q; var zem: bool = L.ter.cells.has(e); if not zem and not L.ter.holes.has(e) and e != g: continue
			var w: float = d[c] + (1.0 if zem else 5.0) + (3.0 if zem and L.ter.cells.has(c) and absf(L.ter.cells[e][0] - L.ter.cells[c][0]) > .7 else 0.0)
			if w < d.get(e, 1e9): d[e] = w; z[e] = c; if not e in f: f.append(e)
	if not z.has(g): return o
	var r := PackedVector2Array([Vector2(b.x, b.z)]); var c := g
	while c != s: c = z[c]; r.append(Vector2(c.x + .5, c.y + .5))
	r[-1] = Vector2(a.x, a.z); r.reverse()
	for k in 3: var u := r.duplicate(); for i in range(1, r.size() - 1): u[i] = (r[i - 1] + r[i] * 2.0 + r[i + 1]) * .25; r = u      # bez schodů po čtvercích
	var cel := 0.0; for i in r.size() - 1: cel += r[i].distance_to(r[i + 1])
	var x := .95; var kus := 0; var pred := 0.0      # kousek za věcí a kousek před branou
	while x < cel - .55:
		while kus < r.size() - 2 and pred + r[kus].distance_to(r[kus + 1]) < x: pred += r[kus].distance_to(r[kus + 1]); kus += 1
		var p := r[kus].lerp(r[kus + 1], (x - pred) / maxf(.01, r[kus].distance_to(r[kus + 1]))); if L.is_floor(p.x, p.y): o.append(Vector3(p.x, L.floor_at(p.x, p.y) + .035, p.y))
		x += .55
	return o
func _postav(L: Level, k: String, b: PackedVector3Array) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := PlaneMesh.new(); q.size = Vector2.ONE * .36; mm.mesh = q; mm.instance_count = b.size(); var s := AABB(b[0], Vector3.ZERO)
	for i in b.size():
		var n := Vector3(L.floor_at(b[i].x - .2, b[i].z) - L.floor_at(b[i].x + .2, b[i].z), .4, L.floor_at(b[i].x, b[i].z - .2) - L.floor_at(b[i].x, b[i].z + .2)).normalized() if absf(L.floor_at(b[i].x - .2, b[i].z) - L.floor_at(b[i].x + .2, b[i].z)) < .4 and absf(L.floor_at(b[i].x, b[i].z - .2) - L.floor_at(b[i].x, b[i].z + .2)) < .4 else Vector3.UP
		var x := Vector3.RIGHT.slide(n).normalized(); mm.set_instance_transform(i, Transform3D(Basis(x, n, x.cross(n)), b[i])); mm.set_instance_custom_data(i, Color(float(i) / maxi(1, b.size() - 1), 0, 0, 0)); s = s.expand(b[i])
	multimesh = mm; _mt = ShaderMaterial.new(); _mt.shader = preload("res://shaders/spoj.gdshader"); _mt.set_shader_parameter("delka", b.size() * .55); material_override = _mt; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; layers = Odraz.BEZ; visibility_range_end = 46.0
	custom_aabb = s.grow(.5); if L.get_flag(k): _mt.set_shader_parameter("hotovo", 1.0)
	else: L.priznak.connect(func(f: String): if f == k: create_tween().tween_method(func(v: float): _mt.set_shader_parameter("hotovo", v), 0.0, 1.0, .8))
## Obrázky věcí, které otevřou bránu. Splněná věc odletí, takže je vidět, co ještě chybí.
static func obrazky(L: Level) -> void:
	for t in L.things:
		if not t is Brana or not t.p.has("kdyz") or t.has_meta("spolu") or t.open: continue
		var o := []
		for k in str(t.p.kdyz).replace("|", "&").split("&"):
			var ik: String = t.p.get("obr", ""); if ik == "": for v in L.things: if v.id == k: ik = Ukoly.ikona(v); break
			if ik == "" and Ukoly.data(L.id, k): ik = Ukoly.data(L.id, k)[0].split(" ")[0]
			var tx := Ukoly.obr(ik); if tx: o.append([k, tx])
		for i in o.size():
			var s := Znak.new(); s.k = o[i][0]; if not t.p.get("natrvalo", true): s.L = L
			s.texture = o[i][1]; s.faze = i * .8; t.add_child(s); var w := (i - (o.size() - 1) * .5) * 1.05; var ox: bool = t.p.get("osa", "x") == "x"
			s.position = Vector3(-.3 if ox else w, 3.0, w if ox else .3); s.y = 3.0; L.priznak.connect(s.splneno)
## Obrázek nad bránou.
class Znak extends Sprite3D:
	var k := ""
	var y := 0.0
	var faze := 0.0
	var _pryc := false
	var L: Level               # brána, která se zase zavře: obrázek se vrátí
	func _ready() -> void: pixel_size = 1.05 / 256.0; billboard = BaseMaterial3D.BILLBOARD_ENABLED; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; layers = Odraz.BEZ; visibility_range_end = 46.0
	func _process(dt: float) -> void: faze += dt; position.y = y + sin(faze * 2.4) * .08; if L and _pryc and not visible and not L.get_flag(k): _pryc = false; visible = true; create_tween().tween_property(self, "scale", Vector3.ONE, .3)
	func splneno(f: String) -> void:
		if f != k or _pryc: return
		_pryc = true; var u := create_tween(); u.tween_property(self, "scale", Vector3.ONE * 1.35, .2).set_trans(Tween.TRANS_BACK); u.tween_property(self, "scale", Vector3.ONE * .02, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); u.tween_callback(queue_free if L == null else hide)
