extends SceneTree
## A real fight seen from low down: godot --path . --resolution 1280x720 --fixed-fps 30 --script res://tools/teaser/low.gd -- floor seconds out_dir
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	await load("res://tools/teaser/low_run.gd").new().run(self)
	quit()
