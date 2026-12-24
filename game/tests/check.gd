extends Node3D
## Přeloží všechny skripty a shadery.
func _ready() -> void:
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			var s: GDScript = load("res://scripts/" + f)
			if s == null or not s.can_instantiate(): print("CHYBA ", f)
	print("kontrola hotova")
	get_tree().quit()
