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
	menu()
func swap(n: Node) -> void:
	get_tree().paused = false
	if cur: cur.queue_free()
	Hra.L = null; cur = n; add_child(n); move_child(n, 0)
func cover(on: bool) -> void:
	if Game.test: return
	if on:
		for c in _cr.get_children(): c.queue_free()
		var r := ColorRect.new(); r.color = Color(.95, .90, .80); Ui.full(r); _cr.add_child(r); var tx := TextureRect.new(); tx.texture = Mats.tex("papir"); tx.stretch_mode = TextureRect.STRETCH_TILE; Ui.full(tx); tx.modulate = Color(1, .95, .85); _cr.add_child(tx); var h := Ui.vbox(10); Ui.center(_cr, h); var i := Ui.icon("jiskra", 260); h.add_child(i); var l := Ui.label("Otáčím stránku…", 60, Ui.INK, Ui.title()); h.add_child(l)
		_cr.modulate.a = 0; Zvuk.play("stranka"); var t := create_tween(); t.tween_property(_cr, "modulate:a", 1.0, .3); await t.finished
	else: var t := create_tween(); t.tween_property(_cr, "modulate:a", 0.0, .5); await t.finished; for c in _cr.get_children(): c.queue_free()
static func make(id: String) -> Level:
	var l: Level = load("res://levels/%s.gd" % id).new(); l.id = id; l.world = int(id[1]) - 1; return l
func play(id: String) -> void:
	await cover(true); var l := make(id); var th := WorkerThreadPool.add_task(l.prepare)
	while not WorkerThreadPool.is_task_completed(th): await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(th); Game.last_level = id; swap(l); for i in 6: await get_tree().process_frame
	await cover(false)
func menu() -> void: await cover(true); swap(Titul.new()); await cover(false)
func book(w := 0) -> void: await cover(true); var k := Kniha.new(); k.w = w; swap(k); await cover(false)
