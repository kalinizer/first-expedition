extends SceneTree
## What the side doors give and cost beside a patrol by the same squads.
##   godot --headless --path . --script res://tests/DoorTrial.gd -- [fights] [depth] [level] [first seed] [door id or "all"] [difficulty]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/DoorTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
