class_name Prize extends RefCounted
## What the first clear of a floor brings beside what the door already counts, all of it out of the same tables that
## hand it over afterwards. Nothing here is a roll and nothing is made up.


static func once(s: GameSession, floor_num: int) -> Array[String]:
	var out: Array[String] = []
	var t: Dictionary = Aftermath.rules()["prize"]
	if floor_num <= s.floors_cleared or SideDoors.is_door(floor_num):
		return out
	var road: Dictionary = StarRoad.table()
	var star: int = int((road["writs"] as Dictionary).get(str(floor_num), 0))
	if star > 0:
		out.append(str(t["writ"]).format({"star": star}))
	if (road["oil_floors"] as Array).has(float(floor_num)):
		out.append(str(t["oil"]))
	if floor_num == int(BaseLevel.rules()["after_floor"]):
		out.append(str(t["base"]))
	if floor_num == int(SideDoors.table()["after_floor"]):
		out.append(str(t["doors"]))
	return out
