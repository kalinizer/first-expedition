extends SceneTree
## How the missions on cleared floors go, over many accounts and the same streams.
##   godot --headless --path . --script res://tests/MissionTrial.gd -- [fights] [level] [first seed] [difficulty] [escort|siege]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/MissionTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
