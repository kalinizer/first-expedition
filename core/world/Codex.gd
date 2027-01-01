class_name Codex extends RefCounted
## The pages of the Moebius Archive you have earned. What is on them is fixed, which Architect an Engraving speaks of and the number
## the seven of them guard come from the seed (Stream 6). The session keeps only which pages it has and when.


static func table() -> Dictionary:
	return Tables.table("codex")


static func _stream(s: GameSession, index: int) -> DeterministicStream:
	return DeterministicStream.derive(s.root, "CODEX", index)


## Everything there is to find within three floors.
static func total() -> int:
	var t: Dictionary = table()
	return (t["tablets"] as Dictionary).size() + (t["ascents"] as Dictionary).size() + (t["architects"] as Array).size() + 1 + (Trace.table()["floors"] as Dictionary).size() + Trace.LASTS.size()


## Looks at what has happened and adds the pages it is worth. Reading state rather than listening for events means an older save
## catches up by itself. Returns the names of the new ones.
static func catch_up(s: GameSession) -> Array[String]:
	var t: Dictionary = table()
	var due: Array[String] = []
	for f: String in t["tablets"]:
		if s.floors_cleared >= int(f):
			due.append("tablet:" + f)
	for h: HeroData in s.heroes:
		if h.engraving_awake and not s.codex.any(func(p: Dictionary) -> bool: return p.get("from", "") == h.dormant_engraving):
			due.append("engraving:" + h.dormant_engraving)
		for m: Dictionary in h.memories:
			if m["kind"] == "promoted" and (t["ascents"] as Dictionary).has(str(int(m["star"]))):
				due.append("ascent:" + str(int(m["star"])))
	for f: String in s.traces:
		due.append("trace:" + f)
	for k: String in Trace.whole(s):
		due.append("trace:" + k)
	if not s.collapsed.is_empty() and (not s.one_world or OneWorld.standing(s) < (s.world["lands"] as Array).size()):
		due.append("ended")
	var fresh: Array[String] = []
	for id: String in due:
		var page: Dictionary = {"id": id, "day": s.clock.day()}
		if id.begins_with("engraving:"):
			var order: Array = _stream(s, 0).shuffled(range((t["architects"] as Array).size()))
			var have: int = s.codex.filter(func(p: Dictionary) -> bool: return p.has("from")).size()
			if have >= order.size() or s.codex.any(func(p: Dictionary) -> bool: return p.get("from", "") == id.trim_prefix("engraving:")):
				continue
			page["from"] = id.trim_prefix("engraving:")
			page["id"] = "architect:%d" % int(order[have])
		if s.codex.any(func(p: Dictionary) -> bool: return p["id"] == page["id"]):
			continue
		s.codex.append(page)
		fresh.append(str(entry(s, page["id"])["name"]))
	return fresh


## {name, text, see: another page's name, or "" while that one is missing}
static func entry(s: GameSession, id: String) -> Dictionary:
	var t: Dictionary = table()
	var key: String = id.get_slice(":", 1)
	var row: Dictionary = t["ended"] if id == "ended" else Trace.page(key) if id.begins_with("trace:") else t["tablets"][key] if id.begins_with("tablet:") else t["ascents"][key] if id.begins_with("ascent:") else t["architects"][int(key)]
	var text: String = WhyUs.text_of(s, key) if id.begins_with("trace:") else str(row["text"])
	if id.begins_with("architect:"):
		text += " In the margin: %d." % figure(s, int(key))
	var other: String = "architect:%d" % _stream(s, 100 + posmod(DeterministicStream.hash_text(id), 1000)).range_i(0, (t["architects"] as Array).size() - 1)
	if other == id:
		other = "tablet:%d" % (1 + int(key) % 3)
	return {"name": row["name"], "text": text, "see": str(entry_name(other)) if s.codex.any(func(p: Dictionary) -> bool: return p["id"] == other) else ""}


static func entry_name(id: String) -> String:
	var key: String = id.get_slice(":", 1)
	return table()["architects"][int(key)]["name"] if id.begins_with("architect:") else table()["tablets"][key]["name"]


static func figure(s: GameSession, architect: int) -> int:
	return _stream(s, 1 + architect).range_i(0, 9)


## The seven figures in order, -1 for each one still missing.
static func coordinates(s: GameSession) -> Array[int]:
	var out: Array[int] = []
	for i: int in (table()["architects"] as Array).size():
		out.append(figure(s, i) if s.codex.any(func(p: Dictionary) -> bool: return p["id"] == "architect:%d" % i) else -1)
	return out
