class_name Undo extends RefCounted
## What the Master arranged today can be taken back: posts, terraces, what somebody carries, buildings, their looks, paths, what was
## bought and sold. Never what was learned or rolled: a summons, a forging, a fight, an altar, the Chamber, the Pad, a gift, a gate.
## Taking those back would be a second roll of the same dice, and the dead stay dead.
##
## A command is not undone by a rule of its own. What it changed is kept, the value before and after, and put back only while the value
## after is still there. Stores and moods move by themselves, so of those only the difference is taken back.

const MOST: int = 20
const COUNTED: Array[String] = ["gold", "gems", "rations", "scrap", "stones", "renown", "fatigue", "loyalty", "stress"]
const OF_HERO: Array[String] = ["station", "terrace", "weapon", "equipped_weapon_durability", "armour", "visual", "fatigue", "loyalty", "stress"]
const OF_HOUSE: Array[String] = ["levels", "plots", "gold", "gems", "rations", "scrap", "stones", "armory", "armours", "dress", "inside", "garden", "laid"]
const OF_ALL: Array[String] = ["renown", "mastery", "market", "told", "everyone", "base_level"]
const FEATS: Array[String] = ["kept_back", "best_terrace", "armed"]


## Runs a command and keeps what it changed. A command inside another, as when every post is filled at once, is part of the outer one.
static func around(s: GameSession, what: String, call_it: Callable) -> Dictionary:
	if s.undoing > 0:
		return call_it.call()
	s.undoing += 1
	var before: Dictionary = _read(s)
	var r: Dictionary = call_it.call()
	s.undoing -= 1
	if not r["ok"]:
		return r
	var after: Dictionary = _read(s)
	var changed: Dictionary = {}
	for key: String in after:
		if after[key] != before.get(key):
			changed[key] = [before.get(key), after[key]]
	if not changed.is_empty():
		_today(s)
		s.undo_log.append({"what": what, "day": s.clock.day(), "changed": changed})
		while s.undo_log.size() > MOST:
			s.undo_log.pop_front()
	return r


## What the next press would take back, or "".
static func next(s: GameSession) -> String:
	_today(s)
	return "" if s.undo_log.is_empty() else str(s.undo_log[-1]["what"])


## What was arranged last today, the newest first.
static func last(s: GameSession, most: int) -> Array[String]:
	_today(s)
	var out: Array[String] = []
	for i: int in range(s.undo_log.size() - 1, maxi(-1, s.undo_log.size() - 1 - most), -1):
		out.append(str(s.undo_log[i]["what"]))
	return out


static func _today(s: GameSession) -> void:
	s.undo_log = s.undo_log.filter(func(e: Dictionary) -> bool: return int(e["day"]) == s.clock.day())


static func back(s: GameSession) -> Dictionary:
	if s.busy() != "":
		return s.no(s.busy())
	_today(s)
	if s.undo_log.is_empty():
		return s.no("Nothing to take back today")
	var e: Dictionary = s.undo_log.pop_back()
	var changed: Dictionary = e["changed"]
	var now: Dictionary = _read(s)
	for key: String in changed:
		if not COUNTED.has(key.get_slice("/", key.get_slice_count("/") - 1)) and now.get(key) != changed[key][1]:
			return s.no("Too late for that: something has happened since")
	# A store that has been spent meanwhile cannot be handed back what it no longer has
	for key: String in ["gold", "gems", "rations", "scrap", "stones"]:
		if changed.has(key) and float(now[key]) + float(changed[key][0]) - float(changed[key][1]) < 0.0:
			return s.no("Too late for that: it has been spent")
	var levels: Dictionary = changed.get("levels", [{}, {}])[1]
	for id: String in levels:
		if int(levels[id]) > 0 and int((changed["levels"][0] as Dictionary).get(id, 0)) == 0 and s.heroes.any(func(h: HeroData) -> bool: return h.station == id):
			return s.no("Somebody works there already")
	var moved: Array[HeroData] = []
	for key: String in changed:
		var was: Variant = changed[key][0]
		var gives: Variant = now.get(key)
		if COUNTED.has(key.get_slice("/", key.get_slice_count("/") - 1)):
			gives = float(gives) + float(was) - float(changed[key][1])
			gives = int(roundf(gives)) if typeof(was) == TYPE_INT else gives
		else:
			gives = (was as Dictionary).duplicate(true) if was is Dictionary else (was as Array).duplicate(true) if was is Array else was
		var h: HeroData = _write(s, key, gives)
		if h != null and (key.ends_with("/station") or key == "everyone") and not moved.has(h):
			moved.append(h)
	if changed.has("everyone"):
		moved = s.heroes.duplicate()
	for h: HeroData in moved:
		LobbyLife.begin(s, h, GameSession.POST_ACTIVITY[h.station], "nothing" if h.station == "barracks" else "post")
	s.note_level()
	return {"ok": true, "reason": "", "what": e["what"]}


static func _read(s: GameSession) -> Dictionary:
	var out: Dictionary = {}
	for f: String in OF_HOUSE:
		out[f] = _copy(s.citadel.get(f))
	for f: String in OF_ALL:
		out[f] = _copy(s.get(f))
	for h: HeroData in s.heroes:
		for f: String in OF_HERO:
			out["%s/%s" % [h.hero_id, f]] = _copy(h.get(f))
		for f: String in FEATS:
			out["%s/feats/%s" % [h.hero_id, f]] = h.feats.get(f)
	return out


static func _copy(v: Variant) -> Variant:
	return (v as Dictionary).duplicate(true) if v is Dictionary else (v as Array).duplicate(true) if v is Array else v


## Puts one value back, and says whose it was.
static func _write(s: GameSession, key: String, value: Variant) -> HeroData:
	var parts: PackedStringArray = key.split("/")
	if parts.size() == 1:
		var owner: Object = s.citadel if OF_HOUSE.has(key) else s
		if value is Array:
			(owner.get(key) as Array).assign(value)
		else:
			owner.set(key, value)
		return null
	var h: HeroData = s.hero(parts[0])
	if h == null:
		return null                          # gone. What was theirs stays gone
	if parts[1] == "feats":
		if value == null:
			h.feats.erase(parts[2])
		else:
			h.feats[parts[2]] = value
	else:
		h.set(parts[1], value)
	return h
