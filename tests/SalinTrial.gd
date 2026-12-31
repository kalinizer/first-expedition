extends SceneTree
## What a shouted word does to the odds of a floor. The same people and the same luck, with four kinds of Master.
##   godot --headless --path . --script res://tests/SalinTrial.gd -- <floor> <fights> <first seed> <level off> [none,good,normal,lazy]
## With "moments" at the end: every moment in which a good one would shout is played on from a copy, with the shout and without, for 20 s.
## level off: how many levels under what SmallTrial gives them.


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/SalinTrialRun.gd").new().call("moments" if OS.get_cmdline_user_args().has("moments") else "run", OS.get_cmdline_user_args())
	quit()
