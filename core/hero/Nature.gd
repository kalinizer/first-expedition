class_name Nature extends RefCounted
## Who somebody is apart from their numbers: how they talk, a habit, a favourite spot, a want that can clash with an
## order, a small thing they mean to finish, and their own way of mourning. Who they are follows from their id, so it
## is never stored and old saves have it. Only progress on the goal is stored (feats, and taken_goal).


static func table() -> Dictionary:
	return Tables.table("people")


static func _pick(h: HeroData, from: Array, k: int) -> Variant:
	return DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id), "NATURE", k).pick(from)


static func voice(h: HeroData) -> String:
	return str(_pick(h, table()["voices"], 0))


static func habit(h: HeroData) -> String:
	return str(_pick(h, table()["habits"], 1))


static func spot(h: HeroData) -> Dictionary:
	return _pick(h, table()["spots"], 2)


static func want(h: HeroData) -> Dictionary:
	return _pick(h, table()["wants"], 3)


## One in four keeps to themselves. They do make friends, and it takes twice as long.
static func apart(h: HeroData) -> bool:
	return DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id), "NATURE", 5).chance(0.25)


## What they are working on: their own, or one a dead friend left and they took up.
static func goal(h: HeroData) -> Dictionary:
	var id: String = str(h.taken_goal.get("id", ""))
	for g: Dictionary in table()["goals"]:
		if g["id"] == id:
			return g
	var goals: Array = table()["goals"]
	return goals[(goals.find(_pick(h, goals, 4)) + int(h.feats.get("goal_turn", 0))) % goals.size()]


static func goal_done(h: HeroData) -> bool:
	return int(h.feats.get("goal_hours", 0)) >= int(goal(h)["hours"])


## Done with this one, and there is no other they have not done already.
static func nothing_left(h: HeroData) -> bool:
	return goal_done(h) and int(h.feats.get("goal_turn", 0)) >= (table()["goals"] as Array).size() - 1


## How it is told that they finished. Two people who did the same thing do not say it in the same words.
static func done_words(h: HeroData) -> String:
	var g: Dictionary = goal(h)
	return str(_pick(h, [g["done"]] + (g.get("done_too", []) as Array), 6))


static func mourning_way(h: HeroData) -> String:
	var ways: Dictionary = table()["mourning_ways"]
	for t: String in h.personality_traits:
		if ways.has(t):
			return str(ways[t])
	return str(ways["other"])


## One hour at home. The thing gets done when they are resting, or at their own spot. True on the hour it is finished.
static func work_on_goal(h: HeroData) -> bool:
	if goal_done(h):
		if h.activity == "Own" and not nothing_left(h):          # and on to the next thing
			h.taken_goal = {}
			h.feats["goal_turn"] = int(h.feats.get("goal_turn", 0)) + 1
			h.feats["goal_hours"] = 1
		return false
	if not (h.activity in ["Rest", "Own"] or h.station == str(spot(h)["station"])):
		return false
	h.feats["goal_hours"] = int(h.feats.get("goal_hours", 0)) + 1
	return goal_done(h)


## A friend picks up what the dead left unfinished, once their own is done or was never started.
static func inherit(s: GameSession, dead: HeroData) -> void:
	if goal_done(dead):
		return
	for id: String in s.bonds.bonded_partners(dead.hero_id):
		var o: HeroData = s.hero(id)
		if o == null or o == dead or s.fell_too(id) or not o.taken_goal.is_empty():
			continue
		var g: Dictionary = goal(dead)
		o.taken_goal = {"id": g["id"], "from": dead.given_name(), "from_id": dead.hero_id}
		o.feats["goal_hours"] = int(dead.feats.get("goal_hours", 0))
		s.say(str(table()["taken_up"]).format({"dead": dead.given_name(), "what": g["what"]}).replace("Has taken", o.given_name() + " has taken"), "plain")
		return


## How their want clashes with going up with this squad, as parts for Bearing. Empty squad: nothing to clash with.
static func clashes(s: GameSession, h: HeroData, squad: Array, leader_id: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if squad.is_empty() or not squad.has(h.hero_id):
		return out
	var w: Dictionary = want(h)
	var words: Dictionary = {}
	var clash: bool = false
	match w["id"]:
		"front":
			clash = leader_id != "" and leader_id != h.hero_id and squad.size() > 1
		"beside":
			for id: String in s.bonds.bonded_partners(h.hero_id):
				var f: HeroData = s.hero(id)
				if f != null and not squad.has(id):
					words["who"] = f.given_name()
					clash = true
					break
		"after":
			if int(s.mourning.get(h.hero_id, 0)) > 0 and s.grief_for.has(h.hero_id):
				words["dead"] = str(s.grief_for[h.hero_id]["name"])
				clash = true
		"finish":
			if not goal_done(h) and int(h.feats.get("goal_hours", 0)) * 2 >= int(goal(h)["hours"]):
				words["goal"] = str(goal(h)["what"])
				clash = true
		"count":
			for id: String in squad:
				var o: HeroData = s.hero(id)
				if o != null and o != h and not o.persistent_injuries.is_empty():
					clash = true
	if clash:
		var part: Dictionary = {"text": str(w["clash"]).format(words)}
		for k: String in ["obey", "fear"]:
			if w.has(k):
				part[k] = float(w[k])
		out.append(part)
	return out


## What they are busy with at home, or have finished.
static func doing(h: HeroData) -> String:
	var g: Dictionary = goal(h)
	if not h.taken_goal.is_empty() and not goal_done(h):
		return "Is finishing %s for %s." % [g["what"], h.taken_goal["from"]]
	return done_words(h) if goal_done(h) else str(g["doing"])


## The lines the dossier shows about them.
static func lines(s: GameSession, h: HeroData) -> Array[String]:
	var out: Array[String] = [habit(h), "Can usually be found at %s." % spot(h)["text"], str(want(h)["text"]), doing(h)]
	if apart(h):
		out.insert(3, "Keeps to themselves. A friendship takes them twice as long.")
	if int(s.mourning.get(h.hero_id, 0)) > 0 and s.grief_for.has(h.hero_id):
		out.push_front("Since %s, %s %s." % [s.grief_for[h.hero_id]["name"], h.given_name(), mourning_way(h)])
	if Ambition.line(s, h) != "":
		out.append(Ambition.line(s, h))
	if Watchers.line(s, h) != "":
		out.append(Watchers.line(s, h))
	out.append("On you: \"%s\"" % opinion(s, h))
	return out


## What they think of the Master, from what they have seen done. Only words are shown.
static func opinion_band(s: GameSession, h: HeroData) -> String:
	var score: float = (h.loyalty - 50.0) / 25.0
	for m: Dictionary in h.memories:
		if m["kind"] == "funeral" or m["kind"] == "gift" or m["kind"] == "saved":
			score += 0.5
		elif m["kind"] == "heard":
			score += 0.5
		elif m["kind"] == "unheard":
			score -= 0.75
		elif m["kind"] == "left":
			score -= 1.0
	score -= 1.5 * Witness.blames_master(s, h.hero_id).size()
	return "bad" if score <= -1.0 else "good" if score >= 1.0 else "mid"


static func opinion(s: GameSession, h: HeroData) -> String:
	return str(table()["opinion"][voice(h)][opinion_band(s, h)])
