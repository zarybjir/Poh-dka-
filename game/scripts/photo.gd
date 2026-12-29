class_name Photo
extends CanvasLayer
## Fotorežim: volná kamera kolem letounu, filtry a uložení snímku.

signal closed
var sim: Sim
var yaw := 0.6
var pit := -0.15
var dist := 18.0
var pan := Vector3.ZERO
var fov := 50.0
var roll := 0.0
var filt := 0
var help: Label
var flash := 0.0
var fr: ColorRect
const F := [["Bez filtru", 1.0, 0.0, 0.35], ["Teplý", 1.05, 1.0, 0.6], ["Studený", 0.92, -1.0, 0.6], ["Černobílý", 0.0, 0.0, 0.9], ["Sytý", 1.35, 0.2, 0.4]]

func setup(s: Sim) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	sim = s
	sim.hud.hidden_ = true
	sim.hud.process_mode = Node.PROCESS_MODE_ALWAYS
	fov = sim.cam.fov
	var bb := sim.player.global_transform.basis.get_euler()
	yaw = bb.y + 0.6
	help = Style.label("", 26)
	help.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	help.position = Vector2(60, 1130)
	add_child(help)
	fr = ColorRect.new()
	fr.set_anchors_preset(Control.PRESET_FULL_RECT)
	fr.color = Color(1, 1, 1, 0)
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fr)

func _process(dt: float) -> void:
	yaw -= Game._curve(Input.get_axis("look_left", "look_right")) * dt * 2.0
	pit = clampf(pit - Game._curve(Input.get_axis("look_up", "look_down")) * dt * 1.5, -1.5, 1.5)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pit) * Basis(Vector3.BACK, roll)
	pan += b * Vector3(Game._curve(Input.get_axis("roll_left", "roll_right")), -Game._curve(Input.get_axis("pitch_down", "pitch_up")), 0) * dt * dist * 0.8
	pan = pan.limit_length(150.0)
	dist = clampf(dist * (1.0 + (Input.get_action_strength("boost") - Input.get_action_strength("fire")) * dt * 1.5), 6.0, 400.0)
	fov = clampf(fov + Input.get_axis("throttle_up", "throttle_down") * dt * 30.0, 12.0, 95.0)
	roll += Input.get_axis("yaw_right", "yaw_left") * dt * 0.8
	var v_clunu: bool = sim.rybar != null and sim.rybar.active
	var c := (sim.rybar.clun.global_position + Vector3.UP if v_clunu else sim.player.global_position) + pan
	var p := c + b * Vector3(0, 0, dist)
	p.y = maxf(p.y, sim.world.region.obstacle(p.x, p.z) + 1.5)
	sim.cam.global_transform = Transform3D(b, p)
	sim.cam.fov = fov
	sim.player.model.visible = true
	sim.world.update(p, 0.0)
	if Input.is_action_just_pressed("target"): filt = (filt + 1) % F.size()
	var m := sim.hud.post_mat
	m.set_shader_parameter("sat", F[filt][1])
	m.set_shader_parameter("warm", F[filt][2])
	m.set_shader_parameter("vig", F[filt][3])
	flash = maxf(flash - dt * 4.0, 0.0)
	fr.color.a = flash * 0.7
	help.text = "[%s] pohyb   [%s] otáčení   [%s / %s] vzdálenost   [%s] náklon   [%s] ohnisko   [%s] %s   [%s] uložit   [%s] zpět" % [Game.glyph("stick"), Game.glyph("look"), Game.glyph("boost"), Game.glyph("fire"), Game.glyph("yaw"), Game.glyph("throttle"), Game.glyph("target"), F[filt][0], Game.glyph("missile"), Game.glyph("back")]
	if Input.is_action_just_pressed("missile"): _save()
	elif Input.is_action_just_pressed("back") or Input.is_action_just_pressed("pause"):
		m.set_shader_parameter("sat", 1.0)
		m.set_shader_parameter("warm", 0.0)
		m.set_shader_parameter("vig", 0.35)
		sim.hud.hidden_ = false
		sim.hud.process_mode = Node.PROCESS_MODE_INHERIT
		closed.emit()

func _save() -> void:
	help.visible = false
	fr.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var d := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if d == "": d = OS.get_user_data_dir()
	d += "/Nad hřebeny"
	DirAccess.make_dir_recursive_absolute(d)
	var err := im.save_png(d + "/" + Time.get_datetime_string_from_system().replace(":", "-") + ".png")
	help.visible = true
	fr.visible = true
	flash = 1.0
	Sfx.play("camera_shutter")
	sim.hud.message("Snímek uložen: " + d if err == OK else "Snímek se nepodařilo uložit")
	var l := Style.label(("Uloženo do " + d) if err == OK else "Snímek se nepodařilo uložit", 30, Style.INK if err == OK else Style.RED)
	l.position = Vector2(60, 60)
	add_child(l)
	get_tree().create_timer(3.0).timeout.connect(l.queue_free)
