extends SceneTree
## Every death, and what stopped them from stepping back first. A report, not a test.
##   godot --headless --path . --script res://tests/WhyDead.gd -- <fights> <floor> <level>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://tests/WhyDeadRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
