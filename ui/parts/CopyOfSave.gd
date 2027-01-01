class_name CopyOfSave extends RefCounted
## Asks where a copy of the save should go, or which one to open, with the file window of the device. Where there is none the copies
## lie in a folder of the game. done is called with the words to show; for open also with whether it worked.


static func keep(done: Callable) -> void:
	var name: String = SaveCopy.name_for(GameState.session)
	var to: Callable = func(path: String) -> void:
		var wrong: String = SaveCopy.make(GameState.slot, path)
		done.call(wrong if wrong != "" else "Saved as %s. It opens on any device with this version." % path.get_file())
	if _asks(name, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, to):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveCopy.FOLDER))
	to.call(SaveCopy.FOLDER.path_join(name))


static func open(done: Callable) -> void:
	var from: Callable = func(path: String) -> void:
		var wrong: String = SaveCopy.take(path, GameState.slot)
		done.call(wrong, wrong == "")
	if _asks("", DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, from):
		return
	var newest: String = ""
	var at: int = 0
	for f: String in DirAccess.get_files_at(SaveCopy.FOLDER) if DirAccess.dir_exists_absolute(SaveCopy.FOLDER) else PackedStringArray():
		var path: String = SaveCopy.FOLDER.path_join(f)
		if f.ends_with(SaveCopy.ENDING) and FileAccess.get_modified_time(path) >= at:
			at = FileAccess.get_modified_time(path)
			newest = path
	if newest == "":
		done.call("No copy was found in the game's folder.", false)
	else:
		from.call(newest)


static func _asks(name: String, mode: DisplayServer.FileDialogMode, then: Callable) -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		return false
	return DisplayServer.file_dialog_show("A copy of the save", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), name, false, mode, PackedStringArray(["*.%s" % SaveCopy.ENDING]),
		func(ok: bool, paths: PackedStringArray, _filter: int) -> void:
			if ok and not paths.is_empty():
				then.call(paths[0])) == OK
