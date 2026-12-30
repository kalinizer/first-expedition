extends SceneTree
## Pictures of the base in the real client, always from the same places, for before and after. Needs a window (or xvfb-run).
##   godot --path . --resolution 1600x900 --script res://tests/WorldShots.gd -- <out_dir> <shots...>
## The body is WorldShotsRun, apart because it names project classes. It explains what a shot is.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	await load("res://tests/WorldShotsRun.gd").new().run(self, OS.get_cmdline_user_args())
	quit()
