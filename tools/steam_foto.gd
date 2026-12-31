extends Node
## Vyfotí titulní scénu a nápis pro tools/steam.py: SC=$PWD/tools/steam_foto.gd VEN=<složka> xvfb-run godot --path game -s ../tools/zkousky/boot.gd
func _ready() -> void:
	var O := OS.get_environment("VEN") + "/"; var Gm = get_node("/root/Game"); Gm.set_meta("titul_videt", true); Gm.test = true
	var v := SubViewport.new(); v.size = Vector2i(1200, 1800); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_4X; add_child(v)
	var t = load("res://scripts/titul.gd").new(); v.add_child(t); await get_tree().process_frame; t._ui.visible = false
	for q in [["svisle", Vector2i(1200, 1800)], ["vodorovne", Vector2i(1840, 860)], ["siroke", Vector2i(2880, 930)]]:
		v.size = q[1]; for i in 14: await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png(O + q[0] + ".png"); print("FOTO ", q[0])
	t.queue_free(); await get_tree().process_frame; v.transparent_bg = true; v.own_world_3d = true
	for rad in [["logo1", ["Ztracené barvy"], Vector2i(2000, 460)], ["logo2", ["Ztracené", "barvy"], Vector2i(1300, 700)]]:
		v.size = rad[2]; var c := Control.new(); v.add_child(c); c.size = Vector2(rad[2]); var vb := VBoxContainer.new(); c.add_child(vb); vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); vb.alignment = BoxContainer.ALIGNMENT_CENTER; vb.add_theme_constant_override("separation", -90); var i := 0
		for slovo in rad[1]:
			var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 0); vb.add_child(h)
			for ch in slovo: var l = Ui.outlined(Ui.label(ch, 240, Color.from_hsv(fmod(.98 + i * .072, 1.0), .72, .88 if i != 3 else .8), Ui.title()), 46, Color(1, .98, .90)); h.add_child(l); i += 1
			i += 1
		for k in 6: await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png(O + rad[0] + ".png"); c.queue_free(); await get_tree().process_frame; print("FOTO ", rad[0])
	get_tree().quit()
