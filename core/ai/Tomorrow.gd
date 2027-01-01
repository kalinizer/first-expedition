class_name Tomorrow extends RefCounted
## What somebody would have done the next day, for their last page. Only what was true of them when they left: the post they
## had, who they sat with, a habit, what they meant to do. Words: data/loss.json "tomorrow".

const MOST: int = 3


static func table() -> Dictionary:
	return Tables.table("loss")["tomorrow"]


static func of(s: GameSession, h: HeroData) -> Array[String]:
	var t: Dictionary = table()
	var out: Array[String] = []
	out.append(str(t["post"].get(h.station, t["post"]["barracks"])))
	var beside: String = ""
	var closest: float = 0.0
	for id: String in s.bonds.bonded_partners(h.hero_id):
		var near: float = float(s.bonds.closeness.get(SocialBondManager._key(h.hero_id, id), 0.0))
		if s.hero(id) != null and near >= closest:
			closest = near
			beside = s.hero(id).given_name()
	if beside != "":
		out.append(str(t["supper"]).format({"who": beside}))
	if not Nature.goal_done(h):
		out.append(str(Nature.goal(h)["left"]))
	var ways: Array[String] = Mannerisms.of(s, h)
	if out.size() < MOST and not ways.is_empty():
		var page: String = str(Mannerisms.row(ways[0]).get("page", ""))
		out.append(str(t["habit"]).format({"habit": page.left(1).to_lower() + page.substr(1)}))
	return out.slice(0, MOST)


static func page(f: Dictionary) -> String:
	var lines: Array = f.get("tomorrow", [])
	return "" if lines.is_empty() else "%s %s" % [table()["head"], " ".join(lines)]
