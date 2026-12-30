extends SceneTree
## Balance report for round 22: the same fights with nobody of five stars, with one whose word is kept, and with one whose word is broken.
##   godot --headless --path . --script res://tests/StarTrial.gd -- <none|kept|broken> <floor> <level> [fights]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/StarTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
