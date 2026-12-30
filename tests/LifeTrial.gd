extends SceneTree
## Whether somebody who learns gets better, and what they learn: the same career with and without it. A report, not a test.
##   godot --headless --path . --script res://tests/LifeTrial.gd -- <floor> <level> <stars> <first seed> <careers> <fights> <arm>...
## arm: none, own (your people learn), folk (the enemy does), all.


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/LifeTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
