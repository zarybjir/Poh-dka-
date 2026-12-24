extends Node
func _ready() -> void:
	var bad := 0
	for d in ["scripts", "scripts/veci", "scripts/nepratele", "levels"]:
		for f in DirAccess.get_files_at("res://" + d): if f.ends_with(".gd"): var s = load("res://%s/%s" % [d, f]); if s == null or not s.can_instantiate(): bad += 1; print("CHYBA ", d, "/", f)
	print("kontrola hotova, chyb ", bad); get_tree().quit(1 if bad else 0)
