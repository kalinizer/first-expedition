class_name CloseUp extends Camera3D
## The other camera: low, near and among them, where MasterCamera looks down from the glass. It is told of a moment
## (see Moments), finds an angle from which both faces can be seen, goes in, follows, and gives the picture back.
## It reads the fight and never touches it. Slow motion is Engine.time_scale: the fight goes in fixed steps, so it takes
## longer to look at and comes out the same.
##
##   var close: CloseUp = CloseUp.watch(arena, [combat_hud, swipe])
##   close.go(moment, {"in": 0.5})        closer, over half a second. 0 is a cut
##   close.leave(0.4)

const LENS: float = 27.0                  # degrees from bottom to top: long, so that the wood behind them comes nearer
const LOWEST: float = 0.40                # the lower edge of the picture cuts them at the thigh
const APART: float = 3.4                  # metres between two who still go in one picture
const NEAREST: float = 2.2
const FARTHEST: float = 8.0
const EYE_LOW: float = 0.75               # never closer to the ground than this
const BODY: float = 0.62                  # and never closer to anybody
const TURNS: int = 24
const LIFTS: Array[float] = [1.0, 7.0, 14.0]
const SLOW: float = 0.28
const SLOW_FROM: float = 0.16             # seconds of the fight before the blow, and after it
const SLOW_TO: float = 0.22
const FOLLOWS: float = 5.0
const FILL: Vector2 = Vector2(0.45, 1.15)  # light from beside the lens on a bright day, and in a dark hall
const DUSKIER: float = 0.5
const SUN: Vector3 = Vector3(0.42, 0.62, 0.66)       # as live_figure.gdshader has it, from the left
const SWAY: float = 0.35                  # degrees
const INK: Vector2 = Vector2(1.5, 2.3)    # how wide the pen line is, from above and near
const STAR_INK: Vector2 = Vector2(0.9, 1.5)
const EDGE: Vector2 = Vector2(2.7, 0.14)  # how wide, and how far behind them, as LiveFigures has it

var arena: ArenaView
var solid: Solid = Solid.new()
var near_by: float = 0.0                  # 0 the other camera has the picture, 1 this one
var moment: Dictionary = {}
var report: Dictionary = {"frames": 0, "blocked": 0, "inside": 0, "turned": 0}

var _hidden: Array[CanvasItem] = []
var _cards: CloseSet.Cards
var _chips: CloseSet.Chips
var _floor: CloseSet.Floor
var _keys: Array[Array] = []              # [light on the faces, how it stood]
var _fill: DirectionalLight3D
var _side: float = -1.0                   # which side of the picture the light on them comes from
var _bright: float
var _mist: float = 0.0
var _own_lean: Basis
var _own_turn: Basis
var _goal: float = 0.0
var _speed: float = 1000.0
var _slows: bool = false
var _yaw: float = 0.0                     # where the camera stands, seen from what it looks at
var _yaw_to: float = 0.0
var _lift: float = 7.0
var _far: float = 4.0
var _at: Vector3 = Vector3.ZERO
var _fresh: bool = false
var _t: float = 0.0
var _covered: float = 0.0                 # seconds somebody has been out of sight


static func watch(view: ArenaView, hide: Array[CanvasItem]) -> CloseUp:
	var c: CloseUp = CloseUp.new()
	c.arena = view
	c._hidden = hide
	view.get_parent().add_child(c)
	return c


func _ready() -> void:
	process_priority = 100                 # after the arena has drawn everybody
	near = 0.08
	far = 260.0
	fov = LENS
	var look: CameraAttributesPractical = CameraAttributesPractical.new()
	look.dof_blur_far_enabled = true
	attributes = look
	_cards = CloseSet.Cards.new()
	_chips = CloseSet.Chips.new()
	_floor = CloseSet.Floor.new()
	for pair: Array in [["fx", _cards], ["sparks", _chips], ["marks", _floor]]:
		(arena.get(pair[0]) as Node).queue_free()
		arena.add_child(pair[1])
		arena.set(pair[0], pair[1])
	for f: Dictionary in arena.place.fires:
		_cards.fires.append(f["at"])
	for n: Node in arena.get_children():
		var l: DirectionalLight3D = n as DirectionalLight3D
		if l != null and l.light_cull_mask == 2:
			_keys.append([l, l.basis])
	_fill = DirectionalLight3D.new()       # a little light from beside the lens, only on people, or a dark face is lost against a fire
	_fill.light_cull_mask = 2
	_fill.light_color = Color("ffe9d2")
	_fill.visible = false
	arena.add_child(_fill)
	_bright = lerpf(FILL.y, FILL.x, smoothstep(0.2, 0.7, (arena.place.light["haze"] as Color).get_luminance()))
	GameState.raid_ticked.connect(_calm)     # after the arena has heard of the tick
	_mist = float(arena.place.light["mist"]) * 1.6
	_own_lean = arena.people._lean
	_own_turn = Basis(Vector3.RIGHT, deg_to_rad(LiveFigures.SEEN_FROM))


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	GameState.raid_ticked.disconnect(_calm)


## Whoever is hit turns white for a moment. That reads well from above. Here it is a paper figure that fills the picture.
func _calm(_sim: CombatSimulator) -> void:
	if near_by > 0.4:
		for uid: int in arena._flash:
			arena._flash[uid] = 0.0


# ------------------------------------------------------------------ in and out

## how: "in": seconds on the way, 0 for a cut. "slow": whether time slows down for the blow, only for one that kills if
## nothing is said. "side": degrees the camera stands off the line between the two, when somebody wants to choose it.
func go(to: Dictionary, how: Dictionary = {}) -> void:
	moment = to.duplicate()
	if str(to["kind"]) in ["kill", "boss_kill"] and _stands(int(to["who"]), to["where"]).distance_to(_stands(int(to["with"]), to["where"])) > APART:
		moment["who"] = to["with"]           # shot from far away: the picture belongs to whoever it hits
		moment["with"] = to["who"]
	solid.look_at(arena, _stands(int(moment["who"]), moment["where"]))
	_goal = 1.0
	_speed = 1.0 / maxf(0.001, float(how.get("in", 0.5)))
	_slows = bool(how.get("slow", str(to["kind"]) in ["kill", "boss_kill"]))
	_fresh = true
	_covered = 0.0
	_choose(how)


func leave(seconds: float = 0.4) -> void:
	_goal = 0.0
	_speed = 1.0 / maxf(0.001, seconds)


func busy() -> bool:
	return _goal > 0.0 or near_by > 0.0


# ------------------------------------------------------------------ who is where

func _tall(uid: int) -> float:
	var b: LiveFigures.Body = arena.people._bodies.get(uid)
	if b == null:
		return 1.8
	return LiveFigures._kind(b.kind).tall * _size(uid)


func _size(uid: int) -> float:
	var u: CombatUnit = arena.sim.unit(uid)
	return 1.0 if u == null or u.team == 0 or u.boss and not MonsterFactory.row(u.kind).has("layers") else float(MonsterFactory.row(u.kind).get("size", 1.0)) * (1.12 if u.elite != "" else 1.0)


func _stands(uid: int, where: Dictionary = {}) -> Vector3:
	if where.has(uid):
		return ArenaView.to3(where[uid])
	var u: CombatUnit = arena.sim.unit(uid)
	return arena._shown.get(uid, ArenaView.to3(u.pos) if u != null else Vector3.ZERO)


## The one it is about, whoever they have to do with, and sometimes a third.
func _cast() -> Array[int]:
	var out: Array[int] = [int(moment["who"])]
	for other: String in ["with", "also"]:
		if arena.sim.unit(int(moment[other])) != null:
			out.append(int(moment[other]))
	return out


## The middle of the picture, and how far back the camera has to stand so that both are in it from the thigh to the hair.
func _frame(where: Dictionary, yaw: float, lift: float) -> Array:
	var two: Array[int] = _cast()
	var foot: Array[Vector3] = []
	for uid: int in two:
		foot.append(_stands(uid, where))
	for i: int in range(two.size() - 1, 0, -1):     # too far for one picture: it stays with the first
		if foot[0].distance_to(foot[i]) > APART:
			foot.remove_at(i)
			two.remove_at(i)
	var out: Vector3 = _out(yaw, lift)
	var right: Vector3 = Vector3.UP.cross(out).normalized()
	var up: Vector3 = out.cross(right)
	var points: PackedVector3Array = []
	for i: int in two.size():
		for part: float in [LOWEST, 1.04]:
			for side: float in [-0.32, 0.32]:
				points.append(foot[i] + Vector3.UP * _tall(two[i]) * part + right * side)
	var middle: Vector3 = Vector3.ZERO
	for p: Vector3 in points:
		middle += p / points.size()
	var high: float = tan(deg_to_rad(LENS / 2.0))
	var wide: float = high * 16.0 / 9.0
	var away: float = 4.0
	for turn: int in 6:
		var low: Vector2 = Vector2.INF
		var top: Vector2 = -Vector2.INF
		for p: Vector3 in points:
			var deep: float = maxf(0.6, away - (p - middle).dot(out))
			var at: Vector2 = Vector2((p - middle).dot(right), (p - middle).dot(up)) / deep
			low = low.min(at)
			top = top.max(at)
		middle += (right * (low.x + top.x) + up * (low.y + top.y)) * 0.5 * away
		away = 0.0
		for p: Vector3 in points:
			var d: Vector3 = p - middle
			away = maxf(away, maxf(absf(d.dot(right)) / (wide * 0.80), absf(d.dot(up)) / (high * 0.90)) + d.dot(out))
		away = clampf(away, NEAREST, FARTHEST)
	return [middle, away]


static func _out(yaw: float, lift: float) -> Vector3:
	var up: float = deg_to_rad(lift)
	return Vector3(sin(yaw) * cos(up), sin(up), cos(yaw) * cos(up))


# ------------------------------------------------------------------ the angle

## Tries every side and height and takes the one that shows the most, now and when the blow falls.
func _choose(how: Dictionary) -> void:
	var two: Array[int] = _cast()
	var line: Vector3 = _stands(two[mini(1, two.size() - 1)], moment["where"]) - _stands(two[0], moment["where"])
	var along: float = atan2(line.x, line.z) if two.size() > 1 and line.length() > 0.05 else atan2(arena.sim.unit(two[0]).facing.x, arena.sim.unit(two[0]).facing.y)
	var best: float = -INF
	for i: int in TURNS:
		var off: float = TAU * i / TURNS
		if how.has("side") and absf(angle_difference(off, deg_to_rad(float(how["side"])))) > TAU / TURNS * 0.6:
			continue
		for lift: float in LIFTS:
			var worth: float = _worth(along + off, lift, off, moment["where"]) + 0.5 * _worth(along + off, lift, off, {})
			if worth > best:
				best = worth
				_yaw = along + off
				_lift = lift
	_yaw_to = _yaw
	# The drawn light falls from the side one of the squad looks to, or their face is the dark half
	var ours: int = two[0]
	for uid: int in two:
		if arena.sim.unit(uid).team == 0:
			ours = uid
			break
	var looks: float = along + (0.0 if ours == two[0] else PI)
	_side = -1.0 if sin(looks - _yaw) < 0.0 else 1.0


func _worth(yaw: float, lift: float, off: float, where: Dictionary) -> float:
	var framed: Array = _frame(where, yaw, lift)
	var eye: Vector3 = framed[0] + _out(yaw, lift) * float(framed[1])
	if eye.y < arena.place.height(Vector2(eye.x, eye.z)) + EYE_LOW or not solid.room(eye, 0.45):
		return -50.0
	var worth: float = 0.0
	for f: Vector3 in _cards.fires:            # a flame before the lens is all there is to see
		var on: PackedVector3Array = Geometry3D.get_closest_points_between_segments(eye, framed[0], f, f + Vector3.UP * 1.6)
		worth -= 7.0 * (1.0 - smoothstep(0.9, 1.5, on[0].distance_to(on[1]))) + 5.0 * (1.0 - smoothstep(2.0, 3.6, eye.distance_to(f)))
	var two: Array[int] = _cast()
	for i: int in two.size():
		var weight: float = [1.0, 0.7, 0.4][i]
		for part: float in [0.92, 0.62]:
			var spot: Vector3 = _stands(two[i], where) + Vector3.UP * _tall(two[i]) * part
			if not solid.clear(eye, spot):
				worth -= 4.0 * weight
			worth -= 1.6 * weight * _behind_somebody(eye, spot, two[i], where)
	worth -= 1.3 * _in_front(eye, framed[0])
	if two.size() > 1:
		var alone: bool = _stands(two[0], where).distance_to(_stands(two[1], where)) > APART
		worth += 2.6 * cos(off) if alone else 0.9 * cos(off) - 0.35 * cos(off * 2.0)        # the face of whoever strikes, and of two rather the side than along the line
	worth += 0.7 * cos(yaw)                    # places are built to be seen from the south
	worth -= absf(lift - 6.0) * 0.03
	# Something behind them: a wood is better than haze
	var full: int = 0
	var view: Basis = Basis.looking_at(-_out(yaw, lift))
	for x: float in [-0.40, -0.2, 0.0, 0.2, 0.40]:
		for y: float in [0.03, 0.12, 0.2]:
			full += int(not solid.clear(eye, eye + (view * Vector3(x, y, -1.0)).normalized() * 34.0))
	return worth + 2.4 * full / 15.0


## 0 to 1: how much of a point is covered by a body that stands in front of it.
func _behind_somebody(eye: Vector3, spot: Vector3, uid: int, where: Dictionary) -> float:
	var worst: float = 0.0
	for u: CombatUnit in arena.sim.units:
		if u.uid == uid or not u.active() or u.hidden:
			continue
		var foot: Vector3 = _stands(u.uid, where)
		var pair: PackedVector3Array = Geometry3D.get_closest_points_between_segments(eye, spot, foot, foot + Vector3.UP * _tall(u.uid))
		var wide: float = 0.34 * maxf(1.0, _tall(u.uid) / 1.8)
		worst = maxf(worst, 1.0 - smoothstep(wide * 0.6, wide * 1.3, pair[0].distance_to(pair[1])))
	return worst


## How many others stand between the camera and what it looks at, those right before the lens most of all.
func _in_front(eye: Vector3, middle: Vector3) -> float:
	var two: Array[int] = _cast()
	var way: Vector3 = Vector3(middle.x - eye.x, 0.0, middle.z - eye.z)
	var sum: float = 0.0
	for u: CombatUnit in arena.sim.units:
		if two.has(u.uid) or not u.active() or u.hidden:
			continue
		var to: Vector3 = _stands(u.uid) - eye
		to.y = 0.0
		var deep: float = to.dot(way.normalized())
		if deep > -0.3 and deep < way.length() + 0.2 and absf(to.cross(way.normalized()).y) < maxf(0.5, deep * 0.5):
			sum += 1.0 if deep > way.length() * 0.6 else 1.8
	return sum


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if arena == null or arena.sim == null or not busy():
		return
	var real: float = delta / maxf(0.01, Engine.time_scale)
	_t += delta
	near_by = move_toward(near_by, _goal, _speed * real)
	if near_by <= 0.0:
		_give_back()
		return
	_pace()
	_follow(delta)
	var k: float = near_by * near_by * near_by * (near_by * (near_by * 6.0 - 15.0) + 10.0)
	_place(k)
	_dress(k)
	if not current:
		make_current()


## Time slows into the blow and picks up again after it.
func _pace() -> void:
	var left: float = float(moment["at"]) - (arena.sim.time + arena._since_tick)
	var slow: float = smoothstep(SLOW_FROM + 0.10, SLOW_FROM, left) * smoothstep(-SLOW_TO - 0.16, -SLOW_TO, left)
	Engine.time_scale = lerpf(1.0, SLOW, slow) if _slows else 1.0


func _follow(delta: float) -> void:
	var framed: Array = _frame({}, _yaw, _lift)
	var k: float = 1.0 if _fresh else 1.0 - exp(-delta * FOLLOWS)
	_at = _at.lerp(framed[0], k)
	_far = lerpf(_far, framed[1], k * (1.0 if _fresh else 0.6))
	var eye: Vector3 = _at + _out(_yaw_to, _lift) * _far
	var two: Array[int] = _cast()
	var hidden: bool = false
	for uid: int in two:
		var head: Vector3 = _stands(uid) + Vector3.UP * _tall(uid) * 0.9
		if arena.sim.unit(uid).active() and (not solid.clear(eye, head) or _behind_somebody(eye, head, uid, {}) > 0.7):
			hidden = true
	_covered = _covered + delta if hidden else 0.0
	if _covered > 0.18:
		_covered = -0.5                       # one step aside, then look again
		var step: float = _step_aside()
		if step != 0.0:
			_yaw_to += step
			report["turned"] += 1
	_yaw = lerp_angle(_yaw, _yaw_to, 1.0 - exp(-delta * 3.0))
	_fresh = false


## The smallest turn after which both can be seen again, or 0 when there is none.
func _step_aside() -> float:
	var two: Array[int] = _cast()
	for i: int in range(1, 8):
		for side: float in [1.0, -1.0]:
			var turn: float = deg_to_rad(12.0) * i * side
			var framed: Array = _frame({}, _yaw_to + turn, _lift)
			var eye: Vector3 = framed[0] + _out(_yaw_to + turn, _lift) * float(framed[1])
			var fine: bool = solid.room(eye, 0.4)
			for uid: int in two:
				var head: Vector3 = _stands(uid) + Vector3.UP * _tall(uid) * 0.9
				fine = fine and solid.clear(eye, head) and _behind_somebody(eye, head, uid, {}) < 0.4
			if fine:
				return turn
	return 0.0


## The last word on where the camera is. Whatever the angle: not behind a wall, not in anybody, not in the ground.
func _stand(from: Vector3, out: Vector3, far_off: float) -> Vector3:
	var free: float = solid.reach(from, from + out * (far_off + 0.3)) - 0.3
	var eye: Vector3 = from + out * clampf(free, 0.6, far_off)
	for u: CombatUnit in arena.sim.units:
		if not u.active() or u.hidden:
			continue
		var foot: Vector3 = _stands(u.uid)
		var away: Vector2 = Vector2(eye.x - foot.x, eye.z - foot.z)
		var wide: float = BODY * maxf(1.0, _tall(u.uid) / 1.8)
		if away.length() < wide and eye.y < foot.y + _tall(u.uid) + 0.2:
			var to: Vector2 = Vector2(foot.x, foot.z) + (away.normalized() if away.length() > 0.01 else Vector2(out.x, out.z).normalized()) * wide
			eye = Vector3(to.x, eye.y, to.y)
	eye.y = maxf(eye.y, arena.place.height(Vector2(eye.x, eye.z)) + EYE_LOW * 0.8)
	free = solid.reach(from, eye + (eye - from).normalized() * 0.25)          # a step out of somebody's way may end in a post
	if free < from.distance_to(eye) + 0.2:
		eye = from + (eye - from).normalized() * maxf(0.6, free - 0.25)
	return eye


func _place(k: float) -> void:
	var eye: Vector3 = _stand(_at, _out(_yaw, _lift), _far)
	var above: MasterCamera = arena.camera
	if k < 1.0:
		# From one to the other as a zoom goes: each part of the way the same share nearer
		var from_out: Vector3 = (above.position - above.focus).normalized()
		var to_out: Vector3 = (eye - _at).normalized()
		var middle: Vector3 = above.focus.lerp(_at, 1.0 - pow(1.0 - k, 2.0))
		var away: float = exp(lerpf(log(above.distance), log(eye.distance_to(_at)), k))
		position = middle + from_out.slerp(to_out, k) * away
		look_at(middle)
		fov = lerpf(above.fov, LENS, k)
	else:
		position = eye
		look_at(_at)
		fov = LENS
	# A hand holds it
	var s: float = deg_to_rad(SWAY) * k
	var jolt: float = arena.camera.shake * arena.camera.shake * (0.012 if MasterCamera.shaking else 0.0) * k
	rotate_object_local(Vector3.RIGHT, s * (0.6 * sin(_t * 1.7) + 0.4 * sin(_t * 3.1 + 1.0)) + jolt * sin(_t * 71.0))
	rotate_object_local(Vector3.UP, s * (0.7 * sin(_t * 1.3 + 2.0) + 0.3 * sin(_t * 2.7)) + jolt * cos(_t * 53.0))
	rotate_object_local(Vector3.BACK, s * 0.6 * sin(_t * 0.9))
	if k >= 1.0:
		_note(eye)


## Kept for whoever checks the camera: how often it was where it should not be.
func _note(eye: Vector3) -> void:
	report["frames"] += 1
	report["inside"] += int(not solid.room(eye, 0.12))
	for uid: int in _cast():
		if arena.sim.unit(uid).active() and not solid.clear(eye, _stands(uid) + Vector3.UP * _tall(uid) * 0.9):
			report["blocked"] += 1
			return


## Everything the picture from above does for itself, undone by as much as this camera is near.
func _dress(k: float) -> void:
	var turn: float = atan2(global_basis.z.x, global_basis.z.z)
	_cards.turn_to(global_basis.orthonormalized(), k)
	_chips.near = k
	_floor.near = k
	# People are leaned towards the camera above. From here they have to stand
	var lean: Basis = Basis(_own_lean.x.lerp(Vector3.RIGHT, k), _own_lean.y.lerp(Vector3.UP, k), _own_lean.z.lerp(Vector3.BACK, k))
	var seen: Basis = Basis(_own_turn.get_rotation_quaternion().slerp((Basis(Vector3.RIGHT, deg_to_rad(8.0)) * Basis(Vector3.UP, -turn)).get_rotation_quaternion(), k))
	_lean_to(lean, seen, k)
	for l: Array in _keys:
		(l[0] as DirectionalLight3D).basis = Basis(Vector3.UP, turn * k) * (l[1] as Basis)
	_fill.visible = true
	_fill.light_energy = _bright * k
	_fill.global_basis = global_basis * Basis(Vector3.UP, 0.45 * _side) * Basis(Vector3.RIGHT, -0.35)
	var env: Environment = arena.place.env
	var haze: Color = arena.place.light["haze"]                  # from above it is only at the edge. From here it is the whole sky
	env.background_color = haze.lerp(haze.darkened(DUSKIER), k)
	env.fog_light_color = env.background_color
	env.fog_depth_begin = lerpf(env.fog_depth_begin, 9.0, k)
	env.fog_depth_end = lerpf(env.fog_depth_end, 46.0, k)
	arena.place.set_focus(arena.camera.focus.lerp(_at, k), lerpf(arena.camera.distance, 60.0, k))
	arena.place._mist_look.set_shader_parameter("density", _mist * (1.0 - 0.75 * k))
	var look: CameraAttributesPractical = attributes
	look.dof_blur_amount = 0.05 * k
	look.dof_blur_far_distance = position.distance_to(_at) + 2.2
	look.dof_blur_far_transition = 7.0
	for c: CanvasItem in _hidden:
		c.modulate.a = 1.0 - smoothstep(0.0, 0.35, k)


func _lean_to(lean: Basis, seen: Basis, k: float) -> void:
	arena.people._lean = lean
	var back: Basis = lean.inverse()
	for m: ShaderMaterial in arena.people._shaders:
		m.set_shader_parameter("upright", seen * back)
		m.set_shader_parameter("leaned", lean)
		m.set_shader_parameter("unleaned", back)
		var what: String = m.shader.resource_path.get_file()
		if what in ["live_figure.gdshader", "star_fight.gdshader"]:
			m.set_shader_parameter("sun", Vector3(lerpf(-SUN.x, SUN.x * _side, k), SUN.y, SUN.z))
		if what == "star_ink.gdshader":
			m.set_shader_parameter("wide", lerpf(STAR_INK.x, STAR_INK.y, k))
		elif what in ["live_edge.gdshader", "star_edge.gdshader"]:        # whose side somebody is on is asked from above. From here it is a white sticker
			m.set_shader_parameter("wide", lerpf(EDGE.x, 0.0, k))
			m.set_shader_parameter("behind", lerpf(EDGE.y, 0.035, k))      # so far behind them it would slide out at the side of whoever is near the lens
		elif what == "live_ink.gdshader":
			m.set_shader_parameter("wide", lerpf(INK.x, INK.y, k))
		elif what == "live_xray.gdshader":
			m.set_shader_parameter("strength", 0.62 * (1.0 - k))      # who is hidden from above is not hidden from here


func _give_back() -> void:
	Engine.time_scale = 1.0
	arena.camera.make_current()
	_cards.turn_to(Basis.IDENTITY, 0.0)
	_chips.near = 0.0
	_floor.near = 0.0
	_lean_to(_own_lean, _own_turn, 0.0)
	for l: Array in _keys:
		(l[0] as DirectionalLight3D).basis = l[1]
	_fill.visible = false
	arena.place.env.background_color = arena.place.light["haze"]
	arena.place.env.fog_light_color = arena.place.light["haze"]
	arena.place._mist_look.set_shader_parameter("density", _mist)
	for c: CanvasItem in _hidden:
		c.modulate.a = 1.0
