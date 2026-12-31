class_name ToldShadows extends Node3D
## The same in a fight: where a wall still stands and a fire burns near it, a cloth hangs on it, and whoever of ours comes near throws the
## shadow of what is said of them. Everywhere else there is nothing. It only reads: arena.sim and the account.

const BACK_WALLS: Dictionary = {"siege_gate": -1.1, "night_camp": -0.8, "warlord_hall": -1.1, "bastion": -1.1}      # which places have one along the far side, and where

var arena: ArenaView
var _sheets: Array[ToldWall.HungCloth] = []
var _size: Dictionary = {}               # uid -> size. What people say does not change while they fight
var _wait: float = 0.0


func _ready() -> void:
	if not Salin.in_fight(arena.sim, "shadows"):
		set_process(false)
		return
	var t: Dictionary = ToldSize.table()["fight"]
	for w: Array in walls():
		var sheet: ToldWall.HungCloth = ToldWall.HungCloth.new(w[0], w[1], arena.people._lean, t)
		_sheets.append(sheet)
		add_child(sheet)
	set_process(not _sheets.is_empty())


## [where the cloth hangs, the fire that lights it], at most two, none on top of another.
func walls() -> Array[Array]:
	var t: Dictionary = ToldSize.table()["fight"]
	var able: Array[Vector3] = []
	var bp: FloorBlueprint = arena.sim.bp
	if bp.land != null:
		for w: Dictionary in bp.land.walls:
			var a: Vector2 = w["a"]
			var b: Vector2 = w["b"]
			var mid: Vector2 = (a + b) * 0.5
			var out: Vector2 = (mid - (bp.land.houses[w["of"]]["at"] as Vector2)).normalized()
			if out.y < -0.8 and _nobody_behind(bp.land, mid + Vector2(0, 0.55), t):      # the far wall of a house: we look at the inside of it
				able.append(ArenaView.to3(mid + Vector2(0, 0.55)))
	elif BACK_WALLS.has(arena.place.look.get("builder", "")):
		for f: Dictionary in arena.place.fires:
			able.append(Vector3((f["at"] as Vector3).x, 0.0, float(BACK_WALLS[arena.place.look["builder"]])))
	var out_of: Array[Array] = []
	for at: Vector3 in able:
		var lit: Vector3 = Vector3.INF
		for f: Dictionary in arena.place.fires:
			var p: Vector3 = f["at"]
			if Vector2(p.x - at.x, p.z - at.z).length() < minf(float(t["lit"]), Vector2(lit.x - at.x, lit.z - at.z).length() if lit != Vector3.INF else INF):
				lit = p
		if lit != Vector3.INF and not out_of.any(func(o: Array) -> bool: return (o[0] as Vector3).distance_to(at) < 9.0) and out_of.size() * int(t["each"]) < int(t["at_once"]):
			out_of.append([at, Vector3(at.x, at.y, at.z + 2.6)])      # shadows go to both sides of the middle, wherever the torch is
	return out_of


## A cloth never hides ground that somebody could stand on.
func _nobody_behind(land: Country, at: Vector2, t: Dictionary) -> bool:
	for x: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		for z: float in [1.3, 2.2, 3.1, 4.0]:
			if land.at(at + Vector2(x * float(t["wide"]), -z)) == Country.OPEN:
				return false
	return true


func _process(delta: float) -> void:
	var sim: CombatSimulator = arena.sim
	_wait -= delta
	if _wait <= 0.0:
		_wait = ToldWall.LOOK_AGAIN
		var near: Array[Array] = []
		for u: CombatUnit in sim.living(0):
			if u.hero != null:
				if not _size.has(u.uid):
					_size[u.uid] = ToldSize.of(GameState.session, u.hero.hero_id)
				near.append([u.uid, ArenaView.to3(u.pos), _size[u.uid]])
		for sheet: ToldWall.HungCloth in _sheets:
			sheet.choose(near)
	var sun: float = float(arena.place.light["sun_energy"])
	for sheet: ToldWall.HungCloth in _sheets:
		sheet.shine(Color.WHITE * clampf(0.45 + sun * 0.4, 0.45, 1.0), clampf(1.0 - sun * 0.15, 0.8, 1.0))
		sheet.spread()
		for c: ToldWall.Thrown in sheet.casts:
			if typeof(c.who) == TYPE_INT:
				c.follow(arena.people._bodies.get(c.who), arena._shown.get(c.who, Vector3.ZERO), delta)
