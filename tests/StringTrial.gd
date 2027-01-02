extends SceneTree
## How fights go with everybody's strings of blows and without: -- <floor> <level> <star> <seed> <count>


func _initialize() -> void:
	await process_frame
	load("res://tests/StringTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
