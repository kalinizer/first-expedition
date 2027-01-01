class_name Mannerisms extends RefCounted
## Two habits for each person that one can see or hear at home. They follow from the seed, the person and their past, so nothing
## about them is saved and people in old accounts have them too. Only one taken up from a friend who died is kept, in HeroData.
## taken_up. (Habits is something else: how a life changes the way somebody fights.) Rows in data/mannerisms.json.

## The bonds that count as close: who takes up a habit, and (Visits) who comes to stand by a bed.
const CLOSE: Array[String] = ["kin", "friend", "teacher", "pupil"]


static func table() -> Dictionary:
	return Tables.table("mannerisms")


static func row(id: String) -> Dictionary:
	for r: Dictionary in table()["rows"]:
		if r["id"] == id:
			return r
	return {}


## The two somebody came with. The second is never of the same kind as the first, so that one of them shows more often.
static func born(root: int, id: String, job: String, past: String) -> Array[String]:
	var rng: DeterministicStream = DeterministicStream.derive(root, "TIC", DeterministicStream.hash_text(id))
	var out: Array[String] = []
	var kind: String = ""
	for i: int in 2:
		var line: Array = []
		var all: int = 0
		for r: Dictionary in table()["rows"]:
			if out.has(r["id"]) or r["on"] == kind:
				continue
			var w: int = 1 + int(table()["pull"]) * (int((r["jobs"] as Array).has(job)) + int((r["pasts"] as Array).has(past)))
			line.append([r, w])
			all += w
		var at: int = rng.range_i(0, all - 1)
		for e: Array in line:
			at -= int(e[1])
			if at < 0:
				out.append(e[0]["id"])
				kind = e[0]["on"]
				break
	return out


static func of(s: GameSession, h: HeroData) -> Array[String]:
	var out: Array[String] = born(s.root, h.hero_id, h.profession, h.trauma)
	var taken: String = str(h.taken_up.get("id", ""))
	if taken != "" and not out.has(taken) and not row(taken).is_empty():
		out.append(taken)
	return out


## The lines of their page.
static func lines(s: GameSession, h: HeroData) -> Array[String]:
	var out: Array[String] = []
	for id: String in of(s, h):
		var line: String = str(row(id)["page"])
		out.append(str(table()["page"]).format({"dead": h.taken_up["from"], "line": line}) if id == h.taken_up.get("id", "") else line)
	return out


## Some days after a death, sometimes, a close friend takes one of the two up. Said once.
static func dawn(s: GameSession) -> void:
	for f: Dictionary in s.memorial.fallen:
		if s.clock.day() - int(f["day"]) != int(table()["after_days"]):
			continue
		var rng: DeterministicStream = DeterministicStream.derive(s.root, "TIC", DeterministicStream.hash_text("after " + str(f["id"])))
		if not rng.chance(float(table()["passed_on"])):
			continue
		for m: Dictionary in f.get("mourners", []):
			var o: HeroData = s.hero(str(m["id"]))
			if o == null or not CLOSE.has(str(m.get("kind", ""))):
				continue
			var theirs: Array = born(s.root, str(f["id"]), str(f.get("profession", "")), str(f.get("trauma", ""))).filter(
				func(id: String) -> bool: return not of(s, o).has(id))
			if theirs.is_empty():
				continue
			var id: String = rng.pick(theirs)
			var dead: String = str(f["name"]).get_slice(" ", 0)
			o.taken_up = {"id": id, "from": dead}
			s.say(str(table()["taken"]).format({"who": o.given_name(), "doing": row(id)["doing"], "dead": dead}), "plain", true)
			break
