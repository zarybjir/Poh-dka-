class_name Pruvodce
extends Node3D
## Vysvobozená postava jde s dětmi. Drží se jejich stopy, takže nikam nespadne; při jízdě, honičce a souboji se schová nebo fandí.
## Umí tři věci: ukáže na schovanou stránku nebo slabiku, zdrží kaňku a jednou za čas přidá srdíčko.
const HAZI := {"zajic": "mrkev", "sova": "knizka", "zaba": "rybicka", "mysak": "syr", "permonik": "krystal_maly", "snehulak": "koule_snih", "jezek": "jablko", "princezna": "srdicko", "medved": "polstare"}
## Kdo jde s dětmi na začátku úrovně: [postava, střípek nebo úroveň, po které je volná, čepice].
const ODKUD := {"u12": ["zajic", "u11"], "u13": ["sova", "u12"], "u22": ["zaba", "u21"], "u23": ["mysak", "u22"], "u32": ["permonik", "u31"], "u33": ["permonik", "u31"], "u42": ["snehulak", "u41"], "u43": ["jezek", "u42"], "u51": ["princezna", "u43"], "u52": ["sova", "u51"]}
const MER := {"princezna": .9, "snehulak": .85, "medved": .55}
var L: Level
var druh := ""
var rig: Rig
var mer := 1.0
var _b: Array[Vector3] = []   # stopa hráče po pevné zemi
var _s := 0.0                 # kolikátý úsek stopy právě jde (celé číslo = bod)
var _pryc := false
var _klid := 0.0
var _hod := 6.0
var _srd := 0.0
var _uk := {}
var _ted := 0.0               # právě něco předvádí
var _uhyb := false            # uhýbá dítěti z cesty, dojde až na konec stopy
var _hled := 0.0              # za jak dlouho zase zkusí kratší cestu
static func volni() -> Array:
	var o := []; for q in [["u11", "zajic"], ["u12", "sova"], ["u13", "jezibaba"], ["u21", "zaba"], ["u22", "mysak"], ["u23", "brcal"], ["u31", "permonik"], ["u41", "snehulak"], ["u42", "jezek"], ["u43", "princezna"]]: if Game.save.stripky.has(q[0]): o.append(q[1])
	return o
## Postava se přidá k dětem. Kdo šel s nimi doteď, zamává a zůstane stát.
static func prijmi(L_: Level, kdo: String, kde: Vector3, cep := "", m := 0.0) -> Pruvodce:
	var st: Pruvodce = L_.pruvodce; if is_instance_valid(st): if st.druh == kdo: return st
	if is_instance_valid(st): st._rozluc()
	var q := Pruvodce.new(); q.L = L_; q.druh = kdo; q.mer = m if m > 0.0 else MER.get(kdo, 1.0); L_.pruvodce = q; L_.add_child(q); q.global_position = kde; q.rig = Rig.new(kdo); q.add_child(q.rig); q.rig.scale = Vector3.ONE * q.mer; if cep != "": q.rig.hat(cep)
	q.rig.rotation.y = -.785; q._b = [kde] as Array[Vector3]; return q
static func zacatek(L_: Level) -> void:
	var o: Array = ODKUD.get(L_.id, []); if o.is_empty() or not (Game.save.stripky.has(o[1]) or Game.args.has("pruvodce")): return
	var s := L_.start_p + Vector3(-1.3, 0, 0); prijmi(L_, o[0], Vector3(s.x, L_.floor_at(s.x, s.z), s.z)).rig.play("mavnuti", .6)
## Zamává a zůstane stát, dokud je v záběru. Nikdo nemizí dětem před očima. Úroveň může říct, kam odběhne (odchod).
func _rozluc() -> void:
	L.pruvodce = null; set_physics_process(false); rig.speed = 0.0; rig.pose = "jasa"
	if L.has_method("odchod") and L.call("odchod", druh, rig.global_position): queue_free(); return
	await get_tree().create_timer(2.0, false).timeout; rig.pose = "stoj"
	while is_inside_tree() and L.v_zaberu(rig.global_position): await get_tree().create_timer(.4, false).timeout
	queue_free()
func _zeme(p: Vector3) -> bool: return L.is_floor(p.x, p.z) and absf(L.floor_at(p.x, p.z) - p.y) < .12
func _schovej() -> void: if not _pryc: _pryc = true; _klid = 0.0; L.burst(global_position + Vector3.UP * .5, Color(1, .95, .8), 10, "prach"); var t := rig.create_tween(); t.tween_property(rig, "scale", Vector3.ONE * .02, .18); t.tween_callback(func(): visible = false)
func _vrat(p: Vector3) -> void:
	_pryc = false; _uhyb = false; _b = [p] as Array[Vector3]; _s = 0.0; global_position = p; reset_physics_interpolation(); visible = true; L.burst(p + Vector3.UP * .5, Color(1, .95, .8), 10, "prach"); rig.create_tween().tween_property(rig, "scale", Vector3.ONE * mer, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _boj() -> Boss:
	for e in L.enemies: if is_instance_valid(e) and e is Boss and e.active and not e.dead: return e
	return null
## Dá se z a do b dojít rovně po zemi? Hlídá díry, schody i věci v cestě.
func _volno(a: Vector3, b: Vector3) -> bool:
	var v := b - a; v.y = 0.0; var d := v.length(); if absf(a.y - b.y) > .15 or d < .05: return d < .05
	var bok := v.cross(Vector3.UP) / d * .24; var n := ceili(d / .35)
	for i in n + 1: var q := a + v * (float(i) / n); if not (_zeme(Vector3(q.x, a.y, q.z) + bok) and _zeme(Vector3(q.x, a.y, q.z) - bok)): return false
	var st := get_world_3d().direct_space_state
	for o: Vector3 in [bok, -bok]:
		for h in [.3, .8]: if not st.intersect_ray(PhysicsRayQueryParameters3D.create(a + o + Vector3.UP * h, b + o + Vector3.UP * h, 1 | 8 | 16)).is_empty(): return false
	return true
## Body rovné cesty po půl metru, bez prvního.
func _rovne(a: Vector3, b: Vector3) -> Array[Vector3]:
	var o: Array[Vector3] = []; var n := maxi(1, ceili(a.distance_to(b) / .5)); for i in n: o.append(a.lerp(b, float(i + 1) / n))
	return o
func _stopa(p: Vector3) -> void:
	var z := _b[-1]; if p.distance_to(z) > .6 and _volno(z, p): _b.append_array(_rovne(z, p))
	else: _b.append(p)
## Zacházky vynechá: vezme nejvzdálenější bod stopy, kam se dá dojít rovně.
func _zkrat() -> void:
	var i := ceili(_s); if _b.size() - i < 4: return
	var g := global_position; var j := _b.size() - 1; var kr := maxi(1, (j - i) / 6)
	while j > i + 2:
		if _volno(g, _b[j]): var c: Array[Vector3] = [g]; c.append_array(_rovne(g, _b[j])); c.append_array(_b.slice(j + 1)); _b = c; _s = 0.0; return
		j -= kr
func _otoc(v: Vector3, dt: float) -> void: if Vector2(v.x, v.z).length() > .02: rig.rotation.y = rotate_toward(rig.rotation.y, atan2(v.x, v.z), dt * 9.0)
# Hýbe se ve fyzikálním kroku jako hráč. Mimo něj by se při dopočítávání polohy mezi kroky cukal.
func _physics_process(dt: float) -> void:
	if not L.ready_ or L.player == null: return
	var h := L.player; var p := h.global_position; var bo := _boj(); _hod -= dt; _srd -= dt; _ted -= dt; _hled -= dt
	var jede: bool = L.things.any(func(q): return is_instance_valid(q) and (q is Vlak or q is Hon or q is Stoupa or q is Cukr) and q.get("bezi") == true)
	if h.dead or jede or bo and not _pryc and global_position.distance_to(bo.global_position) < 6.0: _schovej(); return
	var z := h.is_on_floor() and _zeme(p)
	if _pryc:
		_klid = _klid + dt if z and not bo and not L.talking else 0.0
		if _klid > .8: var g := p - h.dir * 1.1; _klid = 0.0; _vrat(g if _zeme(Vector3(g.x, p.y, g.z)) else p)
		return
	if z and not _uhyb and p.distance_to(_b[-1]) > .35: _stopa(p)
	if _b.size() > 90: var u := mini(30, int(_s)); if u > 0: _b = _b.slice(u); _s -= u
	var konec := _s >= _b.size() - 1.001; var sk := not konec and _b[int(_s)].distance_to(_b[int(_s) + 1]) > 1.0      # další úsek stopy je skok
	var leti := sk and _s > floorf(_s) + .001
	if z and not leti and (global_position.distance_to(p) > 18.0 or sk and _b[int(_s)].distance_to(_b[int(_s) + 1]) > 13.0): _schovej(); return
	if _uhyb and konec: _uhyb = false
	if not leti and not _uhyb and _hled <= 0.0 and not konec: _hled = .2; _zkrat(); konec = false; sk = _b[int(_s)].distance_to(_b[int(_s) + 1]) > 1.0
	# jde po stopě, dokud je dál než 1,5 m; rozejde se, až když je o kus dál, aby nepřešlapoval
	var dal := Vector2(global_position.x - p.x, global_position.z - p.z).length()
	if leti or not konec and _ted <= 0.0 and not L.talking and (_uhyb or dal > (1.5 if rig.speed > .1 else 2.2)):      # rozdělaný skok vždy doletí
		var i := int(_s); var a := _b[i]; var b := _b[i + 1]; var d := a.distance_to(b); _s = minf(_s + dt * clampf(dal * 2.3, 3.0, 8.5) / maxf(d, .05), i + 1.0); var f := _s - i; global_position = a.lerp(b, f) + Vector3.UP * sin(f * PI) * (.35 + d * .22 if d > 1.0 else 0.0)
		_otoc(b - a, dt); rig.pose = "skok" if d > 1.0 else "beh"; rig.speed = clampf(dal * .5, .5, 1.0); _klid = 0.0; return
	rig.speed = 0.0; _klid += dt
	if _ted <= 0.0: rig.pose = "jasa" if bo and fmod(L.time, 6.0) < 2.0 else "stoj"; if dal > .5: _otoc(p - global_position, dt * .6)
	if _ted <= 0.0 and _klid > 5.0: _klid = 0.0; rig.play("mavnuti", .6)
	if L.talking or _ted > 0.0: return
	if dal < .8 and absf(global_position.y - p.y) < 1.2 and _uhni(p): return
	_pomoz(h, p)
## Nikdy nestojí v hráči: když je moc blízko, poodejde tam, kde je volno.
func _uhni(p: Vector3) -> bool:
	var g := global_position; var v := Vector3(g.x - p.x, 0, g.z - p.z); var o := v.normalized() if v.length() > .12 else Kamera.right()
	for w in [0.0, .7, -.7, 1.4, -1.4, 2.2, -2.2, PI]:
		var k: Vector3 = p + o.rotated(Vector3.UP, w) * 1.35; k.y = g.y
		if _volno(g, k): var c: Array[Vector3] = [g]; c.append_array(_rovne(g, k)); _b = c; _s = 0.0; _uhyb = true; return true
	return false
func _pomoz(h: Hrac, p: Vector3) -> void:
	# srdíčko, když je zle
	for q in L.hraci: if q.hearts == 1 and q.max_hearts > 1 and _srd <= 0.0 and not q.dead and q.um >= 0: _srd = 70.0; _ted = 1.0; _let("srdicko", func() -> Vector3: return q.global_position + Vector3.UP * .6, func(): if q.heal(): Zvuk.play("srdicko"); L.burst(q.global_position + Vector3.UP, Color(1, .45, .5), 14, "hvezda")); return
	# kaňka dostane tím, co má postava po ruce, a chvíli se motá
	if _hod <= 0.0:
		var e := L.nearest_enemy(global_position, 5.0); if e is Nepritel and not e is Boss and e.visible and not e._louze: _hod = 9.0 if Game.diff == 0 else 16.0; _ted = .7; var w: WeakRef = weakref(e); _let(HAZI.get(druh, "jablko"), func() -> Vector3: var c: Node3D = w.get_ref(); return c.global_position + Vector3.UP * .4 if c else global_position, func(): var c: Nepritel = w.get_ref(); if c and not c.dead: c.stun = maxf(c.stun, 3.0); Zvuk.play("naraz", 1.3, -6); L.burst(c.global_position + Vector3.UP * .6, Color(1, .9, .5), 10, "hvezda")); return
	# schovaná věc poblíž
	for t in L.things:
		if not is_instance_valid(t) or _uk.has(t) or not (t is Stranka or t is Pismeno) or not t.visible or t is Pismeno and not t.enabled or t.global_position.distance_to(p) > 9.0 or absf(t.global_position.y - p.y) > 4.0: continue
		_uk[t] = true; if t.global_position.distance_to(p) < 3.0: continue
		_ted = 2.6; rig.pose = "jasa"; rig.rotation.y = atan2(t.global_position.x - global_position.x, t.global_position.z - global_position.z); L.bubble_icon(self, "!", 1.7 * mer + .3); var bu: WeakRef = weakref(get_child(-1)); L.burst(t.global_position + Vector3.UP * .6, Color(1, .9, .5), 12, "hvezda"); Zvuk.play("kapka", 1.7, -6); get_tree().create_timer(2.6, false).timeout.connect(func(): if bu.get_ref(): bu.get_ref().queue_free()); return
func _let(co: String, kam: Callable, pak: Callable) -> void:
	rig.play("hod", .4); var q := Mats.model(co, true); L.add_child(q); var a := global_position + Vector3.UP * 1.0; q.global_position = a; Zvuk.play("hod", 1.2, -4); var g: Vector3 = kam.call(); rig.rotation.y = atan2(g.x - a.x, g.z - a.z)
	var t := q.create_tween(); t.tween_method(func(k: float): q.global_position = a.lerp(kam.call(), k) + Vector3.UP * sin(k * PI) * 1.2; q.rotation = Vector3(k * 6.0, 0, 0), 0.0, 1.0, .5); t.tween_callback(func(): pak.call(); q.queue_free())
