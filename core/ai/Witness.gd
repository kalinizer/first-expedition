class_name Witness extends RefCounted
## Deaths and rescues as the living tell them. Every holder keeps their own version. Versions pass on at supper and
## at funerals and change a little each time, and what a person believes changes how they take an order.
## After Talk of the Town (Ryan 2015), much smaller. A story, in GameSession.stories:
## {id, kind "death"|"rescue", day, floor, about_id, about, by, words, versions: {hero id: version}}
## A version: {saw, from, many 1|3|9, stance, blame ""|"master"|a given name, words, own}
## own is one sentence no other holder of that death has, taken from what is true of this person. The parts above
## change at supper and funerals and can end up equal. own does not.
## A death also keeps ties, fight and where: what was true that day, before the tie is forgotten and people move.

const SPREAD_DAYS: int = 12
const FORGET_DAYS: int = 30        # after this only friends and those who hold the story still see the face

const AT: Dictionary = {
	"barracks": "I was on my bunk when it happened. Doing nothing.",
	"mess_hall": "I was eating when it happened. I finished the bowl.",
	"training": "I was hitting a post while it happened.",
	"yard": "I was sparring while it happened. I think I was winning.",
	"garden": "I had my hands in the dirt when it happened.",
	"smithy": "I was at the forge. I heard nothing at all.",
	"workshop": "I was planing a board. It's still on the bench.",
	"infirmary": "I was on a cot, getting better, while it happened.",
	"dig": "I was digging when it happened. I kept digging.",
}
const HABITS: Dictionary = {
	"Counts the stairs under their breath.": "I counted the stairs after. I keep getting one short.",
	"Saves the crust of the bread for last.": "I saved {dead} the crust. It's gone hard.",
	"Ties and unties the same knot.": "I tied my knot. I can't get it undone.",
	"Hums when they think nobody is near.": "I caught myself humming after. I stopped.",
	"Sleeps with their boots on.": "I haven't taken my boots off since.",
	"Sharpens things that are already sharp.": "I sharpened everything. There was nothing else to do.",
	"Touches the doorframe on the way out.": "I touched the doorframe for {dead}. Too late.",
	"Draws on the table with spilled water.": "I drew {dead} in spilled water. It dried.",
	"Never sits with their back to the portal.": "I watch the portal. {dead} doesn't come out.",
	"Folds other people's blankets.": "I folded {dead}'s blanket. Nobody asked me to.",
}
const WANTS: Dictionary = {
	"front": "It should have been me in front.",
	"beside": "I should have been beside {dead}.",
	"after": "I want a day. I can't go up tomorrow.",
	"finish": "{dead} doesn't get to finish anything now.",
	"count": "I count heads now. Then I count again.",
}
const WAYS: Dictionary = {
	"Stoic": "I won't be saying the name again.",
	"Protective": "I sit up by the empty bed.",
	"Reckless": "I hit the post until my hands opened.",
	"Proud": "Tell it wrong and I will correct you.",
	"Timid": "Who goes next? Is it me?",
	"Cautious": "I keep going back over what we should have done.",
	"Loyal": "I set a place at supper anyway.",
}


static func _temper(h: HeroData) -> String:
	for t: String in ["Timid", "Proud", "Stoic", "Protective", "Reckless", "Cautious", "Loyal"]:
		if h.has_trait(t):
			return t
	for t: String in h.personality_traits:
		if Traits.row(t).has("like"):
			return Traits.row(t)["like"]
	return ""


## What one person makes of it at first, from who they are and whether they were there.
static func first_version(s: GameSession, story: Dictionary, h: HeroData, saw: bool, near: String, near_id: String = "") -> Dictionary:
	var pick: DeterministicStream = DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id + str(story["id"])), "STORY", 0)
	var friend: bool = s.bonds.bonded_partners(h.hero_id).has(story["about_id"])
	var v: Dictionary = {"saw": saw, "from": "", "many": 1, "stance": str(pick.pick(["", "standing", "alone", "first"])), "blame": "",
		"words": str(story["words"]) if friend or (saw and pick.chance(0.4)) else "", "voice": _temper(h)}     # only a friend is sure to have caught it
	match _temper(h):
		"Timid":
			v["many"] = 3
		"Proud", "Stoic":
			v["stance"] = "standing"
		"Protective":
			v["stance"] = "alone"
			v["blame"] = near if friend else ""
			if v["blame"] != "" and near_id != "":
				v["blame_id"] = near_id             # two people can be called the same
		"Reckless":
			v["stance"] = "first"
		"Cautious":
			v["blame"] = "master" if h.loyalty < 60.0 else ""
		"Loyal":
			v["stance"] = "shielding"
	if h.loyalty < 40.0 or (friend and h.loyalty < 55.0):
		v["blame"] = "master"
	return v


## The next teller's copy: exactly one thing moves.
static func retold(v: Dictionary, listener: HeroData, teller: String, rng: DeterministicStream) -> Dictionary:
	var out: Dictionary = v.duplicate()
	out["saw"] = false
	out["from"] = teller
	out["voice"] = _temper(listener)
	out.erase("own")
	match rng.range_i(0, 3):
		0:
			out["many"] = 3 if int(v["many"]) == 1 else 9
		1:
			out["words"] = "" if rng.chance(0.4) or str(v["words"]) == "" else str(rng.pick(Nature.table()["story"]["words_changed"]))
		2:
			out["stance"] = str(rng.pick(["standing", "alone", "running", "shielding", "first"].filter(func(x: String) -> bool: return x != v["stance"])))
		_:
			if listener.has_trait("Loyal") or listener.loyalty >= 70.0:
				out["blame"] = ""
			elif listener.loyalty < 55.0:
				out["blame"] = "master"
			else:
				out["many"] = 3 if int(v["many"]) == 1 else int(v["many"])
	return out


static func _story(s: GameSession, kind: String, about_id: String, about: String, by: String, floor_num: int, words: String) -> Dictionary:
	var story: Dictionary = {"id": "%s_%s_%d" % [kind, about_id, s.clock.day()], "kind": kind, "day": s.clock.day(), "floor": floor_num,
		"about_id": about_id, "about": about, "by": by, "words": words, "versions": {}}
	for old: Dictionary in s.stories:
		if old["id"] == story["id"]:
			s.stories.erase(old)
			break
	s.stories.append(story)
	return story


## A death. saw lists who was in the fight and lived; everybody else hears it from one of them.
static func death(s: GameSession, about_id: String, about: String, by: String, floor_num: int, words: String, saw: Array, there: Array = []) -> Dictionary:
	var story: Dictionary = _story(s, "death", about_id, about, by, floor_num, words)
	story["knew"] = s.heroes.map(func(h: HeroData) -> String: return h.hero_id).filter(func(id: String) -> bool: return id != about_id)
	_keep_facts(s, story, saw)
	var near: String = ""
	var near_id: String = ""
	for id: String in saw:
		var h: HeroData = s.hero(id)
		if h != null:
			story["versions"][id] = first_version(s, story, h, true, near, near_id)
			near = h.given_name()
			near_id = id
	for id: String in there:                 # in the same fight, and too far off to see it
		if not saw.has(id) and s.hero(id) != null:
			story["versions"][id] = first_version(s, story, s.hero(id), false, near, near_id)
			story["versions"][id]["from"] = near if near != "" else Tables.word("fairy")
			story["versions"][id]["words"] = ""
	if saw.is_empty() and there.is_empty():           # nobody came back to say: the two closest at home have it from the fairy
		var home: Array = story["knew"].filter(func(id: String) -> bool: return s.hero(id) != null and not s.raid_squad.has(id))
		home.sort_custom(func(a: String, b: String) -> bool:
			return s.bonds.bonded_partners(about_id).has(a) and not s.bonds.bonded_partners(about_id).has(b))
		for id: String in home.slice(0, 2):
			var v: Dictionary = first_version(s, story, s.hero(id), false, "")
			v["from"] = Tables.word("fairy")
			v["words"] = ""
			story["versions"][id] = v
	for id: String in s.bonds.bonded_partners(about_id):
		var f: HeroData = s.hero(id)
		if f == null or story["versions"].has(id) or saw.is_empty():
			continue
		var teller: HeroData = s.hero(saw[0])
		if teller != null:
			story["versions"][id] = retold(story["versions"][teller.hero_id], f, teller.given_name(), s._next_stream("STORY"))
	_settle(s, story)
	return story


static func rescue(s: GameSession, saved: HeroData, saver: HeroData, floor_num: int) -> void:
	var story: Dictionary = _story(s, "rescue", saved.hero_id, saved.given_name(), saver.given_name(), floor_num, "")
	story["by_id"] = saver.hero_id
	for h: HeroData in [saved, saver]:
		story["versions"][h.hero_id] = {"saw": true, "from": "", "many": 1, "stance": "", "blame": "", "words": ""}


## One telling each, at most, from everyone at home who holds a fresh story: friends first.
static func supper(s: GameSession) -> void:
	for story: Dictionary in s.stories:
		_truth_goes_round(s, story)
		if s.clock.day() - int(story["day"]) > SPREAD_DAYS:
			continue
		var told: Array[String] = []
		for id: String in (story["versions"] as Dictionary).keys():
			var teller: HeroData = s.hero(id)
			if teller == null or told.has(id) or (s.raid != null and s.raid_squad.has(id)):
				continue
			var listeners: Array = s.bonds.bonded_partners(id).filter(func(o: String) -> bool: return s.hero(o) != null and not story["versions"].has(o))
			if listeners.is_empty():
				listeners = s.heroes.filter(func(o: HeroData) -> bool: return not story["versions"].has(o.hero_id)).map(func(o: HeroData) -> String: return o.hero_id)
			if listeners.is_empty():
				break
			var rng: DeterministicStream = s._next_stream("STORY")
			var who: String = rng.pick(listeners)
			story["versions"][who] = retold(story["versions"][id], s.hero(who), teller.given_name(), rng)
			if (story.get("cleared", []) as Array).has(id):      # whoever knows better tells it better
				story["cleared"].append(who)
				if story["versions"][who]["blame"] == "master":
					story["versions"][who]["blame"] = ""
			told.append(who)
		if story["kind"] == "death":
			_settle(s, story)


## It turns out not to have been the Master's fault, and these know it. An untruth is out of the door before the truth has its boots on,
## so everybody else goes on believing what they were told until one of these tells them.
static func set_right(s: GameSession, story: Dictionary, know: Array) -> void:
	var cleared: Array = story.get_or_add("cleared", [])
	story["cleared_day"] = s.clock.day()
	for id: String in know:
		if not cleared.has(id):
			cleared.append(id)
		if (story["versions"] as Dictionary).get(id, {}).get("blame", "") == "master":
			story["versions"][id]["blame"] = ""


## Who still blames the Master for this one, though it is known not to be so.
static func not_heard(s: GameSession, story: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if story.has("cleared"):
		for id: String in story["versions"]:
			if story["versions"][id]["blame"] == "master" and not story["cleared"].has(id) and s.hero(id) != null:
				out.append(id)
	return out


## Everyone at home who knows better tells one who does not, friends first. Nobody takes it from somebody they cannot stand.
static func _truth_goes_round(s: GameSession, story: Dictionary) -> void:
	if s.clock.day() - int(story.get("cleared_day", -99)) > SPREAD_DAYS:
		return
	var first: String = ""
	var heard: String = ""
	for id: String in (story["cleared"] as Array).duplicate():
		if s.hero(id) == null or s.raid != null and s.raid_squad.has(id):
			continue
		var left: Array = not_heard(s, story).filter(func(o: String) -> bool: return not s.bonds.feuding(id, o) and not (s.raid != null and s.raid_squad.has(o)))
		if left.is_empty():
			continue
		var friends: Array = left.filter(func(o: String) -> bool: return s.bonds.bonded_partners(id).has(o))
		var who: String = s._next_stream("STORY").pick(friends if not friends.is_empty() else left)
		set_right_one(story, who)
		first = id
		heard = who
	if heard == "":
		return
	var still: int = not_heard(s, story).size()
	var t: Dictionary = Nature.table()["story"]["truth"]
	s.say(str(t["last" if still == 0 else "one" if still == 1 else "more"]).format({"teller": s.hero(first).given_name(), "who": s.hero(heard).given_name(),
		"dead": story["about"], "left": still}), "bond")


static func set_right_one(story: Dictionary, id: String) -> void:
	story["cleared"].append(id)
	story["versions"][id]["blame"] = ""


## At a funeral everybody hears it, and whoever still has some faith in you stops holding it against you.
static func funeral(s: GameSession, about_id: String) -> void:
	for story: Dictionary in s.stories:
		if story["kind"] != "death" or story["about_id"] != about_id or (story["versions"] as Dictionary).is_empty():
			continue
		var first: String = (story["versions"] as Dictionary).keys()[0]
		var teller: HeroData = s.hero(first)
		for h: HeroData in s.heroes:
			if not story["versions"].has(h.hero_id) and teller != null:
				story["versions"][h.hero_id] = retold(story["versions"][first], h, teller.given_name(), s._next_stream("STORY"))
			if story["versions"].has(h.hero_id) and h.loyalty >= 45.0:
				story["versions"][h.hero_id]["blame"] = ""
		_settle(s, story)


## What is only true today: ties to the dead, what passed between them in the fight, and where the others were.
static func _keep_facts(s: GameSession, story: Dictionary, saw: Array) -> void:
	var about_id: String = story["about_id"]
	var ties: Dictionary = {}
	var fight: Dictionary = {}
	var where: Dictionary = {}
	var dead: HeroData = s.hero(about_id)
	var units: Array = s.raid.units if s.raid != null else []
	var fallen: CombatUnit = null
	for u: CombatUnit in units:
		if u.hero != null and u.hero.hero_id == about_id:
			fallen = u
			dead = u.hero
	for h: HeroData in s.heroes:
		var tie: Dictionary = s.bonds.between(h.hero_id, about_id)
		if not tie.is_empty():
			ties[h.hero_id] = {"type": tie["type"], "title": tie.get("title", ""), "settled": tie["settled"]}
		if not saw.has(h.hero_id) and not s.raid_squad.has(h.hero_id) and not s.support.has(h.hero_id):
			where[h.hero_id] = h.station
	for id: String in s.support:
		fight[id] = ["I was waiting at the portal. I only saw who came out."]
	for u: CombatUnit in units:
		if u.hero == null or u.dead:
			continue
		var lines: Array[String] = []
		if fallen != null and fallen.saved_by == u.hero.hero_id:
			lines.append("I had dragged {dead} clear once already that day.")
		if u.lowest < Appraisal.EDGE:
			lines.append("I could barely stand. All I could do was watch.")
		if u.leader:
			lines.append("I was the one giving the calls.")
		fight[u.hero.hero_id] = lines
	story["ties"] = ties
	story["fight"] = fight
	story["where"] = where
	if dead != null and not Nature.goal_done(dead):
		story["left"] = str(Nature.goal(dead)["left"])


## Everything true of this person that they could say about this death, the most telling first.
static func _own_lines(s: GameSession, story: Dictionary, h: HeroData, v: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var about_id: String = story["about_id"]
	var tie: Dictionary = (story.get("ties", {}) as Dictionary).get(h.hero_id, {})
	match str(tie.get("type", "")):
		"bonded":
			match str(tie["title"]):
				"Compatriots":
					out.append("{dead} talked like home. Nobody else here does.")
				"Old Rivals":
					out.append("I never did beat {dead}.")
				"Shared Work":
					out.append("We worked side by side. That side is empty.")
			out.append("I keep saving {dead} a place.")
		"rivals":
			out.append("{dead} still owed me a bout.")
		"sworn_enemies":
			out.append("We had only just stopped hating each other." if tie["settled"] else "I wanted {dead} gone. Not like this.")
	out.append_array((story.get("fight", {}) as Dictionary).get(h.hero_id, []))
	for i: int in range(h.memories.size() - 1, -1, -1):
		var m: Dictionary = h.memories[i]
		var same: bool = str(m.get("who_id", "")) == about_id
		match str(m["kind"]):
			"saved":
				if same and int(m["day"]) == int(story["day"]):
					out.append("{dead} got me out that day. I couldn't do it back.")
				elif same:
					out.append(SideDoors.words("{dead} got me out once, on Floor {floor}. I never paid it back.", int(m["floor"])).replace("{floor}", str(int(m["floor"]))))
			"left":
				out.append("I went through the portal without {dead}." if same else "I left %s behind once. I know how this goes." % m["who"])
			"saw_die":
				if not same:
					out.append("First %s. Now this." % m["who"])
			"funeral":
				if not same:
					out.append("I was only just standing at %s's grave." % m["who"])
			"wounded":
				if str(m["foe_name"]) in [str(story["by"]), Tables.a_or_an(str(story["by"]))]:
					out.append("I've had %s on me. I got up." % m["foe_name"])
	if str(h.taken_goal.get("from_id", "")) == about_id:
		out.append("I have %s now. I'm finishing it." % Nature.goal(h)["what"])
	var stranger: bool = story.has("knew") and not (story["knew"] as Array).has(h.hero_id)
	if stranger:
		out.append("I never met {dead}. I got here after.")
	elif not tie.is_empty() and story.has("left"):
		out.append(str(story["left"]))
	var station: String = str((story.get("where", {}) as Dictionary).get(h.hero_id, ""))
	if not v["saw"] and AT.has(station):
		out.append(AT[station])
	# Their own nature. Which of the three comes out first differs from person to person.
	var nature: Array[String] = []
	for line: String in [HABITS.get(Nature.habit(h), ""), WANTS.get(str(Nature.want(h)["id"]), ""), WAYS.get(_temper(h), "")]:
		if line != "" and not (stranger and line.contains("{dead}")):      # nothing that needs having known them
			nature.append(line)
	var turn: DeterministicStream = DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id + str(story["id"])), "STORY", 1)
	out.append_array(turn.shuffled(nature))
	return out


## Gives every living holder who has no sentence of their own one that nobody else has taken. When every single
## one is taken they say two, and past that they count themselves, which nobody else can.
static func _settle(s: GameSession, story: Dictionary) -> void:
	var taken: Array[String] = []
	for v: Dictionary in (story["versions"] as Dictionary).values():
		if v.has("own"):
			taken.append(v["own"])
	for id: String in story["versions"]:
		var v: Dictionary = story["versions"][id]
		var h: HeroData = s.hero(id)
		if h == null or v.has("own"):
			continue
		var lines: Array[String] = _own_lines(s, story, h, v)
		for i: int in lines.size():
			lines[i] = lines[i].format({"dead": story["about"]})
		var choices: Array[String] = lines.duplicate()
		for first: String in lines:
			for second: String in lines:
				if first != second:
					choices.append(first + " " + second)
		var own: String = ""
		for line: String in choices:
			if not taken.has(line):
				own = line
				break
		if own == "":
			own = "%d of us tell it now. None of it brings %s back." % [taken.size() + 1, story["about"]]
		v["own"] = own
		taken.append(own)


static func text(story: Dictionary, v: Dictionary) -> String:
	var t: Dictionary = Nature.table()["story"]
	var values: Dictionary = {"dead": story["about"], "by": story["by"], "floor": int(story["floor"]), "from": v["from"], "words": v["words"]}
	var by: String = str(story["by"])
	values["By"] = by.left(1).to_upper() + by.substr(1) if by.begins_with("the ") else Tables.a_or_an(by).left(1).to_upper() + Tables.a_or_an(by).substr(1)
	values["aby"] = by if by.begins_with("the ") else Tables.a_or_an(by)
	if story["kind"] == "rescue":
		return SideDoors.words(str(t["rescue_saw" if v["saw"] else "rescue_told"]), int(story["floor"])).format(values)
	var say: Dictionary = t["voices"].get(str(v.get("voice", "")), t)    # a version from an older save has no voice
	var parts: Dictionary = {
		"open": str(say["saw" if v["saw"] else "told"]),
		"foe": str(say["portal"] if by == "the closing portal" else say["foe"][str(int(v["many"]))]),
		"stance": "" if v["stance"] == "" else str(say["stance"][v["stance"]]),
		"blame": "",
		"words": "" if v["words"] == "" else str(say["words"])}
	if v["blame"] == "master":
		parts["blame"] = str(say["blame_master"])
	elif v["blame"] != "" and (v["blame"] != story["about"] or v.has("blame_id")):
		parts["blame"] = str(say["blame_one"]).replace("{name}", str(v["blame"]))
	var out: Array[String] = []
	for key: String in say.get("order", ["open", "foe", "stance", "blame", "words"]):
		if parts[key] != "":
			out.append(parts[key])
	if str(v.get("own", "")) != "":          # a version from an older save has none
		out.append(str(v["own"]))
	return SideDoors.words(" ".join(out), int(story["floor"])).format(values)


## The few holders whose accounts are furthest apart, so a page does not print the same thing three times.
static func differing(s: GameSession, story: Dictionary, most: int) -> Array[String]:
	var versions: Dictionary = story.get("versions", {})
	var left: Array = versions.keys().filter(func(id: String) -> bool: return s.hero(id) != null)
	var out: Array[String] = []
	while out.size() < most and not left.is_empty():
		var best: String = left[0]
		var best_score: int = -1
		for id: String in left:
			var v: Dictionary = versions[id]
			var score: int = 100                  # nobody chosen yet: an eyewitness goes first
			for other: String in out:
				var o: Dictionary = versions[other]
				var apart: int = 3 if str(v.get("voice", "")) != str(o.get("voice", "")) else 0
				for key: String in ["saw", "many", "stance", "blame"]:
					apart += 1 if v[key] != o[key] else 0
				score = mini(score, apart)
			if out.is_empty() and v["saw"]:
				score += 1
			if score > best_score:
				best = id
				best_score = score
		out.append(best)
		left.erase(best)
	return out


static func of(s: GameSession, about_id: String) -> Dictionary:
	for story: Dictionary in s.stories:
		if story["kind"] == "death" and story["about_id"] == about_id:
			return story
	return {}


## What the dead made of an old story is not told by anybody any more, as long as somebody else still tells it. Else saves only ever grow.
static func dawn(s: GameSession) -> void:
	var dead: Dictionary = {}
	for f: Dictionary in s.memorial.fallen:
		dead[f["id"]] = true
	for story: Dictionary in s.stories:
		var told: Dictionary = story["versions"]
		if s.clock.day() - int(story["day"]) <= SPREAD_DAYS * 2:
			continue
		for id: String in told.keys():
			if dead.has(id) and s.hero(id) == null and told.size() > 1:
				told.erase(id)


## The dead this person thinks you sent knowingly.
static func blames_master(s: GameSession, hero_id: String) -> Array[String]:
	var out: Array[String] = []
	for story: Dictionary in s.stories:
		if story["kind"] == "death" and (story["versions"] as Dictionary).get(hero_id, {}).get("blame", "") == "master":
			out.append(str(story["about"]))
	return out


## What they believe, as parts for Bearing.
static func parts(s: GameSession, h: HeroData, squad: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var sent: Array[String] = blames_master(s, h.hero_id)
	if not sent.is_empty():
		out.append({"obey": -minf(8.0, 4.0 * sent.size()), "text": "Believes you sent %s to die: slower to obey" % sent[-1]})
	for story: Dictionary in s.stories:
		var blame: String = str((story["versions"] as Dictionary).get(h.hero_id, {}).get("blame", ""))
		for id: String in squad:
			var o: HeroData = s.hero(id)
			if o != null and o != h and blame == o.given_name():
				out.append({"fear": 3.0, "text": "Thinks %s could have saved %s: uneasy beside them" % [blame, story["about"]]})
				return out
	return out


## 0 to 1: how much of a dead person is still held by the living. Drives the pencil portrait.
static func held(s: GameSession, about_id: String) -> float:
	var story: Dictionary = of(s, about_id)
	if story.is_empty():
		return 1.0                       # died before anybody kept count: leave the drawing as it was
	var faded: bool = s.clock.day() - int(story["day"]) > FORGET_DAYS
	var living: int = 0
	for id: String in story.get("knew", []):
		if s.hero(id) != null and (not faded or story["versions"].has(id) or s.bonds.bonded_partners(about_id).has(id)):
			living += 1
	return clampf(living / float(clampi((story.get("knew", []) as Array).size(), 1, 4)), 0.0, 1.0)
