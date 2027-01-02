extends SceneTree
## What every kind of boss does to a fight: won, dead, seconds, against the same boss without one.
##   godot --headless --path . --script res://tests/BossTrial.gd -- FLOOR LEVEL STAR COUNT all|kind,kind

func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	load("res://tests/BossTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
