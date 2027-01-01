class_name ArenaLooks extends RefCounted
## Which look a floor gets, from data/arena_looks.json. Adding a biome is a row there; only a new kind of
## place needs a new builder in ArenaSet.

static var override: String = ""      # for tests/ArenaShots.gd


static func name_for(bp: FloorBlueprint) -> String:
	if override != "":
		return override
	if SideDoors.id_of(bp.floor_number) != "":
		return SideDoors.row(bp.floor_number)["look"]
	var b: Dictionary = biome(bp)
	var by_floor: Dictionary = b["by_floor"]
	if by_floor.has(str(bp.floor_number)):
		return by_floor[str(bp.floor_number)]
	return b["by_mode"].get(bp.mission_mode, "road")


## The loop that is the air of this place.
static func air(bp: FloorBlueprint) -> String:
	return Tables.table("arena_looks")["sounds"][name_for(bp)][0]


## What a foot sounds like there.
static func footing(bp: FloorBlueprint, at: Vector2) -> String:
	if bp.water > 0.0 and not Lands.on_dry_ground(bp, at) or bp.mud.any(func(m: Vector3) -> bool: return at.distance_to(Vector2(m.x, m.y)) < m.z):
		return "step_water"
	return "step_" + str(Tables.table("arena_looks")["sounds"][name_for(bp)][1])


static func biome(bp: FloorBlueprint) -> Dictionary:
	var all: Dictionary = Tables.table("arena_looks")["biomes"]
	return all.get(bp.biome_type, all["Goblin Frontier"])


## The look with the biome's tiles filled in.
static func look_for(bp: FloorBlueprint) -> Dictionary:
	var l: Dictionary = (Tables.table("arena_looks")["looks"][name_for(bp)] as Dictionary).duplicate(true)
	var tiles: Dictionary = (biome(bp)["tiles"] as Dictionary).duplicate()
	tiles.merge(l.get("tiles", {}), true)
	l["tiles"] = tiles
	return l


## Light for an hour of the day. Looks that are underground or always at night ignore the clock.
static func light_at(look: Dictionary, hour: float, world: Dictionary = {}) -> Dictionary:
	var src: Dictionary = look["light"]
	var out: Dictionary = src.duplicate()
	for k: String in ["sun_color", "ambient", "haze", "sky"]:
		out[k] = Color(str(src[k]))
		if not world.is_empty():                # the ending has its own light, and the place keeps its share of the old one
			out[k] = (out[k] as Color).lerp(world["light"][k], float(world["how"]) + (0.15 if k in ["haze", "sky"] else 0.0))
	if not world.is_empty():
		out["sun_energy"] = float(src["sun_energy"]) * float(world["energy"])
		out["mist"] = float(src["mist"]) + float(world["mist"])
		out["saturation"] = float(src["saturation"]) * float(world["saturation"])
	if not bool(look.get("clock", true)):
		return out
	var from_noon: float = absf(hour - 13.0)
	var dusk: float = smoothstep(4.5, 7.5, from_noon) * (1.0 - smoothstep(7.5, 10.0, from_noon))
	var night: float = smoothstep(7.0, 10.0, from_noon)
	out["sun_color"] = (out["sun_color"] as Color).lerp(Color("ff9f5e"), dusk * 0.45).lerp(Color("9db4ff"), night * 0.75)
	out["sun_energy"] = float(out["sun_energy"]) * lerpf(1.0, 0.62, night)
	out["ambient"] = (out["ambient"] as Color).lerp(Color("6878b4"), night * 0.7)
	out["haze"] = (out["haze"] as Color).lerp(Color("2c3450"), night * 0.75)
	out["sky"] = (out["sky"] as Color).lerp(Color("4c639c"), night * 0.7)
	return out
