class_name Main
extends Node
## Kořen hry: přepíná titulek, knihu a úrovně.
static var I: Main
var cur: Node
var _cover: CanvasLayer
var _cr: Control
func _ready() -> void:
	I = self; process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = CanvasLayer.new(); _cover.layer = 50; add_child(_cover); _cr = Control.new(); Ui.full(_cr); _cr.mouse_filter = Control.MOUSE_FILTER_IGNORE; _cover.add_child(_cr); _cr.theme = Ui.theme()
	if Game.args.has("uroven") or Game.args.has("bot"): Ladeni.run(self); return
	if Game.args.has("obrazovka"): Ladeni.screen(self); return
	if Game.args.has("casy"): _casy(); return
	menu()
## Změří start do titulku a načtení úrovně (--casy=u11).
func _casy() -> void:
	Game.cas("hlavní scéna"); await menu(); Game.cas("titulek"); for i in 3: await get_tree().process_frame
	Game.cas("tři snímky"); await play(Game.args.casy if Game.args.casy.begins_with("u") else "u11"); Game.cas("úroveň odkrytá"); await get_tree().create_timer(1.0).timeout; Game.cas("sekunda hry, %d snímků/s" % Engine.get_frames_per_second()); get_tree().quit()
var _bezi := false
## Přechod smí běžet jen jeden, druhé stisknutí se zahodí.
func _smi() -> bool:
	if _bezi: return false
	_bezi = true; return true
func swap(n: Node) -> void:
	get_tree().paused = false
	if cur: cur.queue_free()
	Hra.L = null; cur = n; add_child(n); move_child(n, 0)
func cover(on: bool, id := "") -> void:
	if Game.test: return
	if on:
		for c in _cr.get_children(): c.queue_free()
		var r := ColorRect.new(); r.color = Color(.95, .90, .80); Ui.full(r); _cr.add_child(r); var tx := TextureRect.new(); tx.texture = Mats.tex("papir"); tx.stretch_mode = TextureRect.STRETCH_TILE; Ui.full(tx); tx.modulate = Color(1, .95, .85); _cr.add_child(tx); var h := Ui.vbox(24); Ui.center(_cr, h)
		var i := Ui.icon("jiskra", 260); h.add_child(i); var l := Ui.label(Kniha.NAMES[id] if id != "" else "Otáčím stránku…", 84 if id != "" else 60, Color(.55, .16, .14) if id != "" else Ui.INK, Ui.title()); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(l)
		if id != "": var hr := Ui.hbox(26); h.add_child(hr); for q in 3: hr.add_child(_kapka(q))
		_cr.modulate.a = 0; Zvuk.play("stranka"); var t := create_tween(); t.tween_property(_cr, "modulate:a", 1.0, .3); await t.finished
	else: var t := create_tween(); t.tween_property(_cr, "modulate:a", 0.0, .5); await t.finished; for c in _cr.get_children(): c.queue_free()
func _kapka(i: int) -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(120, 150); var k := Ui.icon(["tvar_jablko", "tvar_hvezda", "tvar_kapka"][i], 120); c.add_child(k); k.pivot_offset = Vector2(60, 110)
	var t := k.create_tween().set_loops(); t.tween_interval(.01 + i * .16); t.tween_property(k, "position:y", -34.0, .28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT); t.tween_property(k, "position:y", 0.0, .28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN); t.tween_interval(.5 - i * .16); return c
static func make(id: String) -> Level:
	var l: Level = load("res://levels/%s.gd" % id).new(); l.id = id; l.world = {"u01": 0, "u61": 0, "u62": 4}.get(id, int(id[1]) - 1); return l
## Do lesa se poprvé jde přes První kroky.
func play(id: String) -> void:
	if not _smi(): return
	if id == "u10" and not Game.save.skola and not Game.test: id = "u01"
	await cover(true, id); Game.pred_urovni(); var l := make(id); var th := WorkerThreadPool.add_task(l.prepare)
	while not WorkerThreadPool.is_task_completed(th): await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(th); Game.cas("příprava ve vlákně"); Game.last_level = id; swap(l); Game.cas("vložení do scény"); await Zahrati.spust(l); for i in 6: await get_tree().process_frame
	await cover(false); _bezi = false
func ending() -> void: if _smi(): await cover(true); var k := Kniha.new(); k.start_ = "zaver"; swap(k); await cover(false); _bezi = false
func menu() -> void: if _smi(): await cover(true); Game.cas("krytí"); swap(Titul.new()); Game.cas("scéna titulku"); await cover(false); _bezi = false
func album() -> void: if _smi(): await cover(true); var k := Kniha.new(); k.start_ = "album"; swap(k); await cover(false); _bezi = false
func kramek() -> void: if _smi(): await cover(true); var k := Kniha.new(); k.start_ = "kramek"; swap(k); await cover(false); _bezi = false
func kapitola(w: int) -> void: if _smi(): await cover(true); var k := Kniha.new(); k.w = w; k.start_ = "kapitola"; swap(k); await cover(false); _bezi = false
func book(w := 0) -> void: if _smi(): await cover(true); var k := Kniha.new(); k.w = w; swap(k); await cover(false); _bezi = false
