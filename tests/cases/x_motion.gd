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
	finished = true
