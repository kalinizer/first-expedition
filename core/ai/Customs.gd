class_name Customs extends RefCounted
## What somebody brought from home and goes on doing: how they greet, what colour they mourn in, how they stand with a weapon. And what the
## others pick up from it: a greeting once it has been explained, a stance once it has been shown. Scenes writes it down ("does" in
## data/scenes.json), everything here is for the eye only. Kept in hearth: "taught" {hero id: people}, "greetings" [people], "trees" [{for, day}].

const HEELS: Array[String] = ["gates", "courts", "riders"]
const TREES: int = 3
const GROWN: float = 60.0                # days until a tree is as tall as it gets


static func home(s: GameSession, h: HeroData) -> String:
	return Peoples.raised(s.root, s.one_world, h)


static func ways(people: String) -> Dictionary:
	return (Peoples.table()["ways"] as Dictionary)[people]


## The movement with which h greets o. Somebody's own way is used for them as soon as the house knows it.
static func greets(s: GameSession, h: HeroData, o: HeroData) -> String:
	var theirs: String = home(s, o)
	return ways(theirs if (s.hearth.get("greetings", []) as Array).has(theirs) else home(s, h))["greets"]


static func mourns_in(s: GameSession, h: HeroData) -> Color:
	return Color(str(ways(home(s, h))["mourns"]))


## Whose way of standing and striking somebody has: that of their people, or of whoever showed them another.
static func stands_like(s: GameSession, h: HeroData) -> String:
	return str((s.hearth.get("taught", {}) as Dictionary).get(h.hero_id, home(s, h)))


## What is left of a scene beyond the words.
static func after(s: GameSession, what: String, who: Array, dead: String) -> void:
	match what:
		"greet":
			var known: Array = s.hearth.get_or_add("greetings", [])
			var people: String = home(s, s.hero(who[0]))
			if not known.has(people):
				known.append(people)
		"teach":
			var taught: Dictionary = s.hearth.get_or_add("taught", {})
			for id: String in taught.keys():
				if s.hero(id) == null:
					taught.erase(id)
			taught[who[1]] = stands_like(s, s.hero(who[0]))
		"plant":
			var trees: Array = s.hearth.get_or_add("trees", [])
			if trees.size() < TREES:
				trees.append({"for": dead, "day": s.clock.day()})


## Whether they sit on their heels where there is no bench left.
static func on_heels(s: GameSession, id: String) -> bool:
	return s.hero(id) != null and home(s, s.hero(id)) in HEELS


## Whose way the first dead were buried in: [people], one for each. Nobody wrote down where the ones before came from: "" is plain earth.
static func buried(s: GameSession, most: int) -> Array:
	return s.memorial.fallen.slice(0, most).map(func(f: Dictionary) -> String:
		return Peoples.raised_as(s.root, s.one_world, int(f["dimension"]), str(f["id"])) if f.has("dimension") else "")


## The trees somebody planted for somebody: [{for, tall}] in metres.
static func trees(s: GameSession) -> Array:
	return (s.hearth.get("trees", []) as Array).map(func(t: Dictionary) -> Dictionary:
		return {"for": t["for"], "tall": lerpf(0.9, 4.2, sqrt(clampf((s.clock.day() - int(t["day"])) / GROWN, 0.0, 1.0)))})
