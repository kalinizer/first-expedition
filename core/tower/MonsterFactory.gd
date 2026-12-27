class_name MonsterFactory extends RefCounted

const DIFFICULTY_SCALE: Dictionary = {"Standard": 1.0, "Hardcore": 1.25, "Unmeasurable": 1.25}


static func row(kind: String) -> Dictionary:
	return Tables.table("floors_1_20")["monsters"][kind]


static func create(kind: String, uid: int, pos: Vector2, floor_num: int, difficulty: String, bp: FloorBlueprint) -> CombatUnit:
	var m: Dictionary = row(kind)
	var scale: float = float(DIFFICULTY_SCALE[difficulty]) * (1.0 + 0.04 * (floor_num - 1))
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
	u.radius = float(m.get("radius", 0.42))
	u.boss = bool(m.get("boss", false))
	if u.boss:
		u.label = bp.boss_title
		u.guard_max = float(m["guard_hp"]) * scale
		u.guard = u.guard_max
		u.max_hp *= float(bp.boss_affix.get("hp", 1.0))
		u.interval *= float(bp.boss_affix.get("interval", 1.0))
	u.hp = u.max_hp
	return u
