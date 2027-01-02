extends SceneTree
## Clothes on a moving body, as the game draws them, large enough to judge:
##   godot --path . --script res://tests/ClothesSheet.gd -- <out.png> <kind>=<layer+layer..>[=<look>] [<kind>=...] -- pose[:seconds][:degrees[:share]] ...
## kind: man, woman, star, star_her. look: for the finely made, field:value,field:value of StarLook.FIELDS. A row for each of them, a column for each pose;
## share: how far into the movement, 0 to 1. EXTRA=<file.glb> lends its pieces to a kind of the same name before anything is sewn.
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await load("res://tests/ClothesSheetRun.gd").new().run(self, OS.get_cmdline_user_args())
	quit()
