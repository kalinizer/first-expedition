extends SceneTree
## Loads every script and scene, so a typo anywhere fails the build even if no test touches that file.


func _initialize() -> void:
	var bad: int = 0
	for path: String in _walk("res://"):
		var r: Resource = load(path)
		if r == null or (r is GDScript and not (r as GDScript).can_instantiate()):
			bad += 1
			printerr("BROKEN ", path)
	print("checked, %d broken" % bad)
	quit(1 if bad > 0 else 0)


func _walk(dir: String) -> Array[String]:
	var out: Array[String] = []
	for d: String in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			out.append_array(_walk(dir.path_join(d)))
	for f: String in DirAccess.get_files_at(dir):
		if f.get_extension() in ["gd", "tscn", "gdshader"]:
			out.append(dir.path_join(f))
	return out
