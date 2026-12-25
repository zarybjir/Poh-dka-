class_name Taj
## Tajná slova. Každé udělá chvilku legrace a nastaví příznak "taj", na který čeká vytržená stránka.
static func _hotovo(L: Level, p: Vector3) -> void: L.got_drops(12, p + Vector3.UP); L.fountain(p + Vector3.UP); L.set_flag("taj", true)
## KOST → HOST: přijde host, ukloní se a nechá dárek.
static func host(L: Level, x: float, z: float) -> void:
	L.scena(Vector3(x, L.floor_at(x, z), z)); L.zoom = 24.0; var r := L.objev("pernicek", x, z); await L.cekej(.5); r.play("mavnuti", .5); await L.rekni("taj_host"); r.pose = "jasa"; Zvuk.play("potlesk"); await L.cekej(1.0); _hotovo(L, r.global_position); await L.cekej(.6); L.zmiz(r); L.konec_sceny()
## ROSA → BOSA: boty odletí a dvacet sekund se skáče výš.
static func bosa(L: Level) -> void:
	L.jiskra_say("taj_bosa")
	for h in L.hraci:
		h.bosa = maxf(h.bosa, 22.0); h.bounce(9.0); L.burst(h.global_position, Color(1, .8, .4), 14, "hvezda")
	L.set_flag("taj", true)
## HORA → KORA: z hory se svlékne kůra.
static func kora(L: Level, x: float, z: float) -> void:
	L.scena(Vector3(x, L.floor_at(x, z), z)); L.cam.shake = .6; Zvuk.play("balvan"); await L.rekni("taj_kora"); for i in 5: L.burst(Vector3(x, L.floor_at(x, z) + 1.0 + i * .3, z), Color(.6, .5, .7), 12, "prach"); await L.cekej(.1)
	_hotovo(L, Vector3(x, L.floor_at(x, z), z)); await L.cekej(.6); L.konec_sceny()
## LED → LEV: ledový lev zařve a rozhází kapky.
static func lev(L: Level, x: float, z: float) -> void:
	L.scena(Vector3(x, L.floor_at(x, z), z)); L.zoom = 24.0; var r := L.objev("medved", x, z); L.sketchify(r.m, Color("8fd8ff")); L.cam.shake = .8; Zvuk.play("rev"); r.pose = "jasa"; await L.cekej(.8); await L.rekni("taj_lev"); _hotovo(L, r.global_position); await L.cekej(.7); L.zmiz(r); L.konec_sceny()
## HAD → HLAD: had vyplivne, co snědl.
static func hlad(L: Level, x: float, z: float) -> void:
	L.scena(Vector3(x, L.floor_at(x, z), z)); Zvuk.play("rev", 1.5); L.cam.shake = .4; await L.rekni("taj_hlad"); _hotovo(L, Vector3(x, L.floor_at(x, z), z)); await L.cekej(.6); L.konec_sceny()
## NIC → NIT: z nebe se spustí nitka s dárkem.
static func nit(L: Level, x: float, z: float) -> void:
	var y := L.floor_at(x, z); L.scena(Vector3(x, y, z)); var t := Mats.model("truhla", true); L.add_child(t); t.rotation.y = -.785; t.global_position = Vector3(x, y + 13.0, z); var n := Nitky.new(); n.vys = 14.0; n.top_level = true; L.add_child(n); n.pridej(t, Vector3(0, .6, 0), 0); var w := L.create_tween(); w.tween_property(t, "global_position:y", y + .9, L.dl(1.3)).set_trans(Tween.TRANS_SINE); await w.finished; await L.rekni("taj_nit"); n.strihni(3); w = L.create_tween(); w.tween_property(t, "global_position:y", y, L.dl(.2)).set_ease(Tween.EASE_IN); await w.finished; Zvuk.play("truhla"); var k := t.find_child("viko", true, false); if k: L.create_tween().tween_property(k, "rotation:x", -1.9, .5)
	_hotovo(L, Vector3(x, y, z)); await L.cekej(.8); n.queue_free(); L.konec_sceny()
## VLK → VLEK: vlk hrdinu povozí dokola.
static func vlek(L: Level, x: float, z: float) -> void:
	L.scena(Vector3(x, L.floor_at(x, z), z)); await L.rekni("taj_vlek"); var a := 0.0; var o := []; for h in L.hraci: o.append(h.global_position)
	while a < TAU and not L.rychle():
		await L.get_tree().physics_frame; a += .045
		for i in L.hraci.size(): var h: Hrac = L.hraci[i]; h.global_position = o[i] + Vector3(cos(a) - 1.0, .5 + absf(sin(a * 4.0)) * .3, sin(a)) * Vector3(1.6, 1, 1.6); h.rig.rotation.y = -a; h.rig.pose = "jasa"
	for i in L.hraci.size(): L.hraci[i].global_position = o[i]
	_hotovo(L, Vector3(x, L.floor_at(x, z), z)); await L.cekej(.5); L.konec_sceny()
