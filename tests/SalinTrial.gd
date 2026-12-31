extends SceneTree
## What a shouted word does to the odds of a floor. The same people and the same luck, with four kinds of Master.
##   godot --headless --path . --script res://tests/SalinTrial.gd -- <floor> <fights> <first seed> <level off> [none,good,normal,lazy]
## level off: how many levels under what SmallTrial gives them.


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/SalinTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
