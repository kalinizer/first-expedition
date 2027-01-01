extends TestCase
## Feet on a slope: each ball meets the ground under it, planted feet do not slide, and level ground is left as it was.

const DT: float = 1.0 / 60.0
const MAN: Array[String] = ["body_leather", "head_short", "main_sword"]
const WOLF: Array[String] = ["body_warg"]
const SLOPE: float = 0.363970234266202      # tan(20 degrees)
const NEAR: float = 0.03                    # metres: a ball this close to the ground stands on it


func title() -> String:
	return "Feet on a slope"


func run() -> void:
	_flat_same()
	_stand()
	_walk()
	_slide()
	_begins()
	_wolf()
	_falls("death")
	_falls("kneel")
	_lies()
	finished = true


func _flat_same() -> void:
	var plain: Array[Quaternion] = _poses(false, 0.0, "ready", 50)
	var told: Array[Quaternion] = _poses(true, 0.0, "ready", 50)
	var worst: float = 0.0
	for i: int in plain.size():
		var off: Quaternion = (plain[i] as Quaternion) - told[i]      # not angle_to: its smallest step above nothing is 0.0007
		worst = maxf(worst, Vector4(off.x, off.y, off.z, off.w).length() * 2.0)
	check(worst < 0.00001, "level ground gives the same pose as without being told (%.9f rad)" % worst)


func _stand() -> void:
	var worst: float = _off_ground(true, "ready", 80, 40, Vector2.DOWN, 0.0)
	check(worst < NEAR, "standing on 20 degrees, both balls within 3 cm of the ground (worst %.3f m)" % worst)


func _walk() -> void:
	# On the level a walking ball already rises to 5.8 cm; on a slope it has to keep that same clearance over the ground under it
	var worst: float = _walk_like_flat()
	check(worst < NEAR, "walking on 20 degrees, both balls keep within 3 cm of their clearance on the level (worst %.3f m)" % worst)
	var into: float = _into_ground()
	check(into < NEAR, "and none goes more than 3 cm into the slope (%.3f m)" % into)


func _slide() -> void:
	var flat: float = _slide_of(0.0)
	var slope: float = _slide_of(SLOPE)
	check(slope <= flat + 0.04, "feet on a slope slide %.3f m/s, on the level %.3f" % [slope, flat])


func _begins() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var figures: LiveFigures = LiveFigures.new()
	tree.root.add_child(figures)
	var at: Vector3 = Vector3.ZERO
	var poses: Array[Array] = []
	var jump: float = 0.0
	var began: bool = false
	for i: int in 100:
		var slope: float = 0.0 if i < 50 else SLOPE
		at.y = at.x * slope
		figures.begin()
		figures.add(1, MAN, 0, at, "ready", i * DT, Vector2.DOWN, DT, 0.0, 0.0, 0.0, 1.0, {"ground": func(p: Vector2) -> float: return p.x * slope})
		figures.finish(DT)
		var pose: Array[Quaternion] = _pose_of(figures)
		poses.append(pose)
		if poses.size() > 3:
			poses.pop_front()
		if i == 50:
			began = true
		if began and poses.size() == 3:
			for j: int in pose.size():
				var one: Vector3 = Motion._turn_of(poses[1][j] * (poses[0][j] as Quaternion).inverse())
				var two: Vector3 = Motion._turn_of(poses[2][j] * (poses[1][j] as Quaternion).inverse())
				jump = maxf(jump, rad_to_deg(one.distance_to(two)))
	check(jump < 8.0, "when the slope begins no joint jumps (%.2f degrees a frame a frame)" % jump)
	figures.free()


func _wolf() -> void:
	var flat: Array[float] = _wolf_clear(0.0)
	var slope: Array[float] = _wolf_clear(SLOPE)
	var worst: float = 0.0
	for i: int in flat.size():
		worst = maxf(worst, absf(slope[i] - flat[i]))
	check(worst < NEAR, "a wolf on 20 degrees keeps each paw as near the ground as on the level (worst %.3f m)" % worst)


## Whoever goes down on a slope lets go of it. Measured against the same fall on the level, where the clip itself moves the hips.
func _falls(act: String) -> void:
	var most: Array[float] = [0.0, 0.0]
	for slope: int in 2:
		var figures: LiveFigures = LiveFigures.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(figures)
		var ground: Callable = func(p: Vector2) -> float: return p.x * SLOPE * slope
		var was: float = 0.0
		for i: int in 90:
			figures.begin()
			figures.add(1, MAN, 0, Vector3.ZERO, "ready" if i < 50 else act, i * DT if i < 50 else (i - 50) * DT, Vector2.DOWN, DT, 0.0, 0.0, 0.0, 1.0, {"ground": ground})
			figures.finish(DT)
			var hop: float = (figures._bodies[1] as LiveFigures.Body).hop
			if i >= 50:
				most[slope] = maxf(most[slope], absf(hop - was))
			was = hop
		figures.free()
	check(most[1] < most[0] + 0.02, "%s on a slope: the hips go at most %.1f cm a frame, on the level %.1f" % [act, most[1] * 100.0, most[0] * 100.0])


## The dead lie along the slope: nothing of them is deeper in the ground than on the level.
func _lies() -> void:
	var deep: Array[float] = [0.0, 0.0]
	for slope: int in 2:
		var figures: LiveFigures = LiveFigures.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(figures)
		var ground: Callable = func(p: Vector2) -> float: return p.x * SLOPE * slope
		for i: int in 200:
			figures.begin()
			figures.add(1, MAN, 0, Vector3.ZERO, "ready" if i < 20 else "death", i * DT if i < 20 else (i - 20) * DT, Vector2.DOWN, DT, 0.0, 0.0, 0.0, 1.0, {"ground": ground, "falls": Vector2.RIGHT})
			figures.finish(DT)
		var b: LiveFigures.Body = figures._bodies[1]
		for bone: String in ["hand_l", "hand_r", "head", "pelvis", "ball_l", "ball_r"]:
			var at: Vector3 = b.node.transform * figures._between(b) * b.bones.get_bone_global_pose(b.bones.find_bone(bone)).origin
			deep[slope] = minf(deep[slope], at.y - float(ground.call(Vector2(at.x, at.z))))
		figures.free()
	check(deep[1] > deep[0] - 0.05, "the dead lie along the slope (deepest %.0f cm, on the level %.0f)" % [deep[1] * 100.0, deep[0] * 100.0])


func _off_ground(told: bool, act: String, frames: int, skip: int, face: Vector2, speed: float) -> float:
	return _off_ground_of(MAN, told, act, frames, skip, face, speed)


func _off_ground_of(layers: Array[String], told: bool, act: String, frames: int, skip: int, face: Vector2, speed: float) -> float:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var figures: LiveFigures = LiveFigures.new()
	tree.root.add_child(figures)
	var at: Vector3 = Vector3.ZERO
	var worst: float = 0.0
	var ground: Callable = func(p: Vector2) -> float: return p.x * SLOPE
	for i: int in frames:
		at += Vector3(face.x, 0.0, face.y) * speed * DT
		at.y = ground.call(Vector2(at.x, at.z))
		figures.begin()
		if told:
			figures.add(1, layers, 0, at, act, i * DT, face, DT, 0.0, 0.0, 0.0, 1.0, {"ground": ground})
		else:
			figures.add(1, layers, 0, at, act, i * DT, face, DT)
		figures.finish(DT)
		if i < skip:
			continue
		var balls: Array[Vector3] = _balls(figures, at)
		var lows: Array[float] = []
		for p: Vector3 in balls:
			lows.append(p.y - float(ground.call(Vector2(p.x, p.z))))
		for k: int in lows.size():
			if act == "ready" or lows[k] < 0.05:
				worst = maxf(worst, absf(lows[k]))
	figures.free()
	return worst


func _walk_like_flat() -> float:
	var flat: Array[Vector2] = _walk_clear(0.0, false)
	var slope: Array[Vector2] = _walk_clear(SLOPE, true)
	var worst: float = 0.0
	for i: int in mini(flat.size(), slope.size()):
		worst = maxf(worst, absf(slope[i].x - flat[i].x))
		worst = maxf(worst, absf(slope[i].y - flat[i].y))
	return worst


func _into_ground() -> float:
	var worst: float = 0.0
	for c: Vector2 in _walk_clear(SLOPE, true):
		worst = maxf(worst, maxf(0.0, -c.x))
		worst = maxf(worst, maxf(0.0, -c.y))
	return worst


func _walk_clear(slope: float, told: bool) -> Array[Vector2]:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var figures: LiveFigures = LiveFigures.new()
	tree.root.add_child(figures)
	var at: Vector3 = Vector3.ZERO
	var ground: Callable = func(p: Vector2) -> float: return p.x * slope
	var out: Array[Vector2] = []
	for i: int in 160:
		at.x += 1.4 * DT
		at.y = at.x * slope
		figures.begin()
		if told:
			figures.add(1, MAN, 0, at, "walk", i * DT, Vector2.RIGHT, DT, 0.0, 0.0, 0.0, 1.0, {"ground": ground})
		else:
			figures.add(1, MAN, 0, at, "walk", i * DT, Vector2.RIGHT, DT)
		figures.finish(DT)
		if i < 50:
			continue
		var balls: Array[Vector3] = _balls(figures, at)
		out.append(Vector2(balls[0].y - float(ground.call(Vector2(balls[0].x, balls[0].z))), balls[1].y - float(ground.call(Vector2(balls[1].x, balls[1].z)))))
	figures.free()
	return out


func _wolf_clear(slope: float) -> Array[float]:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var figures: LiveFigures = LiveFigures.new()
	tree.root.add_child(figures)
	var ground: Callable = func(p: Vector2) -> float: return p.x * slope
	for i: int in 80:
		figures.begin()
		figures.add(1, WOLF, 0, Vector3.ZERO, "idle", i * DT, Vector2.DOWN, DT, 0.0, 0.0, 0.0, 1.0, {"ground": ground})
		figures.finish(DT)
	var out: Array[float] = []
	for p: Vector3 in _balls(figures, Vector3.ZERO):
		out.append(p.y - float(ground.call(Vector2(p.x, p.z))))
	figures.free()
	return out


func _slide_of(slope: float) -> float:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var figures: LiveFigures = LiveFigures.new()
	tree.root.add_child(figures)
	var at: Vector3 = Vector3.ZERO
	var last: Array[Vector3] = []
	var slid: float = 0.0
	var stood: float = 0.0
	var ground: Callable = func(p: Vector2) -> float: return p.x * slope
	for i: int in 150:
		at.x += 1.4 * DT
		at.y = at.x * slope
		figures.begin()
		figures.add(1, MAN, 0, at, "walk", i * DT, Vector2.RIGHT, DT, 0.0, 0.0, 0.0, 1.0, {"ground": ground})
		figures.finish(DT)
		var balls: Array[Vector3] = _balls(figures, at)
		if i > 40 and not last.is_empty():
			for f: int in balls.size():
				var high: float = balls[f].y - float(ground.call(Vector2(balls[f].x, balls[f].z)))
				var was: float = last[f].y - float(ground.call(Vector2(last[f].x, last[f].z)))
				if high < 0.055 and was < 0.055:
					slid += Vector2(balls[f].x - last[f].x, balls[f].z - last[f].z).length()
					stood += DT
		last = balls
	figures.free()
	return slid / maxf(stood, DT)


func _poses(told: bool, slope: float, act: String, frames: int) -> Array[Quaternion]:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var figures: LiveFigures = LiveFigures.new()
	tree.root.add_child(figures)
	var ground: Callable = func(p: Vector2) -> float: return p.x * slope
	for i: int in frames:
		figures.begin()
		if told:
			figures.add(1, MAN, 0, Vector3.ZERO, act, i * DT, Vector2.DOWN, DT, 0.0, 0.0, 0.0, 1.0, {"ground": ground})
		else:
			figures.add(1, MAN, 0, Vector3.ZERO, act, i * DT, Vector2.DOWN, DT)
		figures.finish(DT)
	var pose: Array = _pose_of(figures)
	figures.free()
	return pose


func _pose_of(figures: LiveFigures) -> Array[Quaternion]:
	var b: LiveFigures.Body = figures._bodies[1]
	var pose: Array[Quaternion] = []
	for r: Array in b.turn_of:
		pose.append(b.bones.get_bone_pose_rotation(r[1]))
	return pose


func _balls(figures: LiveFigures, at: Vector3) -> Array[Vector3]:
	var b: LiveFigures.Body = figures._bodies[1]
	var out: Transform3D = Transform3D(Basis(Vector3.UP, b.yaw).scaled(Vector3.ONE * b.size), at + Vector3(0, b.hop * b.size, 0)) * figures._between(b)
	var got: Array[Vector3] = []
	if b.bones.find_bone("ball_l") >= 0:
		got.append(out * b.bones.get_bone_global_pose(b.bones.find_bone("ball_l")).origin)
		got.append(out * b.bones.get_bone_global_pose(b.bones.find_bone("ball_r")).origin)
	else:
		for f: Array in b.motion.foot:
			got.append(out * b.bones.get_bone_global_pose(int(f[2])).origin)
	return got
