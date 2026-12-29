extends SceneTree
## Pictures of screens that do not exist yet, ten ways to lay out every menu, the base and the synthesis pad in each. Drawn with the client's own parts, wired to nothing.
##   godot --path . --resolution 1280x720 --script res://tests/Layouts.gd -- <out dir>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await load("res://tests/LayoutsRun.gd").new().run(self, OS.get_cmdline_user_args()[0])
	quit()
