class_name Land extends RefCounted
## What grows and lies on the ground of this home world, by the land it was given. Colours and plants are in data/land.json.


static func row() -> Dictionary:
	var all: Dictionary = Tables.table("land")
	var name: String = "First"
	if ThreeTerraceCitadel.dimension.begins_with(HomeDimension.OWN):
		name = str(HomeDimension.row(ThreeTerraceCitadel.dimension)["look"].get("land", "First"))
	return all["lands"].get(name, all["lands"]["First"])


static func green() -> String:
	return row()["green"]


static func earth() -> String:
	return row()["earth"]
