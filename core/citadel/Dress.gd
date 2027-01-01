class_name Dress extends RefCounted
## What the Master chose a building to be made of: walls, roof, door, and the colour of its cloth and paint. Only looks: no rule
## reads any of it. What can be chosen is what the settlement's own ground has, and a few things its seed found elsewhere.
## CitadelState.dress is {building: {part: choice}}; a part nobody chose is as it always was.

const ALL: String = "all"                  # instead of a building: every one that has the part
const WORDS: Dictionary = {"walls": "Walls", "stone": "Stone", "roof": "Roof", "door": "Door", "colour": "Colour"}


static func table() -> Dictionary:
	return Tables.table("dress")


static func parts(id: String) -> Array:
	return table()["parts"].get(id, [])


## "stone" is the walls that can be paving as well.
static func rows(part: String) -> Dictionary:
	return table()["walls" if part == "stone" else part]


## What can be had here, in the order of the table.
static func offers(dimension: String, part: String) -> Array[String]:
	var out: Array[String] = []
	var rows_of: Dictionary = rows(part)
	var open: Array = rows_of.keys().filter(func(id: String) -> bool: return part != "stone" or bool(rows_of[id].get("stone", false)))
	var has: Array = _ground(dimension)
	var rest: Array = []
	for id: String in open:
		if (rows_of[id].get("needs", []) as Array).any(func(n: String) -> bool: return has.has(n)):
			out.append(id)
		else:
			rest.append(id)
	var table_of: String = "walls" if part == "stone" else part
	var rng: DeterministicStream = DeterministicStream.new(DeterministicStream.hash_text("dress %s %s" % [dimension, table_of]))
	out.append_array(rng.shuffled(rest).slice(0, int(table()["extra"][table_of])))
	out.sort_custom(func(a: String, b: String) -> bool: return open.find(a) < open.find(b))
	return out


## The surfaces the ground, the walls and the houses of the place are made of.
static func _ground(dimension: String) -> Array:
	if not dimension.begins_with(HomeDimension.OWN):
		return ["ashlar", "planks", "slate", "flag"]
	var look: Dictionary = HomeDimension.row(dimension)["look"]
	return (look["floor"] as Array) + [look["path"], look["wall"], look["lip"], look["house"][0], look["house"][1]]


## choice "": as it was. Says why not, or "".
static func choose(c: CitadelState, id: String, part: String, choice: String) -> String:
	if not WORDS.has(part) or id != ALL and not parts(id).has(part):
		return "That building has nothing of the kind"
	if choice != "" and not offers(c.dimension, part).has(choice):
		return "Nobody here has any of that"
	if id != ALL and not c.built(id):
		return "It is not built yet"
	var now: Dictionary = c.dress.duplicate(true)
	for each: String in (CitadelState.rows().keys() if id == ALL else [id]):
		if not parts(each).has(part):
			continue
		var mine: Dictionary = now.get(each, {})
		if choice == "":
			mine.erase(part)
		else:
			mine[part] = choice
		now[each] = mine
		if mine.is_empty():
			now.erase(each)
	c.dress = now
	return ""


## The place of a colour in the row the shader has, from 1. 0 is none.
static func dye(colour: String) -> int:
	return (table()["colour"] as Dictionary).keys().find(colour) + 1
