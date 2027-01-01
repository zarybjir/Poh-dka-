class_name Vstup
## Ovládání jednoho hráče. d: "vse" = cokoli připojeného (hra pro jednoho), "joy0"… = ovladač, "kb1" a "kb2" = půlky klávesnice, "sim" = zkouška.
const B := {"skok": [JOY_BUTTON_A], "drep": [JOY_BUTTON_B], "stetec": [JOY_BUTTON_X], "pouzit": [JOY_BUTTON_Y], "paleta": [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER], "pauza": [JOY_BUTTON_START], "vlevo": [JOY_BUTTON_DPAD_LEFT], "vpravo": [JOY_BUTTON_DPAD_RIGHT], "nahoru": [JOY_BUTTON_DPAD_UP], "dolu": [JOY_BUTTON_DPAD_DOWN]}
const K1 := {"skok": [KEY_SPACE], "drep": [KEY_CTRL, KEY_C], "stetec": [KEY_F], "pouzit": [KEY_E], "paleta": [KEY_Q], "vlevo": [KEY_A], "vpravo": [KEY_D], "nahoru": [KEY_W], "dolu": [KEY_S]}
const K2 := {"skok": [KEY_ENTER, KEY_KP_0, KEY_KP_ENTER], "drep": [KEY_MINUS, KEY_KP_3], "stetec": [KEY_PERIOD, KEY_KP_1], "pouzit": [KEY_COMMA, KEY_KP_2], "paleta": [KEY_SLASH, KEY_KP_5], "vlevo": [KEY_LEFT], "vpravo": [KEY_RIGHT], "nahoru": [KEY_UP], "dolu": [KEY_DOWN]}
var d := "vse"
var sim := {}
var _ted := {}
var _pred := {}
func _init(dev := "vse") -> void: d = dev
## spoust = počítají se i spouště, jen v nabídkách ne.
static func stisk(dev: String, a: String, spoust := true) -> bool:
	if dev == "dotyk": return Dotyk.drzene.get(a, false)
	if dev.begins_with("joy"):
		var j := int(dev.trim_prefix("joy")); for q in B.get(a, []): if Input.is_joy_button_pressed(j, Game.fyz(j, q)): return true
		return spoust and (a == "stetec" and Input.get_joy_axis(j, JOY_AXIS_TRIGGER_RIGHT) > .5 or a == "drep" and Input.get_joy_axis(j, JOY_AXIS_TRIGGER_LEFT) > .5)
	for q in (K1 if dev == "kb1" else K2).get(a, []): if Input.is_physical_key_pressed(q): return true
	return false
static func smer(dev: String) -> Vector2:
	if dev == "dotyk": return Dotyk.smer
	var v := Vector2(float(stisk(dev, "vpravo")) - float(stisk(dev, "vlevo")), float(stisk(dev, "dolu")) - float(stisk(dev, "nahoru")))
	if dev.begins_with("joy"):
		var j := int(dev.trim_prefix("joy")); var s := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
		if s.length() > .2: v += s.normalized() * (s.length() - .2) / .8
	return v.limit_length(1.0)
## Všechna zařízení, která se můžou přidat.
static func zarizeni() -> Array:
	var a := Input.get_connected_joypads().map(func(j): return "joy%d" % j); if Game.posledni.begins_with("joy") and not Game.posledni in a: a.append(Game.posledni)
	for q in zkusebni: if not q in a: a.append(q)
	a.sort(); return a + (["dotyk"] if Game.mobil else ["kb1", "kb2"])
static var zkusebni := []      # ovladače, které jen předstírá zkouška
## Název zařízení pro nabídky.
static func nazev(dev: String) -> String:
	match dev:
		"vse": return "cokoli připojeného"
		"dotyk": return "dotyková obrazovka"
		"kb1": return "klávesnice, WASD"
		"kb2": return "klávesnice, šipky"
	if not dev.begins_with("joy"): return dev
	var j := int(dev.trim_prefix("joy")); var n: String = Game.jmeno_ovl(j); return "%d. %s" % [j + 1, n if n.length() < 27 else n.left(25) + "…"]
## Drží někdo na zařízení cokoli?
static func zije(dev: String) -> bool:
	if smer(dev).length() > .5: return true
	for a in K1: if stisk(dev, a): return true
	return false
func tick() -> void:
	if d == "vse": return
	_pred = _ted; _ted = {}
	for a in ["skok", "drep", "stetec", "pouzit", "paleta"]: _ted[a] = sim.get(a, false) if d == "sim" else stisk(d, a)
func drzi(a: String) -> bool: return Input.is_action_pressed(a) if d == "vse" else _ted.get(a, false)
func ted(a: String) -> bool: return Input.is_action_just_pressed(a) if d == "vse" else _ted.get(a, false) and not _pred.get(a, false)
func pohyb() -> Vector2:
	if d == "vse": return Input.get_vector("vlevo", "vpravo", "nahoru", "dolu", .2)
	return sim.get("smer", Vector2.ZERO) if d == "sim" else smer(d)
## Rozhlížení pravou páčkou, nahoru je kladné y.
func pohled() -> Vector2:
	if d == "vse": return Input.get_vector("pohled_l", "pohled_p", "pohled_d", "pohled_n", 0.0)
	if not d.begins_with("joy"): return Vector2.ZERO
	var j := int(d.trim_prefix("joy")); return Vector2(Input.get_joy_axis(j, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(j, JOY_AXIS_RIGHT_Y)).limit_length(1.0)
## Co je na klávese natištěné: na české klávesnici leží = a - jinde než na anglické.
static func znak(k: int) -> String:
	var z := int(DisplayServer.keyboard_get_label_from_physical(k)) if DisplayServer.get_name() != "headless" else k; if z <= 32 or z > 0x2ff: z = k
	return "–" if z == KEY_MINUS else String.chr(z)
func popisek(a: String) -> String:
	if d == "vse" or d == "dotyk": return Dotyk.SLOVA.get(a, a) if d == "dotyk" else Game.key(a)
	if d == "kb1": return {"skok": "Mezerník", "drep": "Ctrl", "stetec": "F", "pouzit": "E", "paleta": "Q"}.get(a, a)
	if d == "kb2": return "Enter" if a == "skok" else znak(K2[a][0]) if K2.has(a) else a
	return Game.pismeno(a, int(d.trim_prefix("joy")))
