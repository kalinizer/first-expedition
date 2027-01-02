extends SceneTree
## Economy measurement report for item 297.
## Plays whole accounts up to day 90 across difficulties and records snapshots at days 5, 15, 30, 45, 60, 75, 90.
##   godot --headless --path . --script res://tests/EconomyMeasure.gd -- [difficulty] [seeds_csv] [days] [label]
## Example:
##   godot --headless --path . --script res://tests/EconomyMeasure.gd -- Standard 1,2,3,4,5,6 90 baseline
## This file must not name any project class: it is compiled before the autoloads exist.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var script: Variant = load("res://tests/EconomyMeasureRun.gd")
	if script == null or not (script is GDScript) or not (script as GDScript).can_instantiate():
		push_error("EconomyMeasureRun failed to load")
		quit(1)
		return
	script.new().run(OS.get_cmdline_user_args())
	quit()
