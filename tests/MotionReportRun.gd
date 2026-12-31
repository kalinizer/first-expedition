class_name MotionReportRun extends RefCounted
## The body of tests/MotionReport.gd. slide: metres a standing foot moves over the ground for each second it stands (the lowest foot counts
## as standing). jerk: the hardest change of speed of any joint in the 0.3 s after a change of movement, degrees per frame per frame, middle
## of all changes. cost: microseconds for one body and frame.

const DT: float = 1.0 / 60.0
const TOUCHES: float = 0.045          # metres: toes lower than this are on the ground
const MAN: Array[String] = ["body_leather", "head_short", "main_sword"]
## name, seconds, func(t) -> [speed over the ground, direction, state]
var plays: Dictionary = {
	"walk slow": func(_t: float) -> Array: return [0.7, 0.0, "walk"],
	"walk": func(_t: float) -> Array: return [1.4, 0.0, "walk"],
	"walk fast": func(_t: float) -> Array: return [2.2, 0.0, "walk"],
	"run": func(_t: float) -> Array: return [3.0, 0.0, "walk"],
	"start and stop": func(t: float) -> Array: return [1.6, 0.0, "walk"] if fmod(t, 1.6) < 0.8 else [0.0, 0.0, "ready"],
	"turn about": func(t: float) -> Array: return [1.5, PI * float(int(t / 1.2) % 2), "walk"],
	"fight": func(t: float) -> Array: return [0.0, 0.0, ["ready", "weapon_swing", "ready", "hit", "block", "attack"][int(t / 0.4) % 6]],
	"on guard": func(_t: float) -> Array: return [0.0, 0.0, "ready"],
	"turn on the spot": func(t: float) -> Array: return [0.0, 1.6 * float(int(t / 1.0) % 2), "ready"],
}


func run(tree: SceneTree) -> void:
	for kind: Array in [MAN, ["body_goblin_leather", "head_goblin", "main_spear"] as Array[String], ["body_warg"] as Array[String]]:
		if kind == ["body_warg"]:
			continue                             # its toes have no joint of their own to measure
		for called: String in plays:
			for on: bool in [false, true]:
				var r: Dictionary = measure(tree, kind, plays[called], on)
				print("MOTION %-8s %-17s %-6s slide %.3f m/s  air %.0f %%  jerk %.2f  cost %d us" % [LiveFigures.kind_of(kind), called, "apex" if on else "before", r["slide"], r["air"], r["jerk"], r["cost"]])


static func measure(tree: SceneTree, layers: Array[String], play: Callable, on: bool, seconds: float = 6.0) -> Dictionary:
	Motion.on = on
	var figures: LiveFigures = LiveFigures.new()
	tree.root.add_child(figures)
	var at: Vector3 = Vector3.ZERO
	var clock: Dictionary = {}
	var was: String = ""
	var since: float = 0.0
	var slid: float = 0.0
	var stood: float = 0.0
	var last: Array = []
	var air: int = 0                      # how often both feet are off the ground, and how high at most
	var poses: Array = []
	var jerks: Array[float] = []
	var hardest: float = 0.0
	var after: int = 99
	var cost: int = 0
	var worst: Dictionary = {}            # joint and frame after the change -> how hard
	for i: int in int(seconds / DT):
		var now: Array = play.call(i * DT)
		since = 0.0 if now[2] != was else since + DT
		if now[2] != was:
			if after < 99:
				jerks.append(hardest)
			hardest = 0.0
			after = 0
		was = now[2]
		var way: Vector2 = Vector2.from_angle(now[1])
		at += Vector3(way.x, 0, way.y) * float(now[0]) * DT
		var began: int = Time.get_ticks_usec()
		figures.begin()
		figures.add(1, layers, 0, at, now[2], since if not now[2] in ["walk", "ready"] else i * DT, way, DT)
		figures.finish(DT)
		cost += Time.get_ticks_usec() - began
		var b: LiveFigures.Body = figures._bodies[1]
		var out: Transform3D = Transform3D(Basis(Vector3.UP, b.yaw), at + Vector3(0, b.hop, 0)) * figures._between(b)
		var feet: Array = (["ball_l", "ball_r"] if b.bones.find_bone("ball_l") >= 0 else ["foot_l", "foot_r"]).map(func(f: String) -> Vector3: return out * b.bones.get_bone_global_pose(b.bones.find_bone(f)).origin)
		if not last.is_empty() and i > 30:
			var on_ground: int = 0
			for f: int in feet.size():
				if feet[f].y < TOUCHES and last[f].y < TOUCHES:
					slid += Vector2(feet[f].x - last[f].x, feet[f].z - last[f].z).length()
					stood += DT
					on_ground += 1
			air += int(on_ground == 0)
		last = feet
		var pose: Array[Quaternion] = []
		for r: Array in b.turn_of:
			pose.append(b.bones.get_bone_pose_rotation(r[1]))
		poses.append(pose)
		if poses.size() > 3:
			poses.pop_front()
		if poses.size() == 3 and (after < 18 or now[2] == "ready"):
			for j: int in pose.size():
				var one: Vector3 = Motion._turn_of(poses[1][j] * (poses[0][j] as Quaternion).inverse())
				var two: Vector3 = Motion._turn_of(poses[2][j] * (poses[1][j] as Quaternion).inverse())
				var hard: float = rad_to_deg(one.distance_to(two))
				if hard > hardest:
					hardest = hard
					worst[b.bones.get_bone_name(b.turn_of[j][1]) + " %d" % after] = snappedf(hard, 0.1)
		after += 1
	jerks.sort()
	figures.free()
	Motion.on = true
	return {"air": 100.0 * air * DT / seconds, "worst": worst, "slide": slid / maxf(stood, DT), "jerk": jerks[jerks.size() / 2] if not jerks.is_empty() else hardest, "cost": cost / int(seconds / DT)}
