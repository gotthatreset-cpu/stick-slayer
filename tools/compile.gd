extends Node
## Loads every script and scene there is, so that a mistake in one that the
## game has not reached yet is found now.
##
##   godot --headless --path . res://scenes/test/compile.tscn

func _ready() -> void:
	var bad := 0
	var all := _under("res://autoload") + _under("res://scripts") \
		+ _under("res://tools") + _under("res://scenes")
	for path: String in all:
		var thing := load(path)
		if thing == null or (thing is GDScript and not (thing as GDScript).can_instantiate()):
			print("BAD ", path)
			bad += 1
	print("%d scripts ok, %d bad" % [all.size() - bad, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _under(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "tscn"]:
			found.append(folder + "/" + file)
	for next: String in DirAccess.get_directories_at(folder):
		found.append_array(_under(folder + "/" + next))
	return found
