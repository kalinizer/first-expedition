class_name Dilemma extends RefCounted
## The hard choices. Each one comes from something that has really happened: a loss somebody is still carrying, a story
## in which you are to blame, a thing left half done. Neither answer is right, and whoever asked remembers yours.

const IDS: Array[String] = ["sit_out", "why_them", "their_thing", "two_accounts", "empty_bed"]


## {} or what CourtyardEvents makes of an event: {subject, friend, values}. people is already shuffled.
static func find(id: String, s: GameSession, people: Array) -> Dictionary:
	match id:
		"sit_out":
			for h: HeroData in people:
				if int(s.mourning.get(h.hero_id, 0)) > 0 and s.grief_for.has(h.hero_id):
					return CourtyardEvents._event(h, null, {"dead": s.grief_for[h.hero_id]["name"], "dead_id": str(s.grief_for[h.hero_id].get("id", ""))})
		"why_them":
			for h: HeroData in people:
				var sent: Array[String] = Witness.blames_master(s, h.hero_id)
				if not sent.is_empty() and not Today.settled(s, _sent_id(s, h.hero_id, sent[-1])):
					return CourtyardEvents._event(h, null, {"dead": sent[-1], "dead_id": _sent_id(s, h.hero_id, sent[-1])})
		"their_thing":
			for h: HeroData in people:
				if not h.taken_goal.is_empty() and not Nature.goal_done(h):
					return CourtyardEvents._event(h, null, {"dead": h.taken_goal["from"], "what": Nature.goal(h)["what"]})
		"two_accounts":
			for story: Dictionary in s.stories:
				if story["kind"] != "death" or s.clock.day() - int(story["day"]) > Witness.SPREAD_DAYS or Today.settled(s, str(story["about_id"])):
					continue
				for a: HeroData in people:
					for b: HeroData in people:
						var one: Dictionary = (story["versions"] as Dictionary).get(a.hero_id, {})
						var two: Dictionary = (story["versions"] as Dictionary).get(b.hero_id, {})
						if a != b and one.get("blame", "") == "master" and not two.is_empty() and two.get("blame", "") != "master":
							return CourtyardEvents._event(a, b, {"dead": story["about"], "dead_id": story["about_id"]})
		"empty_bed":
			for i: int in range(s.memorial.fallen.size() - 1, -1, -1):
				var f: Dictionary = s.memorial.fallen[i]
				if s.clock.day() - int(f["day"]) <= 4 and not people.is_empty():
					var who: HeroData = people[0]
					for h: HeroData in people:
						if s.bonds.bonded_partners(h.hero_id).has(f["id"]):
							who = h
					return CourtyardEvents._event(who, null, {"dead": str(f["name"]).get_slice(" ", 0), "dead_id": str(f["id"])})
	return {}


## Whose death they hold against you, when two of the dead had the same name.
static func _sent_id(s: GameSession, id: String, dead: String) -> String:
	for i: int in range(s.stories.size() - 1, -1, -1):
		var story: Dictionary = s.stories[i]
		if story["kind"] == "death" and story["about"] == dead and (story["versions"] as Dictionary).get(id, {}).get("blame", "") == "master":
			return story["about_id"]
	return ""


## The last one lost by that name. The events only pass the name on.
static func _id_of(s: GameSession, dead: String) -> String:
	for i: int in range(s.memorial.fallen.size() - 1, -1, -1):
		if str(s.memorial.fallen[i]["name"]).get_slice(" ", 0) == dead:
			return str(s.memorial.fallen[i]["id"])
	return dead


## What an answer does beyond the numbers.
static func answer(s: GameSession, effects: Dictionary, subject: HeroData, dead: String, dead_id: String = "") -> void:
	if subject == null:
		return
	if effects.has("remember"):
		subject.remember({"kind": effects["remember"], "day": s.clock.day(), "who": dead, "who_id": dead_id if dead_id != "" else _id_of(s, dead)})
	if effects.has("rest"):
		subject.station = "barracks"
		LobbyLife.begin(s, subject, "Rest", "nothing")
		subject.fatigue = maxf(0.0, subject.fatigue - 30.0)
	if effects.has("finish"):
		subject.feats["goal_hours"] = int(Nature.goal(subject)["hours"])
	if effects.has("forgive"):
		for story: Dictionary in s.stories:
			if (story["about_id"] == dead_id if dead_id != "" else story["about"] == dead) and (story["versions"] as Dictionary).has(subject.hero_id):
				story["versions"][subject.hero_id]["blame"] = ""
