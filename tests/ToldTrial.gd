extends SceneTree
## The Told against the echo of the same boss: the same people, the same luck. A report, not a test.
##   godot --headless --path . --script res://tests/ToldTrial.gd -- <boss floor> <fights> <first seed> [levels above what the floor asks] [which of them]...
## agree: they tell it one way. split: they disagree on everything, and nobody does anything about it. right: the same, and one of them, who
## was there and has all of it right, is sent at a disputed part whenever a blow could hold it. echo: they come in another order than it knows,
## same: they come as they did. plain: the patrol without either.


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/ToldTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
