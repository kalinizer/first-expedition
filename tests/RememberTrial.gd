extends SceneTree
## Balance report for round 18: the same fights with nobody extra, with the one who remembers, and with somebody left behind.
##   godot --headless --path . --script res://tests/RememberTrial.gd -- <none|grudge|left> <floor> <level> [fights]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/RememberTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
