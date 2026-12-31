extends SceneTree
## Pictures of everybody the game has a body for: godot --path . --resolution 1600x1000 --script res://tests/ModelSheet.gd -- <out_dir>
var _run: RefCounted
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	_run = load("res://tests/ModelSheetRun.gd").new()
	await _run.run(self, OS.get_cmdline_user_args()[0])
	quit()
