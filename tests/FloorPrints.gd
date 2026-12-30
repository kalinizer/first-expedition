extends SceneTree
## A number for every floor that exists and for whole fights on it, to compare two builds: an account that was there before must find the same.
##   godot --headless --path . --script res://tests/FloorPrints.gd -- [floors] [seeds]
## This file must not name any project class: it is compiled before the autoloads exist.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/FloorPrintsRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
