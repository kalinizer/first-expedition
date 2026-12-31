class_name Bearing extends RefCounted
## What somebody carries into the Tower because of what has happened to them. parts() is the one list: the
## fight adds up its numbers and the screens print its words, so the two can never disagree. Nothing is rolled:
## it follows from who they are and what they have been through.
##
## A part is {text, and any of: fear, obey, power, hunt}.
##   fear  added to what the battlefield frightens them with
##   obey  added to how readily they take an order (see Psyche.obedience)
##   power share added to how hard they hit
##   hunt  0 to 1, how much they go for the most dangerous enemy instead of the nearest
##   near  {hero id: calm}: less afraid while that person fights beside them
##   guard hero id they step in for, or a list of them
##   dread {monster kind: fear}: more afraid while one of those is close
##   warm  share of the cold it keeps off (see Winter)
##   memory true when it comes from a memory, whose fear together has a ceiling
##   estranged hero id of an enemy in the same squad: they do not step in for each other

const NUMBERS: Array[String] = ["fear", "obey", "power", "hunt"]


static func rules() -> Dictionary:
	return Tables.table("farewell")["tower"]


## How this person takes a loss: "steady", "angry" or "shaken".
static func manner(h: HeroData) -> String:
	if h.has_trait("Stoic"):
		return "steady"
	if h.has_trait("Reckless") or h.has_trait("Proud"):
		return "angry"
	return "steady" if h.composure >= float(rules()["steady_composure"]) else "shaken"


## {} or {name, kind, manner, strength 0..1}. Strength is how close they were, fading as the mourning runs out.
static func grief(s: GameSession, h: HeroData) -> Dictionary:
	var hours: int = int(s.mourning.get(h.hero_id, 0))
	var g: Dictionary = s.grief_for.get(h.hero_id, {})
	if hours <= 0 or g.is_empty():
		return {}
	var strength: float = float(g["weight"]) * minf(1.0, hours / float(rules()["fade_hours"]))
	if strength < float(rules()["least"]):
		return {}
	for m: Dictionary in h.memories:
		if m["kind"] == "funeral" and m.get("who_id", "") == g["id"]:
			strength *= float(Tables.table("memories")["kinds"]["funeral"]["grief"])
	return {"name": g["name"], "id": g["id"], "kind": g["kind"], "manner": manner(h), "strength": strength}


## squad is who goes with them and floor where to; empty and 0 give everything they carry.
static func parts(s: GameSession, h: HeroData, squad: Array = [], floor_num: int = 0, leader_id: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = SideDoors.parts(h, floor_num)
	floor_num = SideDoors.place_of(floor_num)
	var g: Dictionary = grief(s, h)
	if not g.is_empty():
		var row: Dictionary = rules()["manners"][g["manner"]]
		var part: Dictionary = {}
		for k: String in NUMBERS:
			if row.has(k):
				part[k] = float(row[k]) * float(g["strength"])
		part["text"] = "%s %s: %s" % ["Missing" if g["kind"] == "gone" else "Grieving", g["name"], words(part)]
		out.append(part)
	for id: String in s.bonds.feuds_of(h.hero_id):
		var foe: HeroData = s.hero(id)
		if foe == null or (not squad.is_empty() and not squad.has(id)):
			continue
		var fear: float = float(SocialBondManager.rules()["fear"]) + s.bonds.grating(h.hero_id, id)
		out.append({"fear": fear, "estranged": id,
			"text": ("In one squad with %s: %s, and neither will step in for the other" if not squad.is_empty() else
				"Sworn enemy of %s: in one squad, %s, and neither will step in for the other") % [foe.given_name(), words({"fear": fear})]})
	out.append_array(_remembered(s, h, squad, floor_num))
	out.append_array(Enough.parts(s, h))
	out.append_array(Winter.parts(s, h, squad, floor_num))
	out.append_array(House.parts(s))
	out.append_array(Witness.parts(s, h, squad))
	out.append_array(Mornings.parts(s, h, squad))
	out.append_array(Nature.clashes(s, h, squad, leader_id))
	out.append_array(Traits.parts(s, h, squad, floor_num, leader_id))
	out.append_array(Habits.parts(h, floor_num))
	out.append_array(Reading.parts(s, h, squad))
	out.append_array(Mastery.parts(s, h, floor_num))
	out.append_array(Ambition.parts(s, h, squad, floor_num, leader_id))
	out.append_array(Watchers.parts(s, h))
	out.append_array(Vows.parts(s, h, squad))
	return out


static func _remembered(s: GameSession, h: HeroData, squad: Array, floor_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(h.memories.size() - 1, -1, -1):       # the latest first
		var m: Dictionary = h.memories[i]
		var row: Dictionary = Tables.table("memories")["kinds"][m["kind"]]
		if not row.has("why") or bool(m.get("faced", false)):
			continue
		var part: Dictionary = {"memory": true}
		match m["kind"]:
			"saved":
				if s.hero(m["who_id"]) == null or (not squad.is_empty() and not squad.has(m["who_id"])):
					continue
				part["near"] = {m["who_id"]: float(row["calm_beside"])}
				part["guard"] = m["who_id"]
			"saw_die":
				if floor_num > 0 and floor_num != int(m["floor"]):
					continue
				part["fear"] = float(row["fear"])
				part["haunt"] = {"name": m["who"], "id": m["who_id"]}       # in the fight they stop there, once
			"wounded":
				part["dread"] = {m["foe"]: float(row["boss_dread"] if bool(m.get("boss", false)) else row["dread"])}
			_:
				for k: String in NUMBERS:
					if row.has(k):
						part[k] = float(row[k])
		part["text"] = SideDoors.words(str(row["why"]), int(m.get("floor", 0))).format(m.merged({"effects": words(part)}))
		out.append(part)
	return out


## The effect of a part in plain words, read off its numbers.
static func words(part: Dictionary) -> String:
	var out: Array[String] = []
	var obey: float = float(part.get("obey", 0.0))
	var fear: float = float(part.get("fear", 0.0))
	if obey <= -0.5:
		out.append("slower to obey")
	elif obey >= 0.5:
		out.append("readier to obey")
	if fear >= 0.5:
		out.append("more afraid")
	elif fear <= -0.5:
		out.append("steadier")
	if float(part.get("power", 0.0)) >= 0.005:
		out.append("hits harder")
	elif float(part.get("power", 0.0)) <= -0.005:
		out.append("hits less hard")
	if float(part.get("hunt", 0.0)) >= 0.05:
		out.append("goes for the worst enemy")
	return ", ".join(out) if not out.is_empty() else "much as usual"


## What the fight needs, added up, with the words kept beside the numbers.
static func sway(s: GameSession, h: HeroData, squad: Array, floor_num: int, leader_id: String = "") -> Dictionary:
	var out: Dictionary = {"why": [], "near": {}, "guard": [], "dread": {}, "estranged": []}
	var remembered: float = 0.0
	for part: Dictionary in parts(s, h, squad, floor_num, leader_id):
		for k: String in NUMBERS:
			if k == "fear" and part.has("memory"):
				remembered += float(part.get(k, 0.0))
			else:
				out[k] = float(out.get(k, 0.0)) + float(part.get(k, 0.0))
		out["near"].merge(part.get("near", {}))
		out["dread"].merge(part.get("dread", {}))
		for k: String in ["guard", "estranged"]:
			if part.has(k) and part[k] is Array:
				out[k].append_array(part[k])
			elif part.has(k):
				out[k].append(part[k])
		if part.has("warm"):
			out["warm"] = float(out.get("warm", 0.0)) + float(part["warm"])
		if part.has("haunt") and not out.has("haunt"):
			out["haunt"] = part["haunt"]
		out["why"].append(part["text"])
	var most: float = float(Tables.table("memories")["fear_most"])
	out["fear"] = float(out.get("fear", 0.0)) + clampf(remembered, -most, most)
	return out


## The beds left empty on a terrace: rows of the dead who slept there, for a few days after. Rows from older
## builds do not say where anybody slept.
static func empty_beds(s: GameSession, terrace: int) -> Array[Dictionary]:
	var days: int = int(Tables.table("farewell")["empty_bed_days"])
	var out: Array[Dictionary] = []
	for f: Dictionary in s.memorial.fallen:
		if int(f.get("bed", 0)) == terrace and s.clock.day() - int(f["day"]) < days:
			out.append(f)
	return out
