extends SceneTree
## What the Master's orders are worth: the same fights with none, with flares sent when acts are ready, and with tired people pulled back.
##   godot --headless --path . --script res://tests/OrdersTrial.gd -- [fights] [level] [floor]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/OrdersTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
