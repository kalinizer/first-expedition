extends SceneTree
## Balance report, not a pass/fail test. Whole accounts from Floor 1 as high as they get.
##   godot --headless --path . --script res://tests/Climb.gd -- [accounts] [difficulty] [from_seed] [hasty|doors|strips]
## This file must not name any project class: it is compiled before the autoloads exist.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/ClimbRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
