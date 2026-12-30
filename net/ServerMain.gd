extends SceneTree
## The game server. Started by tools/server/start.sh:
##   godot --headless --path . --script res://net/ServerMain.gd -- <data folder> <port>
## Ends when the file <data folder>/stop appears, so that every line is closed in order. Killing it loses nothing either.
##
## No project class is named here: this file is compiled before the autoloads exist.

var _server: RefCounted
var _folder: String
var _look: int = 0


func _initialize() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() != 2 or not a[1].is_valid_int():
		printerr("Usage: ServerMain.gd -- <data folder> <port>")
		quit(2)
		return
	_folder = a[0]
	Engine.max_fps = 60                      # sixty looks a second. In between it sleeps
	var server: RefCounted = load("res://net/GameServer.gd").new(_folder)
	var err: Error = server.start(a[1].to_int())
	if err != OK:
		printerr("Cannot listen on 127.0.0.1:%s: %s" % [a[1], error_string(err)])
		quit(1)
		return
	print("Listening on 127.0.0.1:%s, build %d, rules %s" % [a[1], load("res://net/Wire.gd").app(), load("res://net/Wire.gd").rules()])
	_server = server


func _process(_delta: float) -> bool:
	if _server == null:
		return false
	_server.poll()
	if Time.get_ticks_msec() - _look > 500:
		_look = Time.get_ticks_msec()
		if FileAccess.file_exists(_folder.path_join("stop")):
			DirAccess.remove_absolute(_folder.path_join("stop"))
			_server.stop()
			print("Stopped")
			quit(0)
	return false
