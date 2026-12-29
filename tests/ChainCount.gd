extends SceneTree
## How often the rules of data/combat_rules.json come up in fights nobody scripted.
##   godot --headless --path . --script res://tests/ChainCount.gd -- [fights] [from]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	load("res://tests/ChainCountRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
