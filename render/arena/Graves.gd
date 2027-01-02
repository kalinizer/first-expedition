class_name Graves extends RefCounted
## Stones where somebody of yours fell on an earlier visit, and whoever comes by first says whose they are. See Trodden.

const NEAR: float = 4.5          # metres from which they see what it is
const APART: float = 1.1         # two who fell on one spot lie side by side

var _left: Array = []            # [where, name], not spoken of yet


static func make(view: Node3D, bp: FloorBlueprint, material: Material) -> Graves:
	var g: Graves = Graves.new()
	var stand: Array[Vector2] = []
	for f: Array in bp.trodden.get("fell", []):
		var at: Vector2 = Vector2(float(f[0]), float(f[1])) / 10.0
		while stand.any(func(o: Vector2) -> bool: return o.distance_to(at) < APART):
			at.x += APART
		if bp.land != null and bp.land.at(at) != Country.OPEN:
			continue
		stand.append(at)
		g._left.append([at, str(f[2])])
		var kit: ArenaKit = ArenaKit.new()
		ArenaThings.build(kit, "cairn", 0.5)
		var n: MeshInstance3D = kit.node()
		n.material_override = material
		n.position = ArenaView.to3(at)
		n.scale = Vector3.ONE * 0.78
		n.rotation.y = sin(at.x * 3.1 + at.y * 1.7) * 0.5
		view.add_child(n)
	return g


func look(sim: CombatSimulator, overlay: TacticalSwipeOverlay) -> void:
	if _left.is_empty() or sim.ticks % 10 != 0:
		return
	for g: Array in _left:
		for u: CombatUnit in sim.living(0):
			if u.pos.distance_to(g[0]) < NEAR:
				overlay.say(u.uid, "%s fell here." % g[1], Color("f3e7cf"), 1)
				_left.erase(g)
				return
