class_name Slovo
extends Vec
## Slovo z velkých písmen nad věcí. Hráč přinese písmeno a věc se promění.
## slovo, cil: délka určí, jestli se písmeno mění (KOST→MOST), vkládá (VLK→VLAK), nebo sráží štětcem (DRAK→RAK, srazit = true).
## kus = písmena, která se vloží najednou (RYBA → VELRYBA, kus = "VEL"). cil stejný jako slovo = hravé slovo: nic neřeší, jen se s ním dá hrát.
## model_z, model_do = modely; vec = [dx,dy,dz], rot, mer; pis = [dx,dy,dz] střed nápisu; kol_z, kol_do = [[šířka,výška,hloubka,dx,dy,dz],...]; po = funkce po proměně.
var done := false
var idx := 0
var vloz := false
var _l: Array[Node3D] = []
var _a: Node3D
var _b: Node3D
var _ka := []
var _kb := []
var _n: Node3D
var _tx := ""
const S := 1.55
static func krok(n: int) -> float: return .98 if n < 7 else .86
func setup() -> void:
	reach = p.get("dosah", 1.8); var a: String = p.slovo; var b: String = p.cil; _tx = a; vloz = b.length() > a.length()
	while idx < mini(a.length(), b.length()) and a[idx] == b[idx]: idx += 1
	var o := _v("vec"); if p.has("model_z"): _a = _mod(p.model_z, _v("vec_z", o), _me("mer_z"))
	if p.has("model_do"): _b = _mod(p.model_do, o, _me("mer")); _b.visible = false
	for k in p.get("kol_z", []): _ka.append(solid(Vector3(k[0], k[1], k[2]), Vector3(k[3], k[4], k[5]), k[6] if k.size() > 6 else 8))
	for k in p.get("kol_do", []):
		var s := solid(Vector3(k[0], k[1], k[2]), Vector3.ZERO, 1); s.position = Vector3(k[3], k[4], k[5]); if k.size() > 6: s.rotation.z = k[6]
		_kb.append(s)
	for s in _kb: s.collision_layer = 0
	_n = Node3D.new(); add_child(_n); _n.position = _v("pis", Vector3(0, 2.4, 0)); _n.rotation.y = -.785
	if p.has("kus"): idx = 0
	for c in a: _l.append(_pis(c, Color(1, .97, .88)))
	_rozloz(true); if p.has("kdyz"): _ukaz(false)
func _v(k: String, d := Vector3.ZERO) -> Vector3: var e = p.get(k); return Vector3(e[0], e[1], e[2]) if e else d
func _me(k: String) -> Vector3: var e = p.get(k, p.get("mer", 1.0)); return e if e is Vector3 else Vector3.ONE * float(e)
## Kolize klenutého kamenného mostu (mostek_kamenny) v měřítku me na místě o.
static func oblouk(me: Vector3, o: Vector3) -> Array:
	var P := [[-2.35, 0.0], [-1.5, .57], [-.5, .93], [.5, .93], [1.5, .57], [2.35, 0.0]]; var r := []
	for i in 5: var a := Vector2(P[i][0] * me.x, P[i][1] * me.y); var b := Vector2(P[i + 1][0] * me.x, P[i + 1][1] * me.y); var w := (b - a).angle(); var c := (a + b) * .5 + Vector2(0, -.15).rotated(w); r.append([a.distance_to(b) + .04, .3, 2.1 * me.z, o.x + c.x, o.y + c.y, o.z, w])
	return r
func _mod(n: String, o: Vector3, me: Vector3) -> Node3D: var q := Mats.model(n); add_child(q); q.position = o; q.rotation.y = deg_to_rad(p.get("rot", 0.0)); q.scale = me; return q
const CARKA := {"Á": "AA", "Ó": "OO", "Ý": "YY"}      # písmena s čárkou mají model bez diakritiky v názvu
func _pis(c: String, b: Color) -> Node3D: var q := Mats.model("pismeno_" + CARKA.get(c, c), true); q.scale = Vector3.ONE * S; Mats.tint(q, b); _n.add_child(q); return q
func _rozloz(hned: bool) -> void:
	var n := _l.size(); var mez := vloz and not done; var w := krok(n)
	for i in n:
		var x := (i - (n - 1) * .5) * w + (0.0 if not p.has("kus") else (-.55 if i == 0 else .55) if done else 0.0) + ((.38 if i >= idx else -.38) if mez else 0.0); if hned: _l[i].position.x = x
		else: create_tween().tween_property(_l[i], "position:x", x, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _ukaz(o: bool) -> void: _n.visible = o; enabled = o
## Tajné slovo jde složit i z proměněného slova, i když se liší víc písmeny (KOST, MOST → HOST, MED → LEV). Jinak by se po vyřešení nedala získat vytržená stránka.
func _jeste(c: String) -> bool:
	if not p.get("tajne", {}).has(c) or not _n.visible or str(p.tajne[c][0]).length() != str(p.cil).length(): return false
	return _kam(p.cil, p.tajne[c][0], c) >= 0
## Kam ve slově w patří přinesené písmeno c, když se mění stejně dlouhé slovo a. -1 = nikam.
static func _kam(a: String, w: String, c: String) -> int:
	var ha := Taj.holy(a); var hw := Taj.holy(w); var hc := Taj.holy(c)
	for i in hw.length(): if hw[i] == hc and ha[i] != hw[i]: return i
	return -1
func accepts(h: Vec) -> bool: return (not done or h is Nosit and _jeste(h.key.right(1))) and not get_meta("taj", false) and not p.get("srazit", false) and h is Nosit and h.key.begins_with("pismeno_")
func place(h: Vec) -> void:
	if h.key == klic() and not done: h.used = true; h.enabled = false; _premen(h)
	elif p.get("tajne", {}).has(h.key.right(1)) and not get_meta("taj", false): _tajne(h, h.key.right(1))
	else:
		Zvuk.play("spatna_barva"); h.global_position = global_position + _n.position; var d := pl().global_position - global_position; d.y = 0; h.dropped(d.normalized() * .1, false); L.wrong(self)
		for q in _l: var tw := create_tween(); tw.tween_property(q, "rotation:z", .25, .07); tw.tween_property(q, "rotation:z", -.25, .1); tw.tween_property(q, "rotation:z", 0.0, .1)
func paintable() -> bool: return p.get("srazit", false) and not done and enabled
func painted(_q: Hrac) -> void: _premen(null)
## Klíč písmene, které slovo promění. Hravé slovo žádné nemá.
func klic() -> String: return "pismeno_" + str(p.kus) if p.has("kus") else "pismeno_" + str(p.cil)[idx] if idx < str(p.cil).length() else "-"
func _premen(h: Vec) -> void:
	done = true; L.scena(global_position + _v("vec") * Vector3(.6, 0, .6) + Vector3.UP * .4); var q: Node3D = null
	if h: # písmeno vyletí na své místo
		q = _pis(p.get("kus", str(p.cil)[idx]), Color("ff7a4d")); q.global_position = h.global_position; h.visible = false; var x := (idx - (_l.size() - 1) * .5) * krok(_l.size()) if not vloz else (idx - .5 - (_l.size() - 1) * .5) * krok(_l.size())
		var s := q.position; var g := Vector3(x, 0, .9); var tw := create_tween(); tw.tween_method(func(k: float): q.position = s.lerp(g, k) + Vector3.UP * sin(k * PI) * 1.3; q.rotation.y = k * TAU, 0.0, 1.0, L.dl(.65)).set_trans(Tween.TRANS_SINE); Zvuk.play("hod", 1.2); await tw.finished; await L.cekej(.12)
	if not vloz: # staré písmeno odpadne
		var o := _l[idx]; _l.remove_at(idx); var v := Vector3(randf_range(-.6, .6), 0, 2.2); var s := o.position; var tw := create_tween(); tw.tween_method(func(k: float): o.position = s + v * k + Vector3.UP * (3.2 * k - 6.5 * k * k); o.rotation = Vector3(k * 5.0, 0, k * 3.0), 0.0, 1.0, L.dl(.7)); tw.tween_callback(o.queue_free); Zvuk.play("nitka", .7)
		if p.get("srazit", false): await L.cekej(.45)
	if q: _l.insert(idx, q); create_tween().tween_property(q, "position", Vector3(q.position.x, 0, 0), .14).set_ease(Tween.EASE_IN)
	_rozloz(false); await L.cekej(.3); L.cam.shake = .5; Zvuk.play("razitko"); _tx = p.cil
	var i := 0
	for l in _l: var tw := create_tween(); tw.tween_interval(L.dl(.05 * i)); tw.tween_property(l, "position:y", .45, .12); tw.tween_property(l, "position:y", 0.0, .22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); i += 1
	await L.cekej(.45); await _promen(); flag(); L.malba.splash(global_position, 12.0)
	if p.has("po"): await p.po.call()
	await L.cekej(.7); L.konec_sceny(); if p.get("zmizi", false) and p.has("tajne"): L.set_flag("taj", true)      # slovo zmizí a tajné už nejde složit, stránka se ukáže rovnou
	if p.get("zmizi", false): var tw := create_tween(); tw.tween_property(_n, "scale", Vector3.ONE * .02, .4); tw.tween_callback(func(): _n.visible = false)
## Tajné slovo: tajne = {"H": ["HOST", funkce]}. Slovo se na chvíli změní, něco se stane a zase se vrátí.
func _tajne(h: Vec, c: String) -> void:
	set_meta("taj", true); h.used = true; h.enabled = false; h.visible = false; var e: Array = p.tajne[c]; var w: String = e[0]; Taj.zapis(p.slovo, w); var a: String = p.cil if done else p.slovo; var i := 0; var ha := Taj.holy(a); var hw := Taj.holy(w); while i < a.length() and ha[i] == hw[i]: i += 1
	if w.length() == a.length(): i = maxi(0, _kam(a, w, c))
	L.scena(global_position + Vector3.UP); var vl := w.length() > a.length(); var pr := []; var stare: Node3D = null if vl else _l[i];
	for j in w.length():      # ostatní písmena se srovnají a kde se změní čárka, vymění se i ta
		if j == i: continue
		var o: Node3D = _l[j if not vl or j < i else j - 1]; var x := (j - (w.length() - 1) * .5) * krok(w.length()); create_tween().tween_property(o, "position:x", x, L.dl(.3)); if a[j if not vl or j < i else j - 1] != w[j]: o.visible = false; var n := _pis(w[j], Color(1, .97, .88)); n.position = Vector3(x, 0, 0); pr.append([o, n])
	var q := _pis(c, Color("ff6fb5")); q.position = Vector3((i - (w.length() - 1) * .5) * krok(w.length()), 2.4, 0); if stare: stare.visible = false
	create_tween().tween_property(q, "position:y", 0.0, L.dl(.35)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); await L.cekej(.45); Zvuk.play("razitko", 1.2); Zvuk.play("promena", 1.3); await L.cekej(.3); L.konec_sceny(); await e[1].call()
	if is_instance_valid(q): var tw := q.create_tween(); tw.tween_property(q, "scale", Vector3.ONE * .02, .3); tw.tween_callback(q.queue_free)
	if stare: stare.visible = true
	for q2 in pr: q2[0].visible = true; q2[1].queue_free()
	_rozloz(false); L.set_flag("_" + id, true)
	h.used = false; h.enabled = true; h.visible = true; h.go_home(); set_meta("taj", false)
func _promen() -> void:
	var c := global_position + _v("vec") + Vector3.UP * .6; for k in 3: L.burst(c + Vector3((k - 1) * 1.1, 0, 0), [Color("4a3b86"), Color(1, .95, .8), Color(1, .75, .3)][k], 14, "hvezda" if k == 1 else "kapka")
	Zvuk.play("promena"); var ma := _me("mer_z"); var me := _me("mer")
	if _a: var a := _a; await L.kresli(a, .75, 1.0, 0.0).finished; a.visible = false      # stará věc se odkreslí
	for s in _ka: s.collision_layer = 0
	for s in _kb: s.collision_layer = 1
	if _b: L.kresli(_b, 1.3); _b.scale = Vector3(1.0, .9, 1.0) * me; _b.create_tween().tween_property(_b, "scale", me, L.dl(1.2)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
func tick(_dt: float) -> void:
	if p.has("kdyz") and not done and enabled != on(): _ukaz(on())
	if done or not _n.visible: return
	for i in _l.size(): _l[i].position.y = sin(t * 2.0 + i * .7) * .05
	if Game.diff < 2 and not vloz and idx < _l.size(): _l[idx].rotation.z = sin(t * 9.0) * .22 * maxf(0, sin(t * 1.3)); _l[idx].position.y += maxf(0, sin(t * 1.3)) * .16
