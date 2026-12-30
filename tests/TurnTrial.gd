extends SceneTree
## What a changing goal, and the order to hold back, do to the odds of a floor. The same people, the same luck.
##   godot --headless --path . --script res://tests/TurnTrial.gd -- <floor> <level> [fights] [first seed] [stars] [plain|bell|gate|head|hold]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/TurnTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
