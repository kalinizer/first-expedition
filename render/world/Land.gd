class_name Land extends RefCounted
## What grows and lies on the ground of this home world, by the land it was given. Colours and plants are in data/land.json.


static func row() -> Dictionary:
	var all: Dictionary = Tables.table("land")
	var name: String = "First"
	if ThreeTerraceCitadel.dimension.begins_with(HomeDimension.OWN):
		name = str(HomeDimension.row(ThreeTerraceCitadel.dimension)["look"].get("land", "First"))
	return all["lands"].get(name, all["lands"]["First"])


## Whether it has a year at all: where palms, cactus and the big caps grow, one day is like the other.
static func turns() -> bool:
	return not HomeDimension.row(ThreeTerraceCitadel.dimension)["look"]["plant"][0] in ["palm", "cactus", "cap"]


static func green() -> String:
	return row()["green"]


static func earth() -> String:
	return row()["earth"]


static func below() -> Dictionary:
	var mode: int = int(HomeDimension.row(ThreeTerraceCitadel.dimension)["below"]["mode"])
	return Tables.table("land")["below"][str(mode)]
