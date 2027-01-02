class_name Casting extends RefCounted
## Who an event or a conversation can be about. A condition is a row of plain words from data/events.json or data/talk.json,
## every one of which has to hold. Reads only.
##   on a person   trait, not_trait, trauma, polarity, catastrophe, voice, station, station_not, weapon (each a list, any of them),
##                 <number>_over and <number>_under for any number they have (loyalty, stress, level, kills, fed ...), days_over, days_under,
##                 hurt, theory (what they believe, see WhyUs), grieving, inherited, marked, teaches, learns, home_gone, mark "awake"|"asleep", apt {trade: least}, memory kind
##   beside another   tie "bonded"|"rivals"|"sworn_enemies"|"none", tie_not, pair "clash"|"suit", same_home, pupil, stronger, in_memory
##   and the dead     before_dead, after_dead: here before they died, or only after. saw_dead: was there. buried_somebody: anybody at all
##   on the base   see base()

const RECENT: int = 20                  # days a memory is talked about


## with is the other person, dead a row of the memorial, m what the first one remembers. All may be empty.
static func fits(s: GameSession, h: HeroData, c: Dictionary, with: HeroData = null, dead: Dictionary = {}, m: Dictionary = {}) -> bool:
	for k: String in c:
		if not _holds(s, h, k, c[k], with, dead, m):
			return false
	return true


static func _holds(s: GameSession, h: HeroData, k: String, v: Variant, with: HeroData, dead: Dictionary, m: Dictionary) -> bool:
	match k:
		"trait":
			return (v as Array).any(func(t: String) -> bool: return h.has_trait(t))
		"not_trait":
			return not (v as Array).any(func(t: String) -> bool: return h.has_trait(t))
		"theory":
			return (v as Array).has(WhyUs.theory(s, h)) and not WhyUs.informed(h)
		"trauma":
			return (v as Array).has(h.trauma)
		"polarity":
			return (v as Array).has(h.faction_polarity)
		"catastrophe":
			return h.home_dimension_id >= 0 and (v as Array).has(s.world_of(h).catastrophe_type)
		"voice":
			return (v as Array).has(Nature.voice(h))
		"station":
			return (v as Array).has(h.station)
		"station_not":
			return not (v as Array).has(h.station)
		"weapon":
			return (v as Array).has(h.weapon["kind"])
		"days_over":
			return h.arrived_day <= 0 or s.clock.day() - h.arrived_day >= int(v)
		"days_under":
			return h.arrived_day > 0 and s.clock.day() - h.arrived_day <= int(v)
		"arrived_counted":
			return h.arrived_day > 0
		"hurt":
			return h.persistent_injuries.is_empty() != bool(v)
		"grieving":
			return (int(s.mourning.get(h.hero_id, 0)) > 0 and (dead.is_empty() or (s.grief_for.get(h.hero_id, {}) as Dictionary).get("id", "") == dead["id"])) == bool(v)
		"inherited":
			return h.inherited() and h.weapon.has("owner") if bool(v) else not h.inherited()
		"finder":
			return Finds.open(s).get("id", "") == v and Finds.open(s)["who"] == h.hero_id
		"marked":
			return h.lasting_marks.is_empty() != bool(v)
		"teaches":
			return (Masters.pupil_of(s, h.hero_id) != null) == bool(v)
		"learns":
			return h.lessons.is_empty() != bool(v)
		"home_gone":
			return land_gone(s, h) == bool(v)
		"worn_out", "cannot_stop":
			return (Enough.due(h) and Enough.cannot_stop(h) == (k == "cannot_stop")) == bool(v)
		"mark":
			return h.dormant_engraving != "" and h.engraving_awake == (v == "awake")
		"apt":
			return (v as Dictionary).keys().all(func(t: String) -> bool: return int(h.artisan_aptitudes.get(t, 0)) >= int(v[t]))
		"memory", "fresh_wound":
			return not memory(s, h, {"memory": v} if k == "memory" else {"memory": "wounded", "fresh_wound": true}).is_empty()
		"tie", "tie_not":
			var t: Dictionary = s.bonds.between(h.hero_id, with.hero_id)
			var is_so: bool = t.is_empty() if v == "none" else t.get("type", "") == v and not (v == "sworn_enemies" and t["settled"])
			return is_so == (k == "tie")
		"pair":
			return Traits.pair(h, with).get("kind", "") == v
		"same_home":
			return (land(s, h) == land(s, with)) == bool(v)
		"pupil":
			return (str(h.lessons.get("id", "")) == with.hero_id) == bool(v)
		"stronger":
			return h.level >= with.level + int(v)
		"in_memory":
			return m.get("who_id", "") == h.hero_id
		"saw_dead":
			return h.memories.any(func(x: Dictionary) -> bool: return x["kind"] == "saw_die" and x["who_id"] == dead["id"]) == bool(v)
		"buried_somebody":
			return s.memorial.fallen.any(func(f: Dictionary) -> bool: return h.arrived_day <= int(f["day"])) == bool(v)
		"age_over":
			return h.age() >= int(v)
		"before_dead":
			return h.arrived_day <= int(dead["day"])
		"after_dead":
			return h.arrived_day > int(dead["day"])
	var number: String = k.trim_suffix("_over").trim_suffix("_under")
	if number == k or not number in h:
		push_error("Nobody can be asked about '%s'" % k)
		return false
	return float(h.get(number)) >= float(v) if k.ends_with("_over") else float(h.get(number)) <= float(v)


## Where they come from, by name.
static func land(s: GameSession, h: HeroData) -> String:
	return s.world_of(h).world_name if h.home_dimension_id >= 0 else "home"


static func land_gone(s: GameSession, h: HeroData) -> bool:
	return h.home_dimension_id >= 0 and s.collapsed.has(s.world_of(h).dimension_id)


## The latest thing of that kind they remember, {} for none.
static func memory(s: GameSession, h: HeroData, c: Dictionary) -> Dictionary:
	for i: int in range(h.memories.size() - 1, -1, -1):
		var m: Dictionary = h.memories[i]
		if m["kind"] == c.get("memory", "") and s.clock.day() - int(m["day"]) <= RECENT and not (c.has("fresh_wound") and bool(m.get("faced", false))):
			return m
	return {}


static func base(s: GameSession, c: Dictionary) -> bool:
	for k: String in c:
		var v: Variant = c[k]
		var ok: bool = true
		match k:
			"built":
				ok = (v as Array).all(func(b: String) -> bool: return s.citadel.built(b))
			"floors_over":
				ok = s.floors_cleared >= int(v)
			"people_over":
				ok = s.heroes.size() >= int(v)
			"day_over":
				ok = s.clock.day() >= int(v)
			"dead_over":
				ok = s.memorial.fallen.size() >= int(v)
			"gold_over":
				ok = s.citadel.gold >= int(v)
			"rations_over":
				ok = s.citadel.rations >= float(v)
			"rations_under":
				ok = s.citadel.rations <= float(v)
			"season":                        # only where a year turns at all
				ok = HomeDimension.planned(s.citadel.dimension) and Year.turns(s.citadel.dimension) and (v as Array).has(Year.name_at(s.root, s.clock.hours))
			"village_over":
				ok = Village.folk(s) >= int(v)
			"follower":                      # one that ran from a fight sits outside the gate, for two days
				ok = s.hearth.has("follower") and s.clock.day() - int(s.hearth["follower"]["day"]) <= 2
			"find":                          # something brought home that nobody has answered for
				ok = Finds.open(s).get("id", "") == v
			"rival":
				pass                         # not a condition: whose name the event uses
			_:
				push_error("The base cannot be asked about '%s'" % k)
				ok = false
		if not ok:
			return false
	return true


## {} or {subject, friend, values} for a cast: {base, dead, subject, friend}. people is already shuffled.
static func find(s: GameSession, c: Dictionary, people: Array) -> Dictionary:
	if not base(s, c.get("base", {})):
		return {}
	var graves: Array = [{}]
	if c.has("dead"):
		graves = s.memorial.fallen.filter(func(f: Dictionary) -> bool:
			var ago: int = s.clock.day() - int(f["day"])
			if (c["dead"].has("asked") and not bool(f.get("asked", false))) or (c["dead"].has("said") and str(f.get("last_words", "")) == ""):
				return false
			return ago >= int(c["dead"].get("since", 0)) and ago <= int(c["dead"].get("within", 9999)))
		graves.reverse()
	for dead: Dictionary in graves:
		for h: HeroData in people:
			if not fits(s, h, c["subject"], null, dead):
				continue
			var m: Dictionary = memory(s, h, c["subject"])
			if not c.has("friend"):
				return CourtyardEvents._event(h, null, words(s, h, null, dead, m, c))
			for o: HeroData in people:
				if o != h and str(o.hero_id) != str(dead.get("id", "")) and fits(s, o, c["friend"], h, dead, m):
					return CourtyardEvents._event(h, o, words(s, h, o, dead, m, c))
	return {}


## What a text can say about them. Names come from CourtyardEvents._event.
static func words(s: GameSession, h: HeroData, o: HeroData, dead: Dictionary = {}, m: Dictionary = {}, c: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	if h != null:
		out = {"world": land(s, h), "weapon": h.weapon["name"], "days": s.clock.day() - h.arrived_day + 1}
		if h.weapon.has("owner"):
			out["owner"] = str(h.weapon["owner"]).get_slice(" ", 0)
	if o != null:
		out["friend_weapon"] = o.weapon["name"]
	if not dead.is_empty():
		out["dead"] = str(dead["name"]).get_slice(" ", 0)
		if str(dead.get("last_words", "")) != "":
			out["said"] = str(dead["last_words"])
	for k: String in ["who", "floor", "what", "foe_name"]:
		if m.has(k):
			out[k] = str(int(m[k])) if k == "floor" else str(m[k])
	if (c.get("base", {}) as Dictionary).has("rival"):
		out["rival"] = RivalMasters.one_of(s.root, c["base"]["rival"], s.clock.day())["name"]
	return out


## "here", "dead" or "gone".
static func whereabouts(s: GameSession, id: String) -> String:
	return "here" if s.hero(id) != null else "gone" if s.memorial.of(id).is_empty() else "dead"
