class_name Supper extends RefCounted
## One supper a day. Who comes, who sits beside whom, whose seat stays empty and where a plate is set for the dead. It reads the
## session and changes nothing in it but one line in the log: who eats what, and what anybody learns, is decided where it always was.
## Words and numbers under "supper" in data/home_life.json.


static func rules() -> Dictionary:
	return Tables.table("home_life")["supper"]


## Whether the table is laid now.
static func on(s: GameSession) -> bool:
	var hour: int = s.clock.hour_of_day()
	return hour >= int(rules()["from"]) and hour <= int(rules()["to"]) and s.citadel.rations > float(rules()["least_rations"])


## Whether anything keeps this person from the table: the Tower, the chamber, a bad wound on a cot, a long shift, or no strength left.
static func comes(s: GameSession, h: HeroData) -> bool:
	return h.activity != "Tower" and not Masters.away(s, h) and not (s.trial.get("inside", false) and s.trial.get("hero_id", "") == h.hero_id) \
		and not (h.station == "infirmary" and h.worst_wound() >= Wounds.SERIOUS) and not h.overtime and h.fatigue < float(rules()["tired"])


static func at_table(s: GameSession, h: HeroData) -> bool:
	return on(s) and comes(s, h)


## The dead whose place is still laid, or rather left: rows of the memorial, oldest first.
static func empty_places(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f: Dictionary in s.memorial.fallen:
		if s.clock.day() - int(f["day"]) < int(rules()["empty_days"]) and s.hero(f["id"]) == null:
			out.append(f)
	return out


## Whom h keeps the seat beside them for, or "". Some people do, for the friend they have spent the most hours with.
static func keeps(s: GameSession, h: HeroData) -> String:
	var best: String = ""
	var most: float = -1.0
	for id: String in s.bonds.bonded_partners(h.hero_id):
		var hours: float = float(s.bonds.closeness.get(SocialBondManager._key(h.hero_id, id), 0.0))
		if s.hero(id) != null and (hours > most or hours == most and id < best):
			best = id
			most = hours
	if best == "" or not DeterministicStream.derive(s.root, "TIC", DeterministicStream.hash_text("seat " + h.hero_id)).chance(float(rules()["keeps"])):
		return ""
	return best


## Who puts the plate out: whoever took the death hardest and is still here. "" when nobody is left.
static func plate_by(s: GameSession, row: Dictionary) -> String:
	for m: Dictionary in row.get("mourners", []):
		if s.hero(str(m["id"])) != null:
			return str(m["id"])
	var first: String = ""
	for h: HeroData in s.heroes:
		if first == "" or h.hero_id < first:
			first = h.hero_id
	return first


static func has_plate(s: GameSession, row: Dictionary) -> bool:
	return s.clock.day() - int(row["day"]) < int(rules()["plate_days"]) and plate_by(s, row) != ""


## The table from one end to the other, per_side to a bench. Each entry: {id, here, dead, plate, kept_by}. id "" is room left over, so
## that two who belong together are never parted by the end of a bench. here: false is a seat that stays empty.
## Seats go by the order people arrived in, so that everybody's stays where it was when somebody is gone.
static func seats(s: GameSession) -> Array[Dictionary]:
	var by_id: Dictionary = {}
	for h: HeroData in s.heroes:
		if comes(s, h):
			by_id[h.hero_id] = {"id": h.hero_id, "here": true, "dead": false, "plate": false, "kept_by": ""}
	var gone: Array[Dictionary] = empty_places(s)
	for f: Dictionary in gone:
		by_id[f["id"]] = {"id": f["id"], "here": false, "dead": true, "plate": has_plate(s, f), "kept_by": ""}
	# Who goes next to whom: the kept seat first, then whoever sets a plate, then friends
	var beside: Dictionary = {}          # id -> the one placed right after them
	var placed: Dictionary = {}          # whoever is placed after somebody
	var link: Callable = func(a: String, b: String) -> bool:
		if a == b or beside.has(a) or placed.has(b) or placed.has(a) or beside.has(b) or not by_id.has(a) or not by_id.has(b):
			return false
		beside[a] = b
		placed[b] = true
		return true
	for h: HeroData in s.heroes:
		var friend: String = keeps(s, h) if by_id.has(h.hero_id) else ""
		if friend == "":
			continue
		if not by_id.has(friend):             # they are not coming, and the seat is kept all the same
			by_id[friend] = {"id": friend, "here": false, "dead": false, "plate": false, "kept_by": ""}
		if link.call(h.hero_id, friend):
			by_id[friend]["kept_by"] = h.hero_id
	for f: Dictionary in gone:
		if has_plate(s, f):
			link.call(plate_by(s, f), f["id"])
	for t: Dictionary in s.bonds.ties:
		if t["type"] == "bonded":
			link.call(t["a"], t["b"])
	var per: int = per_side(by_id.size())
	var ids: Array = by_id.keys()
	ids.sort()
	var out: Array[Dictionary] = []
	var free: Dictionary = {}          # places across from the dead, left so that their plate can be seen
	var nobody: Dictionary = {"id": "", "here": false, "dead": false, "plate": false, "kept_by": ""}
	var waiting: Array = ids.filter(func(id: String) -> bool: return not placed.has(id))
	while not waiting.is_empty():
		if free.has(out.size()):
			out.append(nobody)
			continue
		var at: int = 0
		var parted: Callable = func(id: String) -> bool: return beside.has(id) and (out.size() % per == per - 1 or free.has(out.size() + 1))
		if parted.call(waiting[0]):        # two would be parted: somebody alone goes first
			for i: int in waiting.size():
				if not beside.has(waiting[i]) and not by_id[waiting[i]]["dead"]:
					at = i
					break
			if at == 0:
				out.append(nobody)
				continue
		var id: String = waiting.pop_at(at)
		for one: String in [id, beside.get(id, "")]:
			if one == "":
				continue
			var n: int = out.size() % (per * 2)
			if by_id[one]["plate"] and n < per:
				free[out.size() - n + per * 2 - 1 - n] = true
			out.append(by_id[one])
	return out


## How long to make the tables for so many, so that they are filled about alike and nobody is left alone at one.
static func per_side(people: int) -> int:
	var most: int = int(rules()["per_side"])
	var with_room: int = people + 3
	return clampi(ceili(with_room / (2.0 * ceili(with_room / (most * 2.0)))), 4, most)


## At seven, when the table is full, the first evening after a death, one line about the plate.
static func hour(s: GameSession) -> void:
	if s.clock.hour_of_day() != int(rules()["to"]):
		return
	for f: Dictionary in s.memorial.fallen:
		if s.clock.day() - int(f["day"]) != 1 or not has_plate(s, f):
			continue
		var by: HeroData = s.hero(plate_by(s, f))
		s.say(str(rules()["plate"]).format({"who": by.given_name(), "dead": str(f["name"]).get_slice(" ", 0)}), "plain", true)
