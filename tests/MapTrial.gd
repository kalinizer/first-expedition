extends SceneTree
## Floors to explore against the old strips: the same people, the same floor and the same dice.
##   godot --headless --path . --script res://tests/MapTrial.gd -- FLOOR LEVEL STAR SEED COUNT

func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	load("res://tests/MapTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
