extends SceneTree
## What techniques of their own are worth: the same people, the same floor and the same dice, without and with one each.
##   godot --headless --path . --script res://tests/FormTrial.gd -- FLOOR LEVEL STAR SEED COUNT [part]
## part: only techniques with that "then" or "when" or price, or "" for whatever would come to them;
## stolen: nobody has one, and one of the enemies has copied one.


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/FormTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
