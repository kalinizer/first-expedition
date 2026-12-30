extends SceneTree
## Starts tests/LoreBalance.gd once the game itself is there.


func _initialize() -> void:
	await process_frame
	load("res://tests/LoreBalance.gd").new().run()
	quit()
