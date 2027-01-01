extends SceneTree
## Many heroes as the game makes them, on one sheet, and who of them comes closest to whom. Needs a window. near: the lighter copy, from close by.
##   godot --path . --script res://tools/hero/Batch.gd -- <out_folder> <how many on the sheet> <whole|face|near|moves> [how many to compare]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tools/hero/BatchRun.gd").go(self)
