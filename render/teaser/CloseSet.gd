class_name CloseSet extends RefCounted
## The effects of a fight, for a camera that stands among the fighters. ArenaView places sparks, arcs and rings for a view
## from above, in which people are drawn half as tall again as they are and everything flat is turned to that one camera.
## These three take the same calls and put the same things where they belong for the close camera. With near at 0 they do
## exactly what the ordinary ones do.

const LOWER: float = 0.62                # a chest stands at 2.0 in the picture from above and at 1.25 in truth
const SMALLER: Dictionary = {Fx.ARC: 0.52, Fx.SPARK: 0.4, Fx.CUT: 0.28, Fx.STREAK: 0.6, Fx.SMOKE: 0.45, Fx.SPIKES: 0.5, Fx.GLOW: 0.6, Fx.SPARKLE: 0.7, Fx.BEAM: 0.8, Fx.BLAST: 0.75, Fx.RING: 0.8}
const FAINTER: Dictionary = {Fx.ARC: 0.55, Fx.SPARK: 0.8, Fx.CUT: 0.45, Fx.RING: 0.25, Fx.GLOW: 0.6, Fx.SMOKE: 0.45, Fx.SPIKES: 0.6, Fx.BEAM: 0.6}


class Cards extends Fx:
	var near: float = 0.0
	var fires: Array[Vector3] = []       # these burn where they were built, whoever looks
	var eye: Basis = Basis.IDENTITY

	## Turns every card to the camera.
	func turn_to(to: Basis, how_near: float) -> void:
		near = how_near
		eye = to
		if near <= 0.0:
			var a: float = deg_to_rad(MasterCamera.PITCH)
			_face = Basis(Vector3.RIGHT, -a)
			_upright = Basis.IDENTITY
			return
		_face = to
		_upright = Basis(Vector3.UP, atan2(to.z.x, to.z.z))

	func hold(shape: int, at: Vector3, size: Vector2, color: Color, progress: float, solid: float = 0.0, lie: String = "face", turn: float = 0.0,
			seed_value: float = 0.0, flip: float = 1.0) -> void:
		if near > 0.0 and shape == Fx.GLOW and _is_fire(at):
			color.a *= lerpf(1.0, 0.45, near)
		if near <= 0.0 or (shape in [Fx.FLAME, Fx.GLOW] and _is_fire(at)):
			super(shape, at, size, color, progress, solid, lie, turn, seed_value, flip)
			return
		if shape == Fx.LINES:
			return                           # drawn for the other lens
		if lie != "flat":
			at.y *= lerpf(1.0, LOWER, near)
		if lie == "face" and turn != 0.0:
			turn = lerp_angle(turn, _seen_from_here(turn), near)
		color.a *= lerpf(1.0, float(FAINTER.get(shape, 1.0)), near)
		super(shape, at, size * lerpf(1.0, float(SMALLER.get(shape, 1.0)), near), color, progress, solid, lie, turn, seed_value, flip)

	func _is_fire(at: Vector3) -> bool:
		for f: Vector3 in fires:
			if absf(f.x - at.x) < 0.3 and absf(f.z - at.z) < 0.4:
				return true
		return false

	## The angle was worked out for the camera above. The same direction on the ground, as the close one sees it.
	func _seen_from_here(turn: float) -> float:
		var way: Vector3 = Vector3(cos(turn), 0.0, -sin(turn) / sin(deg_to_rad(MasterCamera.PITCH))).normalized()
		return atan2(way.dot(eye.y), way.dot(eye.x))


class Chips extends Sparks:
	var near: float = 0.0

	func _nearer(from: int) -> void:
		if near > 0.0:
			for i: int in range(from, _live.size()):
				_live[i]["p"].y *= lerpf(1.0, LOWER, near)
				_live[i]["s"] = float(_live[i]["s"]) * lerpf(1.0, 0.3, near)

	func burst(at: Vector3, color: Color, count: int, speed: float = 3.0, life: float = 0.5, gravity: float = 9.0, size: float = 1.0) -> void:
		var n: int = _live.size()
		super(at, color, count, speed, life, gravity, size)
		_nearer(n)

	func debris(at: Vector3, colors: Array[Color], count: int, speed: float = 5.0, size: float = 2.2, spread: float = 0.4) -> void:
		var n: int = _live.size()
		super(at, colors, count, speed, size, spread)
		_nearer(n)

	func drops(at: Vector3, dir: Vector3, color: Color, count: int) -> void:
		var n: int = _live.size()
		super(at, dir, color, count)
		_nearer(n)

	## An arrow is drawn thick enough to be seen from above. Here it would be a plank.
	func draw(delta: float, shots: Array[Dictionary]) -> void:
		super(delta, shots)
		if near > 0.0:
			for i: int in range(maxi(0, _mesh.visible_instance_count - shots.size()), _mesh.visible_instance_count):
				var t: Transform3D = _mesh.get_instance_transform(i)
				t.origin.y *= lerpf(1.0, LOWER, near)
				t.basis = t.basis.scaled_local(Vector3(lerpf(1.0, 0.35, near), lerpf(1.0, 0.35, near), 1.0))
				_mesh.set_instance_transform(i, t)


class Floor extends GroundMarks:
	var near: float = 0.0

	## The rings under their feet belong to the interface, and the interface is away. What warns of a blow stays, but quieter.
	func disc(at: Vector3, radius: float, color: Color, kind: int, fill: float = 0.0) -> void:
		color.a *= 1.0 - near * (1.0 if kind in [3, 5] else 0.6)
		if color.a > 0.01:
			super(at, radius, color, kind, fill)

	func bar(from: Vector3, dir: Vector2, length: float, width: float, color: Color, fill: float) -> void:
		color.a *= 1.0 - near * 0.6
		super(from, dir, length, width, color, fill)
