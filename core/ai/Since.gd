class_name Since extends RefCounted
## What is new about somebody since the Master last opened their page. It only looks: nothing in the game asks for it. How they were the last
## time is kept in GameSession.hearth["looked"] {hero id: {..}}, and whoever has gone is forgotten with the next look.

const FEELS: Dictionary = {"stress": [12.0, "More strained than last time", "Calmer than last time"], "loyalty": [8.0, "Trusts you more", "Trusts you less"]}


static func _how(s: GameSession, h: HeroData) -> Dictionary:
	var skills: Dictionary = {}
	for k: String in h.skill_proficiencies:
		skills[k] = h.skill_level(k)
	var close: Dictionary = {}
	for t: Dictionary in s.bonds.ties:
		if t["a"] == h.hero_id or t["b"] == h.hero_id:
			var other: String = t["b"] if t["a"] == h.hero_id else t["a"]
			if s.hero(other) != null:                 # a tie stays in the book when somebody is gone, and they are missed
				close[other] = t["type"]
	return {"day": s.clock.day(), "level": h.level, "star": h.star_rank, "skills": skills, "ties": close, "hurt": h.persistent_injuries.duplicate(), "marks": h.lasting_marks.duplicate(),
		"weapon": str(h.weapon.get("name", "")), "armour": str(h.armour.get("name", "")), "nick": h.nick, "stress": roundf(h.stress), "loyalty": roundf(h.loyalty),
		"climbs": h.expeditions, "kills": h.kills, "forms": h.fused_skills.duplicate()}


## The lines, the weightiest first, and from now on this is how they were. [] on the first look and when there is nothing.
static func look(s: GameSession, h: HeroData) -> Array[String]:
	var book: Dictionary = s.hearth.get_or_add("looked", {})
	for id: String in book.keys():
		if s.hero(id) == null:
			book.erase(id)
	var was: Dictionary = book.get(h.hero_id, {})
	var now: Dictionary = _how(s, h)
	book[h.hero_id] = now
	return [] as Array[String] if was.is_empty() else lines(s, was, now)


## The same without reading it: is there anything new about them?
static func waits(s: GameSession, h: HeroData) -> bool:
	var was: Dictionary = (s.hearth.get("looked", {}) as Dictionary).get(h.hero_id, {})
	return not was.is_empty() and not lines(s, was, _how(s, h)).is_empty()


static func lines(s: GameSession, was: Dictionary, now: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if int(now["star"]) > int(was["star"]):
		out.append("%d stars, and it was %d" % [now["star"], was["star"]])
	for i: String in now["marks"]:
		if not (was["marks"] as Array).has(i):
			out.append("Something has stayed behind that will not heal")
			break
	for i: String in now["hurt"]:
		if not (was["hurt"] as Array).has(i):
			out.append("New: %s" % str(Tables.table("injuries")[i]["name"]).to_lower())
	for i: String in was["hurt"]:
		if not (now["hurt"] as Array).has(i):
			out.append("Healed: %s" % str(Tables.table("injuries")[i]["name"]).to_lower())
	for id: String in now["ties"]:
		if (was["ties"] as Dictionary).get(id, "") != now["ties"][id] and s.hero(id) != null:
			out.append(("Close to %s now" if now["ties"][id] == "bonded" else "Something has happened with %s") % s.hero(id).given_name())
	for id: String in was["ties"]:
		if not (now["ties"] as Dictionary).has(id):
			var gone: HeroData = s.hero(id)
			out.append("No longer what they were to %s" % gone.given_name() if gone != null else "Somebody they were tied to is not here any more")
	if str(now["nick"]) != str(was["nick"]) and str(now["nick"]) != "":
		out.append("The others call them %s" % now["nick"])
	for i: String in now["forms"]:
		if not (was["forms"] as Array).has(i):
			out.append("Has learned %s" % (Forms.called(i) if Forms.is_one(i) else SkillFusionGraph.skill_name(i)))
	if int(now["level"]) > int(was["level"]):
		out.append("Level %d, and it was %d" % [now["level"], was["level"]])
	for k: String in now["skills"]:
		if int(now["skills"][k]) > int((was["skills"] as Dictionary).get(k, 0)) and int(now["skills"][k]) > 1:
			out.append("%s %d" % [SkillFusionGraph.skill_name(k), now["skills"][k]])
	for k: String in ["weapon", "armour"]:
		if str(now[k]) != str(was[k]) and str(now[k]) != "":
			out.append("Has %s now" % now[k])
	for k: String in FEELS:
		var by: float = float(now[k]) - float(was[k])
		if absf(by) >= float(FEELS[k][0]):
			out.append(FEELS[k][1 if by > 0.0 else 2])
	var climbs: int = int(now["climbs"]) - int(was["climbs"])
	if climbs > 0:
		out.append("%d more time%s in the Tower%s" % [climbs, "" if climbs == 1 else "s", ", and %d who did not get up again" % (int(now["kills"]) - int(was["kills"])) if int(now["kills"]) > int(was["kills"]) else ""])
	return out
