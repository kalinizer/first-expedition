extends SceneTree
## What the small mechanics do to the odds of a floor. The same people, the same luck, with and without.
##   godot --headless --path . --script res://tests/SmallTrial.gd -- vow <floor> <fights> <first seed> <stand|spare|dry|home>
##   ... -- wayback <floor> <fights> <first seed> <weather|behind|carried>[_go]
##   ... -- echo <boss floor> <fights> <first seed> <same|read>
##   ... -- rooms <people> <houses> <first seed>


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/SmallTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
