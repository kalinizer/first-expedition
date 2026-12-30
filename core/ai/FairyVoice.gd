class_name FairyVoice extends RefCounted
## What the guide fairy says and when. Her quirk comes from Stream 0 and her words from home.json. She works
## for the client at first. After three floors, or three weeks, some of her lines stop sounding like it.

const FOND_FLOORS: int = 3
const FOND_DAYS: int = 21
const CHATTER_DAYS: int = 3             # days between two mornings on which she simply talks


static func fond(s: GameSession) -> bool:
	return s.floors_cleared >= FOND_FLOORS or s.clock.day() >= FOND_DAYS


## The next line for a moment. The same one never comes twice running while there is another.
static func line(s: GameSession, moment: String) -> String:
	var ways: Array = []
	var short: Dictionary = s.home["fairy_lines"]
	if short.has(moment):
		ways.append(short[moment])
	ways.append_array((Tables.table("home")["voices"][s.home["fairy_quirk"]] as Dictionary).get(moment, []))
	var told: int = int((s.told.get("fairy " + moment, {}) as Dictionary).get("times", 0))
	if moment == "dawn" and fond(s) and told % 2 == 1:
		ways = Tables.table("home")["warm"]
		told = told / 2
	if ways.is_empty():
		return ""
	return str(ways[told % ways.size()])


## Which moment a finished expedition was, the worst of it first.
static func moment_of(report: Dictionary) -> String:
	if report["outcome"] == "wipe":
		return "wipe"
	if not (report["dead"] as Array).is_empty():
		return "death"
	if (report["timeline"] as Array).any(func(e: Dictionary) -> bool: return e["kind"] == "refusal"):
		return "refusal"
	if not (report["injured"] as Dictionary).is_empty():
		return "hurt"
	return "win" if report["outcome"] == "clear" else ""


## What worries her about a squad before the door opens. On a Standard seed she says all of it, on a
## harder one only the first thing, and on an Unmeasurable seed she keeps it to herself.
static func advice(s: GameSession, floor_num: int, squad: Array[String]) -> Array[String]:
	var out: Array[String] = []
	if FairyWish.silence(s) != "" and s.difficulty != "Unmeasurable":
		return [FairyWish.silence(s)]
	var tired: int = 0
	var shooters: int = 0
	var people: Array[HeroData] = []
	for id: String in squad:
		var h: HeroData = s.hero(id)
		if h != null:
			people.append(h)
	for h: HeroData in people:
		tired += int(h.fatigue > 60.0)
		shooters += int(h.weapon_row()["style"] != "melee")
		if h.weapon_broken():
			out.append("%s has nothing in their hands but hands." % h.given_name())
		elif h.equipped_weapon_durability < 25.0:
			out.append("%s's %s will not last the floor." % [h.given_name(), str(h.weapon["name"]).to_lower()])
		if not h.persistent_injuries.is_empty():
			out.append("%s is still hurt." % h.given_name())
		if h.stress >= 70.0:
			out.append("%s is shaking. They will not hold still for you up there." % h.given_name())
	if people.size() < 5:
		out.append("Five go up together. We have %d." % people.size())
	if tired >= 2:
		out.append("%d of them are worn out. Tired arms hit softer." % tired)
	var bp: FloorBlueprint = s.floor_preview(floor_num)
	if bp != null and not people.is_empty():
		var bows: bool = false
		for w: Dictionary in bp.enemy_squad_definitions:
			bows = bows or (w["units"] as Array).any(func(u: Dictionary) -> bool: return MonsterFactory.row(u["kind"])["style"] != "melee")
		if bows and shooters == 0:
			out.append("They have archers and we do not. Somebody will have to walk through it.")
		if bp.mission_mode == "Boss" and people.all(func(h: HeroData) -> bool: return h.level < bp.level):
			out.append("That door has %s behind it. I would drill them first." % ("the Chieftain" if floor_num == 3 else bp.boss_title))
		elif bp.mission_mode != "Boss" and floor_num > 3 and people.all(func(h: HeroData) -> bool: return h.level < bp.level):
			out.append("Nobody going is level %d yet. The ones who come back from there usually are." % bp.level)
	return out.slice(0, {"Standard": 4, "Hardcore": 1}.get(s.difficulty, 0))
