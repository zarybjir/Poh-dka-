class_name Navod
extends PanelContainer
## Jak se hraje: obrázkový přehled toho, co učí První kroky. Vybranou kartu Jiskra přečte.
const KARTY := [["skok", "Skok", "skok"], ["drep", "Plazení", "drep"], ["stetec", "Kaňky", "stetec"], ["barva", "Barvení", "stetec"], ["paleta", "Míchání barev", "paleta"], ["nese", "Kaňka pomáhá", "pouzit"], ["kamarad", "Kamarád pomáhá", "pouzit"], ["rada", "Nápověda", "napoveda"]]
const VETY := {"skok": "u01_vys", "drep": "u01_drep", "stetec": "u01_kanka", "barva": "u01_houba", "paleta": "u01_paleta2", "nese": "u01_postav", "kamarad": "misto_posli", "rada": "u01_rada"}
var _tx: Label
func _init(zpet: Callable) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var v := Ui.vbox(12); add_child(v); var h := Ui.label("Jak se hraje", 60, Ui.INK, Ui.title()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h)
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 18); g.add_theme_constant_override("v_separation", 14); v.add_child(g)
	for q in KARTY:
		var b := Button.new(); b.custom_minimum_size = Vector2(372, 300); for e in [["normal", "karta"], ["focus", "karta_f"], ["hover", "karta_f"], ["pressed", "karta_f"]]: b.add_theme_stylebox_override(e[0], Ui.box(e[1], 36, 16))
		var f := "res://ui/obrazky/nav_%s.jpg" % q[0]; var t := TextureRect.new(); if ResourceLoader.exists(f): t.texture = load(f)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.position = Vector2(18, 18); t.size = Vector2(336, 196); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(t)
		var r := Ui.hbox(10); r.position = Vector2(10, 222); r.size = Vector2(352, 64); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.add_child(Ui.key(Game.key(q[2]), 46)); r.add_child(Ui.label(q[1], 34)); b.add_child(r)
		b.focus_entered.connect(func(): Zvuk.play("menu_pohyb", 1, -6); _tx.text = Zvuk.text(VETY[q[0]])); b.mouse_entered.connect(b.grab_focus); b.pressed.connect(func(): Zvuk.hush(); Zvuk.say(VETY[q[0]])); g.add_child(b)
	_tx = Ui.label("", 36, Color(.4, .28, .36)); _tx.custom_minimum_size = Vector2(1500, 100); _tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; v.add_child(_tx)
	v.add_child(Ui.button("Zpět", func(): Zvuk.hush(); zpet.call()))
