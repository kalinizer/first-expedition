class_name Household extends RefCounted
## What goes on at home beside the posts. Things that came are carried to where they are needed, feet wear paths, a dog comes and belongs to
## nobody, there is a wall to write on, washing on a line, things that break, somebody who stays for supper, and whatever the Master
## puts down in the yard. Words and numbers: data/household.json. Kept in GameSession.hearth, beside what Hearth keeps.

const PLACES: Dictionary = {"Train": "yard", "Craft": "smithy", "Cook": "mess", "Eat": "mess", "Heal": "infirmary", "Build": "workshop", "Compose": "altar", "Dig": "dig",
	"Study": "tactics", "Spar": "arena", "Mourn": "memorial", "Talk": "plaza", "Lounge": "plaza", "Duel": "yard", "Petition": "promotion"}


static func table() -> Dictionary:
	return Tables.table("household")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func _rng(s: GameSession, n: int) -> DeterministicStream:
	return DeterministicStream.derive(s.root, "HEARTH", 1000000000 + s.clock.hours * 16 + n)


static func hour(s: GameSession) -> void:
	if s.heroes.is_empty():
		return
	var t: int = s.clock.hour_of_day()
	_haul(s, t)
	_walk(s)
	_use(s)
	match t:
		DilationClock.DAWN_HOUR:
			_fade(s)
			_dog(s)
			_wash(s)
			_outside(s)
		8:
			_notice(s)
		12:
			_odd(s)
		16:
			_guest(s)
		20:
			_write(s)
		21:
			_guest_goes(s)


# ------------------------------------------------------------------ carrying

## Something lies where it came from until somebody takes it. Food counts once it is in the kitchen, not before.
static func put(s: GameSession, kind: String, n: float, good: float = -1.0) -> void:
	if n <= 0.0:
		return
	var piles: Dictionary = s.hearth.get_or_add("piles", {})
	var p: Dictionary = piles.get_or_add(kind, {"n": 0.0, "good": 0.0})
	p["good"] = s.citadel.fare if good < 0.0 else (float(p["good"]) * float(p["n"]) + good * n) / (float(p["n"]) + n)
	p["n"] = float(p["n"]) + n


static func lying(s: GameSession, kind: String) -> float:
	return float(((s.hearth.get("piles", {}) as Dictionary).get(kind, {}) as Dictionary).get("n", 0.0))


static func _arrives(s: GameSession, kind: String, n: float, good: float) -> void:
	match kind:
		"pots", "sacks":
			s.citadel.fare = (s.citadel.fare * s.citadel.rations + good * n) / maxf(0.01, s.citadel.rations + n)
			s.citadel.rations += n
		"scrap":
			s.citadel.scrap += roundi(n)


## Whoever is idle carries, most rested first. What was cooked or forged is taken by whoever made it when nobody else is there, and before
## supper everybody takes what is left.
static func _haul(s: GameSession, t: int) -> void:
	s.hearth.erase("carry")
	var piles: Dictionary = s.hearth.get("piles", {})
	if piles.is_empty():
		return
	var free: Array[HeroData] = Hearth.idle(s).filter(func(h: HeroData) -> bool: return h.fatigue < 80.0 and h.worst_wound() == 0.0)
	free.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.fatigue < b.fatigue if a.fatigue != b.fatigue else a.hero_id < b.hero_id)
	var who: Dictionary = {}
	for kind: String in piles.keys():
		var p: Dictionary = piles[kind]
		var all: bool = kind != "sacks" or t >= int(rule("all_in")) or t < DilationClock.DAWN_HOUR
		while float(p["n"]) > 0.0 and not free.is_empty() and who.size() < 4:
			var h: HeroData = free.pop_front()
			var n: float = minf(rule("carry"), float(p["n"]))
			who[h.hero_id] = kind
			_arrives(s, kind, n, p["good"])
			p["n"] = float(p["n"]) - n
		if all and float(p["n"]) > 0.0:
			if kind == "sacks":
				s.say(table()["carry"]["nobody"], "plain", true)
			_arrives(s, kind, p["n"], p["good"])
			p["n"] = 0.0
		if float(p["n"]) <= 0.001:
			piles.erase(kind)
	if not who.is_empty():
		s.hearth["carry"] = {"hour": s.clock.hours, "who": who}


# ------------------------------------------------------------------ which house is in use, and where people walk

static func place_of(s: GameSession, h: HeroData) -> String:
	if h.activity == "Rest" or h.activity == "Sleep":
		return "quarters" if h.terrace >= 3 and s.citadel.level("quarters") > 0 else "barracks"
	return PLACES.get(h.activity, "")


## Every house with somebody at work in it, or asleep in it, this hour.
static func in_use(s: GameSession) -> Dictionary:
	var out: Dictionary = {}
	for h: HeroData in s.heroes:
		var at: String = place_of(s, h)
		if at != "":
			out[at] = int(out.get(at, 0)) + 1
	return out


static func _walk(s: GameSession) -> void:
	var was: Dictionary = s.hearth.get_or_add("was", {})
	var ways: Dictionary = s.hearth.get_or_add("ways", {})
	var visits: Dictionary = s.hearth.get_or_add("visits", {})
	for id: String in was.keys():
		if s.hero(id) == null:
			was.erase(id)
	for h: HeroData in s.heroes:
		var at: String = place_of(s, h)
		if at == "":
			continue
		visits[at] = s.clock.day()
		var from: String = was.get(h.hero_id, at)
		if from != at:
			var key: String = "%s>%s" % ([from, at] if from < at else [at, from])
			ways[key] = float(ways.get(key, 0.0)) + 1.0
		was[h.hero_id] = at


static func _fade(s: GameSession) -> void:
	var ways: Dictionary = s.hearth.get("ways", {})
	for key: String in ways.keys():
		ways[key] = float(ways[key]) * rule("fade")
		if float(ways[key]) < 0.4:
			ways.erase(key)


## Every way people take: "a>b" -> how worn it is, 0 to 1.
static func trodden(s: GameSession) -> Dictionary:
	var out: Dictionary = {}
	var ways: Dictionary = s.hearth.get("ways", {})
	for key: String in ways:
		out[key] = float(ways[key]) / (float(ways[key]) + rule("half"))
	return out


## Houses nobody has gone to for a long time.
static func grown_over(s: GameSession) -> Array:
	var visits: Dictionary = s.hearth.get("visits", {})
	return visits.keys().filter(func(at: String) -> bool: return s.clock.day() - int(visits[at]) >= int(rule("grown_over")))


# ------------------------------------------------------------------ the dog

static func dog(s: GameSession) -> Dictionary:
	return s.hearth.get("dog", {})


## Everybody calls it something else.
static func dog_name(id: String) -> String:
	var names: Array = table()["dog"]["names"]
	return names[posmod(DeterministicStream.hash_text(id + " dog"), names.size())]


static func _dog(s: GameSession) -> void:
	var d: Dictionary = dog(s)
	var words: Dictionary = table()["dog"]
	if d.is_empty():
		var day: int = DeterministicStream.derive(s.root, "HEARTH", 7).range_i(int(rule("dog_from")), int(rule("dog_to")))
		if s.clock.day() >= day and s.heroes.size() >= 2:
			s.hearth["dog"] = {"day": s.clock.day(), "likes": "", "waits": 0, "for": ""}
			s.say(words["comes"][0])
		return
	var rng: DeterministicStream = _rng(s, 1)
	if d["likes"] != "" and s.hero(d["likes"]) == null:
		if s.memorial.of(d["likes"]).is_empty():
			d["likes"] = ""
		elif int(d["waits"]) == 0:
			d["waits"] = s.clock.day()
			d["for"] = d["likes"]
			s.say(str(words["waits"][0]).format({"dead": Hearth._name(s, d["for"])}), "bad")
			return
		elif s.clock.day() - int(d["waits"]) < int(rule("dog_waits")):
			return
	if d["likes"] == "" or s.hero(d["likes"]) == null:
		if s.clock.day() - int(d["day"]) < 2:
			return
		var cooks: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.station == "mess")
		var h: HeroData = rng.pick(cooks if not cooks.is_empty() and rng.chance(0.7) else s.heroes)
		s.say(str(words["again" if int(d["waits"]) > 0 else "likes"][0]).format({"a": h.given_name()}))
		d["likes"] = h.hero_id
		d["waits"] = 0


## Where it lies or sits now: {at: "fire", "with", "kitchen", "lantern" or "roof", id}. {} without a dog.
static func dog_at(s: GameSession) -> Dictionary:
	var d: Dictionary = dog(s)
	if d.is_empty():
		return {}
	var t: int = s.clock.hour_of_day()
	if int(d["waits"]) > 0:
		return {"at": "lantern", "id": d["for"]}
	if LobbyLife.night(t) or d["likes"] == "":
		return {"at": "fire", "id": ""}
	if t in [7, 12, 18]:
		return {"at": "kitchen", "id": ""}
	var h: HeroData = s.hero(d["likes"])
	return {"at": "fire", "id": ""} if h == null or h.activity == "Tower" else {"at": "with", "id": h.hero_id}


## For a page: what it is called and by whom.
static func dog_lines(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	if dog(s).is_empty():
		return out
	for h: HeroData in s.heroes.slice(0, 3):
		out.append(str(table()["dog"]["called"]).format({"a": h.given_name(), "name": dog_name(h.hero_id)}))
	out.append(table()["dog"]["fed_by"])
	return out


# ------------------------------------------------------------------ the kitchen

## {word, pot}: what it smells of at the door, and what colour stands in the pot.
static func smell(s: GameSession) -> Dictionary:
	var rows: Array = table()["smell"]
	if s.citadel.rations < 1.0:
		return rows[0]
	for r: Dictionary in rows.slice(1):
		if s.citadel.fare < float(r["to"]):
			return r
	return rows[-1]


# ------------------------------------------------------------------ the wall

static func wall(s: GameSession) -> Array:
	return s.hearth.get("wall", [])


static func post(s: GameSession, by: String, text: String, kind: String, back: String = "", by2: String = "") -> void:
	var all: Array = s.hearth.get_or_add("wall", [])
	all.append({"day": s.clock.day(), "by": by, "name": Hearth._name(s, by) if by != "" else "", "text": text, "kind": kind, "back": back, "back_by": Hearth._name(s, by2) if back != "" else ""})
	while all.size() > int(rule("wall_most")):
		all.pop_front()


## One note on some evenings, about something that is so.
static func _write(s: GameSession) -> void:
	var rng: DeterministicStream = _rng(s, 2)
	var here: Array[HeroData] = Hearth.idle(s)
	if s.clock.day() < int(rule("wall_from")) or here.is_empty() or not rng.chance(rule("post")):
		return
	var a: HeroData = rng.pick(here)
	var can: Array = [["any", "", {}]]
	for o: HeroData in s.heroes:
		if o == a:
			continue
		if Hearth.owed(s, o.hero_id, a.hero_id) > 0:
			can.append(["debt", o.hero_id, {"n": Hearth.owed(s, o.hero_id, a.hero_id)}])
		if s.bonds.feuding(a.hero_id, o.hero_id):
			can.append(["feud", o.hero_id, {}])
		elif s.bonds.bonded_partners(a.hero_id).has(o.hero_id):
			can.append(["friend", o.hero_id, {}])
		if o.equipped_weapon_durability < rule("worn"):
			can.append(["blade", o.hero_id, {"thing": _weapon(o)}])
	if not dog(s).is_empty():
		can.append(["dog", "", {"name": dog_name(a.hero_id)}])
	if a.last_lost != "":
		can.append(["dead", "", {"dead": a.last_lost}])
	var last: Array = wall(s).slice(-3).map(func(n: Dictionary) -> String: return n["kind"])
	var fresh: Array = can.filter(func(c: Array) -> bool: return not last.has(c[0]))
	var pick: Array = rng.pick(fresh if not fresh.is_empty() else can)
	var fill: Dictionary = (pick[2] as Dictionary).merged({"a": a.given_name(), "b": Hearth._name(s, pick[1]) if pick[1] != "" else ""})
	var ways: Array = (table()["wall"][pick[0]] as Array).map(func(w: String) -> String: return w.format(fill)).filter(func(w: String) -> bool:
		return not wall(s).any(func(n: Dictionary) -> bool: return n["text"] == w))          # not while it still hangs there
	if ways.is_empty():
		return
	var back: String = ""
	var by: String = pick[1]
	if by == "":
		var others: Array = here.filter(func(h: HeroData) -> bool: return h != a)
		by = (rng.pick(others) as HeroData).hero_id if not others.is_empty() else ""
	if by != "" and rng.chance(0.55):
		back = str(rng.pick(table()["wall"][pick[0] + "_back"]))
	post(s, a.hero_id, str(rng.pick(ways)), pick[0], back, by)


static func _weapon(h: HeroData) -> String:
	return str(h.weapon_row().get("name", "weapon")).to_lower()


# ------------------------------------------------------------------ the washing

## Everybody has their day. What somebody hung up who then died stays up for a while, and then somebody takes it down.
static func _wash(s: GameSession) -> void:
	var was: Dictionary = s.hearth.get("wash", {})
	var left: Array = was.get("left", [])
	for id: String in was.get("who", []):
		if s.hero(id) == null and not s.memorial.of(id).is_empty() and not left.any(func(l: Dictionary) -> bool: return l["id"] == id):
			left.append({"id": id, "day": s.clock.day()})
			s.say(str(table()["wash"]["left_up"]).format({"dead": Hearth._name(s, id)}), "plain", true)
	for l: Dictionary in left.duplicate():
		if s.clock.day() - int(l["day"]) >= int(rule("left_up")):
			left.erase(l)
			s.say(str(table()["wash"]["taken"][0]).format({"a": (_rng(s, 3).pick(s.heroes) as HeroData).given_name(), "dead": Hearth._name(s, l["id"])}), "plain", true)
	var who: Array = []
	for h: HeroData in s.heroes:
		if (h.summon_index + s.clock.day()) % int(rule("wash_every")) == 0 and who.size() < 6:
			who.append(h.hero_id)
	s.hearth["wash"] = {"day": s.clock.day(), "who": who, "left": left}


## Whose clothes hang on the line now. Nobody hangs them out in the rain.
static func on_the_line(s: GameSession) -> Array:
	var w: Dictionary = s.hearth.get("wash", {})
	var out: Array = (w.get("left", []) as Array).map(func(l: Dictionary) -> String: return l["id"])
	var t: int = s.clock.hour_of_day()
	if t >= int(rule("wash_from")) and t <= int(rule("wash_to")) and int(w.get("day", 0)) == s.clock.day() and float(SkyOver.over(s)["rain"]) < 0.1:
		out.append_array(w["who"])
	return out


# ------------------------------------------------------------------ what breaks

static func _use(s: GameSession) -> void:
	var wear: Dictionary = s.hearth.get_or_add("wear", {})
	var busy: Dictionary = in_use(s)
	for at: String in busy:
		if (table()["notice"]["things"] as Dictionary).has(at):
			wear[at] = float(wear.get(at, 0.0)) + 1.0


static func _notice(s: GameSession) -> void:
	var words: Dictionary = table()["notice"]
	var rng: DeterministicStream = _rng(s, 4)
	var seen: Dictionary = s.hearth.get_or_add("noticed", {})
	for id: String in seen.keys():
		if s.hero(id) == null or s.hero(id).equipped_weapon_durability >= rule("mended"):
			seen.erase(id)
	for h: HeroData in s.heroes:
		if h.equipped_weapon_durability >= rule("worn") or h.weapon_broken() or seen.has(h.hero_id):
			continue
		seen[h.hero_id] = s.clock.day()
		var by: HeroData = h
		for o: HeroData in s.heroes:
			if o != h and (o.station == "smithy" or by == h and s.bonds.bonded_partners(h.hero_id).has(o.hero_id)):
				by = o
		s.say(str(rng.pick(words["own" if by == h else "blade"])).format({"a": by.given_name(), "b": h.given_name(), "thing": _weapon(h)}), "plain", true)
		break                                    # one thing a morning
	var broke: Dictionary = s.hearth.get("broke", {})
	if not broke.is_empty():
		if s.clock.day() - int(broke["day"]) >= 2:
			var makers: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.station in ["workshop", "smithy"])
			s.say(str(words["mended"][0]).format({"a": (rng.pick(makers if not makers.is_empty() else s.heroes) as HeroData).given_name(), "thing": str(broke["thing"]).left(1).to_lower() + str(broke["thing"]).substr(1)}), "plain", true)
			s.hearth.erase("broke")
		return
	var wear: Dictionary = s.hearth.get("wear", {})
	for at: String in wear:
		if float(wear[at]) < rule("wear_out"):
			continue
		wear[at] = 0.0
		var by: HeroData = rng.pick(s.heroes)
		for o: HeroData in s.heroes:
			if o.station == at:
				by = o
		var thing: String = rng.pick(words["things"][at])
		s.hearth["broke"] = {"at": at, "thing": thing, "day": s.clock.day(), "by": by.hero_id}
		s.say(str(words["broke"][0]).format({"a": by.given_name(), "thing": thing}), "plain", true)
		return


# ------------------------------------------------------------------ who comes by

static func _guest(s: GameSession) -> void:
	var houses: Array = Village.lived_in(s).filter(func(id: String) -> bool: return int(s.village[id]["folk"]) > 0)
	var last: int = int((s.hearth.get("guest", {}) as Dictionary).get("day", -99))
	var rng: DeterministicStream = _rng(s, 5)
	if houses.is_empty() or s.clock.day() - last < int(rule("guest_every")) or not s.mourning.is_empty() or not rng.chance(rule("guest")):
		return
	var id: String = rng.pick(houses)
	s.hearth["guest"] = {"day": s.clock.day(), "house": id, "world": int(s.village[id]["world"]), "index": 900000 + s.clock.day()}
	s.say(str(table()["guest"]["comes"][0]).format({"name": guest(s).given_name(), "house": s.village[id]["name"]}))


## Whoever sits at the table this evening and does not live here, or null. They are in no list and cannot be sent anywhere.
static func guest(s: GameSession) -> HeroData:
	var g: Dictionary = s.hearth.get("guest", {})
	var t: int = s.clock.hour_of_day()
	if int(g.get("day", 0)) != s.clock.day() or t < 16 or t > 20:
		return null
	return _somebody(s, int(g["index"]), int(g["world"]))


static func _somebody(s: GameSession, index: int, world: int) -> HeroData:
	return MoebiusSummoner.villager(s.root, s.difficulty, index, s.atlas, world, s.taken_names.duplicate())


static func guest_says(s: GameSession) -> String:
	var all: Array = table()["guest"]["over"]
	return all[posmod(DeterministicStream.hash_text("guest %d" % s.clock.hours), all.size())]


static func _guest_goes(s: GameSession) -> void:
	var g: Dictionary = s.hearth.get("guest", {})
	if int(g.get("day", 0)) != s.clock.day():
		return
	s.say(str(table()["guest"]["told"][0]).format({"name": _somebody(s, int(g["index"]), int(g["world"])).given_name()}), "plain", true)
	put(s, "pots", 2.0, 0.7)


## Nobody is told about this one. On a rare day somebody stands at the edge of the home for an hour and looks in, and then is not there.
static func _outside(s: GameSession) -> void:
	s.hearth.erase("stranger")
	var rng: DeterministicStream = _rng(s, 6)
	if s.clock.day() > 7 and rng.chance(rule("stranger")):
		s.hearth["stranger"] = {"day": s.clock.day(), "hour": rng.pick([7, 20, 22]), "index": 950000 + s.clock.day()}


static func stranger(s: GameSession) -> HeroData:
	var x: Dictionary = s.hearth.get("stranger", {})
	if int(x.get("day", 0)) != s.clock.day() or int(x.get("hour", -1)) != s.clock.hour_of_day():
		return null
	return _somebody(s, int(x["index"]), s.atlas[posmod(int(x["index"]), s.atlas.size())].dimension_id)


# ------------------------------------------------------------------ what the Master put down in the yard

static func odd_kinds() -> Dictionary:
	return table()["odd"]


static func odd_things(s: GameSession) -> Array:
	return s.citadel.garden.filter(func(i: Dictionary) -> bool: return odd_kinds().has(i["kind"]))


## They make something of it, a little more every few days. One thing a day is talked about.
static func _odd(s: GameSession) -> void:
	var was: Dictionary = s.hearth.get_or_add("odd", {})
	var there: Array = odd_things(s)
	var here: Array[HeroData] = Hearth.idle(s)
	for kind: String in was.keys():
		if not there.any(func(i: Dictionary) -> bool: return i["kind"] == kind):
			was.erase(kind)
	if here.is_empty():
		return
	var rng: DeterministicStream = _rng(s, 7)
	for i: Dictionary in there:
		var o: Dictionary = was.get_or_add(i["kind"], {"day": s.clock.day(), "stage": 0})
		var n: int = int(o["stage"])
		var row: Dictionary = odd_kinds()[i["kind"]]
		if n >= (row["stages"] as Array).size() or s.clock.day() - int(o["day"]) < int(table()["rules"]["odd_days"][n]):
			continue
		var two: Array = rng.shuffled(here)
		if two.size() < 2 and str(row["stages"][n]).contains("{b}"):
			continue
		var text: String = row["stages"][n]
		var dead: String = str(s.memorial.fallen[-1]["name"]).get_slice(" ", 0) if not s.memorial.fallen.is_empty() else ""
		if text.contains("{dead}") and dead == "":
			text = row["nobody_dead"]
		o["stage"] = n + 1
		o["hour"] = s.clock.hours
		o["who"] = (two[0] as HeroData).hero_id
		s.say(text.format({"a": two[0].given_name(), "b": two[mini(1, two.size() - 1)].given_name(), "dead": dead}))
		return


# ------------------------------------------------------------------ for the picture and their pages

## Added to what Hearth.seen says. at: "carry" and "odd".
static func add_seen(s: GameSession, put_in: Callable) -> void:
	var c: Dictionary = s.hearth.get("carry", {})
	if int(c.get("hour", -1)) == s.clock.hours:
		var n: int = 0
		for id: String in c["who"]:
			var row: Dictionary = table()["carry"][c["who"][id]]
			put_in.call(id, {"at": "carry", "n": n, "do": row["do"][0], "why": row["do"][1], "with": "", "what": "carry", "load": c["who"][id], "from": row["from"], "to": row["to"]})
			n += 1
	var odd: Dictionary = s.hearth.get("odd", {})
	for kind: String in odd:
		if int((odd[kind] as Dictionary).get("hour", -9)) in [s.clock.hours, s.clock.hours - 1]:
			put_in.call(odd[kind]["who"], {"at": "odd", "n": 0, "do": "Looking at what you put in the yard", "why": "Nobody has explained it.", "with": "", "what": "odd", "kind": kind})


static func odd_says(id: String, kind: String, hour_now: int) -> String:
	var all: Array = odd_kinds()[kind]["over"]
	return all[posmod(DeterministicStream.hash_text(id) + hour_now, all.size())]
