class_name TowerWorld extends RefCounted
## What the Tower takes from the world an account's people come out of. Two floors, more or less, stand in each of its
## lands, in the order they fell, and the ending shows more the higher one climbs. {} for accounts from before one world.
## Rebuilt from the seed, never saved. The rule of the air is only for accounts that began with it: GameSession.tower_air.


## The lands of a world are walked through once every ten floors, however tall the Tower gets: a floor somebody knows never turns into another.
const SPAN: int = 10


static var _rows: Dictionary = {}          # "root:floor" -> row


## {end, land, name, depth 0..1, ground: {grass, soil, rock, leaf: Color}, cover: Color with how much of it as alpha,
## light: {}, how, energy, mist, saturation, air, things, water, tree, wood, stone, bush}
static func row(root: int, floor_num: int) -> Dictionary:
	var key: String = "%d:%d" % [root, floor_num]
	if not _rows.has(key):
		if _rows.size() > 60:
			_rows.clear()
		_rows[key] = _make(root, floor_num)
	return _rows[key]


static func of(s: GameSession, floor_num: int) -> Dictionary:
	return row(s.root, floor_num) if s != null and s.one_world else {}


## The rule of the air on this floor, or {}.
static func air(root: int, floor_num: int) -> Dictionary:
	var t: Dictionary = Tables.table("tower_worlds")
	return t["rules"][t["ends"][OneWorld.glimpse(root)["end"]]["rule"]] if floor_num >= int(t["from_floor"]) else {}


static func _make(root: int, floor_num: int) -> Dictionary:
	var t: Dictionary = Tables.table("tower_worlds")
	var w: Dictionary = OneWorld.generate(root)
	var lands: Array = w["lands"]
	var at: Dictionary = lands[mini(lands.size() - 1, (floor_num - 1) % SPAN * lands.size() / SPAN)]
	var l: Dictionary = t["lands"][at["kind"]]
	var e: Dictionary = t["ends"][w["end"]]
	var rng: DeterministicStream = DeterministicStream.derive(root, "TOWER_LOOK", floor_num)
	var whole: DeterministicStream = DeterministicStream.derive(root, "TOWER_LOOK", 0)      # the same on every floor of one account
	var turn: float = whole.range_f(-0.055, 0.055)
	var strong: float = whole.range_f(0.85, 1.2)
	var depth: float = lerpf(0.55, 1.0, clampf(float(floor_num - 1) / (SPAN - 1), 0.0, 1.0))
	var ground: Dictionary = {}
	for k: String in ["grass", "soil", "rock"]:
		ground[k] = _turned(Color(str(l[k])), turn + rng.range_f(-0.012, 0.012), strong)
		ground[k] = Color.from_hsv(ground[k].h, minf(ground[k].s, 0.32 if k != "grass" else 0.40), ground[k].v)      # the ground is not the picture
	ground["leaf"] = (ground["grass"] as Color).lerp(Color(str(e["leaf"][0])), float(e["leaf"][1]) * depth)
	var cover: Color = _turned(Color(str(e["cover"][0])), turn * 0.6, strong)
	cover.a = float(e["cover"][1]) * depth
	var light: Dictionary = {}
	for k: String in e["light"]:
		light[k] = _turned(Color(str(e["light"][k])), turn, strong)
	return {"end": w["end"], "night": w["end"] == "Long Night", "land": at["name"], "name": w["name"], "depth": depth, "ground": ground, "cover": cover, "light": light,
		"how": float(e["how"]) * depth, "energy": lerpf(1.0, float(e["energy"]), depth), "mist": float(e["mist"]) * depth,
		"saturation": lerpf(1.0, float(e["saturation"]), depth), "air": e["air"], "things": e["things"], "water": Color(str(e["water"])),
		"tree": l["tree"], "wood": float(l["wood"]) * rng.range_f(0.8, 1.2), "stone": float(l["stone"]) * rng.range_f(0.8, 1.2), "bush": float(l["bush"]),
		"scatter": rng.next_u64()}


static func _turned(c: Color, by: float, strong: float) -> Color:
	return Color.from_hsv(fposmod(c.h + by, 1.0), clampf(c.s * strong, 0.0, 1.0), c.v)
