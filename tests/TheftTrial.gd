extends SceneTree
## What a word is worth against enemies who know how it begins, with the same people, floors and dice: never shouted, always plain, always a bluff,
## one or the other by a coin, and turn about.
##   godot --headless --path . --script res://tests/TheftTrial.gd -- FLOOR SEED COUNT [none] [plain] [bluff] [mix] [turns]
## A sixth, asked for by name: read, a bluff when the button says they know it and plain when it says they trust it less.


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/TheftTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
