class_name RiftRaidManager extends RefCounted
## Now and then another Master tears a crack open between their yard and yours. You can let it close, or leave it open for a day: then a
## squad can go through (it is one of the side doors, see SideDoors), and if nobody does, theirs come and help themselves. Over there you
## meet people, not goblins: they have names and faces, and somebody you hold back on goes home. Whoever you once sent to that Master can
## come back with you. All of it is made from the seed: no other player is ever touched. Numbers and words: data/rifts.json.
##   GameSession.rift            {last: day, open: day or 0, master, doctrine}
##   CombatSimulator.mind["rift"]  {master, people: [hero as a dictionary], who: {uid: index}}

const DOOR: String = "rift"
const KINDS: Array[String] = ["rival_blade", "rival_shield", "rival_bow", "rival_staff"]


static func table() -> Dictionary:
	return Tables.table("rifts")


static func _say(key: String, words: Dictionary = {}) -> String:
	return str(table()["text"][key]).format(words)


static func rivals(root: int) -> Array[Dictionary]:
	return RivalMasters.roster(root)


static func is_open(s: GameSession) -> bool:
	return int(s.rift.get("open", 0)) == SideDoors.day(s) and s.rift.has("master")


# ------------------------------------------------------------------ the morning

## Who would do that: one of the three you know if they cannot stand you or have somebody of yours, or else anybody.
static func _whose(s: GameSession, rng: DeterministicStream) -> Dictionary:
	var all: Array[Dictionary] = rivals(s.root)
	var fit: Array[Dictionary] = []
	for r: Dictionary in all:
		if KnownMasters.regard(s, r["name"]) < 0 or not KnownMasters.has_of_yours(s, r["name"]).is_empty():
			fit.append(r)
	var others: Array[Dictionary] = all.filter(func(r: Dictionary) -> bool: return KnownMasters.regard(s, r["name"]) <= 0)
	return rng.pick(fit) if not fit.is_empty() and rng.chance(0.6) else rng.pick(others if not others.is_empty() else all)


static func asks(s: GameSession) -> Dictionary:
	var r: Dictionary = table()["rules"]
	if s.floors_cleared < int(r["after_floor"]) or not s.lived:
		return {}
	var day: int = s.clock.day()
	if not s.rift.has("last"):
		s.rift = {"last": day}                    # the first one lets you wait
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "RIFT", day)
	if day - int(s.rift["last"]) < int(r["step"]) or not rng.chance(float(r["chance"])):
		return {}
	var whose: Dictionary = _whose(s, rng)
	s.rift = {"last": day, "open": 0, "master": whose["name"], "doctrine": whose["doctrine"]}
	var theirs: Array[String] = KnownMasters.has_of_yours(s, whose["name"])
	var out: Dictionary = CourtyardEvents._event(null, null, {"master": whose["name"], "line": whose["line"],
		"yours": _say("yours", {"names": " and ".join(theirs)}) if not theirs.is_empty() else ""})
	out["id"] = "rift"
	return out


static func answered(s: GameSession, e: Dictionary) -> void:
	if not e.has("rift"):
		return
	if e["rift"] == "open":
		s.rift["open"] = SideDoors.day(s)
		s.say(_say("open", {"master": s.rift["master"]}), "plain")
	else:
		s.say(_say("shut", {"master": s.rift["master"]}), "plain")


## The day after: nobody went through, so somebody came.
static func dawn(s: GameSession) -> void:
	var open: int = int(s.rift.get("open", 0))
	if open == 0 or open == SideDoors.day(s):
		return
	s.rift["open"] = 0
	if bool(s.rift.get("been", false)):
		s.rift.erase("been")
		return
	var r: Dictionary = table()["rules"]
	var watch: int = s.heroes.filter(func(h: HeroData) -> bool: return h.persistent_injuries.is_empty() and h.level >= SideDoors.asks(SideDoors.depth(s)) - 2).size()
	if watch >= int(r["watch"]):
		s.say(_say("met", {"master": s.rift["master"]}), "good")
		return
	var gold: int = mini(int(r["takes_most"]), roundi(s.citadel.gold * float(r["takes"])))
	s.citadel.gold -= gold
	s.say(_say("took", {"master": s.rift["master"], "gold": gold}), "bad")


# ------------------------------------------------------------------ the fight

static func is_person(kind: String) -> bool:
	return KINDS.has(kind)


## Before the fight: who stands on the other side.
static func wait_for(s: GameSession) -> void:
	if SideDoors.id_of(s.raid.bp.floor_number) != DOOR:
		return
	s.rift["been"] = true
	var people: Array[Dictionary] = []
	var names: Dictionary = s.taken_names.duplicate()
	for i: int in int(table()["rules"]["people"]):
		var best: HeroData = null
		for n: int in 8:                          # so that whoever shoots has a bow on them
			var rng: DeterministicStream = DeterministicStream.derive(s.root, "RIFT", 100000 + int(s.rift["last"]) * 200 + i * 8 + n)
			var h: HeroData = MoebiusSummoner.build(rng, 1 + int(i % 3 == 0), rng.pick(s.atlas), 900000 + i, false, {}, names.duplicate())
			if best == null or _hand(h) == KINDS[i % KINDS.size()]:
				best = h
			if _hand(best) == KINDS[i % KINDS.size()]:
				break
		names[best.hero_name] = true
		people.append(best.to_dict())
	s.raid.mind["rift"] = {"master": s.rift["master"], "people": people, "who": {}}
	for m: CombatUnit in s.raid.units:
		enter(s.raid, m)


static func _hand(h: HeroData) -> String:
	var row: Dictionary = Tables.table("heroes")["weapons"][h.weapon["kind"]]
	match str(row["style"]):
		"ranged":
			return "rival_bow"
		"magic":
			return "rival_staff"
	return "rival_shield" if h.weapon["kind"] in ["bulwark", "sword", "spear"] else "rival_blade"


static func enter(sim: CombatSimulator, m: CombatUnit) -> void:
	if not is_person(m.kind) or not sim.mind.has("rift"):
		return
	var who: Dictionary = sim.mind["rift"]["who"]
	var people: Array = sim.mind["rift"]["people"]
	var best: int = -1
	for i: int in people.size():
		if not who.values().has(i) and (best < 0 or i % KINDS.size() == KINDS.find(m.kind)):
			best = i
			if i % KINDS.size() == KINDS.find(m.kind):
				break
	if best < 0:
		best = m.uid % people.size()
	who[str(m.uid)] = best
	m.label = str(people[best]["hero_name"]).get_slice(" ", 0)


static var _drawn: Dictionary = {}         # only for the screen: who has been put together already


static func person(sim: CombatSimulator, uid: int) -> HeroData:
	var i: int = int((sim.mind.get("rift", {}).get("who", {}) as Dictionary).get(str(uid), -1))
	if i < 0:
		return null
	var d: Dictionary = sim.mind["rift"]["people"][i]
	if not _drawn.has(d["hero_id"]):
		if _drawn.size() > 40:
			_drawn.clear()
		_drawn[d["hero_id"]] = HeroData.from_dict(d)
	return _drawn[d["hero_id"]]


# ------------------------------------------------------------------ afterwards

static func after(s: GameSession, r: Dictionary) -> void:
	if not s.raid.mind.has("rift"):
		return
	var master: String = s.raid.mind["rift"]["master"]
	var dead: int = s.raid.units.filter(func(m: CombatUnit) -> bool: return is_person(m.kind) and m.dead).size()
	var rules: Dictionary = table()["rules"]
	if s.raid.outcome == "clear" or s.raid.outcome == "wipe":
		RivalLife.rift(s, master, s.raid.outcome == "clear", dead)
	if dead >= int(rules["many"]):
		KnownMasters.change(s, master, -1)
		for id: String in r["survivors"]:
			if not s.hero(id).has_trait("Cold-Blooded"):
				s.hero(id).add_stress(float(rules["killed_stress"]))
		s.say(_say("killed", {"n": dead, "master": master}), "bad")
	elif s.raid.outcome == "clear" and dead == 0:
		s.renown += int(rules["spared_renown"])
		ReverseHeavenQuest.advance(s, "rift")
		s.say(_say("spared", {"master": master}), "good")
	if s.raid.outcome != "clear":
		return
	for g: Dictionary in s.sent_away:
		if g["rival"] == master and s.beds_left() > 0:
			s.say(_say("back", {"who": str(g["name"]).get_slice(" ", 0), "master": master}), "good")
			KnownMasters.come_home(s, g)
			return
