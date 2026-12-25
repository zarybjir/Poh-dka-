extends Node
## Uložený postup, nastavení a ovládání.

const SAVE := "user://postup.json"
const OPTS := "user://nastaveni.json"

var args := {}
var save := {credits = 0, plane = "p1", owned = ["p1"], upgrades = {}, paint = {}, medals = {}, best = {}, tutorial = false, found = {}, stats = {flights = 0, kills = 0, rings = 0, tricks = 0, time = 0.0}}
var opt := {quality = 2, auto_quality = true, fps = 60, assist = 1, aim = 1, invert = false, sens = 1.0, fov = 62.0, shake = 1.0, blur = false, gforce = true, rumble = true, deadzone = 0.12,
	vol_master = 0.9, vol_music = 0.65, vol_sfx = 0.9, vol_voice = 1.0, subtitles = true, fullscreen = true, perf = false, view = 2, nintendo = false, pace = {}, difficulty = 1, units = 0, update = true}
var using_pad := true
var pad_kind := "xbox"
var _pend := {}
var _smoke := false

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = "=".join(kv.slice(1)) if kv.size() > 1 else "1"
	if args.has("regions"): Region.base_dir = args.regions
	if args.has("textures"): World.tex_dir = args.textures
	_load(SAVE, save)
	_load(OPTS, opt)
	_actions()

func _ready() -> void:
	apply_options()

func _load(p: String, into: Dictionary) -> void:
	if args.has("fresh"): return
	var j: Variant = null
	for q: String in [p, p + ".bak"]:
		if not (j is Dictionary) and FileAccess.file_exists(q): j = JSON.parse_string(FileAccess.get_file_as_string(q))
	if j is Dictionary:
		for k in j:
			if into.has(k):
				if into[k] is int: into[k] = int(j[k])
				elif into[k] is Dictionary and k == "paint":
					for q in j[k]: into[k][q] = int(j[k][q])
				elif into[k] is Dictionary: into[k].merge(j[k], true)
				else: into[k] = j[k]

func store() -> void:
	if args.has("fresh"): return
	for pair: Array in [[SAVE, save], [OPTS, opt]]:
		# zápis přes dočasný soubor, aby výpadek nezničil postup
		var f := FileAccess.open(pair[0] + ".tmp", FileAccess.WRITE)
		if f == null: continue
		var ok := f.store_string(JSON.stringify(pair[1], "\t"))
		f.close()
		if not ok or FileAccess.get_file_as_bytes(pair[0] + ".tmp").size() < 10: continue
		if FileAccess.file_exists(pair[0]): DirAccess.copy_absolute(ProjectSettings.globalize_path(pair[0]), ProjectSettings.globalize_path(pair[0] + ".bak"))
		DirAccess.rename_absolute(ProjectSettings.globalize_path(pair[0] + ".tmp"), ProjectSettings.globalize_path(pair[0]))

func upgrades(id: String) -> Dictionary:
	if not save.upgrades.has(id): save.upgrades[id] = {}
	return save.upgrades[id]

func apply_options() -> void:
	for b: Array in [["Master", "vol_master"], ["Hudba", "vol_music"], ["Efekty", "vol_sfx"], ["Hlas", "vol_voice"]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(opt[b[1]], 0.0001)))
	Engine.max_fps = opt.fps if opt.fps in [40, 60, 90] else 0
	if DisplayServer.get_name() != "headless" and not args.has("windowed") and not args.has("shot") and OS.has_feature("template"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if opt.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	apply_viewport()
	apply_pad()

## Kvalita: 0 nízká, 1 střední, 2 vysoká, 3 velmi vysoká
func apply_viewport() -> void:
	var v := get_viewport()
	var q: int = opt.quality
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
	v.scaling_3d_scale = [0.50, 0.59, 0.67, 0.77][q]
	v.fsr_sharpness = 0.12 # menší číslo = ostřejší
	if args.has("nofsr"):
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		v.scaling_3d_scale = 1.0
	v.use_debanding = true
	v.mesh_lod_threshold = [3.0, 2.0, 1.0, 1.0][q]
	v.positional_shadow_atlas_size = 1024
	# větší dosah stínů potřebuje větší mapu, jinak by byly hrubší
	RenderingServer.directional_shadow_atlas_set_size(maxi([1024, 2048, 2048, 4096][q], 4096 if q >= 2 and opt.view >= 1 else 1024), true)

# ---------- ovládání ----------
func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e
func _btn(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.device = -1
	return e
func _axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	e.device = -1
	return e

func _actions() -> void:
	var m := {
		pitch_up = [_axis(JOY_AXIS_LEFT_Y, 1.0), _key(KEY_S), _key(KEY_DOWN)], pitch_down = [_axis(JOY_AXIS_LEFT_Y, -1.0), _key(KEY_W), _key(KEY_UP)],
		roll_left = [_axis(JOY_AXIS_LEFT_X, -1.0), _key(KEY_A), _key(KEY_LEFT)], roll_right = [_axis(JOY_AXIS_LEFT_X, 1.0), _key(KEY_D), _key(KEY_RIGHT)],
		yaw_left = [_btn(JOY_BUTTON_LEFT_SHOULDER), _key(KEY_Q)], yaw_right = [_btn(JOY_BUTTON_RIGHT_SHOULDER), _key(KEY_E)],
		fire = [_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), _key(KEY_SPACE)], boost = [_axis(JOY_AXIS_TRIGGER_LEFT, 1.0), _key(KEY_SHIFT)],
		missile = [_btn(JOY_BUTTON_A), _key(KEY_F)], flare = [_btn(JOY_BUTTON_B), _key(KEY_C)], target = [_btn(JOY_BUTTON_X), _key(KEY_T)], smoke = [_btn(JOY_BUTTON_Y), _key(KEY_G)],
		throttle_up = [_btn(JOY_BUTTON_DPAD_UP), _key(KEY_R)], throttle_down = [_btn(JOY_BUTTON_DPAD_DOWN), _key(KEY_V)], brake = [_btn(JOY_BUTTON_LEFT_STICK), _key(KEY_X)],
		camera = [_btn(JOY_BUTTON_DPAD_RIGHT), _key(KEY_B)], photo = [_btn(JOY_BUTTON_DPAD_LEFT), _key(KEY_P)],
		look_left = [_axis(JOY_AXIS_RIGHT_X, -1.0), _key(KEY_J)], look_right = [_axis(JOY_AXIS_RIGHT_X, 1.0), _key(KEY_L)], look_up = [_axis(JOY_AXIS_RIGHT_Y, -1.0), _key(KEY_I)], look_down = [_axis(JOY_AXIS_RIGHT_Y, 1.0), _key(KEY_K)],
		pause = [_btn(JOY_BUTTON_START), _key(KEY_ESCAPE)], back = [_btn(JOY_BUTTON_B), _key(KEY_ESCAPE)], accept = [_btn(JOY_BUTTON_A), _key(KEY_ENTER)],
		tab_l = [_btn(JOY_BUTTON_LEFT_SHOULDER), _key(KEY_Q)], tab_r = [_btn(JOY_BUTTON_RIGHT_SHOULDER), _key(KEY_E)],
	}
	for a: String in m:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.02 if a.begins_with("pitch") or a.begins_with("roll") or a.begins_with("look") else 0.35)
		for e: InputEvent in m[a]: InputMap.action_add_event(a, e)
	# vestavěné akce Godotu A a B na gamepadu neobsahují, bez toho by nešla potvrdit žádná volba
	InputMap.action_add_event("ui_accept", _btn(JOY_BUTTON_A))
	InputMap.action_add_event("ui_cancel", _btn(JOY_BUTTON_B))
	for p: Array in [["ui_left", _axis(JOY_AXIS_LEFT_X, -1.0)], ["ui_right", _axis(JOY_AXIS_LEFT_X, 1.0)], ["ui_up", _axis(JOY_AXIS_LEFT_Y, -1.0)], ["ui_down", _axis(JOY_AXIS_LEFT_Y, 1.0)]]:
		InputMap.action_set_deadzone(p[0], 0.5)
	apply_pad()

## Rozložení tlačítek: Xbox má A dole a B vpravo, Nintendo naopak, stejně tak X a Y. Platí nápis na tlačítku.
func apply_pad() -> void:
	var n: bool = opt.nintendo
	var a := JOY_BUTTON_B if n else JOY_BUTTON_A
	var b := JOY_BUTTON_A if n else JOY_BUTTON_B
	var x := JOY_BUTTON_Y if n else JOY_BUTTON_X
	var y := JOY_BUTTON_X if n else JOY_BUTTON_Y
	for p: Array in [["missile", a], ["accept", a], ["ui_accept", a], ["flare", b], ["back", b], ["ui_cancel", b], ["target", x], ["smoke", y]]:
		for e in InputMap.action_get_events(p[0]):
			if not (e is InputEventJoypadButton): continue
			if (e as InputEventJoypadButton).button_index == p[1]: break
			InputMap.action_erase_event(p[0], e)
			InputMap.action_add_event(p[0], _btn(p[1]))
			Input.action_release(p[0])

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): using_pad = true
	elif e is InputEventKey or e is InputEventMouseButton: using_pad = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if using_pad and OS.has_feature("template") else Input.MOUSE_MODE_VISIBLE

func _curve(v: float) -> float:
	var d: float = opt.deadzone
	var a := absf(v)
	if a < d: return 0.0
	a = (a - d) / (1.0 - d)
	return signf(v) * (a * 0.55 + a * a * a * 0.45)

var resumed := -100
func read_flight() -> Dictionary:
	var s: float = opt.sens
	var p := _curve(Input.get_axis("pitch_down", "pitch_up")) * s
	if opt.invert: p = -p
	if Input.is_action_just_pressed("smoke"): _smoke = true
	var r := {
		pitch = clampf(p, -1.0, 1.0), roll = clampf(_curve(Input.get_axis("roll_left", "roll_right")) * s, -1.0, 1.0),
		yaw = Input.get_axis("yaw_left", "yaw_right"), throttle = Input.get_axis("throttle_down", "throttle_up"),
		fire = Input.is_action_pressed("fire"), boost = Input.is_action_pressed("boost"), brake = Input.is_action_pressed("brake"),
		missile = Input.is_action_just_pressed("missile"), flare = Input.is_action_just_pressed("flare"), target = Input.is_action_just_pressed("target"),
		camera = Input.is_action_just_pressed("camera"), smoke = _smoke,
		look = Vector2(_curve(Input.get_axis("look_left", "look_right")), _curve(Input.get_axis("look_up", "look_down"))),
	}
	_smoke = false
	# stisk, který zavřel nabídku, nesmí zároveň odpálit raketu nebo světlici
	if Engine.get_process_frames() - resumed < 4:
		r.missile = false; r.flare = false; r.target = false; r.camera = false; r.fire = false
	return r

## Popisek ovladače pro nápovědu
func glyph(a: String) -> String:
	var pad := {fire = "RT", boost = "LT", missile = "A", flare = "B", target = "X", smoke = "Y", yaw = "LB / RB", throttle = "kříž nahoru / dolů", brake = "stisk levé páčky", stick = "levá páčka", look = "pravá páčka", pause = "Menu", camera = "kříž vpravo", photo = "kříž vlevo", accept = "A", back = "B", tabs = "LB / RB"}
	var kb := {fire = "mezerník", boost = "Shift", missile = "F", flare = "C", target = "T", smoke = "G", yaw = "Q / E", throttle = "R / V", brake = "X", stick = "W A S D", look = "I J K L", pause = "Esc", camera = "B", photo = "P", accept = "Enter", back = "Esc", tabs = "Q / E"}
	if using_pad and opt.nintendo: pad.merge({fire = "ZR", boost = "ZL", yaw = "L / R", tabs = "L / R", pause = "+"}, true)
	return (pad if using_pad else kb).get(a, a)

func rumble(weak: float, strong: float, t: float) -> void:
	if not opt.rumble or not using_pad: return
	for d in Input.get_connected_joypads(): Input.start_joy_vibration(d, weak, strong, t)

## Engine se při ukončování výjimečně zasekne ve vlastních vláknech. Uložené už je všechno,
## proto systém proces po 15 sekundách zavře, pokud pod stejným číslem pořád běží tahle hra.
func _exit_tree() -> void:
	if OS.get_name() != "Linux" or not (OS.has_feature("template") or args.has("pojistka")): return
	OS.create_process("/bin/sh", ["-c", "sleep %d; [ \"$(readlink /proc/$1/exe)\" = \"$2\" ] && kill -9 $1" % (3 if args.has("pojistka") else 15), "sh", str(OS.get_process_id()), OS.get_executable_path()])
