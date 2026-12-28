extends SceneTree
## A look at the art outside the game: every rank, every monster, the Chieftain losing his parts, coloured light, and
## people showing through whoever stands in front of them. Needs a window (or xvfb-run).
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --script res://tests/Lineup.gd -- <out_dir>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	load("res://tests/LineupStage.gd").new().show_all(self, OS.get_cmdline_user_args()[0])
