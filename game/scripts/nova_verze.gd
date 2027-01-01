class_name NovaVerze
extends Control
## Nová verze při startu: titul počká na odpověď serveru, při stahování ukáže ukazatel a pak se spustí nová verze. Tlačítkem jde hrát hned.
const HLEDAT := 5.0       # nejdéle tolik sekund čeká titul na odpověď
const STOJI := 15.0       # tolik sekund bez postupu a hraje se dál se starou
var _t := 0.0
var _po := 0.0            # naposledy viděný podíl
var _bez := 0.0           # jak dlouho se nic nestáhlo
var _tx := Ui.label("Hledá se nová verze", 46)
var _li := ProgressBar.new()
var _pa := PanelContainer.new()
var _bt: Button
var _konec := -1.0
signal hotovo             # zavřeno, hraje se dál
func _ready() -> void:
	Ui.full(self); mouse_filter = Control.MOUSE_FILTER_STOP; var v := Ui.vbox(22); _pa.add_child(v); _tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(_tx)
	_li.custom_minimum_size = Vector2(820, 44); _li.max_value = 1.0; _li.show_percentage = false; for q in [["background", Color(.27, .16, .27, .22)], ["fill", Color("ff9d3c")]]: var s := StyleBoxFlat.new(); s.bg_color = q[1]; s.set_corner_radius_all(20); _li.add_theme_stylebox_override(q[0], s)
	v.add_child(_li); _li.visible = false; _bt = Ui.button("Hrát hned", _zavri); _bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(_bt); _bt.visible = false; Ui.center(self, _pa); _pa.modulate.a = 0.0
func _process(dt: float) -> void:
	_t += dt; if _konec >= 0.0: _konec -= dt; if _konec < 0.0: set_process(false); Aktualizace.znovu()
	if _konec >= 0.0: return
	_pa.modulate.a = move_toward(_pa.modulate.a, 1.0 if _t > .7 else 0.0, dt * 4.0); var s := Aktualizace.stav(); var c: String = s[0] if s else ""
	if Aktualizace.pripravena(): _tx.text = "Spouští se nová verze"; _li.visible = true; _li.value = 1.0; _bt.visible = false; _pa.modulate.a = 1.0; _konec = 1.0; return
	if c in ["stahovani", "rozbaleni"] and Aktualizace.bezi():
		var p := Aktualizace.podil(); _bez = 0.0 if p > _po or c == "rozbaleni" else _bez + dt; _po = maxf(_po, p); _li.visible = true; _li.value = p; _tx.text = "Stahuje se nová verze   %d %%" % int(p * 100.0) if c == "stahovani" else "Připravuje se nová verze"
		if not _bt.visible: _bt.visible = true; _bt.grab_focus()
		if _bez > STOJI: _zavri()
	elif c in ["aktualni", "bez-spojeni", "malo-mista"] or _t > HLEDAT or _t > 1.0 and not Aktualizace.bezi(): _zavri()
func _zavri() -> void:
	if not is_processing(): return
	set_process(false); hotovo.emit(); queue_free()
