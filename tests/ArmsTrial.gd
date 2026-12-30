extends SceneTree
## Which weapon is worth how much: the same five people and the same dice, and only what the first of them holds is changed.
##   godot --headless --path . --script res://tests/ArmsTrial.gd -- FLOOR LEVEL STAR SEED COUNT [weapon ...]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/ArmsTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
