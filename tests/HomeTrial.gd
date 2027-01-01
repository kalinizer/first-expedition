extends SceneTree
## How many sit at the table at seven, and what the people at home cost each picture.
##   godot --headless --path . --script res://tests/HomeTrial.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await load("res://tests/HomeTrialRun.gd").new().run(self)
	quit()
