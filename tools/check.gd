extends Node
## Compiles every script and exits: godot --headless --path . res://tools/check.tscn
func _ready() -> void:
	for d in ["core", "char", "combat", "world", "ui", ""]: for f in DirAccess.get_files_at("res://scripts/" + d): if f.ends_with(".gd"): load("res://scripts/%s/%s" % [d, f] if d else "res://scripts/" + f)
	get_tree().quit()
