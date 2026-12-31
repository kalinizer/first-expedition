extends TestCase
## Apex Motion: feet that stand do not slide, a blow throws somebody the way it went, and it can all be switched off.


func title() -> String:
	return "Motion: weight, feet and blows"


func run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var tests: MotionReportRun = MotionReportRun.new()
	for called: String in ["walk", "start and stop", "fight"]:
		var before: Dictionary = MotionReportRun.measure(tree, MotionReportRun.MAN, tests.plays[called], false, 3.0)
		var now: Dictionary = MotionReportRun.measure(tree, MotionReportRun.MAN, tests.plays[called], true, 3.0)
		check(float(now["slide"]) < float(before["slide"]) * 0.35, "%s: feet slide %.2f m/s, without %.2f" % [called, now["slide"], before["slide"]])
	check(Motion.on, "motion is on unless somebody switches it off")
	# Struck from the front the trunk goes back; from behind, forward; and it comes to rest again
	for way: float in [-1.0, 1.0]:
		var figures: LiveFigures = LiveFigures.new()
		tree.root.add_child(figures)
		var most: float = 0.0
		var m: Motion.State
		for i: int in 120:
			figures.begin()
			figures.add(1, MotionReportRun.MAN, 0, Vector3.ZERO, "ready", i / 60.0, Vector2.DOWN, 1.0 / 60.0, 0.0, 0.0, 0.0, 1.0, {"blow": Vector3(0, way, 1.0)} if i == 30 else {})
			figures.finish(1.0 / 60.0)
			m = figures._bodies[1].motion
			if absf(m.knock.x) > absf(most):
				most = m.knock.x
		check(signf(most) == way and absf(most) > 0.05, "a blow going %s bends the trunk that way (%.2f)" % ["forward" if way > 0.0 else "back", most])
		check(m.knock.length() < 0.01, "and it stands straight again after a second and a half")
		figures.free()
	# A whole fight: before, some joint of everybody jumped about ten times a second
	var fight: FightReportRun = FightReportRun.new()
	var was: Dictionary = await fight.fight(tree, 6, 16.0, false)
	var now: Dictionary = await fight.fight(tree, 6, 16.0, true)
	check(float(now["sudden"]) < 0.2 and float(was["sudden"]) > 3.0, "nothing jumps in a fight: %.2f times a second, without %.2f" % [now["sudden"], was["sudden"]])
	check(int(now["blows"]) > 5, "%d blows were struck" % now["blows"])
	check(float(now["land"]) < 30.0, "and a blow is where it belongs when it lands (%.0f degrees off, over the whole arm)" % now["land"])
	check(float(now["away"]) < float(was["away"]) + 0.15, "bodies stay where the fight has them: %.2f m, without %.2f" % [now["away"], was["away"]])
	_on_the_ground(tree)
	finished = true


## Whatever runs comes down again: a wolf once climbed into the sky, a little with every step.
func _on_the_ground(tree: SceneTree) -> void:
	for layers: Array in [["body_warg"], ["body_leather", "head_short", "main_sword"], ["body_goblin_leather", "head_goblin", "main_spear"]]:
		var figures: LiveFigures = LiveFigures.new()
		tree.root.add_child(figures)
		var worn: Array[String] = []
		worn.assign(layers)
		var high: float = 0.0
		for i: int in 300:
			figures.begin()
			figures.add(1, worn, 0, Vector3(i * 0.05, 0, 0), "walk", i / 60.0, Vector2.RIGHT, 1.0 / 60.0)
			figures.finish(1.0 / 60.0)
			var b: LiveFigures.Body = figures._bodies[1]
			high = maxf(high, b.node.position.y + b.root.position.y)
		check(high < 0.2, "%s runs on the ground (%.2f m at most)" % [layers[0], high])
		figures.free()
