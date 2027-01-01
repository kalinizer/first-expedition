class_name Year extends RefCounted
## Spring, summer, autumn and winter over a home world. Where in its year a world begins is a matter of its seed, and everything
## after that of the day alone, so the same account has the same leaves before and after saving. It is only looks and a few words.

const NAMES: Array[String] = ["spring", "summer", "autumn", "winter"]
const TURNS: float = 1.6                     # days it takes from one to the next


## Days into the year, at an hour counted from day 1.
static func into(root: int, hours: float) -> float:
	var long: float = float(Tables.table("year")["days"]) * 4.0
	return fposmod(float(absi(hash([root, "year"])) % int(long)) + hours / 24.0, long)


## Whether a land has a year at all: where palms, cactus and the big caps grow, one day is like the other.
static func turns(dimension: String) -> bool:
	return not HomeDimension.row(dimension)["look"]["plant"][0] in ["palm", "cactus", "cap"]


static func name_at(root: int, hours: float) -> String:
	return NAMES[int(into(root, hours) / float(Tables.table("year")["days"])) % 4]


## How much it is spring, autumn and winter, each 0 to 1. The rest is summer, which is how everything was made.
static func at(root: int, hours: float) -> Vector3:
	var days: float = Tables.table("year")["days"]
	var t: float = into(root, hours)
	var now: int = int(t / days) % 4
	var gone: float = smoothstep(0.0, TURNS, t - now * days)
	var of: Array[float] = [0.0, 0.0, 0.0, 0.0]
	of[now] = gone
	of[(now + 3) % 4] = 1.0 - gone
	return Vector3(of[0], of[2], of[3])


## At dawn: the first day of a season is worth a word.
static func dawn(s: GameSession) -> void:
	if s.heroes.is_empty() or not HomeDimension.planned(s.citadel.dimension):
		return
	var now: String = name_at(s.root, s.clock.hours)
	if now == name_at(s.root, s.clock.hours - 24.0):
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "YEAR", int(s.clock.hours / 24.0))
	s.say(str(rng.pick(Tables.table("year")["said"][now])).format({"a": (rng.pick(s.heroes) as HeroData).given_name()}))
