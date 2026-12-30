extends SceneTree
## How long an hour of the base takes with so many people, and how large the save gets: -- [people...]


func _initialize() -> void:
	await process_frame
	(load("res://tests/CrowdTrialRun.gd").new() as RefCounted).call("run_with", OS.get_cmdline_user_args())
	quit()
