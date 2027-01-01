extends SceneTree
## Pictures of the small things that make somebody one person. Needs a window.
##   godot --path . --script res://tests/SelvesShots.gd -- <out_dir>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await load("res://tests/SelvesShotsRun.gd").new().run(self, OS.get_cmdline_user_args())
	quit()
