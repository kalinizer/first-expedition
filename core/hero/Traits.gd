class_name Traits extends RefCounted
## What somebody is like, in numbers: data/traits.json. The first eight have rules of their own in the code that uses them;
## everything newer is read from the table through sum() and times().
## Two people's traits can clash or suit each other, and what happens to somebody can change what they are like.


static func table() -> Dictionary:
	return Tables.table("traits")


static func row(id: String) -> Dictionary:
	return table()["traits"].get(id, {})


static func text(id: String) -> String:
	return str(row(id).get("text", ""))


## Those a person can arrive with, or be found to have.
static func common() -> Array[String]:
	var out: Array[String] = []
	for id: String in table()["traits"]:
		if not row(id).has("earned"):
			out.append(id)
	return out


## Added up over what they have, and what is cut into them.
static func sum(h: HeroData, key: String) -> float:
	var out: float = EngravingData.life_sum(h, key)
	for t: String in h.personality_traits:
		out += float(row(t).get(key, 0.0))
	return out


## Multiplied over what they have. 1 when nobody says anything about it.
static func times(h: HeroData, key: String) -> float:
	var out: float = EngravingData.life_times(h, key)
	for t: String in h.personality_traits:
		out *= float(row(t).get(key, 1.0))
	return out


static func effect(h: HeroData, key: String) -> float:
	var out: float = 0.0
	for t: String in h.personality_traits:
		out += float((row(t).get("effects", {}) as Dictionary).get(key, 0.0))
	return out


## Whether this one can be added to who they are.
static func fits(h: HeroData, id: String) -> bool:
	return not h.has_trait(id) and not (row(id).get("against", []) as Array).any(func(t: String) -> bool: return h.has_trait(t))


# ------------------------------------------------------------------ two people

## {} or {kind: "clash"/"suit", line}. The line is about both, and says no more than is known.
static func pair(a: HeroData, b: HeroData) -> Dictionary:
	for kind: String in ["clash", "suit"]:
		for p: Array in table()["clashing" if kind == "clash" else "suiting"]:
			for two: Array in [[a, b], [b, a]]:
				if (two[0] as HeroData).has_trait(p[0]) and (two[1] as HeroData).has_trait(p[1]):
					var line: String = str(p[2]) if a.trait_known and b.trait_known else str(table()["unknown"][kind])
					return {"kind": kind, "line": line.format({"a": two[0].given_name(), "b": two[1].given_name()})}
	return {}


static func friend_hours(a: HeroData, b: HeroData) -> float:
	var p: Dictionary = pair(a, b)
	return times(a, "friend_hours") * times(b, "friend_hours") * (float(table()[p["kind"]]["hours"]) if not p.is_empty() else 1.0)


## Two of these people who do not get on, in words, or "". Those whose reason is known come first. An old war between two is said elsewhere.
static func quarrel(s: GameSession, people: Array) -> String:
	var vague: String = ""
	for i: int in people.size():
		for j: int in range(i + 1, people.size()):
			var with: Dictionary = pair(s.hero(people[i]), s.hero(people[j]))
			if with.get("kind", "") == "clash" and not s.bonds.feuding(people[i], people[j]):
				if s.hero(people[i]).trait_known and s.hero(people[j]).trait_known:
					return with["line"]
				vague = with["line"] if vague == "" else vague
	return vague


## Who became somebody a little different this morning, or "".
static func this_morning(s: GameSession) -> String:
	for h: HeroData in s.heroes:
		if not h.changes.is_empty() and int(h.changes[-1]["day"]) == s.clock.day():
			return h.changes[-1]["line"]
	return ""


# ------------------------------------------------------------------ going up

## What their character adds in the Tower, as parts for Bearing.
static func parts(s: GameSession, h: HeroData, squad: Array, floor_num: int, leader_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var plain: Dictionary = {}
	var cut: Dictionary = {}                      # what is cut into them is no secret and goes by its own name
	for k: String in ["fear", "obey"]:
		var by_cut: float = EngravingData.life_sum(h, k)
		if by_cut != 0.0:
			cut[k] = by_cut
		if sum(h, k) - by_cut != 0.0:
			plain[k] = sum(h, k) - by_cut
	if not cut.is_empty():
		out.append(cut.merged({"text": "%s: %s" % [EngravingData.find(h.dormant_engraving).display_name, Bearing.words(cut)]}))
	if not plain.is_empty():
		_add(out, h, _whose(h, ["fear", "obey"]), plain)
	if sum(h, "grief_power") != 0.0 and not Bearing.grief(s, h).is_empty():
		_add(out, h, _whose(h, ["grief_power"]), {"power": sum(h, "grief_power"), "hunt": sum(h, "grief_hunt")})
	if floor_num > 0 and sum(h, "lost_floor") != 0.0:
		var lost: bool = s.memorial.fallen.any(func(f: Dictionary) -> bool: return int(f.get("floor", 0)) == floor_num)
		_add(out, h, _whose(h, ["lost_floor"]), {"fear": sum(h, "lost_floor" if lost else "clean_floor")})
	if squad.size() < 2 or not squad.has(h.hero_id):
		return out
	var friend: bool = s.bonds.bonded_partners(h.hero_id).any(func(id: String) -> bool: return squad.has(id))
	if sum(h, "with_friend") != 0.0:
		_add(out, h, _whose(h, ["with_friend"]), {"fear": sum(h, "with_friend" if friend else "without_friend")})
	if sum(h, "alone_power") != 0.0 and not friend:
		_add(out, h, _whose(h, ["alone_power"]), {"power": sum(h, "alone_power")})
	if leader_id != "" and sum(h, "leading") != 0.0:
		_add(out, h, _whose(h, ["leading"]), {"obey": sum(h, "leading" if leader_id == h.hero_id else "following")})
	var sour: float = 0.0
	var sweet: float = 0.0
	for id: String in squad:
		var o: HeroData = s.hero(id)
		if o == null or o == h:
			continue
		if sum(o, "calms") != 0.0:
			out.append({"fear": sum(o, "calms"), "text": "%s makes them laugh: %s" % [o.given_name(), Bearing.words({"fear": sum(o, "calms")})]})
		if sum(h, "beside_stronger") != 0.0 and o.level > h.level and not out.any(func(p: Dictionary) -> bool: return p.has("rises")):
			out.append({"power": sum(h, "beside_stronger"), "rises": true, "text": "Will not be outdone by %s: hits harder" % o.given_name()})
		if sum(h, "beside_countryman") != 0.0 and o.home_dimension_id == h.home_dimension_id and not out.any(func(p: Dictionary) -> bool: return p.has("home")):
			out.append({"fear": sum(h, "beside_countryman"), "home": true, "text": "%s is from home: steadier" % o.given_name()})
		var p: Dictionary = pair(h, o)
		if p.is_empty() or s.bonds.feuding(h.hero_id, id):          # a feud says it louder
			continue
		var rule: Dictionary = table()[p["kind"]]
		var add: float = float(rule["fear"])
		if p["kind"] == "clash":
			add = minf(add, float(rule["most"]) - sour)
			sour += add
		else:
			add = maxf(add, float(rule["most"]) - sweet)
			sweet += add
		if not is_zero_approx(add):
			out.append({"fear": add, "pair": id, "text": "%s: %s" % [p["line"], Bearing.words({"fear": add})]})
	return out


static func _whose(h: HeroData, keys: Array) -> String:
	for t: String in h.personality_traits:
		for k: String in keys:
			if row(t).has(k):
				return t
	return ""


## Until they are known, only what it does is told.
static func _add(out: Array[Dictionary], h: HeroData, id: String, part: Dictionary) -> void:
	part["text"] = "%s: %s" % [id if h.trait_known else "Something about them", Bearing.words(part)]
	out.append(part)


# ------------------------------------------------------------------ a life

## What has happened to them so far, for one kind of change. {many, and words for the line}
static func _lived(s: GameSession, h: HeroData, when: String) -> Dictionary:
	match when:
		"held":
			return {"many": int(h.feats.get("edge_held", 0))}
		"wounds":
			var all: int = 0
			for id: String in h.wound_count:
				all += int(h.wound_count[id])
			return {"many": all}
		"kills":
			return {"many": h.kills}
		"friends":
			return {"many": s.bonds.bonded_partners(h.hero_id).size()}
		"friend_died":
			return {"many": int(h.feats.get("friends_lost", 0)), "dead": str(h.last_lost)}
		"saw_die":
			return {"many": h.memories.filter(func(m: Dictionary) -> bool: return m["kind"] == "saw_die").size()}
		"saved":
			for m: Dictionary in h.memories:
				if m["kind"] == "saved":
					return {"many": 1, "who": m["who"]}
		"faced":
			return {"many": h.memories.filter(func(m: Dictionary) -> bool: return m["kind"] == "saw_die" and bool(m.get("faced", false))).size()}
		"peace":
			for t: Dictionary in s.bonds.ties:
				if t["type"] == "sworn_enemies" and t["settled"] and (t["a"] == h.hero_id or t["b"] == h.hero_id):
					var o: HeroData = s.hero(t["b"] if t["a"] == h.hero_id else t["a"])
					if o != null:
						return {"many": 1, "who": o.given_name()}
	return {"many": 0}


static func _due(s: GameSession, h: HeroData, change: Dictionary) -> Dictionary:
	if not h.has_trait(change["from"]) or h.has_trait(change["to"]):
		return {}
	var against: Array = (row(change["to"]).get("against", []) as Array).filter(func(t: String) -> bool: return t != change["from"])
	if against.any(func(t: String) -> bool: return h.has_trait(t)):
		return {}
	match str(change["when"]):
		"loyalty_under":
			return {"many": 1} if h.loyalty < float(change["many"]) else {}
		"loyalty_over":
			return {"many": 1} if h.loyalty >= float(change["many"]) and s.clock.day() - h.arrived_day >= int(table()["rest_days"]) else {}
	var lived: Dictionary = _lived(s, h, change["when"])
	return lived if int(lived["many"]) >= int(change["many"]) else {}


## At dawn. At most one person a day turns into somebody a little different, and it is told. Returns {} or {id, from, to, line}.
static func dawn(s: GameSession) -> Dictionary:
	for h: HeroData in s.heroes:
		if s.raid != null and s.raid_squad.has(h.hero_id):
			continue
		if not h.changes.is_empty() and s.clock.day() - int(h.changes[-1]["day"]) < int(table()["rest_days"]):
			continue
		for change: Dictionary in table()["changes"]:
			var lived: Dictionary = _due(s, h, change)
			if lived.is_empty():
				continue
			h.personality_traits[h.personality_traits.find(change["from"])] = change["to"]
			h.trait_known = true
			var line: String = str(change["line"]).format(lived.merged({"name": h.given_name()}))
			h.changes.append({"day": s.clock.day(), "from": change["from"], "to": change["to"], "line": line})
			s.say(line, "plain")
			return {"id": h.hero_id, "from": change["from"], "to": change["to"], "line": line}
	return {}


## What the dossier says under a trait they did not arrive with.
static func history(h: HeroData, id: String) -> String:
	for c: Dictionary in h.changes:
		if c["to"] == id:
			return "Was %s until day %d." % [c["from"], int(c["day"])]
	return ""
