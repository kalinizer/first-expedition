extends SceneTree
## What a morning puts in front of somebody, and how many arcs an account sees. A report, not a test.
##   godot --headless --path . --script res://tests/FirstDays.gd -- [accounts] [days] [from_seed] [lines]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/FirstDaysRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
