class_name SalinShadows extends Node3D
## Where each of them believes they have to be: their own figure, flat and pale, at every place they have not been to yet, with dots on
## the ground from the body to it. It only reads arena.sim. The number over it and how they know it are drawn by SalinHud.

const NEAR: float = 0.9              # two steps closer than this are one figure
const BESIDE: float = 0.75           # how far apart two people are drawn who believe in the same place
const APART: float = 0.42            # metres between two dots
const CAPACITY: int = 300
const TINT: Color = Color("17233a")     # the line round it

var arena: ArenaView
var _dots: MultiMesh
var _age: float = 0.0


func _ready() -> void:
	var dot: CylinderMesh = CylinderMesh.new()
	dot.top_radius = 1.0
	dot.bottom_radius = 1.0
	dot.height = 0.01
	dot.radial_segments = 10
	dot.rings = 0
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.disable_fog = true
	dot.material = m
	_dots = MultiMesh.new()
	_dots.transform_format = MultiMesh.TRANSFORM_3D
	_dots.use_colors = true
	_dots.mesh = dot
	_dots.instance_count = CAPACITY
	_dots.visible_instance_count = 0
	_dots.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(240, 40, 240))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _dots
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Every shadow there is now: [{uid, at, steps: "1" or "1, 2", how, shown: at, or beside it when another shadow stands there, first: whether it is the next one of this person}]
static func places(sim: CombatSimulator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var fight: Dictionary = (sim.mind.get("salin", {}) as Dictionary).get("fight", {})
	var now: Dictionary = fight.get("now", {})
	if now.is_empty() or sim.outcome != "":
		return out
	var carriers: Dictionary = {}
	for w: Dictionary in fight.get("words", []):
		if w["id"] == now["id"]:
			carriers = w["carriers"]
	for uid: int in now.get("does", {}):
		var u: CombatUnit = sim.unit(uid)
		if u == null or not u.active():
			continue
		var how: String = str((carriers.get(u.hero.hero_id, {}) as Dictionary).get("how", "")) if u.hero != null else ""
		var steps: Array = (now["does"][uid] as Array).filter(func(b: Dictionary) -> bool: return not b["done"])
		steps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["when"]) < int(b["when"]))
		var mine: Dictionary = {}
		for b: Dictionary in steps:
			if not mine.is_empty() and (mine["at"] as Vector2).distance_to(b["at"]) < NEAR:
				mine["steps"] += ", %d" % (int(b["when"]) + 1)
				continue
			var shown: Vector2 = b["at"]
			while out.any(func(o: Dictionary) -> bool: return (o["shown"] as Vector2).distance_to(shown) < BESIDE * 0.8):
				shown.x -= BESIDE
			mine = {"uid": uid, "at": b["at"], "shown": shown, "steps": str(int(b["when"]) + 1), "how": how, "first": mine.is_empty()}
			out.append(mine)
	return out


## Called by ArenaView between begin() and finish() of its people.
func draw(people: LiveFigures, delta: float) -> void:
	_age += delta
	var used: int = 0
	var from: Vector2 = Vector2.ZERO
	var count: Dictionary = {}
	for s: Dictionary in places(arena.sim):
		var u: CombatUnit = arena.sim.unit(s["uid"])
		var at: Vector2 = s["shown"]
		if s["first"]:
			from = Vector2(arena.shown_position(u.uid).x, arena.shown_position(u.uid).z)
		var n: int = int(count.get(u.uid, 0))
		count[u.uid] = n + 1
		used = _path(from, at, used)
		from = at
		var target: CombatUnit = arena.sim.unit(int(arena.sim.mind["salin"]["fight"]["now"].get("target", -1)))
		var look: Vector2 = (target.pos - at).normalized() if target != null and target.pos.distance_to(at) > 0.1 else u.facing
		if u.hero != null:
			people.add("salin %d %d" % [u.uid, n], ArenaView._layers(u), Palettes.hero_row(u.hero.visual), ArenaView.to3(at), "idle", 1.0, look, delta,
				1.0, 0.0, 0.0, 1.0, {"cut": LiveFigures.cut_of(u.hero.visual, u.hero.star_rank), "outline": TINT, "xray": SalinHud.PALE})
	_dots.visible_instance_count = used


## Pale dots on dark ones, so that they show on any ground. They walk slowly towards the place.
func _path(a: Vector2, b: Vector2, used: int) -> int:
	var long: float = a.distance_to(b) - 0.45
	var d: float = 0.65 + (fposmod(_age * 0.5, APART) if UiKit.motion else 0.0)
	while d < long and used + 2 <= CAPACITY:
		var p: Vector2 = a.move_toward(b, d)
		_dots.set_instance_transform(used, Transform3D(Basis.from_scale(Vector3(0.13, 1, 0.13)), ArenaView.to3(p, 0.06)))
		_dots.set_instance_color(used, SalinHud.INK)
		_dots.set_instance_transform(used + 1, Transform3D(Basis.from_scale(Vector3(0.085, 1, 0.085)), ArenaView.to3(p, 0.09)))
		_dots.set_instance_color(used + 1, SalinHud.PALE)
		used += 2
		d += APART
	return used
