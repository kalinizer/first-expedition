class_name MonsterFactory extends RefCounted

const DIFFICULTY_SCALE: Dictionary = {"Standard": 1.0, "Hardcore": 1.25, "Unmeasurable": 1.25}


static func row(kind: String) -> Dictionary:
	var t: Dictionary = Tables.table("floors_1_20")
	return t["monsters"][kind] if t["monsters"].has(kind) else t["people"][kind]


static var _elites: Dictionary = {}


## The six any world has, and those its end, its sides and its work bring out.
static func elites() -> Dictionary:
	if _elites.is_empty():
		_elites = (Tables.table("floors_1_20")["elites"] as Dictionary).merged(Keepers.marks()).merged(Annals.marks())
	return _elites


static func create(kind: String, uid: int, pos: Vector2, floor_num: int, difficulty: String, bp: FloorBlueprint, elite: String = "") -> CombatUnit:
	var m: Dictionary = row(kind)
	var scale: float = float(DIFFICULTY_SCALE[difficulty]) * (1.0 + 0.04 * (SideDoors.depth_of(floor_num) - 1)) * bp.might
	var u: CombatUnit = CombatUnit.new()
	u.uid = uid
	u.team = 1
	u.kind = kind
	u.label = m["name"]
	u.pos = pos
	u.last_pos = pos
	u.facing = Vector2.LEFT
	u.max_hp = float(m["hp"]) * scale
	u.power = float(m["power"]) * scale
	u.armor = float(m["armor"])
	u.interval = float(m["interval"])
	u.reach = float(m["range"])
	u.speed = float(m["speed"])
	u.style = m["style"]
	u.swing = m["anim"]
	if u.style != "melee":
		u.reach *= float(bp.air.get("shots", 1.0)) if bp != null else 1.0
	u.radius = float(m.get("radius", 0.42))
	u.boss = bool(m.get("boss", false))
	u.guard_max = float(m.get("guard_hp", 0.0)) * scale
	u.guard = u.guard_max
	if elite != "":
		var e: Dictionary = elites()[elite]
		u.elite = elite
		u.label = "%s %s" % [e["name"], str(m["name"]).trim_prefix("Goblin ").trim_prefix("Hobgoblin ")]
		u.max_hp *= float(e.get("hp", 1.0))
		u.power *= float(e.get("power", 1.0))
		u.armor += float(e.get("armor", 0.0))
		u.interval *= float(e.get("interval", 1.0))
		u.speed *= float(e.get("speed", 1.0))
	if u.boss:
		u.label = bp.boss_title
		u.max_hp *= float(bp.boss_affix.get("hp", 1.0)) * (0.92 if bp.lore.get("known", false) else 1.0)
		u.interval *= float(bp.boss_affix.get("interval", 1.0))
	u.hp = u.max_hp
	return u
