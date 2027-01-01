class_name Depths extends RefCounted
## What waits in the Promotion Chamber. The trial itself is worked out in PromotionEngine and nothing here touches it: these
## are the rooms it happens in, made of what this person has really been through. Where they come from, what broke them, whoever
## they watched die or left behind, and at the end themselves. No dice: the same life always finds the same dark.
## A room is {props, others, pose, text, well, badly, who: what somebody looks like, name}.


static func table() -> Dictionary:
	return Tables.table("depths")


static func rooms(s: GameSession, h: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var world: DimensionData = s.world_of(h)
	var words: Dictionary = {"name": h.given_name(), "town": world.world_name, "fall": world.catastrophe_type, "who": "", "floor": "", "foe": ""}
	out.append(_room(table()["home"], words, h))
	out.append(_room((table()["trauma"] as Dictionary).get(h.trauma, table()["trauma"][""]), words, h))
	# What the Tower has added since, the heaviest first
	var own: Array[Dictionary] = []
	for m: Dictionary in h.memories:
		if (table()["memory"] as Dictionary).has(m["kind"]):
			own.append(m)
	own.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var by: float = HeroData.memory_weight(a) - HeroData.memory_weight(b)
		return by > 0.0 if by != 0.0 else int(a["day"]) > int(b["day"]) if int(a["day"]) != int(b["day"]) else str(a["kind"]) + str(a.get("who_id", "")) < str(b["kind"]) + str(b.get("who_id", "")))
	for m: Dictionary in own.slice(0, int(table()["most"]) - 3):
		var with: Dictionary = words.duplicate()
		with.merge({"who": m.get("who", "somebody"), "floor": m.get("floor", ""), "foe": str(m.get("foe_name", "It")).left(1).to_upper() + str(m.get("foe_name", "It")).substr(1)}, true)
		var r: Dictionary = _room(table()["memory"][m["kind"]], with, h)
		r["who"] = _look_of(s, str(m.get("who_id", "")))
		r["name"] = str(m.get("who", ""))
		r["foe"] = str(m.get("foe", ""))
		r["others"] = 1
		r["pose"] = "facing"
		out.append(r)
	out.append(_room(table()["self"], words, h))
	return out


static func _room(row: Dictionary, words: Dictionary, h: HeroData) -> Dictionary:
	var lines: Array = row["lines"]
	return {"props": row["props"], "others": int(row.get("others", 1)), "pose": str(row.get("pose", "facing")), "text": str(lines[h.summon_index % lines.size()]).format(words),
		"well": str(row["well"]).format(words), "badly": str(row["badly"]).format(words), "who": {}, "name": "", "foe": ""}


## What somebody looks like, whether they are at home or in the Archive. {} when nobody kept it.
static func _look_of(s: GameSession, id: String) -> Dictionary:
	var h: HeroData = s.hero(id)
	if h != null:
		return h.visual.duplicate()
	for f: Dictionary in s.memorial.fallen:
		if f["id"] == id:
			return (f["visual"] as Dictionary).duplicate()
	return {}


## Which room a beat of the trial happens in. The last two beats are always in front of themselves.
static func room_at(trial: Dictionary, beat: int) -> int:
	var beats: int = (trial["beats"] as Array).size()
	var many: int = (trial["rooms"] as Array).size()
	if beat >= beats - 2 or many < 2:
		return many - 1
	return mini(many - 2, beat * (many - 1) / maxi(1, beats - 2))


## One thing said into the dark, once a trial. "" when it can be said.
static func problem(trial: Dictionary, word: String) -> String:
	if trial.is_empty():
		return "The chamber is empty"
	if not trial.has("rooms") or not (table()["words"] as Dictionary).has(word) or word.begins_with("_"):
		return "Nobody would understand that"
	return "They heard you the first time" if trial.has("word") else ""


## "" when this room can still be faced. The last one is theirs alone.
static func room_problem(trial: Dictionary, room: int) -> String:
	if trial.is_empty() or not trial.has("rooms"):
		return "The chamber is empty"
	if room < 0 or room >= (trial["rooms"] as Array).size() - 1:
		return "There is no such room"
	return "" if room == next_room(trial) else "They are not there"


## The room they are in. There is no way back to one that was missed, not even by closing the game.
static func next_room(trial: Dictionary) -> int:
	return int(trial.get("behind", 0))


static func face(trial: Dictionary, room: int, found: bool, h: HeroData) -> void:
	trial["behind"] = room + 1
	if not found:
		return
	var faced: Array = trial.get("faced", [])
	faced.append(room)
	trial["faced"] = faced
	if h != null and trial["success"]:
		_does(h, table()["faced"])
		if all_faced(trial):
			_does(h, table()["all"])


static func all_faced(trial: Dictionary) -> bool:
	return trial.has("rooms") and (trial.get("faced", []) as Array).size() >= (trial["rooms"] as Array).size() - 1


## Whether the light lasted to the door. With lamp oil along, one dark room is forgiven.
static func lit_out(trial: Dictionary) -> bool:
	return trial.has("rooms") and (trial.get("faced", []) as Array).size() + int(trial.get("oil", false)) >= (trial["rooms"] as Array).size() - 1


## What it leaves in whoever comes out with a star. The others only heard it.
static func say(trial: Dictionary, word: String, h: HeroData) -> void:
	trial["word"] = word
	if h != null and trial["success"]:
		_does(h, table()["words"][word]["does"])


static func _does(h: HeroData, does: Dictionary) -> void:
	h.add_composure(float(does.get("composure", 0.0)))
	h.add_stress(float(does.get("stress", 0.0)))
	h.origin_memory = clampf(h.origin_memory + float(does.get("origin_memory", 0.0)), 0.0, 1.0)
	h.loyalty = clampf(h.loyalty + float(does.get("loyalty", 0.0)), 0.0, 100.0)
