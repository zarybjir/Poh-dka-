extends SceneTree
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	await process_frame
	var s: GDScript = load(OS.get_environment("SC"))
	var n: Node = s.new(); root.add_child(n)
