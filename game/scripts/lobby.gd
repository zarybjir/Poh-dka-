class_name Lobby
extends Control
## Přiřazení ovladačů: hráč se přidá stiskem tlačítka na kterémkoli gamepadu nebo na klávesnici.
## Každý ovladač pak mění jen kartu svého hráče.

signal done(seats: Array)
signal closed

const NONE := -9
var need := 2
var paused := false # výběr otevřený z pauzy: letoun už se nemění
var team := [0, 1]
var slots: Array[Dictionary] = []
var note := ""
var _axis := {}
var _box: Array[VBoxContainer] = []
var _go := -1.0
var _born := 0

static func fresh_slot(i: int) -> Dictionary:
	var sv: Array = Game.opt.duo_seats
	var d := {dev = NONE, plane = "p2", paint = [2, 4][i], invert = false, nintendo = false, ready = false, row = 0}
	if i < sv.size() and sv[i] is Dictionary:
		for k: String in ["plane", "paint", "invert"]:
			if sv[i].has(k): d[k] = int(sv[i][k]) if k == "paint" else sv[i][k]
	return d

static func dev_name(d: int) -> String:
	if d == NONE: return ""
	if d == -2: return "Klávesnice"
	var n := Input.get_joy_name(d)
	return "%s  (%d)" % [n if n != "" else "Gamepad", d + 1]

static func is_nintendo(d: int) -> bool:
	var n := Input.get_joy_name(d).to_lower()
	for k: String in ["nintendo", "switch", "joy-con", "joycon"]: if n.contains(k): return true
	return n.begins_with("pro controller")

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_born = Time.get_ticks_msec()
	if slots.is_empty(): for i in need: slots.append(fresh_slot(i))
	for i in need:
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", Style.box(Color(0.02, 0.03, 0.04, 0.84), 36, Battle.COL[team[i]] if need > 1 else Style.ACC, 4))
		pc.position = Vector2(110 + i * 870, 230)
		pc.custom_minimum_size = Vector2(810, 640)
		add_child(pc)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		pc.add_child(v)
		_box.append(v)
	refresh()

func rows(i: int) -> Array:
	var r := []
	if not paused: r = [["plane", "Letoun", Planes.stats(slots[i].plane, {}).name], ["paint", "Barva", Planes.PAINTS[slots[i].paint][0]]]
	r.append(["invert", "Osa Y", "Obrácená" if slots[i].invert else "Běžná"])
	if slots[i].dev >= 0: r.append(["nintendo", "Tlačítka", "Nintendo" if slots[i].nintendo else "Xbox"])
	if need > 1: r.append(["swap", "Část obrazovky", (["Levá", "Pravá"] if Game.opt.split_side == 1 else ["Horní", "Dolní"])[i]])
	return r

func refresh() -> void:
	for i in need:
		var v := _box[i]
		for c in v.get_children():
			v.remove_child(c)
			c.queue_free()
		var s := slots[i]
		var h := HBoxContainer.new()
		var a := Style.label("Hráč %d" % (i + 1) if need > 1 else "Hráč", 52, Style.INK, 600)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		if need > 1: h.add_child(Style.label(Battle.TEAM[team[i]], 32, Battle.COL[team[i]]))
		v.add_child(h)
		if s.dev == NONE:
			var l := Style.label("Volné místo\n\nPřidání hráče: tlačítko A na kterémkoli ovladači nebo Enter na klávesnici", 34, Style.DIM)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 730
			v.add_child(l)
			continue
		v.add_child(Style.label(dev_name(s.dev), 30, Style.DIM))
		var sp := Control.new()
		sp.custom_minimum_size.y = 14
		v.add_child(sp)
		var rs := rows(i)
		s.row = clampi(s.row, 0, rs.size() - 1)
		for k in rs.size():
			var on: bool = k == s.row and not s.ready
			var pc := PanelContainer.new()
			pc.add_theme_stylebox_override("panel", Style.box(Style.ACC if on else Color(1, 1, 1, 0.05), 14))
			var hb := HBoxContainer.new()
			var col := Color(0.05, 0.06, 0.07) if on else Style.INK
			var n := Style.label(rs[k][1], 32, col)
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(n)
			hb.add_child(Style.label(("‹   %s   ›" if on else "%s") % rs[k][2], 32, col))
			pc.add_child(hb)
			v.add_child(pc)
		var e := Style.label("Připraven" if s.ready else "Potvrzení tlačítkem %s" % ("Enter" if s.dev == -2 else "A"), 38, Style.GRN if s.ready else Style.DIM, 600)
		v.add_child(e)

func _slot(dev: int) -> int:
	for i in need: if slots[i].dev == dev: return i
	return -1

func join(dev: int) -> void:
	for i in need:
		if slots[i].dev != NONE: continue
		slots[i].dev = dev
		slots[i].ready = false
		slots[i].nintendo = dev >= 0 and is_nintendo(dev)
		Sfx.play("ui_select")
		refresh()
		return

func lost(dev: int) -> void:
	var i := _slot(dev)
	if i < 0: return
	slots[i].dev = NONE
	slots[i].ready = false
	refresh()

func act(dev: int, a: String) -> void:
	var i := _slot(dev)
	if i < 0:
		if a == "ok": join(dev)
		elif a == "back": closed.emit()
		return
	var s := slots[i]
	match a:
		"ok":
			s.ready = not s.ready
			Sfx.play("ui_select")
		"back":
			Sfx.play("ui_back")
			if s.ready: s.ready = false
			elif paused and _others_free(i): closed.emit()
			else: s.dev = NONE
		"up", "down":
			if s.ready: return
			s.row = posmod(s.row + (1 if a == "down" else -1), rows(i).size())
			Sfx.play("ui_move")
		"left", "right":
			if s.ready: return
			_change(i, rows(i)[s.row][0], 1 if a == "right" else -1)
			Sfx.play("ui_move")
	refresh()

func _others_free(i: int) -> bool:
	for k in need: if k != i and slots[k].dev == NONE: return false
	return true

func _change(i: int, k: String, d: int) -> void:
	var s := slots[i]
	match k:
		"plane":
			var ids := Planes.PLAYER.map(func(p: Dictionary) -> String: return p.id)
			s.plane = ids[posmod(ids.find(s.plane) + d, ids.size())]
		"paint": s.paint = posmod(s.paint + d, Planes.PAINTS.size())
		"invert", "nintendo": s[k] = not s[k]
		"swap":
			var o := 1 - i
			if paused:
				for q: String in ["dev", "invert", "nintendo", "ready", "row"]:
					var x: Variant = slots[i][q]
					slots[i][q] = slots[o][q]
					slots[o][q] = x
			else:
				var x := slots[i]
				slots[i] = slots[o]
				slots[o] = x

func _input(e: InputEvent) -> void:
	if Time.get_ticks_msec() - _born < 250: # stisk, který obrazovku otevřel
		return
	if e is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if not e.pressed: return
		var i := _slot(e.device)
		var nin: bool = slots[i].nintendo if i >= 0 else is_nintendo(e.device)
		match e.button_index:
			JOY_BUTTON_A: act(e.device, "back" if nin else "ok")
			JOY_BUTTON_B: act(e.device, "ok" if nin else "back")
			JOY_BUTTON_START: act(e.device, "ok")
			JOY_BUTTON_DPAD_UP: act(e.device, "up")
			JOY_BUTTON_DPAD_DOWN: act(e.device, "down")
			JOY_BUTTON_DPAD_LEFT: act(e.device, "left")
			JOY_BUTTON_DPAD_RIGHT: act(e.device, "right")
	elif e is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if not e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] or _slot(e.device) < 0: return
		var key := "%d_%d" % [e.device, e.axis]
		var was: int = _axis.get(key, 0)
		var now := 0 if absf(e.axis_value) < (0.35 if was != 0 else 0.6) else int(signf(e.axis_value))
		_axis[key] = now
		if now != was and now != 0: act(e.device, (["left", "right"] if e.axis == JOY_AXIS_LEFT_X else ["up", "down"])[int(now > 0)])
	elif e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo: return
		var a: String = {KEY_ENTER: "ok", KEY_KP_ENTER: "ok", KEY_SPACE: "ok", KEY_ESCAPE: "back", KEY_UP: "up", KEY_W: "up", KEY_DOWN: "down", KEY_S: "down", KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right"}.get(e.physical_keycode if e.physical_keycode else e.keycode, "")
		if a != "": act(-2, a)

func _process(dt: float) -> void:
	var all := slots.all(func(s: Dictionary) -> bool: return s.ready and s.dev != NONE)
	if not all:
		_go = -1.0
		return
	if _go < 0.0: _go = 0.5
	_go -= dt
	if _go > 0.0: return
	set_process(false)
	set_process_input(false)
	if not paused:
		Game.opt.duo_seats = slots.map(func(s: Dictionary) -> Dictionary: return {plane = s.plane, paint = s.paint, invert = s.invert})
		Game.store()
	done.emit(slots)
