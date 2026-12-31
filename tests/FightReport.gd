extends SceneTree
## How sudden a whole fight looks, with Apex Motion and without: godot --headless --path . --script res://tests/FightReport.gd [-- floor seconds]
var _run: RefCounted
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	_run = load("res://tests/FightReportRun.gd").new()
	await _run.run(self)
	quit()
