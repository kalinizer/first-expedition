extends TestCase
## Who built a world and how they fight: core/world/Peoples.gd, data/peoples.json, data/fighting.json.


func run() -> void:
	_worlds()
	_pillars()
	_schools()
	_raised()
	_before()
	finished = true


func _worlds() -> void:
	var mains: Dictionary = {}
	var whole: Dictionary = {}
	for i: int in 200:
		var w: Dictionary = Peoples.of(7000 + i)
		mains[w["main"]] = int(mains.get(w["main"], 0)) + 1
		whole[str(w)] = true
		if w["main"] == w["near"]:
			check(false, "a neighbour is somebody else", str(i))
	same(mains.size(), (Peoples.table()["peoples"] as Dictionary).size(), "every people has worlds of its own")
	check(whole.size() > 195, "and no two worlds are made the same", str(whole.size()))
	same(str(Peoples.of(7003)), str(Peoples.of(7003)), "the same seed is the same people")


func _pillars() -> void:
	var t: Dictionary = Peoples.table()
	var wrong: Array = []
	for p: String in t["peoples"]:
		var r: Dictionary = t["peoples"][p]
		for part: String in ["foot", "shaft", "head"]:
			for n: String in r[part]:
				if Pieces.parts("pl_%s_%s" % [part, n]).is_empty():
					wrong.append([p, part, n])
				if part == "foot" and not t["high"].has(n) or part == "head" and not t["called"].has(n):
					wrong.append([p, n])
		for a: String in r["arms"]:
			if not Tables.table("heroes")["weapons"].has(a):
				wrong.append([p, a])
	var words: Array = []
	for p: String in t["peoples"]:
		words += (t["peoples"][p]["swap"] as Dictionary).values()
	for w: String in t["own"]:
		words += t["own"][w]
	for w: String in words:
		if not ResourceLoader.exists("res://assets/world/surfaces/%s.tres" % w):
			wrong.append(w)
	check(wrong.is_empty(), "every part of every pillar was carved and has a name", str(wrong))


## A school is for the eye: each blow becomes one that takes as long, is struck with the same thing and was written down.
func _schools() -> void:
	var t: Dictionary = Tables.table("fighting")["schools"]
	var moves: Dictionary = Stances.table()["moves"]
	var kinds: Dictionary = Strings.table()["kinds"]
	var wrong: Array = []
	for p: String in t:
		if not Peoples.table()["peoples"].has(p):
			wrong.append(p)
		for kind: String in t[p]:
			var can: Dictionary = {}
			var stands: Dictionary = {}
			for way: String in kinds[kind]:
				stands[kinds[kind][way]["stance"]] = true
				for s: Array in kinds[kind][way]["strings"]:
					for b: String in s:
						can[b] = true
			var row: Dictionary = t[p][kind]
			for b: String in row["blows"]:
				var to: String = row["blows"][b]
				if not can.has(b) or not moves.has(to) or str(moves[to].get("weight", "")) != _class(b):
					wrong.append([p, kind, b, to])
				if Stances.with([], "reaches").has(b) and not Stances.with([], "reaches").has(to):
					wrong.append([p, kind, to, "nobody knows how far it reaches"])
				if moves.has(to) and moves[to].get("two", false) and kind == "sword" and to != "over" and not row.get("free", false):
					wrong.append([p, kind, to, "both hands"])
			for s: String in row["stance"]:
				if not stands.has(s) or not moves.has(row["stance"][s]) or not moves[row["stance"][s]].has("stance"):
					wrong.append([p, kind, s])
	check(wrong.is_empty(), "a school changes how a blow looks and not what it is", str(wrong))
	check(Peoples.school("gates", "sword", {"main": "main_sword", "off": "off_round"}).is_empty(), "nobody takes both hands to a sword with a shield on one")
	check(not Peoples.school("gates", "sword", {"main": "main_sword", "off": ""}).is_empty(), "and does without one")
	check(Peoples.school("courts", "sword", {"main": "main_greatsword", "off": ""}).is_empty(), "a great sword is held as it must be")
	check(Peoples.school("nobody", "sword", {}).is_empty(), "who has no school fights like everybody")


func _class(blow: String) -> String:
	var w: float = Strings.weight(blow)
	return "quick" if w < 1.0 else "slow" if w > 1.0 else ""


func _raised() -> void:
	var w: Dictionary = Peoples.of(99)
	var near: int = 0
	var other: int = 0
	for i: int in 400:
		var h: HeroData = HeroData.new()
		h.hero_id = "h_%d" % i
		var p: String = Peoples.raised(99, true, h)
		same(Peoples.raised(99, true, h), p, "") if i < 1 else null
		near += int(p == w["near"])
		other += int(p != w["near"] and p != w["main"])
	same(other, 0, "nobody of this world learned to fight in another")
	check(near > 60 and near < 140, "a quarter learned it from the neighbours", str(near))


func _before() -> void:
	var old: GameSession = GameSession.create(77, "Standard")
	var new: GameSession = GameSession.begin(77, "Standard")
	check(not old.peopled and new.peopled, "only who begins now lives among a people")
	same(new.world["arms"], new.world["people"]["arms"], "whose weapons are the common ones")
	check(new.atlas.all(func(d: DimensionData) -> bool: return Array(d.arms) == Array(new.world["arms"])), "in every town")
	var back: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(new.to_dict())))
	same(str(back.world["arms"]), str(new.world["arms"]), "and after loading too")
	same(str(GameSession.from_dict(old.to_dict()).world["arms"]), str(old.world["arms"]), "a house from before keeps its own")
