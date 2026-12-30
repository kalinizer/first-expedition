extends SceneTree
## Films real fights for the teaser. Nothing in it is acted: a floor, a seed, and the bot that gives the orders.
##
##   godot --headless --path . --script res://tools/teaser/film.gd -- find <floor> <seed> [maps 1/0]
##       plays the fight without a picture and lists its moments, to choose shots from
##   godot --path . --resolution 1920x1080 --fixed-fps 60 --write-movie out.avi --script res://tools/teaser/film.gd -- shot <list.json> <number>
##       films one shot of the list. teaser.py does this for every shot and joins them
##   godot --headless --path . --fixed-fps 20 --script res://tools/teaser/film.gd -- same <floor> <seed> [maps 1/0]
##       plays the fight bare and then with the close camera at work all the time, and compares them tick by tick
##
## This file names no class of the project: it is read before the autoloads exist.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var what: PackedStringArray = OS.get_cmdline_user_args()
	var script: GDScript = load("res://tools/teaser/Take.gd")
	if script == null or not script.can_instantiate():
		quit(3)                              # it says itself what is wrong with it
		return
	var worker: Node = script.new()
	root.add_child(worker)
	quit(await worker.run(what))
