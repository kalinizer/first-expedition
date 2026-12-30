extends SceneTree
## Balance report for round 21: the same ten people, with the second five at home, or on the other stair.
##   godot --headless --path . --script res://tests/StairTrial.gd -- <home|stair> <floor> <level> [fights]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/StairTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
