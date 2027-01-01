class_name Weight extends Node3D
## What a blow leaves behind besides the number: how heavy it was, the marks on whatever somebody was thrown against, and the
## arrows that stayed where they came down. Only the picture; the fight never reads any of it.

const HEAVY_BLOW: float = 0.4          # from here on the ground, the cloth and the small things answer
const SHORT: float = 0.03              # seconds the two stand still after the lightest blow
const LONG: float = 0.17               # and after the heaviest
const STILL: float = 0.06              # how fast a held body lives. Not nothing: what springs divides by time
const THROWN: float = 0.55             # metres beyond somebody's own width in which a wall stops them
const MARKS: int = 24
const ARROWS: int = 40
const IN_A_SHIELD: int = 3
const SOLID: float = 0.48              # half as thick as the walls across a field are built
const HELMETS: int = 12
const ROUND: float = 0.15              # a helmet's half width, metres
const IRON_TAKES: float = 0.2         # of a blow: from here on it is the armour that is heard
const IRON_ON: Dictionary = {"body_plate": ["body", "arm", "leg"], "body_mail": ["body", "arm"], "head_helm": ["head"], "head_hob_helm": ["head"]}
## What comes off, and what is under it.
const HATS: Dictionary = {"head_helm": "head_crop", "head_hob_helm": "head_hob", "head_goblin_cap": "head_goblin", "of_captain": "", "of_shellcap": ""}

var marks_made: int = 0
var helmets: Array[Dictionary] = []    # {p, v, at: the turn it has rolled, axis, colour}
var stuck: Array[Dictionary] = []      # {at: Transform3D}: in the ground and in walls
var in_shield: Dictionary = {}         # who -> [Transform3D in the space of their shield]
var _marks: MultiMesh
var _arrows: MultiMesh
var _domes: MultiMesh
var _flying: Array[Dictionary] = []    # the shots of the tick before
var _mark_at: int = 0


func _ready() -> void:
	var square: QuadMesh = QuadMesh.new()
	square.size = Vector2.ONE
	var skin: StandardMaterial3D = StandardMaterial3D.new()
	skin.albedo_texture = _splash()
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	square.material = skin
	_marks = _pool(square, MARKS * 3)
	_arrows = _pool(Sparks._arrow(), ARROWS + IN_A_SHIELD * 8)
	_domes = _pool(_dome(), HELMETS)


func _pool(mesh: Mesh, room: int) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = room
	many.visible_instance_count = 0
	many.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 40, 160))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return many


## A round cap with a rim, its middle at the origin.
static func _dome() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rings: Array[Vector2] = [Vector2(1.22, -0.35), Vector2(1.0, -0.28), Vector2(0.92, 0.18), Vector2(0.62, 0.55), Vector2(0.0, 0.7)]
	var sides: int = 10
	for r: int in rings.size() - 1:
		for i: int in sides:
			var a: float = TAU * i / sides
			var b: float = TAU * (i + 1) / sides
			var q: Array[Vector3] = []
			for c: Array in [[a, rings[r]], [a, rings[r + 1]], [b, rings[r + 1]], [b, rings[r]]]:
				var ring: Vector2 = c[1]
				q.append(Vector3(cos(c[0]) * ring.x, ring.y, sin(c[0]) * ring.x) * ROUND)
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color.WHITE if r > 0 else Color(0.7, 0.7, 0.7))
				st.add_vertex(q[j])
	st.generate_normals()
	st.set_material(Sparks._lit())
	return st.commit()


# ------------------------------------------------------------------ armour

## Whether it was iron that took the blow: they wear it where they were struck, and it kept a fair part of it off.
static func on_iron(layers: Array[String], part: String, armour: float, through: float) -> bool:
	if armour <= 0.0 or armour / (armour + maxf(1.0, through)) < IRON_TAKES:
		return false
	var at: String = part.get_slice("_", 0)
	return layers.any(func(l: String) -> bool: return (IRON_ON.get(l.trim_suffix("_slim"), []) as Array).has(at))


# ------------------------------------------------------------------ helmets

static func hat_of(layers: Array[String]) -> String:
	for l: String in layers:
		if HATS.has(l.trim_suffix("_slim")):
			return l.trim_suffix("_slim")
	return ""


## The same person without it.
static func bare(layers: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for l: String in layers:
		var plain: String = l.trim_suffix("_slim")
		if not HATS.has(plain):
			out.append(l)
		elif HATS[plain] != "":
			out.append(HATS[plain])
	return out


func knock_off(at: Vector3, way: Vector2, hat: String) -> void:
	way = way.normalized() if way.length() > 0.01 else Vector2.RIGHT
	var v: Vector3 = Vector3(way.x, 0.0, way.y).rotated(Vector3.UP, 0.5 if helmets.size() % 2 == 0 else -0.5) * 2.4 + Vector3(0, 2.6, 0)
	helmets.append({"p": at, "v": v, "turn": 0.0, "axis": v.cross(Vector3.UP).normalized(),
		"c": Color("7a5a3c") if hat == "head_goblin_cap" else Color("aab4c2")})
	if helmets.size() > HELMETS:
		helmets.pop_front()


## Something heavy came down there: a helmet that lies near gets going again.
func kick(at: Vector3, reach: float, hard: float) -> void:
	for h: Dictionary in helmets:
		var from: Vector3 = (h["p"] as Vector3) - at
		var near: float = 1.0 - Vector2(from.x, from.z).length() / reach
		if near > 0.0:
			h["v"] = Vector3(from.x, 0.0, from.z).normalized() * 2.2 * near * hard + Vector3(0, 2.4 * near * hard, 0)
			h["axis"] = (h["v"] as Vector3).cross(Vector3.UP).normalized()


## It flies, bounces, rolls and comes to rest. True the moment it first strikes the ground.
static func roll(h: Dictionary, delta: float) -> bool:
	var v: Vector3 = h["v"]
	var p: Vector3 = h["p"]
	v.y -= 12.0 * delta
	p += v * delta
	var floor_at: float = ArenaView.to3(Vector2(p.x, p.z), ROUND * 0.6).y
	var struck: bool = false
	if p.y <= floor_at:
		struck = v.y < -1.5
		p.y = floor_at
		v.y = -v.y * 0.4 if v.y < -0.8 else 0.0
		var slows: float = pow(0.22, delta)       # along the ground it rolls out in a second or two
		v.x *= slows
		v.z *= slows
		if Vector2(v.x, v.z).length() < 0.12:
			v.x = 0.0
			v.z = 0.0
	h["turn"] = float(h["turn"]) + Vector2(v.x, v.z).length() * delta / ROUND
	h["v"] = v
	h["p"] = p
	return struck


## A dent with cracks and grit running out of it, the same every time.
static func _splash() -> ImageTexture:
	var side: int = 64
	var img: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	var cracks: Array[Vector2] = [Vector2(0.4, 30), Vector2(1.5, 21), Vector2(2.3, 28), Vector2(3.2, 18), Vector2(4.1, 31), Vector2(4.9, 16), Vector2(5.6, 26)]   # angle, how far
	for y: int in side:
		for x: int in side:
			var from: Vector2 = Vector2(x - 32, y - 32)
			var r: float = from.length()
			var a: float = clampf((11.0 + 3.0 * sin(from.angle() * 5.0) + 2.0 * sin(from.angle() * 11.0) - r) * 0.35, 0.0, 1.0)
			for c: Vector2 in cracks:
				var off: float = absf(angle_difference(from.angle(), c.x + 0.12 * sin(r * 0.45))) * r
				if r < c.y:
					a = maxf(a, clampf(1.9 * (1.0 - r / c.y) + 0.35 - off, 0.0, 1.0))
			if hash(Vector2i(x / 2, y / 2)) % 19 == 0 and r < 24.0:      # grit
				a = maxf(a, 0.8)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## How heavy a blow is, 0 to 1: how much of them it took, and more when it went home or came down from far up.
static func of(amount: float, max_hp: float, crit: bool, heavy: bool) -> float:
	var w: float = amount / maxf(1.0, max_hp) * 4.0 + (0.25 if crit else 0.0)
	if heavy:
		w = maxf(w, 0.6) + 0.1
	return clampf(w, 0.0, 1.0)


static func freeze(w: float) -> float:
	return lerpf(SHORT, LONG, clampf(w, 0.0, 1.0))


# ------------------------------------------------------------------ walls

## Whether something stands there that a body or an arrow does not go through.
static func solid_at(sim: CombatSimulator, p: Vector2) -> bool:
	for w: Dictionary in sim.bp.walls:
		if absf(p.x - float(w["x"])) < SOLID and (p.y < float(w["gap_from"]) or p.y > float(w["gap_to"])):
			return true
	if sim.bp.land != null and not sim.bp.rooms.is_empty() and sim.bp.land.at(p) in [Country.ROCK, Country.WALL]:
		return true
	for s: Dictionary in sim.structures:
		if s["kind"] in ["barricade", "gate", "wagon"] and float(s["hp"]) > 0.0 and p.distance_to(s["pos"]) < 0.7:
			return true
	return false


## The first place along a way where something solid begins, or INF. Where somebody already stands inside it (a wagon) does not count.
static func first(sim: CombatSimulator, from: Vector2, way: Vector2, far: float) -> Vector2:
	if solid_at(sim, from):
		return Vector2.INF
	var step: float = 0.08
	var d: float = step
	while d <= far:
		var p: Vector2 = from + way * d
		if solid_at(sim, p):
			return p - way * step * 0.5
		d += step
	return Vector2.INF


## Somebody thrown that way from there. True when there was a wall to leave a mark on.
func thrown(sim: CombatSimulator, from: Vector2, way: Vector2, radius: float, w: float) -> bool:
	if way.length() < 0.01:
		return false
	way = way.normalized()
	var at: Vector2 = first(sim, from, way, radius + THROWN)
	if at == Vector2.INF:
		return false
	var wide: float = lerpf(0.75, 1.25, w)
	var tone: Color = Color(0.10, 0.04, 0.05, 0.85)
	# On the face, turned half to whoever looks: a wall that runs into the picture is seen edge on
	var face: Vector3 = (-ArenaView.way3(way) + Vector3(0, 0, 0.75)).normalized()
	var upright: Basis = Basis.looking_at(-face, Vector3.UP)
	# Pale where the stone or the wood was scraped, dark in the middle: it has to show on a black rock and on a pale wall
	var on_it: Vector3 = ArenaView.to3(at - way * 0.12, 0.95) + Vector3(0, 0, 0.14)
	_mark(Transform3D(upright.scaled_local(Vector3(wide * 1.5, wide * 1.7, 1.0)), on_it), Color(0.72, 0.64, 0.53, 0.55))
	_mark(Transform3D(upright.scaled_local(Vector3(wide * 0.8, wide, 1.0)), on_it + face * 0.02 - Vector3(0, 0.08, 0)), tone)
	# and what comes down from it to the foot of the wall
	var flat: Basis = Basis(Vector3.RIGHT, -PI / 2.0)
	_mark(Transform3D(flat.scaled(Vector3(wide * 0.9, 1.0, wide * 0.9)), ArenaView.to3(at - way * 0.3, 0.04)), Color(tone, 0.6))
	marks_made += 1
	return true


func _mark(t: Transform3D, c: Color) -> void:
	var room: int = _marks.instance_count
	_marks.set_instance_transform(_mark_at, t)
	_marks.set_instance_color(_mark_at, c)
	_marks.visible_instance_count = maxi(_marks.visible_instance_count, _mark_at + 1)
	_mark_at = (_mark_at + 1) % room


# ------------------------------------------------------------------ arrows

## Every tick: a shot that is gone without anybody to hit comes down where it was going.
func watch(sim: CombatSimulator) -> void:
	for old: Dictionary in _flying:
		if old["kind"] != "arrow" or sim.shots.any(func(s: Dictionary) -> bool: return is_same(s, old)):
			continue
		var t: CombatUnit = sim.unit(int(old["to"]))
		if t != null and (not t.active() or t.team == 1 and t.hidden):
			var way: Vector2 = (t.pos - (old["at"] as Vector2)).normalized()
			plant(sim, old["at"], way if way.length() > 0.0 else Vector2.RIGHT, 1.8)
	_flying.assign(sim.shots)


## An arrow that goes on that way from there and stays: in a wall when one comes first, otherwise in the ground.
func plant(sim: CombatSimulator, from: Vector2, way: Vector2, far: float) -> void:
	way = way.normalized()
	var wall: Vector2 = first(sim, from, way, far)
	var t: Transform3D
	var spread: float = float(stuck.size() % 5 - 2) * 0.12
	if wall != Vector2.INF:
		t = Transform3D(Basis.looking_at(Vector3(way.x, -0.12, way.y)), ArenaView.to3(wall - way * 0.36, 1.05 + spread))
	else:
		var tip: Vector2 = from + way * far + way.orthogonal() * spread * 2.0
		var dir: Vector3 = Vector3(way.x, -0.85, way.y).normalized()
		t = Transform3D(Basis.looking_at(dir), ArenaView.to3(tip, 0.0) - dir * 0.46)
	stuck.append({"at": t})
	if stuck.size() > ARROWS:
		stuck.pop_front()


## An arrow that a shield took. False when they carry none, and it goes into the ground in front of them.
func take(people: LiveFigures, who: int, from: Vector2) -> bool:
	var shield: Variant = people.shield_at(who)
	if shield == null:
		return false
	var held: Array = in_shield.get_or_add(who, [])
	var n: int = held.size()
	var s: Transform3D = shield
	var dir: Vector3 = Vector3(-from.x, -0.15, -from.y).normalized()      # from is the way back to the bow
	var at: Vector3 = s.origin + Vector3(0.0, 0.14 * (n % 3 - 1), 0.0) - dir * 0.42 + dir.cross(Vector3.UP) * 0.09 * (n % 2 * 2 - 1)
	held.append(s.affine_inverse() * Transform3D(Basis.looking_at(dir), at))
	if held.size() > IN_A_SHIELD:
		held.pop_front()
	return true


func draw(people: LiveFigures, delta: float = 0.0) -> void:
	for i: int in helmets.size():
		var h: Dictionary = helmets[i]
		if delta > 0.0 and roll(h, delta) and not h.has("rang"):
			h["rang"] = true
			Sound.play("block", -10.0, 1.4)
		var turned: Basis = Basis(h["axis"], float(h["turn"])) if (h["axis"] as Vector3).length() > 0.5 else Basis.IDENTITY
		_domes.set_instance_transform(i, Transform3D(turned, h["p"]))
		_domes.set_instance_color(i, h["c"])
	_domes.visible_instance_count = helmets.size()
	var n: int = 0
	for a: Dictionary in stuck:
		_put(n, a["at"])
		n += 1
	for who: int in in_shield:
		var shield: Variant = people.shield_at(who)
		if shield == null:
			continue
		for local: Transform3D in in_shield[who]:
			if n >= _arrows.instance_count:
				break
			_put(n, (shield as Transform3D) * local)
			n += 1
	_arrows.visible_instance_count = n


func _put(i: int, t: Transform3D) -> void:
	_arrows.set_instance_transform(i, Transform3D(t.basis.orthonormalized().scaled_local(Vector3(1.8, 1.8, 1.0)), t.origin))
	_arrows.set_instance_color(i, Color.WHITE)
