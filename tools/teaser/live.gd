extends SceneTree
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	load("res://tools/teaser/live_run.gd").new().run(OS.get_cmdline_user_args())
	quit()
