class_name AltarDescent extends RefCounted
## Going down at the Bloodline Altar to have an Engraving cut into you, instead of waiting for one to wake. It can kill.
## Everything the screen says beforehand comes from here, and go() rolls against exactly those numbers.


static func rules() -> Dictionary:
	return EngravingData.table()["seek"]


static func depth(id: String) -> Dictionary:
	for d: Dictionary in rules()["depths"]:
		if d["id"] == id:
			return d
	return {}


## How far from an ordinary person they are today, in percents of dying. Above 0 is better.
static func nerve(h: HeroData) -> float:
	var n: Dictionary = rules()["nerve"]
	return (h.composure - 50.0) * float(n["composure"]) + (h.sanity - 85.0) * float(n["sanity"]) - (h.stress - 20.0) * float(n["stress"]) \
		- maxf(0.0, h.fatigue - 30.0) * float(n["fatigue"]) + (h.stamina - 10.0) * float(n["stamina"]) - h.worst_wound() * float(n["wound"])


## {dead, gets, nothing}: whole percents that add up to 100.
static func odds(h: HeroData, depth_id: String) -> Dictionary:
	var d: Dictionary = depth(depth_id)
	var dead: int = clampi(roundi(float(d["dead"]) - nerve(h)), int(d["dead_least"]), int(d["dead_most"]))
	var gets: int = clampi(roundi(float(d["gets"]) + nerve(h) * float(rules()["nerve"]["gets"])), 10, 95 - dead)
	return {"dead": dead, "gets": gets, "nothing": 100 - dead - gets}


## What makes it worse for them today and could be better another day.
static func weighs(h: HeroData) -> Array[String]:
	var out: Array[String] = []
	if h.stress > 35.0:
		out.append("stress")
	if h.fatigue > 45.0:
		out.append("tired")
	if h.worst_wound() > 0:
		out.append("a wound")
	if h.sanity < 70.0:
		out.append("low sanity")
	if h.composure < 40.0:
		out.append("weak nerves")
	return out


## "" when they would go, otherwise their answer.
static func refusal(h: HeroData, depth_id: String) -> String:
	var r: Dictionary = rules()
	var why: String = ""
	var need: float = float(depth(depth_id)["trust"])
	for t: String in h.personality_traits:
		need += float((r["wary"] as Dictionary).get(t, 0.0)) - float((r["eager"] as Dictionary).get(t, 0.0))
	if h.worst_wound() >= Wounds.GRAVE:
		why = "wound"
	elif h.stress >= float(r["refuse_stress"]):
		why = "stress"
	elif Psyche.obedience(h) + Traits.sum(h, "obey") < need:
		why = "wary" if h.personality_traits.any(func(t: String) -> bool: return (r["wary"] as Dictionary).has(t)) else "trust"
	return str(r["no"][why]).format({"who": h.given_name()}) if why != "" else ""


static func consent(h: HeroData) -> String:
	var lines: Array = rules()["yes"]
	return str(lines[posmod(DeterministicStream.hash_text(h.hero_id + "altar"), lines.size())]).format({"who": h.given_name()})


## The friend at home who is closest to them and will ask you not to, or null.
static func objector(s: GameSession, h: HeroData) -> HeroData:
	var best: HeroData = null
	var most: float = -1.0
	for id: String in s.bonds.bonded_partners(h.hero_id):
		var hours: float = float(s.bonds.closeness.get(SocialBondManager._key(h.hero_id, id), 0.0))
		if s.hero(id) != null and hours > most:
			best = s.hero(id)
			most = hours
	return best


static func plea(h: HeroData, friend: HeroData) -> String:
	var lines: Array = rules()["friend"]["lines"]
	return str(lines[posmod(DeterministicStream.hash_text(friend.hero_id + h.hero_id), lines.size())]).format({"friend": friend.given_name(), "who": h.given_name()})


## Works it all out at once, so closing the app changes nothing. {result: "awake"|"nothing"|"dead", ...}
static func go(s: GameSession, h: HeroData, depth_id: String, rng: DeterministicStream) -> Dictionary:
	var d: Dictionary = depth(depth_id)
	var chance: Dictionary = odds(h, depth_id)
	var friend: HeroData = objector(s, h)
	var cost: Dictionary = rules()["friend"]
	var out: Dictionary = {"result": "nothing", "name": h.given_name(), "friend": friend.given_name() if friend != null else ""}
	if friend != null:
		friend.add_loyalty(float(cost["loyalty"]))
		friend.add_stress(float(cost["stress"]))
	var roll: int = rng.range_i(1, 100)
	var found: String = EngravingData.choose(h, d["grades"], rng)
	if roll <= int(chance["dead"]):
		out["result"] = "dead"
		out["line"] = str(d["how"]).format({"dead": h.given_name()})
		if friend != null:
			friend.add_loyalty(float(cost["loyalty_dead"]))
		_lose(s, h, out["line"])
		if friend != null:
			s.say(str(cost["dead"]).format({"friend": friend.given_name(), "who": h.given_name()}), "bad")
		return out
	h.add_stress(float(d["stress"]))
	h.add_sanity(-float(d["sanity"]))
	h.add_fatigue(float(d["fatigue"]))
	if roll > int(chance["dead"]) + int(chance["gets"]):
		s.say("%s came back up with nothing, and does not want to be asked about it." % h.given_name())
		return out
	# What already sleeps in them answers first, unless what is down there is stronger
	var own: EngravingData = EngravingData.find(h.dormant_engraving)
	if own == null or not EngravingData.stronger_or_same(own.grade, EngravingData.find(found).grade):
		h.dormant_engraving = found
	h.engraving_awake = true
	h.feats["altar_cut_day"] = s.clock.day()
	out["result"] = "awake"
	out["engraving"] = h.dormant_engraving
	var e: EngravingData = EngravingData.find(h.dormant_engraving)
	EventBus.engraving_awakened.emit(h, e.display_name)
	s.say("%s came back up with %s cut into them." % [h.given_name(), e.display_name], "good")
	return out


## Nobody saw it, but it is a death like any other: the Archive, the mourning, what they left undone and what they carried.
static func _lose(s: GameSession, h: HeroData, how: String) -> void:
	var world: String = s.world_of(h).world_name
	s.memorial.record_death(h, world, s.clock.day(), rules()["cause"], 0, {"how": how, "last_words": Grief.last_words(h), "mourners": Grief.spread(s, h),
		"unfinished": "" if Nature.goal_done(h) else str(Nature.goal(h)["left"]), "bed": h.terrace})
	Nature.inherit(s, h)
	var left: Dictionary = s.memorial.recover(h, world)       # they leave it on the top step, and it goes on the rack with their name
	s.memorial.recovered.erase(left)
	s.citadel.armory.append(left)
	if not h.armour.is_empty():
		h.armour["owner"] = h.hero_name
		s.citadel.armours.append(h.armour.duplicate())
	s._remove(h)
	s.bonds.forget(h.hero_id)
	s.say("%s did not come back up from the altar." % h.hero_name, "bad")
