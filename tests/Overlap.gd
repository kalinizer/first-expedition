extends SceneTree
## How often people hide behind other people. Plays bot fights and looks at them the way the real camera does.
##   godot --headless --path . --script res://tests/Overlap.gd -- [accounts per floor] [from_seed] [top floor]
## A body counts as covered when more than half of its card is behind somebody nearer to the camera.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/OverlapRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
