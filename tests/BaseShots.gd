extends SceneTree
## Pictures of the base. Needs a window (or xvfb-run).
##   godot --path . --script res://tests/BaseShots.gd -- <out_dir> <shots...>      LOST=7 before it adds seven dead
## A shot is name:hour:people:built:terrace[:hud], for example  noon:12:20:max:island  or  keep:18:8:max:3
## built: 0 = as an account starts, max = everything at its highest level. terrace: 1, 2, 3, island and more, see VIEW in BaseShotsRun.gd,
## or what somebody is doing, to stand in front of them: Help, Own, Own1, Stroll.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await load("res://tests/BaseShotsRun.gd").new().run(self, OS.get_cmdline_user_args())
	quit()
