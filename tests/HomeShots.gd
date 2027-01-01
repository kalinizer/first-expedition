extends SceneTree
## Pictures of supper, grief and habits. Needs a window.
##   godot --path . --script res://tests/HomeShots.gd -- <out_dir>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await load("res://tests/HomeShotsRun.gd").new().run(self, OS.get_cmdline_user_args())
	quit()
