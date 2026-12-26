class_name Npc
extends Vec
## Postava. model, reci = [věty], chce = klíč věci, da = "klic"|"", po = [věty po splnění], hadanka = id, kdyz = objeví se až po splnění.
## Vysvobození z role: nitky = počet nitek, na kterých postava visí; strih = přetrhne je mávnutí štětcem; barva = vezme si zpátky svou barvu;
## az = podmínka, po které je volná; prines = co se stane, když dostane, co jí Vypravěč napsal chtít (role se jen opakuje); stripek = vzpomínka, kterou pak řekne.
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
	if p.has("chce"): _want()
	elif p.has("barva"): L.icon(self, p.barva, h + .75).set_meta("bublina", true)
	elif p.has("hadanka"): L.bubble_icon(self, "?", h + .6)
var _wi: Node3D
func _want() -> void:
	_wi = Node3D.new(); add_child(_wi); _wi.position.y = float(p.get("vyska", 1.1)) + .75; var q := Mats.model(p.get("vzor", p.chce)); L.sketchify(q, Color.WHITE); if not p.get("nacrt", false): Mats.apply(q); q = Mats.model(p.get("vzor", p.chce))
	q.scale = Vector3.ONE * .8; _wi.add_child(q); L.bubble_icon(self, "", _wi.position.y + .3)
func accepts(h: Vec) -> bool: return p.has("chce") and not done and h is Nosit
func paintable() -> bool: return visible and not done and not _busy and (p.get("strih", false) or p.has("barva"))
func painted(q: Hrac) -> void:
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
	flag(); await get_tree().create_timer(2.0, false).timeout; if is_instance_valid(rig): rig.pose = p.get("poza", "stoj")
func can_use(q: Hrac) -> bool: return not _busy and q.held == null and (p.has("reci") or p.has("hadanka")) and visible and not (p.has("prines") and not done and _said and p.has("strih") and nit.drzi() < int(p.nitky))
func use(_q: Hrac) -> void:
	_busy = true
	if p.has("hadanka") and not done:
		if p.has("reci") and not _said: await L.talk(p.reci, self)
		_said = true; var ok: bool = await L.riddle(p.hadanka, self); if ok: await _finish()
	else: await L.talk(p.po if done and p.has("po") else p.reci, self)
	if not done: L.set_flag("mluvil", true)
	_busy = false
func tick(_dt: float) -> void:
	if p.has("kdyz"): var o := on(); if visible != o: visible = o; enabled = o; for c in get_children(): if c is AnimatableBody3D: c.collision_layer = 8 if o else 0
	if not visible: return
	if p.has("az") and not done and not _busy and L.cond(p.az) and not L.talking: _busy = true; await _finish(); _busy = false
	if near(5.0, 3.0) and p.get("otaci", true) and rig.pose != "spi": var d := pl().global_position - global_position; rig.rotation.y = lerp_angle(rig.rotation.y, atan2(d.x, d.z), .06)
	if p.get("samo", false) and not _said and near(3.2) and not _busy and pl().is_on_floor(): _said = true; _busy = true; await L.talk(p.reci, self); _busy = false; L.set_flag("mluvil", true); if not ["chce", "barva", "az", "strih", "hadanka"].any(func(k): return p.has(k)): flag()
