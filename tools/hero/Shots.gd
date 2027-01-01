extends SceneTree
## Pictures of the finely made people, as the Wardrobe shows them. Needs a window (or xvfb-run on a server).
##   W=700 H=700 $GODOT --path . --script res://tools/hero/Shots.gd -- "/tmp/shot%d.png" "set:move:time:view:turns:field=value,..:stance:feeling;..."
## set: a name from StarLook.SETS. move: idle, ready, attack, run, hit. view: face or whole. turns: degrees, separated by commas, one picture each.
## field: any of StarLook.FIELDS; body=1 is a woman. stance: ease, plant, shoulder or nothing. feeling: joy, angry, smile, sad, wide, open, blink or nothing.
##   "Vanguard:idle:1:whole:0,90,180:body=1,hair=4,tips=14:ease:;Dawn:idle:1:face:15::ease:angry"          LIGHT=1 shows the copy that fights
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tools/hero/ShotsRun.gd").go(self)          # apart, because the autoloads are not there yet when this file is read
