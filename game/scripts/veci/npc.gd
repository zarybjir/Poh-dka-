class_name Npc
extends Vec
## Postava. model, reci = [věty], chce = klíč věci, da = "klic"|"", po = [věty po splnění], hadanka = id, kdyz = objeví se až po splnění.
## Vysvobození z role: nitky = počet nitek, na kterých postava visí; strih = přetrhne je mávnutí štětcem; barva = vezme si zpátky svou barvu;
## az = podmínka, po které je volná; prines = co se stane, když dostane, co jí Vypravěč napsal chtít (role se jen opakuje); stripek = vzpomínka, kterou pak řekne.
## dokresli = klíč z Kresby: než se zbaví role, musí jí děti dokreslit, co Vypravěč vygumoval. pred = věty před kreslením; dil = uzly modelu, které se tím objeví;
## cepice = čepice, která se tím objeví; po_kresbe = co se stane hned potom; rovnou = na řadu to přijde po prvním mávnutí na nitky; vidi = věty před zadáním hry.
var ceka := false             # na řadě je kreslení
var hotova := false           # už je dokreslená
var hraje := false            # zadala hru (zada = věta, hra = příznak, který hru ukončí)
var _dily := []
var nit: Nitky
const SEDA := Color(.74, .73, .74, .86)      # postava bez barvy
var rig: Rig
var done := false
var _said := false
var _busy := false
func setup() -> void:
	rig = Rig.new(p.model); add_child(rig); m = rig; reach = p.get("polomer", .45); var h: float = p.get("vyska", 1.1); if p.get("pevna", true): solid(Vector3(.7, h, .7), Vector3(0, h * .5, 0))
	rig.pose = p.get("poza", "stoj"); rig.rotation.y = deg_to_rad(p.get("rot", -45.0)); rig.scale = Vector3.ONE * float(p.get("meritko", 1.0))
	if p.has("nitky"): nit = Nitky.na(self, rig, int(p.nitky), 15.0, h); rig.set_meta("nitky", true)
	if p.has("barva"): Mats.flash(rig, SEDA)
	if p.has("dil"): rig.set_meta("dil", true); for q in p.dil + p.get("pozdeji", []): var u: Node3D = rig.m.find_child(q, true, false); u.visible = false; if q in p.dil: _dily.append(u)
	if p.has("chce"): _want()
	elif p.has("barva"): L.icon(self, p.barva, h + .75).set_meta("bublina", true)
	elif p.has("zada"): L.bubble_icon(self, "?", h + .6)
var _wi: Node3D
func _want() -> void:
	_wi = Node3D.new(); add_child(_wi); _wi.position.y = float(p.get("vyska", 1.1)) + .75; var q := Mats.model(p.get("vzor", p.chce)); L.sketchify(q, Color.WHITE); if not p.get("nacrt", false): Mats.apply(q); q = Mats.model(p.get("vzor", p.chce))
	q.scale = Vector3.ONE * .8; _wi.add_child(q); L.bubble_icon(self, "", _wi.position.y + .3)
func accepts(h: Vec) -> bool: return p.has("chce") and not done and not ceka and not hotova and h is Nosit
func paintable() -> bool: return visible and not _busy and L.ma_paletu() and done and not has_meta("odesel") or visible and not done and not _busy and (p.get("strih", false) or p.has("barva") or nit != null and p.has("dokresli"))
func painted(q: Hrac) -> void:
	if done:      # hotovou postavu barva jen polechtá a za chvíli se smyje
		if q.color == "": return
		var c := Hra.c(q.color); rig.squash(-.3); rig.play("jasa", .8); Zvuk.play("spravne", 1.6, -8); L.burst(global_position + Vector3.UP * .8, c, 12); create_tween().tween_method(func(k: float): if is_instance_valid(rig): Mats.flash(rig, Color(c, k)), .6, 0.0, 4.0); return
	if p.has("dokresli"): _dorostly(); return
	if p.get("strih", false):
		nit.strihni(1); rig.play("au", .35); rig.squash(-.2); Zvuk.play("spravne")
		if nit.drzi() > 0: return
	elif q.color != p.barva:
		nope()
		if q.color == "": L.jiskra_say("bez_barvy")
		else: L.wrong(self)
		return
	else: q.utrat(q.color); L.burst(global_position + Vector3.UP * .6, Hra.c(p.barva), 26); Zvuk.play("rozliti", 1.2)
	_busy = true; await _finish(); _busy = false
func place(h: Vec) -> void:
	if h.key == p.chce and p.has("prines"):
		_busy = true; h.lock(global_position + Vector3.UP * .6); Zvuk.play("spravne"); await get_tree().create_timer(.3, false).timeout; await p.prines.call(self, h); _busy = false
	elif h.key == p.chce:
		h.lock(global_position + Vector3.UP * .6); Zvuk.play("spravne"); await get_tree().create_timer(.3, false).timeout; h.visible = false; _finish()
	else:
		if p.has("spatne"): L.hud.whisper(p.spatne, Zvuk.say(p.spatne))
		Zvuk.play("spatna_barva"); h.global_position = global_position + Vector3.UP; var d := pl().global_position - global_position; h.dropped(d.normalized() * .1, false); L.wrong(self)
## Přestřižené nitky hned dorostou. Teprve dokreslením se příběh opravdu opraví.
var _rekl := false
func _dorostly() -> void:
	_busy = true; nit.strihni(9); rig.play("au", .35); rig.squash(-.2); await get_tree().create_timer(.75, false).timeout; nit.dorost(); await get_tree().create_timer(.7, false).timeout; rig.squash(.3)
	if p.get("rovnou", false) and not ceka: L.scena(global_position + Vector3.UP * .5); await L.rekni("dok_nitky", self); L.konec_sceny(); await dokresli()
	elif not _rekl: L.jiskra_say("dok_nitky")
	_rekl = true; _busy = false
var _pred := false
func dokresli() -> void:
	_busy = true; ceka = true; L.scena(global_position + Vector3.UP * .5)
	if _wi: _wi.visible = false
	for c in get_children(): if c.has_meta("bublina"): c.visible = false
	if p.has("pred") and not _pred: _pred = true; for k in p.pred: await L.rekni(k, self)
	if L.get_flag("pr_" + str(p.dokresli)) and L.hud._vyk: L.hud.vykres(""); Zvuk.play("vytrzena_stranka", 1.2); await L.cekej(.55)
	var ok: bool = await L.hud.dokresli(p.dokresli)
	if ok:
		ceka = false; hotova = true; L.zoom = 15.0; await L.cekej(.35)
		if p.has("cepice"): rig.hat(p.cepice); L.kresli(rig.n.klobouk, 1.0)
		for u in _dily: L.kresli(u, 1.0)
		L.burst(global_position + Vector3.UP * .8, Color(1, .9, .5), 22, "hvezda"); await L.cekej(1.1)
		if p.has("po_kresbe"): await p.po_kresbe.call(self)
	L.konec_sceny()
	if ok: await _po_kresbe()
	elif not has_meta("vykric"): set_meta("vykric", true); L.bubble_icon(self, "!", float(p.get("vyska", 1.1)) + .6)
	_busy = false
func _po_kresbe() -> void:
	if not p.has("zada"): await _finish(); return
	await L.talk(p.get("vidi", []) + [p.zada], self); hraje = true; L.set_flag(id + "_hra", true)
func _finish() -> void:
	done = true; if _wi: _wi.visible = false
	for c in get_children(): if c.has_meta("bublina"): c.visible = false
	if nit: nit.strihni(9); rig.set_meta("nitky", false)
	if p.has("barva"): create_tween().tween_method(func(k: float): if is_instance_valid(rig): Mats.flash(rig, Color(SEDA, k)), SEDA.a, 0.0, .8)
	rig.pose = "jasa"; L.burst(global_position + Vector3.UP, Color(1, .9, .5), 18); Zvuk.play("vyreseno")
	if p.has("po"): await L.talk(p.po, self)
	if p.has("stripek"): await L.stripek(p.stripek, self)
	if p.has("dovetek"): await L.talk(p.dovetek, self)
	if p.get("da", "") == "klic": pl().keys += 1; Zvuk.play("klic"); L.fly_to_hud(global_position + Vector3.UP, "klic"); L.hud.refresh()
	if p.get("da", "") == "pismeno": L.got_letter(p.get("cislo", 0), global_position + Vector3.UP)
	flag()
	if p.has("jde"): _odejdi(); return
	await get_tree().create_timer(2.0, false).timeout; if is_instance_valid(rig): rig.pose = p.get("poza", "stoj")
## Volná postava jde s dětmi dál (Pruvodce). jde = věta, kterou se přidá, nebo "".
func _odejdi() -> void:
	await get_tree().create_timer(.6, false).timeout; if not is_inside_tree() or L.finished: return
	if p.jde != "": L.jiskra_pak(p.jde)
	visible = false; enabled = false; set_meta("odesel", true); for c in get_children(): if c is AnimatableBody3D: c.collision_layer = 0
	Pruvodce.prijmi(L, p.model, global_position, p.get("cepice", ""))
## Než děti přijdou, postava přechází kolem svého místa. Když je uvidí, vrátí se a zamává. Kdo visí na nitkách nebo je zavřený, zůstává.
var _px := 0.0
var _pz := false
func _prechazej(dt: float) -> void:
	if done or nit != null or p.has("az") or p.get("stoji", false) or rig.pose == "spi" or p.has("poza"): return
	var bl := near(6.5, 4.0); if bl and not _pz and near(6.0, 4.0): rig.play("mavnuti", .7)
	_pz = bl; var c := 0.0 if bl else sin(t * .55 + position.x) * .85; var o := _px; _px = move_toward(_px, c, dt * (2.4 if bl else .8)); rig.position = Kamera.right() * _px; for q in get_children(): if q == _wi or q.has_meta("bublina"): q.position = Vector3(rig.position.x, q.position.y, rig.position.z)
	var v := (_px - o) / maxf(dt, .001); rig.speed = clampf(absf(v) * .8, 0, .7)
	if absf(v) > .05: rig.pose = "beh"; var r := Kamera.right() * signf(v); rig.rotation.y = lerp_angle(rig.rotation.y, atan2(r.x, r.z), .12)
	elif rig.pose == "beh": rig.pose = "stoj"; rig.speed = 0.0
## Kdo věty odklepává tlačítkem Použít, nesmí tím postavu hned oslovit znovu. Kdo odchází s dětmi, ten už nic neopakuje.
var _kon := -9.0              # kdy tu naposledy někdo mluvil
func can_use(q: Hrac) -> bool: return not _busy and not (done and p.has("jde")) and t - _kon > .8 and q.held == null and (ceka or p.has("reci")) and visible
func use(_q: Hrac) -> void:
	_busy = true
	if ceka: await dokresli(); return
	if p.has("zada") and not done:
		if hraje: await L.talk([p.zada], self)
		else:
			if not _said: await L.talk(p.reci, self)
			_said = true; await dokresli(); return
	else: await L.talk(p.po if done and p.has("po") else p.reci, self); _said = true
	if not done: L.set_flag("mluvil", true)
	_busy = false
func tick(dt: float) -> void:
	if has_meta("odesel"): return
	if _busy or L.talking: _kon = t
	if p.has("kdyz"): var o := on(); if visible != o: visible = o; enabled = o; for c in get_children(): if c is AnimatableBody3D: c.collision_layer = 8 if o else 0
	if not visible: return
	if p.has("az") and not done and not _busy and not ceka and L.cond(p.az) and not L.talking:
		if p.has("dokresli") and not hotova: await dokresli()
		else: _busy = true; await _finish(); _busy = false
	if hraje and not done and not _busy and L.cond(p.hra) and not L.talking: hraje = false; _busy = true; await _finish(); _busy = false
	if ceka and not _busy and near(6.0): L.rada("dok_rada", id)
	_prechazej(dt)
	if near(5.0, 3.0) and p.get("otaci", true) and rig.pose != "spi": var d := pl().global_position - global_position; rig.rotation.y = lerp_angle(rig.rotation.y, atan2(d.x, d.z), .06)
	if p.get("samo", false) and not _said and not ceka and near(3.2) and not _busy and pl().is_on_floor():
		_said = true; _busy = true; await L.talk(p.reci, self); _busy = false; L.set_flag("mluvil", true)
		if p.has("dokresli") and not p.has("az"): await dokresli()
		elif not ["chce", "barva", "az", "strih", "zada"].any(func(k): return p.has(k)): flag()
