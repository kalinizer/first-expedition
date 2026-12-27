class_name SocialBondManager extends RefCounted
## Who matters to whom. A tie is {a, b, type, title, settled}; type is "bonded" or "sworn_enemies".

var ties: Array[Dictionary] = []
var announce: Callable = Callable()  # GameSession.say, so that ties reach the log
var closeness: Dictionary = {}      # "idA|idB" -> hours spent on the same thing


static func _key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


func between(a: String, b: String) -> Dictionary:
	for t: Dictionary in ties:
		if (t["a"] == a and t["b"] == b) or (t["a"] == b and t["b"] == a):
			return t
	return {}


func bonded_partners(id: String) -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in ties:
		if t["type"] == "bonded" and (t["a"] == id or t["b"] == id):
			out.append(t["b"] if t["a"] == id else t["a"])
	return out


func feuding(a: String, b: String) -> bool:
	var t: Dictionary = between(a, b)
	return not t.is_empty() and t["type"] == "sworn_enemies" and not t["settled"]


func feuds_of(id: String) -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in ties:
		if t["type"] == "sworn_enemies" and not t["settled"] and (t["a"] == id or t["b"] == id):
			out.append(t["b"] if t["a"] == id else t["a"])
	return out


func bind(a: HeroData, b: HeroData, type: String, title: String, text: String) -> void:
	if not between(a.hero_id, b.hero_id).is_empty():
		return
	ties.append({"a": a.hero_id, "b": b.hero_id, "type": type, "title": title, "text": text, "settled": false})
	if announce.is_valid():
		announce.call(text, "bond" if type == "bonded" else "feud")


## Called once for each arrival, after they are on the roster.
func on_arrival(h: HeroData, roster: Array[HeroData], worlds: Dictionary) -> void:
	for row: Dictionary in Tables.table("bonds")["authored"]:
		if h.summon_index != int(row["second"]):
			continue
		for other: HeroData in roster:
			if other.summon_index == int(row["first"]):
				var world: DimensionData = worlds[h.home_dimension_id]
				bind(other, h, row["type"], row["title"], (row["text"] as String).format(
					{"a": other.given_name(), "b": h.given_name(), "world": world.world_name}))
	for other: HeroData in roster:
		if other == h or other.home_dimension_id != h.home_dimension_id:
			continue
		var pair: Array = [other.faction_polarity, h.faction_polarity]
		var w: String = (worlds[h.home_dimension_id] as DimensionData).world_name
		if pair.has("Loyalist") and pair.has("Rebel"):
			bind(other, h, "sworn_enemies", "Old Colours",
				"%s and %s both come from %s, from opposite sides of it." % [other.given_name(), h.given_name(), w])
		else:
			bind(other, h, "bonded", "Compatriots",
				"%s heard %s's accent and went very quiet. Then they both talked until dark about %s." % [other.given_name(), h.given_name(), w])


func spend_time(a: HeroData, b: HeroData, hours: float) -> void:
	if feuding(a.hero_id, b.hero_id):
		return
	var k: String = _key(a.hero_id, b.hero_id)
	closeness[k] = float(closeness.get(k, 0.0)) + hours
	if float(closeness[k]) >= 40.0 and between(a.hero_id, b.hero_id).is_empty() and bonded_partners(a.hero_id).size() < 2 \
			and bonded_partners(b.hero_id).size() < 2:
		bind(a, b, "bonded", "Shared Work", "%s and %s have started finishing each other's work." % [a.given_name(), b.given_name()])


func settle(a: String, b: String) -> void:
	var t: Dictionary = between(a, b)
	if not t.is_empty():
		t["settled"] = true


func forget(id: String) -> void:
	ties.assign(ties.filter(func(t: Dictionary) -> bool: return t["a"] != id and t["b"] != id))


func to_dict() -> Dictionary:
	return {"ties": ties.duplicate(true), "closeness": closeness.duplicate()}


func from_dict(d: Dictionary) -> void:
	ties.assign((d["ties"] as Array).duplicate(true))
	closeness = (d["closeness"] as Dictionary).duplicate()
