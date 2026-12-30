extends SceneTree
## Writes down some days at home, person by person, as something to read. A report, not a test.
##   godot --headless --path . --script res://tests/LobbyLog.gd -- [seed] [people] [days]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/LobbyLogRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
