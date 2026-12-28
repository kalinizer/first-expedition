extends SceneTree
## Lives in the base for weeks and writes down what happened. A report, not a test.
##   godot --headless --path . --script res://tests/Days.gd -- [accounts] [days] [from_seed] [diary]
## With "diary" the log of the first account is printed in full, to be read as a player would read it.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/DaysRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
