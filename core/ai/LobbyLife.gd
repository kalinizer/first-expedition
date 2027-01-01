class_name LobbyLife extends RefCounted
## What somebody at home does next, and why. LobbyUtilityAI scores what they could do from their needs and their post. This adds
## the hour, who they are, who is there already and whether there is room; picks among the best with a stream of their own; and
## lets them stay with it for a while. It also keeps what they did before, so that the Master can ask.

const LATELY: int = 6                  # what they are doing now, and the five things before it
const WORK: Array[String] = ["Train", "Craft", "Cook", "Build", "Compose", "Dig", "Study", "Spar"]
const HEROES_AN_HOUR: int = 100000    # each person's stream of the hour is hours * this + their number, so nobody shifts anybody else's


static func rules() -> Dictionary:
	return Tables.table("lobby")


static func night(hour: int) -> bool:
	return hour >= 22 or hour < 6


# ------------------------------------------------------------------ choosing

## One hour of free will. Sets h.activity and writes down why.
static func decide(s: GameSession, h: HeroData, ctx: Dictionary) -> void:
	if _stays(s, h, ctx):
		_go_on(s, h)
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "LIFE", s.clock.hours * HEROES_AN_HOUR + h.summon_index)
	_ask(s, h, ctx, rng)
	var w: Dictionary = weigh(s, h, ctx)
	var act: String = _pick(w["scores"], rng)
	if h.overtime:                            # nor is it a matter of mood: they stay until they cannot
		var first: String = _best(w["scores"])
		act = first if LobbyUtilityAI.LONG_WORK.has(first) else act
	begin(s, h, act, str(w["why"].get(act, "")), str(w["who"].get(act, "")))
	if act == "Help":
		h.doing["with"] = w["with"]


## Whether they carry on with what they were doing.
static func _stays(s: GameSession, h: HeroData, ctx: Dictionary) -> bool:
	var d: Dictionary = h.doing
	if d.is_empty() or d["do"] != h.activity or s.clock.hours > int(d["until"]) or d["station"] != h.station or str(d["order"]) != str(ctx["order"]) \
			or int(d["wounds"]) != h.persistent_injuries.size() or bool(d["long"]) != h.overtime:
		return false
	if h.hunger >= float(rules()["break_hunger"]) and h.activity != "Eat" and float(ctx["rations"]) > 0.0:
		return false
	if h.activity != "Eat" and not h.overtime and float(ctx["rations"]) > 0.0 and _mealtime(h, int(ctx["hour"])):
		return false
	if h.activity == "Rest":
		return int(ctx["hour"]) != 6 and int(ctx["hour"]) != 22          # everybody thinks again at first light and at bedtime
	if h.activity == "Eat":
		return true
	if h.activity == "Help":
		var other: HeroData = s.hero(str(d.get("with", "")))
		if other == null or not _at_work(other):         # nobody left to help
			return false
	if h.activity == "Mourn" and not ctx["grieving"]:
		return false
	return h.fatigue < float(rules()["break_fatigue"]) and (h.overtime or not night(int(ctx["hour"])))


## The table is laid, and they could finish a plate.
static func _mealtime(h: HeroData, hour: int) -> bool:
	var m: Dictionary = rules()["meals"]
	return (m["hours"] as Array).has(float(hour)) and h.hunger >= float(m["supper" if hour >= 18 else "hunger"])


## The scores with everything around them added: {scores, why: action -> key of data/lobby.json, who: action -> a name}.
static func weigh(s: GameSession, h: HeroData, ctx: Dictionary) -> Dictionary:
	var r: Dictionary = rules()
	var hour: int = int(ctx["hour"])
	var with: HeroData = _busy(s, h)
	ctx["busy"] = with != null
	var v: Dictionary = LobbyUtilityAI.scores(h, ctx)
	var why: Dictionary = {}
	var who: Dictionary = {}
	var most: Dictionary = {}                 # action -> the largest thing that spoke for it, so that the reason given is the real one
	var add: Callable = func(act: String, by: float, because: String, name_of: String = "") -> void:
		if float(v.get(act, 0.0)) <= 0.0:       # not something they could do at all
			return
		v[act] = maxf(0.01, float(v[act]) + by)
		if because != "" and by > float(most.get(act, 0.045)):
			most[act] = by
			why[act] = because
			who[act] = name_of
	if night(hour) and h.hunger < float(r["break_hunger"]):
		v["Eat"] = float(v["Eat"]) * float(r["meals"]["night"])
	if _mealtime(h, hour):
		add.call("Eat", float(r["meals"]["supper_pull" if hour >= 18 else "pull"]), "meal")
	for k: Dictionary in r["hours"]:
		if k["do"] == "Rest" and h.overtime:      # bedtime is not for whoever was asked to stay
			continue
		if hour >= int(k["from"]) and hour <= int(k["to"]):
			add.call(k["do"], float(k["pull"]), k["why"])
	for act: String in r["free"]:
		if not _asked_of(h, ctx, act):
			add.call(act, float(r["free"][act]), "")      # true of everybody, so it is nobody's reason
	for t: String in h.personality_traits:
		var likes: Dictionary = r["traits"].get(t, {})
		for act: String in likes:
			add.call(act, float(likes[act]), "nature", t)
	var c: Dictionary = r["company"]
	if Nature.apart(h):
		add.call("Talk", float(c["apart"]), "nature")
	var there: Dictionary = {}                # action -> how many are at it
	var met: Dictionary = {}
	var friends: Array[String] = s.bonds.bonded_partners(h.hero_id)
	for o: HeroData in s.heroes:
		if o == h or s.raid != null and s.raid_squad.has(o.hero_id):
			continue
		there[o.activity] = int(there.get(o.activity, 0)) + 1
		if not (c["for"] as Array).has(o.activity):
			continue
		for kind: String in ["friend", "foe"]:
			if not met.has(kind + o.activity) and (friends.has(o.hero_id) if kind == "friend" else s.bonds.feuding(h.hero_id, o.hero_id)):
				met[kind + o.activity] = true
				add.call(o.activity, float(c[kind]), "friend", o.given_name())
	var tired_of: Dictionary = r["enough"]
	for act: String in tired_of["for"]:       # nobody does one thing from morning to night only because nobody stopped them
		if float(v.get(act, 0.0)) > 0.0 and not _asked_of(h, ctx, act):
			v[act] = maxf(0.01, float(v[act]) - minf(float(tired_of["most"]), maxf(0.0, today(s, h, act) - float(tired_of["after"])) * float(tired_of["for"][act])))
	for act: String in r["seats"]:
		if int(there.get(act, 0)) >= int(r["seats"][act]) and not _has_place(h, act, ctx):
			v[act] = 0.0
	Week.bend(s, h, ctx, v)
	var struck: bool = Strike.out(s, h.hero_id)
	if struck or refusing(s, h):
		v["Help"] = 0.0
		for act: String in WORK:              # on strike they do not drill for themselves either
			if struck or _asked_of(h, ctx, act):
				v[act] = 0.0
	for act: String in v:
		var plain: Array = _plain_reason(s, h, ctx, act)
		if not why.has(act) or plain[2]:
			why[act] = plain[0]
			who[act] = plain[1]
	if with != null:
		why["Help"] = "help"
		who["Help"] = with.given_name()
	return {"scores": v, "why": why, "who": who, "with": with.hero_id if with != null else ""}


## Hours of this since midnight, as far as they are still written down.
static func today(s: GameSession, h: HeroData, act: String) -> float:
	var from: int = s.clock.hours - s.clock.hour_of_day()
	var sum: int = 0
	for row: Dictionary in h.lately:
		if row["do"] == act:
			sum += maxi(0, int(row["to"]) - maxi(from, int(row["from"])))
	return float(sum)


static func _at_work(o: HeroData) -> bool:
	return o.station != "barracks" and o.activity == str(GameSession.POST_ACTIVITY.get(o.station, ""))


## Somebody at work who could use another pair of hands: a friend if there is one, never somebody they cannot stand.
static func _busy(s: GameSession, h: HeroData) -> HeroData:
	var best: HeroData = null
	var top: int = -1
	var friends: Array[String] = s.bonds.bonded_partners(h.hero_id)
	for o: HeroData in s.heroes:
		if o == h or not _at_work(o) or o.station in ["arena", "infirmary"] or s.bonds.feuding(h.hero_id, o.hero_id):
			continue
		var worth: int = (1000 if friends.has(o.hero_id) else 0) + (o.summon_index * 7 + h.summon_index * 3 + s.clock.day()) % 97
		if worth > top:
			top = worth
			best = o
	return best


## A full room does not turn away whoever was sent there, or has gone hungry too long.
static func _has_place(h: HeroData, act: String, ctx: Dictionary) -> bool:
	return _asked_of(h, ctx, act) or act == "Eat" and h.hunger >= float(rules()["break_hunger"]) or act == "Heal" and not h.persistent_injuries.is_empty()


## Whether the Master wants this of them, by post or by an order to everybody.
static func _asked_of(h: HeroData, ctx: Dictionary, act: String) -> bool:
	return h.station != "barracks" and GameSession.POST_ACTIVITY.get(h.station, "") == act or LobbyUtilityAI.WHOLE.get(str(ctx.get("order", "")), "") == act


## [key, a name, whether it counts for more than anything else]
static func _plain_reason(s: GameSession, h: HeroData, ctx: Dictionary, act: String) -> Array:
	if LobbyUtilityAI.WHOLE.get(str(ctx.get("order", "")), "") == act and LobbyUtilityAI.obeys(h, ctx["order"]):
		return ["order", "", true]
	if h.station != "barracks" and GameSession.POST_ACTIVITY.get(h.station, "") == act and (act != "Heal" or h.persistent_injuries.is_empty()):
		return ["bandages" if act == "Heal" else "long" if h.overtime and LobbyUtilityAI.LONG_WORK.has(act) else "post", "", true]
	match act:
		"Eat":
			return ["starving", "", true] if h.hunger >= float(rules()["break_hunger"]) else ["hungry", "", false]
		"Rest":
			return ["night", "", true] if night(int(ctx["hour"])) else ["refuses", "", true] if refusing(s, h) else ["tired" if h.fatigue >= 55.0 else "nothing", "", h.fatigue >= 55.0]
		"Heal":
			return ["wound", "", true]
		"Train":
			return ["afraid" if float(ctx["panic"]) >= 25.0 else "practice", "", false]
		"Mourn":
			return ["grief", str((s.grief_for.get(h.hero_id, {}) as Dictionary).get("name", "the dead")), true]
		"Duel":
			var foes: Array[String] = s.bonds.feuds_of(h.hero_id)
			var foe: HeroData = s.hero(foes[0]) if not foes.is_empty() else null
			return ["feud", foe.given_name() if foe != null else "Somebody", true]
		"Brood":
			return ["stress" if h.stress >= 45.0 else "panic" if float(ctx["panic"]) > 10.0 else "nothing", "", false]
		"Own":
			return ["own_done", "", true] if Nature.nothing_left(h) else ["own", str(Nature.goal(h)["what"]), true]
		"Stroll":
			return ["stroll", "", false]
		"Petition":
			return ["home" if h.loyalty < 30.0 else "bed", "", true]
	return ["talk", "", false]


static func _best(scores: Dictionary) -> String:
	var out: String = "Rest"
	for a: String in LobbyUtilityAI.ACTIONS:
		if float(scores.get(a, 0.0)) > float(scores.get(out, 0.0)):
			out = a
	return out


## Weighted by how near each comes to the best. Ties and order do not matter, only the scores and the stream.
static func _pick(scores: Dictionary, rng: DeterministicStream) -> String:
	var best: float = 0.0
	for a: String in LobbyUtilityAI.ACTIONS:
		best = maxf(best, float(scores.get(a, 0.0)))
	var line: Array = LobbyUtilityAI.ACTIONS.filter(func(a: String) -> bool: return float(scores.get(a, 0.0)) > maxf(0.0, best - float(rules()["window"])))
	line.sort_custom(func(a: String, b: String) -> bool:
		return float(scores[a]) > float(scores[b]) if float(scores[a]) != float(scores[b]) else LobbyUtilityAI.ACTIONS.find(a) < LobbyUtilityAI.ACTIONS.find(b))
	line = line.slice(0, int(rules()["most"]))
	var all: float = 0.0
	for a: String in line:
		all += float(scores[a]) - (best - float(rules()["window"]))
	var at: float = rng.randf01() * all
	for a: String in line:
		at -= float(scores[a]) - (best - float(rules()["window"]))
		if at < 0.0:
			return a
	return line[0] if not line.is_empty() else "Rest"


# ------------------------------------------------------------------ saying no

static func refusing(s: GameSession, h: HeroData) -> bool:
	return s.clock.hours < int(h.no_until)


## How likely they are to say no to the day's work, 0 for almost everybody.
static func refusal_chance(h: HeroData) -> float:
	var r: Dictionary = rules()["refuse"]
	var p: float = clampf((float(r["loyalty"]) - h.loyalty) / float(r["loyalty"]), 0.0, 1.0) * float(r["loyalty_most"])
	p += clampf((h.stress - float(r["stress"])) / (100.0 - float(r["stress"])), 0.0, 1.0) * float(r["stress_most"])
	for t: String in h.personality_traits:
		p *= float(r["traits"].get(t, 1.0))
	return clampf(p, 0.0, 0.6)


## Once a day, at the first hour there is work for them. It is said out loud, with the reason.
static func _ask(s: GameSession, h: HeroData, ctx: Dictionary, rng: DeterministicStream) -> void:
	var r: Dictionary = rules()["refuse"]
	var hour: int = int(ctx["hour"])
	if h.asked_day == s.clock.day() or hour < int(r["from"]) or hour > int(r["to"]) or not WORK.any(func(a: String) -> bool: return _asked_of(h, ctx, a)):
		return
	h.asked_day = s.clock.day()
	if not rng.chance(refusal_chance(h) * Proposals.calms(s) * Regard.patience(s)):
		return
	h.no_until = s.clock.hours + int(r["hours"])
	h.no_why = _why_not(s, h, "yard" if h.station == "barracks" else h.station)
	s.say(h.no_why, "bad")
	Hearth.sorry(s, h.hero_id, "refused")


static func _why_not(s: GameSession, h: HeroData, station: String) -> String:
	var dead: String = str((s.grief_for.get(h.hero_id, {}) as Dictionary).get("name", "")) if int(s.mourning.get(h.hero_id, 0)) > 0 else ""
	var blamed: Array[String] = Witness.blames_master(s, h.hero_id)
	var key: String = "tired_of_you"
	if not blamed.is_empty():
		key = "blame"
		dead = blamed[-1]
	elif dead != "":
		key = "grief"
	elif h.stress >= float(rules()["refuse"]["stress"]):
		key = "stress"
	elif s.overcrowded():
		key = "bed"
	elif h.loyalty >= 12.0:
		key = "trust"
	return str(rules()["refusals"][key]).format({"name": h.given_name(), "place": rules()["places"].get(station, "work"), "dead": dead})


# ------------------------------------------------------------------ what they did

## They start on something, by their own choice or by yours.
static func begin(s: GameSession, h: HeroData, act: String, why: String, who: String = "") -> void:
	h.activity = act
	h.doing = {"do": act, "why": why, "who": who, "until": s.clock.hours + int(rules()["least"].get(act, 1)) - 1, "station": h.station, "order": s.everyone,
		"wounds": h.persistent_injuries.size(), "long": h.overtime}
	_write(s, h, act, why, who)


static func _go_on(s: GameSession, h: HeroData) -> void:
	_write(s, h, h.activity, h.doing["why"], h.doing["who"])


static func _write(s: GameSession, h: HeroData, act: String, why: String, who: String) -> void:
	var asleep: bool = act == "Rest" and night(s.clock.hour_of_day())
	var name_of: String = "Sleep" if asleep else act
	if not h.lately.is_empty() and h.lately[-1]["do"] == name_of:
		h.lately[-1]["to"] = s.clock.hours + 1
		return
	if not h.lately.is_empty():
		h.lately[-1]["to"] = s.clock.hours
		if int(h.lately[-1]["from"]) >= s.clock.hours:           # told to do something else within the same hour: it never came to it
			h.lately.pop_back()
	h.lately.append({"do": name_of, "why": why, "who": who, "from": s.clock.hours, "to": s.clock.hours + 1})
	while h.lately.size() > LATELY:
		h.lately.pop_front()


static func reason(row: Dictionary) -> String:
	var key: String = str(row.get("why", ""))
	if key == "nature" and str(row.get("who", "")) != "":      # who holds the trait then. Older saves have none
		key = "trait"
	return str(rules()["why"].get(key, "")).format({"who": row.get("who", "")})


static func name_of(act: String) -> String:
	return str(rules()["doing"].get(act, act))


## What the panel shows: {do, why, refuses, before: [{do, why, from, to}, newest first]}. Older saves have no yesterday.
static func now(s: GameSession, h: HeroData) -> Dictionary:
	var before: Array = h.lately.slice(0, -1)
	before.reverse()
	var last: Dictionary = h.lately[-1] if not h.lately.is_empty() else {}
	var act: String = str(last.get("do", h.activity))
	if act != h.activity and not (act == "Sleep" and h.activity == "Rest"):      # something outside this file moved them
		last = {}
		act = h.activity
	var seen: Dictionary = Visits.page(s, h)        # what one sees them do, where that is not what the hour was booked as
	if seen.is_empty():
		seen = Hearth.page(s, h)
	if seen.is_empty() and Supper.at_table(s, h):
		seen = {"do": Supper.rules()["do"], "why": Supper.rules()["why"]}
	return {"do": seen.get("do", name_of(act)), "why": seen.get("why", reason(last)), "refuses": h.no_why if refusing(s, h) else "", "before": before}


## "14:00 to 17:00"
static func span(row: Dictionary) -> String:
	return "%02d:00 to %02d:00" % [int(row["from"]) % 24, int(row["to"]) % 24]
