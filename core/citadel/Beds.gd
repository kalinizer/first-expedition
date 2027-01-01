class_name Beds extends RefCounted
## Who sleeps in which bed, so that "who had this bed" has one true answer. s.beds = {by: {bed: hero id}, left: {bed: dead id}}.
## A bed is a number: 100 for the barracks or 300 for the Quarters, and its place in the row.


static func rules() -> Dictionary:
	return Tables.table("home_life")["bed"]


static func _group(s: GameSession, h: HeroData) -> int:
	return 300 if h.terrace >= 3 and s.citadel.level("quarters") > 0 else 100


## Gives everybody without a bed the first free one. A bed carried out for its dead is nobody's until it is carried in again.
static func hour(s: GameSession) -> void:
	var by: Dictionary = s.beds.get_or_add("by", {})
	var left: Dictionary = s.beds.get_or_add("left", {})
	var out_days: int = int(Tables.table("farewell")["empty_bed_days"])
	var taken: Dictionary = {}
	for h: HeroData in s.heroes:
		if h.cot >= 0 and (h.cot / 100) * 100 == _group(s, h) and str(by.get(str(h.cot), "")) == h.hero_id:
			taken[str(h.cot)] = true
	for bed: String in by.keys():
		if not taken.has(bed):
			if not s.memorial.of(by[bed]).is_empty():
				left[bed] = by[bed]
			by.erase(bed)
	for h: HeroData in s.heroes:
		if h.cot >= 0 and str(by.get(str(h.cot), "")) == h.hero_id:
			continue
		var n: int = _group(s, h)
		while taken.has(str(n)) or (left.has(str(n)) and s.clock.day() - int(s.memorial.of(left[str(n)])["day"]) < out_days):
			n += 1
		h.cot = n
		by[str(n)] = h.hero_id
		taken[str(n)] = true
		# Only somebody who has just arrived does not know
		if left.has(str(n)) and h.arrived_day > 0 and s.clock.day() - h.arrived_day <= int(rules()["new_days"]):
			h.asks = {"dead": left[str(n)]}
		left.erase(str(n))
	if s.clock.hour_of_day() != int(rules()["ask_hour"]):
		return
	for h: HeroData in s.heroes:
		if h.asks.is_empty() or h.asks.has("hour"):
			continue
		var f: Dictionary = s.memorial.of(h.asks["dead"])
		if f.is_empty():
			h.asks = {}
			continue
		h.asks["hour"] = s.clock.hours
		s.say(str(rules()["line"]).format({"who": h.given_name(), "dead": str(f["name"]).get_slice(" ", 0)}), "plain", true)


## What they are asking this moment, or "".
static func asking(s: GameSession, h: HeroData) -> String:
	return str(rules()["says"]) if h.asks.has("hour") and s.clock.hours - int(h.asks["hour"]) < 2 else ""
