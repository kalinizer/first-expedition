extends SceneTree
## What every floor problem does to a fight: won, dead, seconds, against the same floors without one.
##   godot --headless --path . --script res://tests/TwistTrial.gd -- FLOOR LEVEL STAR COUNT all|kind,kind

func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	load("res://tests/TwistTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
