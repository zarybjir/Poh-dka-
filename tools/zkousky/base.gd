extends Node
var l: Level
var b: Bot
var d: Node
var _w := ""
var _s := ""
func log_(s: Variant) -> void: print("## %.1f [%.1f %.1f] " % [l.time if l else 0.0, l.player.global_position.x, l.player.global_position.z] if l and l.player else "## ", s)
func make(real := true) -> void:
	if DisplayServer.get_name() == "headless": get_tree().root.size = Vector2i(1920, 1080)      # jinak je okno čtvercové a záběr užší než u hráče
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
	if OS.has_environment("STR"): for k in OS.get_environment("STR").split(","): Game.save.stripky.append(k)
	l = Main.make(OS.get_environment("UR")); l.prepare(); add_child(l)
	while not l.ready_: await get_tree().process_frame
	b = Bot.new(); b.L = l; l.add_child(b)
	d = load(OS.get_environment("SC").get_base_dir() + "/det.gd").new(); d.l = l; add_child(d)
	l.priznak.connect(func(k): log_("FLAG " + k))
	await get_tree().create_timer(.3).timeout
	if real: Game.test = false; Game.set_.hlas = 0.0
	print("test=", Game.test, " rychle=", l.rychle(), " diff=", Game.diff, " hracu=", l.hraci.size())
func _process(_dt: float) -> void:
	if l == null or l.hud == null: return
	var h := l.hud
	var w: String = h._whl.text if h._wh.visible and h._wt > 0.0 else ""
	if w != _w: _w = w; if w != "": log_("SEPT: " + w)
	var s: String = ("[%s] " % h._spn.text + h._spl.text) if h._sp.visible else ("[Vypravec] " + h._vl.text) if h._vp.visible else ""
	if s != _s: _s = s; if s != "": log_("REC: " + s)
func tele(x: float, z: float, h: Hrac = null) -> void:
	if h == null: h = l.player
	h.global_position = l.floor_pos(Vector3(x, 0, z)) + Vector3.UP * .06; h.velocity = Vector3.ZERO; h.safe = h.global_position; l.cam.jump_to(h.global_position)
func wait(s: float) -> void: await get_tree().create_timer(s, false).timeout
func _ready() -> void:
	await make(); await run(); print("KONEC"); get_tree().quit()
func run() -> void: pass
func hold(v: Vector3, s: float) -> void:
	for i in int(s * 60): b._move(v); await get_tree().physics_frame
	b.stop(); await wait(.2)
func klid() -> void:
	for i in 2400: if l.talking or l._sc > 0: await get_tree().process_frame
# --- snimky
func ticho_() -> void: RenderingServer.render_loop_enabled = false
func snim(n: String) -> void:
	RenderingServer.render_loop_enabled = true; get_tree().paused = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("SC").get_base_dir() + "/s/%s.jpg" % n, .85); get_tree().paused = false; RenderingServer.render_loop_enabled = false; print("SNIMEK ", n)
