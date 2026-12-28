extends SceneTree
## Zabalí každou krajinu z game/regions do vlastního souboru oblast_<id>.pck.
## godot --headless --path game --script <tento soubor> -- SLOŽKA      (vyžaduje hotový import)

func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var bad := 0
	for id in DirAccess.get_directories_at("res://regions"):
		var d := "res://regions/" + id + "/"
		if not FileAccess.file_exists(d + "meta.json"): continue
		var p := PCKPacker.new()
		var n := 0
		if p.pck_start(out + "/oblast_" + id + ".pck") != OK: bad += 1
		for f in DirAccess.get_files_at(d):
			var add: Array = []
			if f.ends_with(".import"):
				var c := ConfigFile.new()
				c.load(d + f)
				add.append(d + f)
				add.append_array(c.get_value("deps", "dest_files", []))
			elif f.get_extension() in ["zst", "bin", "json", "txt"]: add.append(d + f)
			elif not FileAccess.file_exists(d + f + ".import"): printerr("Nezařazený soubor ", d + f)
			for a: String in add:
				if not FileAccess.file_exists(a) or p.add_file(a, ProjectSettings.globalize_path(a)) != OK:
					printerr("Chybí ", a)
					bad += 1
				n += 1
		if p.flush() != OK: bad += 1
		print("oblast_%s.pck: %d souborů, %.1f MB" % [id, n, FileAccess.get_size(out + "/oblast_" + id + ".pck") / 1e6])
	quit(1 if bad else 0)
