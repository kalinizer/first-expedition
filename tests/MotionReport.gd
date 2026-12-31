extends SceneTree
## Measures how bodies move, with Apex Motion and without: godot --headless --path . --script res://tests/MotionReport.gd
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	load("res://tests/MotionReportRun.gd").new().run(self)
	quit()
