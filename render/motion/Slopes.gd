class_name Slopes extends RefCounted
## Feet on ground that is not level. The body is still placed at the height of its middle; each foot goes to the ground under
## it, and the hips sink so the lower leg can reach without going straight. The fight never reads any of this.

const MOST: float = 0.25               # of a leg: a cliff must not pull a foot further than this
const FLAT: float = 0.003              # metres: nearer than this the ground is level, and the pose is left alone
const PACE: float = 28.0               # how fast a foot may change its speed towards the ground, metres a second a second


## What one body remembers of the ground under its feet, from one frame to the next.
class Hold:
	var lift: PackedFloat32Array = PackedFloat32Array()
	var lift_v: PackedFloat32Array = PackedFloat32Array()
	var want: PackedFloat32Array = PackedFloat32Array()
	var sink: float = 0.0
	var sink_v: float = 0.0


## ground: world xz -> world height. stand: from body space to the ground, as Motion.feet has it, hop included.
## Answers how far the hips sank, in metres of this body. One height lookup for each foot.
## stands: false for somebody who falls or kneels: what the ground gave their legs is let go of, not dropped from one frame to the next.
## Called after the feet have been planted, so the lookup is under the foot that stands.
static func fit(hold: Hold, m: Motion.State, bones: Skeleton3D, between: Transform3D, stand: Transform3D, size: float, hop: float, ground: Callable, delta: float, stands: bool = true) -> float:
	var n: int = m.foot.size()
	if n < 2 or size <= 0.0 or not ground.is_valid():
		return 0.0
	if hold.lift.size() != n:
		hold.lift.resize(n)
		hold.lift_v.resize(n)
		hold.want.resize(n)
		hold.lift.fill(0.0)
		hold.lift_v.fill(0.0)
		hold.want.fill(0.0)
		hold.sink = 0.0
		hold.sink_v = 0.0
	var out: Transform3D = stand * between
	var back: Transform3D = out.affine_inverse()
	var body: float = stand.origin.y - hop
	var most: float = MOST * m.long
	var lowest: float = 0.0
	var steep: float = 0.0
	for i: int in n:
		if not stands:
			hold.want[i] = 0.0
			continue
		var f: Array = m.foot[i]
		var bone: int = m.toes[i] if i < m.toes.size() else int(f[2])
		var at: Vector3 = out * bones.get_bone_global_pose(bone).origin
		var want: float = clampf(float(ground.call(Vector2(at.x, at.z) * size)) / size - body, -most, most)
		hold.want[i] = want
		lowest = minf(lowest, want)
		steep = maxf(steep, absf(want))
	if steep < FLAT and absf(hold.sink) < FLAT and _quiet(hold):
		return 0.0
	var sunk: Vector2 = Motion.ease_to(hold.sink, hold.sink_v, clampf(-lowest, 0.0, most), PACE, delta)
	hold.sink = sunk.x
	hold.sink_v = sunk.y
	var side: Vector3 = (between.basis.inverse() * Vector3.RIGHT).normalized()
	for i: int in n:
		var f: Array = m.foot[i]
		var lifted: Vector2 = Motion.ease_to(hold.lift[i], hold.lift_v[i], hold.want[i], PACE, delta)
		hold.lift[i] = lifted.x
		hold.lift_v[i] = lifted.y
		var ankle: Vector3 = out * bones.get_bone_global_pose(int(f[2])).origin
		var goal: Vector3 = ankle + Vector3.UP * (hold.lift[i] + hold.sink)
		f[7] = Motion.reach(bones, int(f[0]), int(f[1]), int(f[2]), back * goal, side, float(f[7]))
		if (f[4] as Vector3).is_finite():
			f[4] = Vector3((f[4] as Vector3).x, goal.y, (f[4] as Vector3).z)
	return hold.sink


static func _quiet(hold: Hold) -> bool:
	for i: int in hold.lift.size():
		if absf(hold.lift[i]) >= FLAT:
			return false
	return true
