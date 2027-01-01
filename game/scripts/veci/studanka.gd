class_name Studanka
extends Vec
## Vyschlá studánka, na každé stránce jedna u cesty (před bossem). Děti do ní nalijí kapky ze společné zásoby; plná rozkvete, všem přidá srdíčko navíc, zapne příznak a zůstane plná i příště. cena = [lehká, střední, těžká].
const KDE := {"u11": [91.5, -26.8], "u13": [34, 3], "u21": [37, -2.5], "u22": [40.5, -2.5], "u23": [26, -3.5], "u31": [68.5, -3], "u32": [52, -2.5], "u33": [33, 2], "u41": [69, -2], "u42": [53, -4], "u43": [38.5, -3.5], "u51": [72.5, -1.5], "u52": [71, 3], "u53": [24, -2]}      # v 1-2 ji staví úroveň, otevírá zahradu
const CENA := {"u11": [12, 18, 24]}      # první stránka: kapek je zatím málo
static func postav(l: Level) -> void:
	if not KDE.has(l.id): return
	var q: Array = KDE[l.id]; l.dej(Studanka, q[0], q[1], {"id": "studna", "cena": CENA.get(l.id, [20, 30, 40])}); if l.world == 0: l.dej(Napoveda, q[0], q[1], {"veta": "studna_1", "nez": "studna", "r": 3.2})
var plna := false
var _n := 0
var _lije := false
var _l: Label3D
var _ik: Node3D
var _sr: Node3D               # odměna: srdíčko navíc
func setup() -> void:
	m = model("studanka"); m.rotation.y = -.785; solid(Vector3(1.5, .55, 1.5), Vector3(0, .27, 0)); reach = .9; _hladina(0.0)
	_ik = Mats.model("kapka", true); _ik.scale = Vector3.ONE * 1.5; _ik.position = Vector3(0, 1.75, 0) - Kamera.right() * .42; Mats.tint(_ik, Color("4ab4ff")); add_child(_ik); _l = Label3D.new(); _l.font = Hud.font(); _l.font_size = 130; _l.outline_size = 40; _l.pixel_size = .004; _l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _l.outline_modulate = Color(.25, .15, .25); _l.position = Vector3(0, 2.0, 0) + Kamera.right() * .22; add_child(_l); _napis()
	_sr = Mats.model("srdicko", true); _sr.scale = Vector3.ONE * .8; _sr.position = Vector3(0, 2.55, 0); _sr.rotation.y = -.785; add_child(_sr); Mats.glow(_sr, .25)
func link() -> void:
	if L.id in Game.save.studny: _hotovo(false); return
	_n = int(Game.save.lito.get(L.id, 0)); _napis(); _hladina(minf(1.0, float(_n) / _cena()))      # co už děti nalily, zůstane
func _cena() -> int: return p.get("cena", [20, 30, 40])[Game.diff]
func _napis() -> void: _l.text = str(maxi(0, _cena() - _n))
func _hladina(k: float) -> void: var v := part("voda") as Node3D; if v: v.visible = k > .0; v.scale = Vector3(1, lerpf(.1, 1.0, k), 1)
func can_use(q: Hrac) -> bool: return not plna and not _lije and q.held == null
func use(q: Hrac) -> void:
	_lije = true
	while _n < _cena() and Game.save.kapky > 0 and is_instance_valid(q) and u_mne(q, 3.4):
		q.inv = maxf(q.inv, .6); Game.save.kapky -= 1; _n += 1; Game.save.lito[L.id] = _n; L.hud.refresh(); _kapka(q); _napis(); _hladina(float(_n) / _cena()); Zvuk.play("kapka", .8 + .8 * _n / _cena(), -4); await get_tree().create_timer(.09, false).timeout
		if not is_inside_tree(): return
	_lije = false
	if _n >= _cena(): _hotovo(true)
	elif Game.save.kapky <= 0: nope(); L.jiskra_say("studna_2")
func tick(_dt: float) -> void: if not plna: _sr.position.y = 2.55 + sin(t * 2.4) * .06
func _kapka(q: Hrac) -> void:
	if Game.args.has("bot"): return
	var k := Mats.model("kapka", true); L.add_child(k); var a := q.global_position + Vector3.UP * .9; var b := global_position + Vector3.UP * .5; k.global_position = a; var w := k.create_tween(); w.tween_method(func(f: float): k.global_position = a.lerp(b, f) + Vector3.UP * sin(f * PI) * .9, 0.0, 1.0, .32); w.tween_callback(func(): L.burst(b, Color(.5, .8, 1), 3); k.queue_free())
func _hotovo(fx: bool) -> void:
	plna = true; _n = _cena(); _hladina(1.0); _l.visible = false; _ik.visible = false; _sr.visible = false; var o := Fx.column(.16, .5); add_child(o); o.position = Vector3.UP * .3; flag()
	for i in 11:
		var a := TAU * i / 11.0 + .3; var r := 1.35 + .55 * fmod(i * .618, 1.0); var q := global_position + Vector3(cos(a) * r, 0, sin(a) * r); if not L.is_floor(q.x, q.z) or absf(L.floor_at(q.x, q.z) - global_position.y) > .2: continue
		var t := Mats.model(["trs_kytky", "trs_kytky_2", "trs_jetel"][i % 3], true); L.add_child(t); t.global_position = q; t.rotation.y = a * 2.0; if fx: t.scale = Vector3.ONE * .01; var w := t.create_tween(); w.tween_interval(i * .07); w.tween_property(t, "scale", Vector3.ONE * 1.3, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	L.navic = 1; for h in L.hraci: h.max_hearts = h.po(5, 4, 3) + 1; h.hearts = h.max_hearts
	L.hud.refresh(); if not fx: return
	if not L.id in Game.save.studny: Game.save.studny.append(L.id); Game.save.lito.erase(L.id)
	Game.store(); L.solved(self, 16.0, false); L.fountain(global_position + Vector3.UP * .8); Zvuk.play("vyreseno"); L.jiskra_say("studna_3" if L.id == "u12" else "studna_4"); for h in L.hraci: L.burst(h.global_position + Vector3.UP, Color(1, .4, .5), 16, "hvezda")
