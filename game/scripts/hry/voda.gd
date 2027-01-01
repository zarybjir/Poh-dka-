class_name SamaVoda
extends Hricka
## „Samá voda, přihořívá, hoří!“ Tečka se schovala. Kruh pod nohama modrá, když je daleko, a rudne, když je blízko.
## mista [[x,z],...] = kam se může schovat, kol = kolikrát. Po nálezu vyskočí, zasměje se a schová se znovu, naposledy uteče.
const STUPNE := [[1.35, "voda_3", "ff5a36"], [3.4, "voda_2", "ffb02e"], [99.0, "voda_1", "4aa8ff"]]
var _kde := Vector3.ZERO
var _kolo := 0
var _st := -1
var _cas := 0.0
var _pip := 0.0
var _kr := {}             # hráč -> kruh pod nohama
var _tec: Rig
var _leti := false
var _posl := -1
func setup() -> void: enabled = false; _tec = Rig.new("kanka"); add_child(_tec); _tec.top_level = true; _tec.scale = Vector3.ONE * .55; _tec.visible = false; _schovej()
func _schovej() -> void:
	var g := range(p.mista.size()); g.erase(_posl); g = g.filter(func(i): return not L.u(Vector3(p.mista[i][0], L.floor_at(p.mista[i][0], p.mista[i][1]), p.mista[i][1]), 3.0)) if _kolo > 0 else g
	if g.is_empty(): g = range(p.mista.size())
	_posl = g[randi() % g.size()]; var q: Array = p.mista[_posl]; _kde = Vector3(q[0], L.floor_at(q[0], q[1]), q[1]); global_position = _kde
func can_use(q: Hrac) -> bool: return not hotovo and not _leti and _rek and q.held == null and _vzd(q) < 1.35
func _vzd(h: Hrac) -> float: return Vector2(h.global_position.x - _kde.x, h.global_position.z - _kde.z).length()
func use(_q: Hrac) -> void: _nasel()
func _nasel() -> void:
	_leti = true; enabled = false; _kolo += 1; L.dust(_kde, 10); Zvuk.play("prasknuti", 1.3); _tec.visible = true; _tec.global_position = _kde; _tec.squash(.5); _tec.pose = "skok"
	var posl: bool = _kolo >= int(p.get("kol", Hra.diff(1, 2, 3))); var a := _kde
	if not posl: _schovej(); zvolej("voda_4")
	var g := Vector3(p.utek[0], a.y - 1.0, p.utek[1]) if posl else a + Vector3.UP * 14.0
	var tw := create_tween(); tw.tween_property(_tec, "global_position", a + Vector3.UP * 1.1, .18).set_ease(Tween.EASE_OUT); tw.tween_property(_tec, "global_position", a + Vector3.UP * .25, .16); tw.tween_interval(.35); tw.tween_callback(func(): Zvuk.play("skok"); _tec.squash(.4))
	tw.tween_method(func(k: float): _tec.global_position = a.lerp(g, k) + Vector3.UP * (sin(k * PI) * 2.6 if posl else 0.0), 0.0, 1.0, .7 if posl else .5)
	await tw.finished; _tec.visible = false; Zvuk.play("kapka_1" if posl else "hod", .8); _leti = false; _st = -1
	if posl: L.burst(g + Vector3.UP, Color(.5, .8, 1), 20); vyhra(a); for h in _kr: _kr[h].visible = false
func tick(dt: float) -> void:
	if hotovo: return
	var hr := hraji(); _cas -= dt; _pip -= dt
	for h in L.hraci:
		if not _kr.has(h): var q := kruh_na_zemi(.70, .20); add_child(q); q.top_level = true; _kr[h] = q
		var ok: bool = h in hr and _rek and not _leti and on(); var q: MeshInstance3D = _kr[h]; q.visible = ok
		if not ok: continue
		var l := _vzd(h); var c := Color(STUPNE[2][2]).lerp(Color(STUPNE[1][2]), smoothstep(6.5, 3.2, l)).lerp(Color(STUPNE[0][2]), smoothstep(3.2, 1.0, l)); q.material_override = Fx.glow_mat(Color(snappedf(c.r, .08), snappedf(c.g, .08), snappedf(c.b, .08)), 1.0, false)
		q.global_position = Vector3(h.global_position.x, L.base_y(h.global_position.x, h.global_position.z) + .08, h.global_position.z); q.scale = Vector3(1, .35, 1) * (1.0 + (.32 if l < 1.35 else .10) * absf(sin(t * lerpf(9.0, 2.0, clampf(l / 7.0, 0, 1)))))
	if hr.is_empty() or L.talking or not on(): return
	if not uvod("voda_0") or _leti: return
	enabled = true; var nej: Hrac = hr[0]; for h in hr: if _vzd(h) < _vzd(nej): nej = h
	var v := _vzd(nej); var s := 0; while v > STUPNE[s][0]: s += 1
	if _pip <= 0.0: _pip = clampf(v * .16, .16, 1.1); Zvuk.play("menu_pohyb", lerpf(1.7, .7, clampf(v / 7.0, 0, 1)), -6)
	if s != _st and _cas <= 0.0 and not Zvuk.mluvi(): _st = s; _cas = 1.4; zvolej(STUPNE[s][1])
	if s == 0 and randf() < .25: L.burst(nej.global_position + Vector3.UP * .1, Color(1, .6, .2), 2, "hvezda")
	if nej.um < 0 and v < .75 and nej.is_on_floor(): _nasel()      # nejmenším stačí dojít na místo
func vodit() -> Dictionary: return {"v": self, "tx": "hledat tady"} if _rek else {"v": self}
func resit(b: Bot) -> void:
	await b.until(func(): return _rek, 12.0, "voda")
	for i in 5:
		if hotovo or b.fail != "": break
		await b.until(func(): return not _leti, 6.0); if hotovo: break
		var g := _kde; await b.go(g.x, g.z + .6, .3); if not _leti and not hotovo: await b.use(g.x, g.z)
		await b.wait(.4)
	await b.flag(id)
