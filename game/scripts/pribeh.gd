class_name Pribeh
## Střípky: co se v knize stalo, než začala mluvit místo dětí. Úroveň → věta "st_<úroveň>", kresba ui/stripky/<úroveň>.png.
## Každou postavu kdysi nakreslilo jedno z dětí. Vypravěč jí tu vzpomínku přepsal rolí.
## Obrázek, který děti nakreslily na poslední stránku, nebo null.
static func vlastni() -> Texture2D:
	var f := Dokreslovani.soubor(); if not FileAccess.file_exists(f): return null
	var im := Image.load_from_file(f); return ImageTexture.create_from_image(im) if im and not im.is_empty() else null
static func kresba(k: String, s: float) -> Control:
	var p := TextureRect.new(); var f := "res://ui/stripky/%s.png" % k
	if k == "vlastni": p.texture = vlastni()
	elif ResourceLoader.exists(f): p.texture = load(f)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; p.size = Vector2(s, s * .75); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; return p
## Scény příběhu, které se odehrávají přímo v úrovních.
## Začátek hry: tři děti na nitkách, Kaňkal přestřihne nitky hrdinovi, zbylé dvě děti někdo vytáhne do nebe.
static func zacatek(L: Level) -> void:
	if not Game.save.hotovo.has("u11"): Game.save.unos = L._jini(); Game.store()
	var hr := L.hraci; var o := L.start_p; L.scena(o + Vector3(1.6, .4, .3)); L.zoom = 21.0; L.jiskra.visible = false; var k := L.jini(); var d := []; var nt := []
	for h in hr: nt.append(Nitky.na(L, h.rig, 3)); h.rig.set_meta("nitky", true); h.dir = Vector3(-.3, 0, .9); h.brush.visible = false
	for i in 2: var r := Rig.new(k[i]); L.add_child(r); r.global_position = o + Vector3(1.7 * (i + 1), 0, .25 * (i + 1) - (.6 if hr.size() > 1 else 0.0)); r.rotation.y = -.5; r.pose = "nitky"; d.append(r); L.herci[k[i]] = r; nt.append(Nitky.na(L, r, 3))
	await L.cekej(.8); await L.rekni("s11_1"); await skubej(L, 4, 6.0)
	var ka := L.objev("kankal", o.x + .3, o.z + 1.9, Level.VOID, "kankal"); await L.cekej(.5); ka.play("mavnuti", .5); await L.rekni("s11_2"); await L.hud.skrtni(); ka.play("mavnuti", .4); await L.cekej(.18)
	for i in hr.size(): nt[i].strihni(9); hr[i].rig.set_meta("nitky", false); hr[i].rig.squash(-.4)
	await L.cekej(.7); for h in hr: h.rig.set_meta("poza", "jasa")
	await L.cekej(1.0); for h in hr: h.rig.remove_meta("poza")
	await L.rekni("s11_3")
	# stín obří ruky a dvě děti letí vzhůru
	var ru := Ruka.new(); L.add_child(ru); ru.global_position = o + Vector3(8, 11, -5); ru.scale = Vector3.ONE * 1.6; var tw := L.create_tween(); tw.tween_property(ru, "global_position", o + Vector3(4.6, 9.4, -1.6), L.dl(1.1)).set_trans(Tween.TRANS_SINE); Zvuk.play("ruka"); await tw.finished; ru.sevreni = 1.0; L.cam.shake = .4
	ka.pose = "pad"
	for i in 2:
		var r: Rig = d[i]; r.pose = "bublina"; var t := L.create_tween(); t.tween_property(r, "global_position:y", 1.6, L.dl(.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); Zvuk.play("nitka", .7); if k[i] in ["anicka", "kubik", "lucinka"]: await L.rekni("pomoc_" + k[i])
		else: await L.cekej(.5)
	L.dojdi(ka, o.x + 2.4, o.z + .6, .5, 1.6)
	var t2 := L.create_tween().set_parallel(); for r in d: t2.tween_property(r, "global_position:y", 13.0, L.dl(.9)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t2.tween_property(ru, "global_position:y", 19.0, L.dl(1.0)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); await t2.finished
	for q in d + [ru]: q.queue_free()
	for n in nt: n.queue_free()
	L.herci.erase(k[0]); L.herci.erase(k[1]); await L.cekej(.4)
	if is_instance_valid(ka): ka.pose = "smutny"; await L.cekej(.9); await L.dojdi(ka, o.x + 6.0, o.z - .6, .7); L.zmiz(ka); L.herci.erase("kankal")
	await L.rekni(["s11_5", "s11_5b", "s11_5c"][hr.size() - 1]); L.jiskra.visible = true; L.cam.focus = null; await L.rekni("s11_6"); for h in hr: h.brush.visible = true; h.dir = Vector3(1, 0, 0)
	L.konec_sceny()
## Dítě, které se přidalo až v rozehrané hře, přiletí na nitkách, samo se utrhne a ruka místo něj odnese kamaráda. Koho už děti vysvobodily, ten přijde rovnou.
static func pridan(L: Level) -> bool:
	var i := Game.ORDER.find(L.id); if L.id == "u10" and ("kosa" in Game.save.les or Barvicka.kolik() > 0 or Game.save.hotovo.has("u13")): i = 1
	var u: Array = Game.save.unos; if i < 1 or u.size() != 2: return false
	for j in 2:
		if i > [5, 11][j] or not L.hraci.any(func(h): return h.kdo == u[j]): continue
		var h: Hrac = L.hraci.filter(func(q): return q.kdo == u[j])[0]; var kdo: String = L.jini()[j]; await _pridej(L, h, kdo); u[j] = kdo; Game.save.unos = u; Game.store()
	return true
static func _pridej(L: Level, h: Hrac, kdo: String) -> void:
	var o := L.start_p + Vector3(1.3, 0, .2); var y := L.floor_at(o.x, o.z); var zpet := h.global_position; h.brush.visible = false; L.scena(Vector3(o.x, y + .6, o.z)); L.zoom = 20.0
	var r := Rig.new(kdo); L.add_child(r); var x := o + Vector3(1.0, 0, -1.7); if not L.is_floor(x.x, x.z): x = o + Vector3(1.2, 0, 0)
	r.global_position = Vector3(x.x, L.floor_at(x.x, x.z), x.z); r.rotation.y = -.7; L.herci[kdo] = r
	h.visi = true; h.global_position = Vector3(o.x, y + 9.0, o.z); h.rig.set_meta("nitky", true); h.rig.pose = "nitky"; h.dir = Vector3(-.3, 0, .9); var n := Nitky.na(L, h.rig, 3); var t := L.create_tween(); t.tween_property(h, "global_position:y", y + 1.1, L.dl(1.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); Zvuk.play("nitka", .7); await t.finished
	await L.rekni("pri_1"); await skubej(L, 5, 6.0, h); n.strihni(9); h.rig.set_meta("nitky", false); h.rig.squash(-.4); var d := L.create_tween(); d.tween_property(h, "global_position:y", y + .02, L.dl(.3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); await d.finished; h.visi = false; L.burst(h.global_position + Vector3.UP * .5, Color(1, .9, .5), 24, "hvezda"); Zvuk.play("vyreseno"); h.rig.set_meta("poza", "jasa"); await L.cekej(1.1); h.rig.remove_meta("poza")
	# ruka si místo dítěte vezme toho, kdo stojí vedle
	var ru := Ruka.new(); L.add_child(ru); var g := r.global_position; ru.global_position = g + Vector3(3.0, 12, -3.0); ru.scale = Vector3.ONE * 1.4; var a := L.create_tween(); a.tween_property(ru, "global_position", g + Vector3(.6, 8.6, -.4), L.dl(1.0)).set_trans(Tween.TRANS_SINE); Zvuk.play("ruka"); await a.finished; ru.sevreni = 1.0; L.cam.shake = .4; r.pose = "bublina"; var m := Nitky.na(L, r, 3); Zvuk.play("nitka", .7)
	var b := L.create_tween(); b.tween_property(r, "global_position:y", g.y + 1.5, L.dl(.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); await L.rekni("pomoc_" + kdo, r)
	var e := L.create_tween().set_parallel(); e.tween_property(r, "global_position:y", g.y + 13.0, L.dl(.9)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); e.tween_property(ru, "global_position:y", g.y + 20.0, L.dl(1.0)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); await e.finished
	for q in [r, ru, n, m]: q.queue_free()
	L.herci.erase(kdo); await L.rekni("pri_2"); h.brush.visible = true; h.dir = Vector3(1, 0, 0); if L.rychle(): h.global_position = zpet
	L.konec_sceny()
## Postava visí na nitkách a hráč s ní může jen škubat: každý stisk ji cukne. Skončí po „kolik“ škubnutích, nejpozději za „nejdele“ sekund.
static func skubej(L: Level, kolik: int, nejdele: float, kdo: Hrac = null) -> void:
	if L.rychle(): return
	L.hud.close_speech(); if kdo == null: kdo = L.hraci[0]
	var z := Ui.key("A", 118); Ui.znacka(z, Game.key("skok")); L.hud.root.add_child(z); z.pivot_offset = Vector2(59, 59); var sk := 0; var t := 0.0
	while sk < kolik and t < nejdele and not L.rychle():
		await L.get_tree().process_frame; t += L.get_process_delta_time(); var c := L.get_viewport().get_camera_3d(); if c == null: break
		z.position = L.hud._to_ui(c.unproject_position(kdo.global_position + Vector3.UP * 2.3)) - z.size * .5; z.scale = Vector2.ONE * (1.0 + .1 * sin(t * 7.0))
		for h in L.hraci:
			if not ["skok", "stetec", "pouzit", "drep"].any(func(q): return h.vst.ted(q)): continue
			sk += 1; h.rig.squash(.34 if sk % 2 else -.34); L.cam.shake = .12 + sk * .03; Zvuk.play("nitka", 1.5 - minf(sk, 9) * .06, -6); Game.rumble(.2, .3, .1); var y := h.global_position.y; var tw := h.create_tween(); tw.tween_property(h, "global_position:y", y + .45, .09); tw.tween_property(h, "global_position:y", y, .16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); await tw.finished
	z.queue_free()
## Kaňkal přepíše vypravěči větu: vypravěč čte, Kaňkal škrtne, promena() změní svět.
static func prepis(L: Level, kam: Vector3, kde: Vector3, prvni: String, kanka: String, promena: Callable, potom := []) -> void:
	L.scena(kam); await L.cekej(.3); await L.rekni(prvni); var ka := L.objev("kankal", kde.x, kde.z, kde.y, "kankal"); await L.cekej(.35); ka.play("mavnuti", .5)
	if kanka != "": await L.rekni(kanka)
	ka.play("mavnuti", .5); await L.hud.skrtni(); await promena.call(); await L.cekej(.5); ka.pose = "jasa"
	for k in potom: await L.rekni(k)
	L.zmiz(ka); L.herci.erase("kankal"); await L.cekej(.25); L.konec_sceny()
## Zachráněné děti stojí na začátku dalších úrovní a mávají.
static func kamaradi(L: Level) -> void:
	var i := Game.ORDER.find(L.id); var k := L.jini(); var n := (1 if i > 5 else 0) + (1 if i > 11 else 0)
	if L.id == "u53": return
	for q in n:
		var r := Rig.new(k[q]); L.add_child(r); var x := L.start_p.x - 1.7; var z := L.start_p.z + (-1.2 if q == 0 else 1.3); r.global_position = Vector3(x, L.floor_at(x, z), z); r.rotation.y = PI / 2 - .5; r.pose = "jasa"
		L.get_tree().create_timer(3.0 + q, false).timeout.connect(func(): if is_instance_valid(r): r.pose = "stoj")
