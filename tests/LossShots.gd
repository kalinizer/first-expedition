extends SceneTree
## Pictures of what stays after a death. Needs a window.
##   godot --path . --script res://tests/LossShots.gd -- <out_dir>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await load("res://tests/LossShotsRun.gd").new().run(self, OS.get_cmdline_user_args())
	quit()
