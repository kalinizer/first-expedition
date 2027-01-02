class_name LifeStory extends RefCounted
## Somebody's whole life in the house as a few scenes in order, for the film that can be seen once they are dead. Kept with their
## place among the lost when they die: nobody remembers a dead one's own memories afterwards.
## [{day, where: a building or "plaza", "gate", "graves", line, face, toll: 0 to 1}], words under "film" in data/loss.json

const MOST: int = 7            # scenes between coming and going


static func words(key: String) -> String:
	return str(Tables.table("loss")["film"][key])


static func of(s: GameSession, h: HeroData) -> Array:
	var who: Dictionary = {"who": h.given_name(), "day": maxi(1, h.arrived_day)}
	var out: Array = [{"day": maxi(1, h.arrived_day), "where": "plaza", "line": words("came").format(who), "face": "neutral", "toll": 0.0}]
	if h.first_words != "":
		out.append({"day": maxi(1, h.arrived_day), "where": "plaza", "line": "\u201c%s\u201d" % h.first_words.trim_prefix("\"").trim_suffix("\""), "face": "afraid", "toll": 0.0})
	if str(h.first_order.get("text", "")) != "":
		out.append({"day": int(h.first_order.get("day", h.arrived_day)), "where": "plaza", "line": words("told").format({"what": h.first_order["text"]}), "face": "neutral", "toll": 0.0})
	var kinds: Dictionary = Tables.table("memories")["kinds"]
	var all: Array = h.memories.duplicate()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(kinds[a["kind"]]["weight"]) > int(kinds[b["kind"]]["weight"]))
	all = all.slice(0, MOST)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["day"]) < int(b["day"]))
	var toll: float = Toll.share(h)
	for i: int in all.size():
		var m: Dictionary = all[i]
		var line: String = SideDoors.words(str(kinds[m["kind"]]["line"]), int(m.get("floor", 0))).format(m)
		out.append({"day": int(m["day"]), "where": _where(str(m["kind"]), h), "line": line + ".", "face": _face(str(m["kind"])), "toll": toll * float(i + 1) / all.size()})
	return out


static func _where(kind: String, h: HeroData) -> String:
	if kind in ["funeral", "saw_die", "left", "taught_by", "lost_pupil", "wish_kept", "wish_broken", "kept_from"]:
		return "graves"
	if kind in ["wounded", "came_out"]:
		return "barracks"
	if kind in ["came_for", "waits_for", "too_late", "came_back", "taken"]:
		return "gate"
	return h.station if h.station != "" else "barracks"


static func _face(kind: String) -> String:
	if kind in ["saw_die", "left", "funeral", "too_late", "lied_about", "taught_by", "lost_pupil", "wish_broken"]:
		return "sad"
	if kind in ["wounded", "taken"]:
		return "hurt"
	if kind in ["unheard", "broke_word", "vow_broken"]:
		return "angry"
	return "determined" if kind in ["first_kill", "promoted", "settled", "vow_kept", "saga"] else "neutral"


## The scenes of somebody among the lost, with how it ended. Of those who died before this was kept there is only a beginning and an end.
static func film(f: Dictionary) -> Array:
	var who: String = str(f["name"]).get_slice(" ", 0)
	var out: Array = (f.get("life", []) as Array).duplicate(true)
	if out.is_empty():
		out.append({"day": maxi(1, int(f["day"]) - int(f.get("days", 1)) + 1), "where": "plaza", "line": words("came").format({"who": who}), "face": "neutral", "toll": 0.0})
	var toll: float = float(out[-1]["toll"])
	var how: String = str(f.get("how", ""))
	out.append({"day": int(f["day"]), "where": "", "line": how if how != "" else "%s." % f["cause"], "face": "hurt", "toll": toll})
	if str(f.get("last_words", "")) != "":
		out.append({"day": int(f["day"]), "where": "", "line": "\u201c%s\u201d" % str(f["last_words"]).trim_prefix("\"").trim_suffix("\""), "face": "sad", "toll": toll})
	var next: Array = f.get("tomorrow", [])
	out.append({"day": int(f["day"]) + 1, "where": "bed", "line": words("after").format({"who": who}) if next.is_empty() else "%s %s" % [words("meant").format({"who": who}), next[0]], "face": "", "toll": toll})
	return out
