class_name SkyOver extends RefCounted
## Clear, overcast, rain or snow over a home. It is a matter of the world's seed and the hour alone: the same hour of the same account
## has the same weather, before and after saving. Weather draws it, and people go under a roof because of it, see Hearth.

const SPELL: float = 6.0                     # hours one kind of weather lasts


## One spell: how grey, how much rain, how much snow, each 0 to 1.
static func spell(seed_value: int, number: int, air: String) -> Vector3:
	var rng: DeterministicStream = DeterministicStream.new(absi(hash([seed_value, number, "weather"])))
	var roll: float = rng.randf01()
	var much: float = rng.range_f(0.45, 1.0)
	if roll < 0.52:
		return Vector3(rng.range_f(0.0, 0.15), 0.0, 0.0)
	if roll < 0.74:
		return Vector3(rng.range_f(0.4, 0.8), 0.0, 0.0)
	match air:
		"snow":
			return Vector3(0.75, 0.0, much)
		"ash", "embers", "dust":                 # dry worlds get their clouds and no more
			return Vector3(0.7, 0.0, 0.0)
	return Vector3(0.55 + 0.4 * much, much, 0.0)


## winter: how much of it there is, see Year.
## {dull, rain, snow, wet, snowed, wind} at an hour counted from day 1.
static func at(seed_value: int, hours: float, air: String, winter: float = 0.0) -> Dictionary:
	var number: int = floori(hours / SPELL)
	var into: float = hours - number * SPELL
	var now: Vector3 = spell(seed_value, number, air)
	var before: Vector3 = spell(seed_value, number - 1, air)
	var sky: Vector3 = before.lerp(now, smoothstep(0.0, 1.2, into))
	var dries: float = 1.0 - smoothstep(0.5, 3.5, into)                # stone stays dark for a while after the rain
	if winter > 0.0 and air != "snow":              # what would have been rain
		sky = Vector3(sky.x, sky.y * (1.0 - winter), sky.y * winter)
		before = Vector3(before.x, before.y * (1.0 - winter), before.y * winter)
		air = "winter"
	return {"dull": sky.x, "rain": sky.y, "snow": sky.z, "wet": maxf(sky.y, before.y * dries), "snowed": (0.32 if air == "snow" else 0.30 * winter if air == "winter" else 0.0) + 0.45 * maxf(sky.z, before.z * dries),
		"wind": 0.7 + 0.9 * sky.x}


## Over the home of an account, now.
static func over(s: GameSession) -> Dictionary:
	var id: String = s.citadel.dimension
	var own: bool = HomeDimension.planned(id)
	return at(int(HomeDimension.variant(s.root, id).get("scatter", 7)) if id != "" else 7, s.clock.hours, str(HomeDimension.row(id)["look"]["air"]) if own else "",
		Year.at(s.root, s.clock.hours).z if own and Year.turns(id) else 0.0)
