class_name Hearing extends RefCounted
## What one can tell with closed eyes: who walks, who shuts a door, who stands at the anvil, how many came home.
## Nothing here plays anything and nothing here decides anything; Soundscape and Main ask it what a sound should be like.

const CROSS: float = 62.0             # how strained somebody is who no longer shuts a door gently
const LEGS: Array[String] = ["torn_leg", "mauled_leg", "crushed_knee", "arrow_in_thigh"]
const ROOFS: Dictionary = {"shingle": "rain_wood", "planks": "rain_wood", "thatch": "rain_straw", "moss": "rain_straw", "leaf": "rain_straw", "copper": "rain_tin",
	"canvas": "rain_cloth", "canvas_red": "rain_cloth", "banner_blue": "rain_cloth", "linen": "rain_cloth"}      # the rest is stone and clay
const ROOMS: Array[String] = ["air_hall", "air_nest"]      # places with a roof


static func _of(h: HeroData, what: String) -> float:
	return float(absi(hash(h.hero_id + what)) % 1000) / 999.0


## How somebody walks: {pitch, every: seconds between two steps, lame: how much later the second of two comes, iron}. It is always the same
## for the same person, until they wear something else or hurt a leg.
static func gait(h: HeroData) -> Dictionary:
	var iron: bool = str(h.visual.get("body", "")) in ["body_mail", "body_plate"]
	var hurt: bool = h.persistent_injuries.any(func(i: String) -> bool: return LEGS.has(i)) or Changed.kind(h) == "limp"
	return {"pitch": lerpf(0.84, 1.14, _of(h, "step")) - (0.05 if iron else 0.0), "every": lerpf(0.40, 0.58, _of(h, "pace")) * (1.25 if hurt else 1.0),
		"lame": 0.22 if hurt else 0.0, "iron": iron}


## A door behind somebody: {db, pitch}. Quietly where others sleep, hard by somebody who has had enough.
static func door(h: HeroData, others_sleep: bool) -> Dictionary:
	if h.stress >= CROSS:
		return {"db": -4.0, "pitch": 0.92}
	return {"db": -19.0, "pitch": 0.66} if others_sleep else {"db": -11.0, "pitch": lerpf(0.70, 0.80, _of(h, "door"))}


## The beat of the smithy: whoever knows the trade strikes faster and never stops to look.
static func beat(smith: HeroData) -> float:
	return clampf(0.88 + 0.22 * float(smith.artisan_aptitudes.get("blacksmithing", 0)) / 100.0 + lerpf(-0.03, 0.03, _of(smith, "beat")), 0.85, 1.14)


static func smith(s: GameSession) -> HeroData:
	for h: HeroData in s.heroes:
		if h.activity == "Craft" and h.station == "smithy":
			return h
	for h: HeroData in s.heroes:
		if h.activity == "Craft":
			return h
	return null


## What rain sounds like on the roof of a building: a loop of Sound.LOOPS. By the roof that was chosen for it, or the one houses here have.
static func rain_on(c: CitadelState, building: String) -> String:
	var own: String = str((c.dress.get(building, {}) as Dictionary).get("roof", ""))
	return ROOFS.get(own if own != "" else str((HomeDimension.row(c.dimension).get("look", {"house": ["", ""]}) as Dictionary)["house"][1]), "rain_tile")


## How many pulls of the chain it takes until the bucket meets water: three, and many more when a summer has been dry.
static func pulls(summer: float, wet: float) -> int:
	return 3 + roundi(5.0 * clampf(summer, 0.0, 1.0) * (1.0 - clampf(wet * 2.0, 0.0, 1.0)))


## How large the room answers, 0 to 1, and 0 under the open sky.
static func echo(bp: FloorBlueprint) -> float:
	return clampf(inverse_lerp(150.0, 900.0, bp.size.x * bp.size.y), 0.15, 1.0) if ROOMS.has(ArenaLooks.air(bp)) else 0.0


## What is heard when the gate opens for those who come back: [{at, name, db, pitch}], in seconds from now. Each of them walks in with their
## own step. When somebody is missing the gate is slow, nobody speaks, and it stays quiet where the last of the steps would be.
static func homecoming(back: Array[HeroData], missing: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"at": 0.1, "name": "doors", "db": -12.0, "pitch": 1.12 if missing == 0 else 0.84}]
	var t: float = 1.1 if missing == 0 else 1.9
	for h: HeroData in back:
		var g: Dictionary = gait(h)
		for i: int in 3:
			out.append({"at": t + i * float(g["every"]) + (float(g["lame"]) if i == 1 else 0.0), "name": "step_stone", "db": -11.0, "pitch": g["pitch"]})
		if g["iron"]:
			out.append({"at": t + 0.2, "name": "mail", "db": -14.0, "pitch": 1.0})
		t += 0.55 if missing == 0 else 0.95
	if missing == 0 and not back.is_empty():
		out.append({"at": t + 0.5, "name": "laugh", "db": -16.0, "pitch": 1.0})
	for h: HeroData in back:                       # and then the straps are undone, one thing after the other
		if gait(h)["iron"]:
			t += 1.3
			for part: Array in [["cloth", 0.0], ["mail", 0.5], ["clink", 1.0], ["mail", 1.7], ["clink", 2.1]]:
				out.append({"at": t + 1.2 + float(part[1]), "name": part[0], "db": -15.0, "pitch": 0.94})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"] < b["at"])
	return out


## Two at home and a few notes: one has their own tune on the lips, and another takes it up a little later and does not get to the end.
static func taken_up(one: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = Tune.of(one.hero_id, one.hero_name).duplicate(true)
	var after: float = float(out[-1]["at"]) + 2.4
	for n: Dictionary in Tune.of(one.hero_id, one.hero_name).slice(0, 4):
		out.append({"n": n["n"], "at": after + float(n["at"]) * 1.15})
	return out


## How far snow on the ground takes away what is far off: decibels, for something that is near (0) to far (1).
static func under_snow(snowed: float, far: float) -> float:
	return -14.0 * clampf(snowed, 0.0, 1.0) * clampf(far, 0.0, 1.0)
