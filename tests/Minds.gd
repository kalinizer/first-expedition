extends SceneTree
## Everything somebody could want to know about why people fight the way they do, out of a save file. For whoever works on this.
##   godot --headless --path . --script res://tests/Minds.gd -- <save file, or "life" for a made-up one> [part of a name]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/MindsRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
