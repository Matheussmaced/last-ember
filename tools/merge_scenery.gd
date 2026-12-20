## Junta os metadados gerados pelas partes do render_scenery.
extends SceneTree

func _initialize() -> void:
	var dir := "res://assets/scenery/"
	var meta := {}
	if FileAccess.file_exists(dir + "scenery.json"):
		meta = JSON.parse_string(FileAccess.get_file_as_string(dir + "scenery.json"))
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("part_") and f.ends_with(".json"):
			meta.merge(JSON.parse_string(FileAccess.get_file_as_string(dir + f)), true)
			DirAccess.remove_absolute(dir + f)
	var o := FileAccess.open(dir + "scenery.json", FileAccess.WRITE)
	o.store_string(JSON.stringify(meta, "\t"))
	print("sprites de cenário: ", meta.size())
	quit()
