class_name Report extends RefCounted
## What a tester sends when something went wrong: one zip with the account, the last lines the engine wrote down and
## a page of facts. Nothing is sent by the game. The page and the log do not name the person: their home folder is cut out.

const FOLDER: String = "user://reports"
const LOG: String = "user://logs/godot.log"
const LAST: int = 60000                    # characters of the log, the newest


## The facts, for people to read. s may be null, on the title screen.
static func facts(s: GameSession) -> String:
	var out: Array[String] = ["%s, build %s" % [Tables.word("game_title"), build()],
		"%s %s, %s" % [OS.get_name(), OS.get_version(), OS.get_processor_name()],
		"%s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name()],
		"window %s, %d frames a second" % [DisplayServer.window_get_size(), int(Engine.get_frames_per_second())]]
	if s != null:
		out.append("seed %d, %s, %s, floors cleared %d, %d alive, %d dead" % [s.root, s.difficulty, s.clock.label(), s.floors_cleared, s.heroes.size(), s.memorial.fallen.size()])
		if s.raid != null:
			out.append("in the Tower, Floor %d, %.1f seconds in" % [s.raid.bp.floor_number, s.raid.time])
	return "\n".join(out)


static func build() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "?"))


## Cuts the name of whoever is logged in out of paths.
static func anonymous(text: String) -> String:
	for key: String in ["USERPROFILE", "HOME"]:
		var home: String = OS.get_environment(key)
		if home.length() > 3:
			text = text.replace(home.replace("\\", "/"), "~").replace(home, "~")
	return text


## Writes the zip and returns its path, or "" if the disk said no.
static func write(s: GameSession, picture: Image = null) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var path: String = "%s/report-%s.zip" % [FOLDER, Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")]
	var zip: ZIPPacker = ZIPPacker.new()
	if zip.open(path) != OK:
		return ""
	var files: Dictionary = {"what-happened.txt": ("Write here what you did, and what went wrong:\n\n\n\n" + facts(s) + "\n").to_utf8_buffer()}
	if FileAccess.file_exists(LOG):
		files["log.txt"] = anonymous(FileAccess.get_file_as_string(LOG).right(LAST)).to_utf8_buffer()
	for tail: String in ["", IronmanSerializer.SEAL]:
		if FileAccess.file_exists(GameState.slot + tail):
			files["account.sav" + tail] = FileAccess.get_file_as_bytes(GameState.slot + tail)
	if picture != null:
		files["screen.png"] = picture.save_png_to_buffer()
	for name: String in files:
		if zip.start_file(name) != OK or zip.write_file(files[name]) != OK or zip.close_file() != OK:
			zip.close()
			return ""
	return path if zip.close() == OK else ""
