extends Node
## Uložený postup, nastavení a ovládání.

const SAVE := "user://postup.json"
const OPTS := "user://nastaveni.json"

var args := {}
var save := {credits = 0, plane = "p1", owned = ["p1", "p6", "p7", "p8", "p9"], upgrades = {}, paint = {}, medals = {}, best = {}, tutorial = false, found = {}, ryby = {}, stats = {flights = 0, kills = 0, rings = 0, tricks = 0, time = 0.0}}
var opt := {quality = 2, auto_quality = true, fps = 60, assist = 1, aim = 1, invert = false, sens = 1.0, sens_pitch = 1.0, sens_roll = 1.0, sens_yaw = 1.0, sens_look = 1.0, sens_fine = 0.45, fov = 62.0, shake = 1.0, blur = false, gforce = true, rumble = true, deadzone = 0.12,
	vol_master = 0.9, vol_music = 0.65, vol_sfx = 0.9, vol_voice = 1.0, subtitles = true, fullscreen = true, perf = false, view = 2, nintendo = false, pace = {}, difficulty = 1, units = 0, update = true,
	split_side = 0, split_quality = 1, split_view = 1, duo = {}, duo_seats = [], wingman = true, last_kill = true, provoz = true}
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

## Krajiny leží v samostatných souborech vedle programu; při spuštění z projektu žádné nejsou.
## Připojují se před načtením první scény.
func _init() -> void: _oblasti()

func _oblasti() -> void:
	var d := OS.get_executable_path().get_base_dir()
	for f in DirAccess.get_files_at(d):
		if f.begins_with("oblast_") and f.ends_with(".pck") and not ProjectSettings.load_resource_pack(d + "/" + f, false): push_error("Soubor krajiny nejde otevřít: " + f)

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
	if into.has("owned"):
		# letouny bez ceny patří do hangáru i se starším postupem
		for q: Dictionary in Planes.PLAYER: if q.price == 0 and not q.id in into.owned: into.owned.append(q.id)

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

## Splněná denní výzva: počet dní v řadě a úklid starých záznamů
func daily_done(day: String) -> int:
	var d: Dictionary = save.get("daily", {last = "", streak = 0})
	if d.last != day:
		var gap := Time.get_unix_time_from_datetime_string(day) - Time.get_unix_time_from_datetime_string(d.last) if d.last != "" else 0
		d.streak = int(d.streak) + 1 if gap > 0 and gap < 100000 else 1
		d.last = day
	save.daily = d
	for k: String in save.best.keys():
		if k.begins_with("den_") and k != "den_" + day:
			save.best.erase(k)
			save.medals.erase(k)
			DirAccess.remove_absolute("user://duch_%s.bin" % k)
	return d.streak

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
	for v: Viewport in (views if not views.is_empty() else [get_viewport()] as Array[Viewport]): _apply_view(v)
	# větší dosah stínů potřebuje větší mapu, jinak by byly hrubší
	RenderingServer.directional_shadow_atlas_set_size(maxi([1024, 2048, 2048, 4096][quality()], 4096 if quality() >= 2 and detail() >= 1 else 1024), true)

## Při hře dvou platí vlastní nastavení grafiky, hra jednoho zůstává beze změny
var duo := false
var views: Array[Viewport] = []
func quality() -> int: return opt.split_quality if duo else opt.quality
func detail() -> int: return opt.split_view if duo else opt.view

func _apply_view(v: Viewport) -> void:
	var q := quality()
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
	v.scaling_3d_scale = [0.50, 0.59, 0.67, 0.77][q]
	v.fsr_sharpness = 0.12 # menší číslo = ostřejší
	if args.has("nofsr"):
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		v.scaling_3d_scale = 1.0
	v.use_debanding = true
	v.mesh_lod_threshold = [3.0, 2.0, 1.0, 1.0][q]
	v.positional_shadow_atlas_size = 1024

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
		wing = [_btn(JOY_BUTTON_RIGHT_STICK)], order_0 = [_key(KEY_1)], order_1 = [_key(KEY_2)], order_2 = [_key(KEY_3)],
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

## fine: 0 = výchylka přímo úměrná, 1 = kolem středu velmi jemná; plná výchylka zůstává stejná
func _curve(v: float, fine := 0.45) -> float:
	var d: float = opt.deadzone
	var a := absf(v)
	if a < d: return 0.0
	a = (a - d) / (1.0 - d)
	return signf(v) * (a * (1.0 - fine) + a * a * a * fine)

## Páčka přepočtená podle nastavené citlivosti osy: pitch, roll nebo look
func _sens(v: float, ax: String) -> float:
	var k: float = opt["sens_" + ax] * (opt.sens if ax != "look" else 1.0)
	return clampf(_curve(v, opt.sens_fine) * k, -1.0, 1.0)

var resumed := -100
## Ovladač jednoho hráče: -1 cokoli připojeného, -2 klávesnice, jinak konkrétní gamepad
const PAD_AXIS := {pitch = JOY_AXIS_LEFT_Y, roll = JOY_AXIS_LEFT_X, look_x = JOY_AXIS_RIGHT_X, look_y = JOY_AXIS_RIGHT_Y}
const PAD_BTN := {missile = JOY_BUTTON_A, flare = JOY_BUTTON_B, target = JOY_BUTTON_X, smoke = JOY_BUTTON_Y, camera = JOY_BUTTON_DPAD_RIGHT, brake = JOY_BUTTON_LEFT_STICK, wing = JOY_BUTTON_RIGHT_STICK}
const SWAP := {missile = JOY_BUTTON_B, flare = JOY_BUTTON_A, target = JOY_BUTTON_Y, smoke = JOY_BUTTON_X}
func _dev_btn(dev: int, a: String, nin: bool) -> bool:
	if dev == -2:
		for e in InputMap.action_get_events(a):
			if e is InputEventKey and Input.is_physical_key_pressed((e as InputEventKey).physical_keycode): return true
		return false
	return Input.is_joy_button_pressed(dev, SWAP[a] if nin and SWAP.has(a) else PAD_BTN[a])

func _dev_axis(dev: int, neg: String, pos: String, ax: String) -> float:
	if dev == -2: return float(_dev_btn(-2, pos, false)) - float(_dev_btn(-2, neg, false))
	return Input.get_joy_axis(dev, PAD_AXIS[ax])

func _read_dev(dev: int, pf: Dictionary, held: Dictionary) -> Dictionary:
	var nin: bool = pf.get("nintendo", false)
	var p := _sens(_dev_axis(dev, "pitch_down", "pitch_up", "pitch"), "pitch")
	if pf.get("invert", false): p = -p
	var r := {pitch = p, roll = _sens(_dev_axis(dev, "roll_left", "roll_right", "roll"), "roll"),
		look = Vector2(_sens(_dev_axis(dev, "look_left", "look_right", "look_x"), "look"), _sens(_dev_axis(dev, "look_up", "look_down", "look_y"), "look"))}
	if dev == -2:
		r.yaw = _dev_axis(-2, "yaw_left", "yaw_right", "")
		r.throttle = _dev_axis(-2, "throttle_down", "throttle_up", "")
		r.fire = _dev_btn(-2, "fire", false)
		r.boost = _dev_btn(-2, "boost", false)
	else:
		r.yaw = float(Input.is_joy_button_pressed(dev, JOY_BUTTON_RIGHT_SHOULDER)) - float(Input.is_joy_button_pressed(dev, JOY_BUTTON_LEFT_SHOULDER))
		r.throttle = float(Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_UP)) - float(Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_DOWN))
		r.fire = Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > 0.35
		r.boost = Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT) > 0.35
	r.yaw *= opt.sens_yaw
	r.brake = _dev_btn(dev, "brake", nin)
	r.wing = dev != -2 and _dev_btn(dev, "wing", nin)
	r.order = -1
	if dev == -2:
		for k in 3:
			var on := _dev_btn(-2, "order_%d" % k, false)
			if on and not held.get("o%d" % k, false): r.order = k
			held["o%d" % k] = on
	var fresh := Engine.get_process_frames() - resumed < 4
	for a: String in ["missile", "flare", "target", "camera", "smoke"]:
		var on := _dev_btn(dev, a, nin)
		r[a] = on and not held.get(a, false) and not fresh
		held[a] = on
	if fresh: r.fire = false
	return r

func read_flight(dev := -1, prefs := {}, held := {}) -> Dictionary:
	if dev != -1: return _read_dev(dev, prefs, held)
	var p := _sens(Input.get_axis("pitch_down", "pitch_up"), "pitch")
	if opt.invert: p = -p
	if Input.is_action_just_pressed("smoke"): _smoke = true
	var r := {
		pitch = p, roll = _sens(Input.get_axis("roll_left", "roll_right"), "roll"),
		yaw = Input.get_axis("yaw_left", "yaw_right") * opt.sens_yaw, throttle = Input.get_axis("throttle_down", "throttle_up"),
		fire = Input.is_action_pressed("fire"), boost = Input.is_action_pressed("boost"), brake = Input.is_action_pressed("brake"),
		missile = Input.is_action_just_pressed("missile"), flare = Input.is_action_just_pressed("flare"), target = Input.is_action_just_pressed("target"),
		camera = Input.is_action_just_pressed("camera"), smoke = _smoke,
		wing = Input.is_action_pressed("wing"), order = 0 if Input.is_action_just_pressed("order_0") else (1 if Input.is_action_just_pressed("order_1") else (2 if Input.is_action_just_pressed("order_2") else -1)),
		look = Vector2(_sens(Input.get_axis("look_left", "look_right"), "look"), _sens(Input.get_axis("look_up", "look_down"), "look")),
	}
	_smoke = false
	# stisk, který zavřel nabídku, nesmí zároveň odpálit raketu nebo světlici
	if Engine.get_process_frames() - resumed < 4:
		r.missile = false; r.flare = false; r.target = false; r.camera = false; r.fire = false
	return r

## Popisek ovladače pro nápovědu
func glyph(a: String) -> String:
	var pad := {fire = "RT", boost = "LT", missile = "A", flare = "B", target = "X", smoke = "Y", yaw = "LB / RB", throttle = "kříž nahoru / dolů", brake = "stisk levé páčky", wing = "stisk pravé páčky", stick = "levá páčka", look = "pravá páčka", pause = "Menu", camera = "kříž vpravo", photo = "kříž vlevo", accept = "A", back = "B", tabs = "LB / RB"}
	var kb := {fire = "mezerník", boost = "Shift", missile = "F", flare = "C", target = "T", smoke = "G", yaw = "Q / E", throttle = "R / V", brake = "X", wing = "1 / 2 / 3", stick = "W A S D", look = "I J K L", pause = "Esc", camera = "B", photo = "P", accept = "Enter", back = "Esc", tabs = "Q / E"}
	if using_pad and opt.nintendo: pad.merge({fire = "ZR", boost = "ZL", yaw = "L / R", tabs = "L / R", pause = "+"}, true)
	return (pad if using_pad else kb).get(a, a)

func rumble(weak: float, strong: float, t: float, dev := -1) -> void:
	if not opt.rumble or dev == -2: return
	if dev >= 0:
		Input.start_joy_vibration(dev, weak, strong, t)
		return
	if not using_pad: return
	for d in Input.get_connected_joypads(): Input.start_joy_vibration(d, weak, strong, t)

## Engine se při ukončování výjimečně zasekne ve vlastních vláknech. Uložené už je všechno,
## proto systém proces po 15 sekundách zavře, pokud pod stejným číslem pořád běží tahle hra.
func _exit_tree() -> void:
	if OS.get_name() != "Linux" or not (OS.has_feature("template") or args.has("pojistka")): return
	OS.create_process("/bin/sh", ["-c", "sleep %d; [ \"$(readlink /proc/$1/exe)\" = \"$2\" ] && kill -9 $1" % (3 if args.has("pojistka") else 15), "sh", str(OS.get_process_id()), OS.get_executable_path()])
