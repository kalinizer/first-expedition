class_name Chains extends RefCounted
## What was decided on one morning and comes back on another. A choice in data/events.json can have a next: after so many days one of its
## ways comes true, the first that fits who is still here. The dead and those who left are looked for at every step: a way says so
## ("subject": "dead"), and when none does, nothing comes of it.
## GameSession.threads: {chain, event, choice, since, due, subject, friend, values}. values are the names and things of the first morning.

const MOST: int = 4                      # stories open at once


static func row(id: String) -> Dictionary:
	for e: Dictionary in Tables.table("events")["events"]:
		if e["id"] == id:
			return e
	return {}


## The next of a choice, {} when nothing comes of it.
static func _next(event: String, choice: String) -> Dictionary:
	for c: Dictionary in row(event).get("choices", []):
		if c["id"] == choice:
			return c.get("next", {})
	return {}


static func leads_on(e: Dictionary) -> bool:
	return (e["choices"] as Array).any(func(c: Dictionary) -> bool: return c.has("next"))


## Whether this one can begin now: not twice at once, and not too many.
static func can_begin(s: GameSession, e: Dictionary) -> bool:
	return not leads_on(e) or (s.threads.size() < MOST and not s.threads.any(func(t: Dictionary) -> bool: return t["chain"] == e["id"]))


## After an answer. d is the decision it answered.
static func begin(s: GameSession, d: Dictionary, choice: String) -> void:
	var next: Dictionary = _next(d["id"], choice)
	if next.is_empty():
		return
	var day: int = s.clock.day()
	s.threads.append({"chain": d.get("chain", d["id"]), "event": d["id"], "choice": choice, "since": day,
		"due": day + s._next_stream("EVENT_CHOICE").range_i(int(next["after"][0]), int(next["after"][1])),
		"subject": d["subject"], "friend": d["friend"], "values": (d["values"] as Dictionary).duplicate()})


## The first thread that comes back today, as an event for the Master, or {}. Changes nothing.
static func due(s: GameSession, day: int) -> Dictionary:
	for t: Dictionary in s.threads:
		if int(t["due"]) > day:
			continue
		var found: Dictionary = _way(s, t)
		if not found.is_empty() and not (bool(row(found["id"]).get("light", false)) and CourtyardEvents.fresh_loss(s)):
			return found
	return {}


static func _way(s: GameSession, t: Dictionary) -> Dictionary:
	# From the day it began, so that waiting for a better morning never changes what comes
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "EVENT", DeterministicStream.hash_text("%s %s %d" % [t["event"], t["choice"], int(t["since"])]))
	var people: Array = rng.shuffled(s.heroes)
	for w: Dictionary in _next(t["event"], t["choice"]).get("ways", []):
		var lucky: bool = rng.chance(float(w.get("odds", 1.0)))
		if not lucky or not _is(s, t["subject"], w.get("subject", "here")) or not _is(s, t["friend"], w.get("friend", "here")):
			continue
		if w.has("lost") and s.memorial.fallen.any(func(f: Dictionary) -> bool: return int(f["day"]) >= int(t["since"])) != bool(w["lost"]):
			continue
		var h: HeroData = s.hero(t["subject"])
		var o: HeroData = s.hero(t["friend"])
		if w.has("stand_in") and o == null:
			for x: HeroData in people:
				if o == null and x != h and Casting.fits(s, x, w["stand_in"], h):
					o = x
			if o == null:
				continue
		var out: Dictionary = CourtyardEvents._event(h, o)
		out["values"] = (t["values"] as Dictionary).merged(out["values"], true)
		out["id"] = w["id"]
		out["chain"] = t["chain"]
		return out
	return {}


## want is "here", "dead", "gone", or a condition on somebody who is here.
static func _is(s: GameSession, id: String, want: Variant) -> bool:
	if id == "":
		return not want is Dictionary and want == "here"      # nobody was cast for that place
	if want is Dictionary:
		return s.hero(id) != null and Casting.fits(s, s.hero(id), want)
	return Casting.whereabouts(s, id) == want


## At dawn: found has been put to the Master, and what can no longer come of anything is let go.
static func tidy(s: GameSession, found: Dictionary) -> void:
	s.threads.assign(s.threads.filter(func(t: Dictionary) -> bool:
		return t["chain"] != found.get("chain", "") and (int(t["due"]) > s.clock.day() or not _way(s, t).is_empty())))
