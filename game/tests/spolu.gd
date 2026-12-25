extends Node
## Snímky hry pro víc hráčů: výběr postav, tři hráči v úrovni, bublina, plácnutí.
func _ready() -> void:
	var o: String = Game.args.snimky; var t := Titul.new(); add_child(t); await get_tree().create_timer(.6).timeout; var v := Vyber.new(); t._ui.add_child(v); await get_tree().process_frame
	v.hr = [{"h": "lucinka", "d": "joy0"}, {"h": "kubik", "d": "joy1"}, {"h": "anicka", "d": "kb1"}]; v._obnov("kubik"); await _s(o + "/1.jpg", .6); t.queue_free()
	Game.hraci = [{"h": "lucinka", "d": "sim"}, {"h": "kubik", "d": "sim"}, {"h": "anicka", "d": "sim"}]; var l := Main.make(Game.args.get("lvl", "u13")); l.prepare(); add_child(l); await _s(o + "/2.jpg", 1.2)
	var h := l.hraci; h[1]._za = null; h[0].vst.sim.smer = Vector2(.7, .7); await get_tree().create_timer(.9).timeout; h[0].vst.sim.smer = Vector2.ZERO; h[1].za(h[0], true); h[2].global_position = h[0].global_position + Vector3(.9, 0, .3); h[2].hearts = 2; h[2].set_color("o"); await _s(o + "/3.jpg", .8); await get_tree().create_timer(3.0).timeout; h[0]._placni(); await _s(o + "/4.jpg", .15); get_tree().quit()
func _s(p: String, w: float) -> void: await get_tree().create_timer(w).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(p, .9)
