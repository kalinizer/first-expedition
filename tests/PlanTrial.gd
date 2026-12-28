extends SceneTree
## What a plan is worth. The same fights with and without one, side by side. A report, not a test.
##   godot --headless --path . --script res://tests/PlanTrial.gd -- [fights] [level] [from_seed] [floors, like 23] [only plans containing this]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/PlanTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
