class_name Burial extends RefCounted
## What is done for the dead at home: whether the body came back, who speaks for them, and their name on the work list until
## the Master strikes it out. Everything is kept on their row of the memorial. Words and numbers: data/loss.json.


static func table() -> Dictionary:
	return Tables.table("loss")


static func _choose(from: Array, key: String) -> String:
	return from[posmod(DeterministicStream.hash_text(key), from.size())]


## One line about where the body is, or "" for a row that says nothing about it.
static func body_line(s: GameSession, f: Dictionary) -> String:
	if not f.has("home"):
		return ""
	var t: Dictionary = table()["body"]
	if not f["home"]:
		return _choose(t["left"], f["id"])
	return _choose(t["home"], f["id"]).format({"who": str(f.get("carried_name", ""))})


## Why nobody can speak for this one now, or "".
static func speak_problem(s: GameSession, dead: String) -> String:
	var f: Dictionary = s.memorial.of(dead)
	if f.is_empty():
		return "There is nobody to speak for"
	if f.has("speech"):
		return "It has been said"
	if s.clock.day() - int(f.get("day", -999)) > int(table()["speak"]["days"]):
		return str(table()["speak"]["gone"])
	return ""


## Up to three who can: those who hold an account of it, the most different accounts first.
static func speakers(s: GameSession, dead: String) -> Array[String]:
	var out: Array[String] = []
	if speak_problem(s, dead) == "":
		var story: Dictionary = Witness.of(s, dead)
		out = Witness.differing(s, story, 3)
	return out


## What this one would say: one thing they saw them do at home, and the death as they hold it.
static func words_of(s: GameSession, who: String, dead: String) -> String:
	var f: Dictionary = s.memorial.of(dead)
	var story: Dictionary = Witness.of(s, dead)
	var t: Dictionary = table()["speak"]
	var name_of: String = str(f["name"]).get_slice(" ", 0)
	var first: String = _choose(t["bare"], who + dead).format({"dead": name_of})
	var ways: Array[String] = Mannerisms.born(s.root, dead, str(f.get("profession", "")), str(f.get("trauma", "")))
	var page: String = str(Mannerisms.row(ways[posmod(DeterministicStream.hash_text(who + dead), ways.size())]).get("page", ""))
	if page != "":
		first = _choose(t["habit"], who + dead + "h").format({"dead": name_of, "habit": page.left(1).to_lower() + page.substr(1)})
	return "%s %s" % [first, Witness.text(story, story["versions"][who])]


static func speak_for(s: GameSession, dead: String, who: String) -> Dictionary:
	var why: String = speak_problem(s, dead)
	if why != "":
		return s.no(why)
	if not speakers(s, dead).has(who):
		return s.no("They have nothing to tell of it")
	var f: Dictionary = s.memorial.of(dead)
	var t: Dictionary = table()["speak"]
	var v: Dictionary = Witness.of(s, dead)["versions"][who]
	f["speaker"] = who
	f["speech"] = words_of(s, who, dead)
	var speaker: HeroData = s.hero(who)
	speaker.add_stress(float(t["stress"]))
	for h: HeroData in s.heroes:
		if str((s.grief_for.get(h.hero_id, {}) as Dictionary).get("id", "")) == dead:
			h.add_stress(float(t["stress"]))
		if str(v.get("blame", "")) == "master":          # they heard it said
			h.add_loyalty(float(t["blame_loyalty"]))
	f["speaker_name"] = speaker.given_name()
	s.say(str(t["said"]).format({"who": speaker.given_name(), "dead": str(f["name"]).get_slice(" ", 0)}), "grief")
	return GameSession.OK


## Dead whose names nobody has struck out yet. Rows written before this were never on the list.
static func listed(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f: Dictionary in s.memorial.fallen:
		if f.get("struck", true) == false:
			out.append(f)
	return out


static func strike(s: GameSession, dead: String) -> Dictionary:
	var f: Dictionary = s.memorial.of(dead)
	if f.is_empty() or f.get("struck", true):
		return s.no("That name is not on the list")
	f["struck"] = true
	s.say(str(table()["list"]["struck"]).format({"dead": str(f["name"]).get_slice(" ", 0)}), "grief", true)
	return GameSession.OK
