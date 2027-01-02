extends "res://tests/cases/TestCase.gd"
## What people bring from home and what the others pick up from it. See Customs.


func title() -> String:
	return "Customs: greeting, mourning, a stance that was shown, a tree"


func run() -> void:
	for p: String in Peoples.table()["peoples"]:
		var w: Dictionary = Customs.ways(p)
		check(Stances.knows(w["greets"]) and Color.html_is_valid(w["mourns"]), "%s greet and mourn in some way" % p)
	var s: GameSession = account(9621, 8)
	var a: HeroData = s.heroes[0]
	var b: HeroData = null
	for h: HeroData in s.heroes:
		if Customs.home(s, h) != Customs.home(s, a):
			b = h
	if b == null:                            # all of one people: then one of them is made somebody else's
		b = s.heroes[1]
	s.hearth["greetings"] = []
	same(Customs.greets(s, b, a), Customs.ways(Customs.home(s, b))["greets"], "everybody greets as at home")
	Customs.after(s, "greet", [a.hero_id, b.hero_id], "")
	same(Customs.greets(s, b, a), Customs.ways(Customs.home(s, a))["greets"], "once it has been explained, they answer in the way of the other")
	Customs.after(s, "greet", [a.hero_id, b.hero_id], "")
	same((s.hearth["greetings"] as Array).size(), 1, "known is known")
	s.hearth["taught"] = {"gone": "gates", a.hero_id: "riders"}
	same(Customs.stands_like(s, b), Customs.home(s, b), "nobody showed them anything")
	Customs.after(s, "teach", [a.hero_id, b.hero_id], "")
	same(Customs.stands_like(s, b), "riders", "what was shown to the one goes on to the next")
	check(not (s.hearth["taught"] as Dictionary).has("gone"), "whoever is not here any more is forgotten")
	s.hearth["trees"] = []
	for i: int in 5:
		Customs.after(s, "plant", [a.hero_id, b.hero_id], "Somebody %d" % i)
	same(Customs.trees(s).size(), Customs.TREES, "there is room for three")
	var small: float = Customs.trees(s)[0]["tall"]
	s.clock.hours += 24 * 20
	var more: float = Customs.trees(s)[0]["tall"]
	s.clock.hours += 24 * 200
	check(small < 1.0 and more > small + 0.5 and is_equal_approx(Customs.trees(s)[0]["tall"], 4.2), "it grows, and stops (%.1f, %.1f, %.1f m)" % [small, more, Customs.trees(s)[0]["tall"]])
	var t: GameSession = GameSession.from_dict(s.to_dict())
	check(Customs.stands_like(t, t.hero(b.hero_id)) == "riders" and Customs.trees(t).size() == 3, "all of it is in the save")
	_leaves()
	_moves()
	finished = true


## A scene that is good for something is good for it, and no more than a little.
func _leaves() -> void:
	var s: GameSession = account(9622, 4)
	var ids: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	var all: Dictionary = Scenes.table()["scenes"]
	for k: String in all:
		if all[k].has("leaves"):
			var l: Dictionary = all[k]["leaves"]
			var far: float = absf(float(l.get("rations", 0.0))) + absf(float(l.get("scrap", 0.0)))
			for who: String in ["a", "b", "c", "d"]:
				check(not l.has(who) or "abcd".find(who) < (all[k]["who"] as Array).size(), "%s: %s is in it" % [k, who])
				for what: String in l.get(who, {}):
					check(what in ["stress", "fatigue", "loyalty"], "%s: %s" % [k, what])
			check(far <= 5.0, "%s is a small thing" % k)
	var had: float = s.citadel.rations
	Scenes._leaves(s, all["miller"]["leaves"], ids.slice(0, 2))
	same(s.citadel.rations, had + 4.0, "a sack of flour more is a sack of flour more")
	s.heroes[0].add_injury("deep_gash", Wounds.SERIOUS, "a test")
	check(not s.wounds_of(s.heroes[0])[0]["treated"], "nobody has looked at it")
	Scenes._leaves(s, all["limp"]["leaves"], ids.slice(0, 2))
	check(s.wounds_of(s.heroes[0])[0]["treated"], "the friend has told the healer")
	s.heroes[0].persistent_injuries.clear()
	Scenes._leaves(s, all["council"]["leaves"], ids.slice(0, 3))
	var f: int = s.floors_cleared + 1
	s._set_up_raid(f, s.heroes.slice(0, 3) as Array[HeroData], ids[0], "RAID", {}, "")
	check(s.raid.mind.get("council", false) and not s.hearth.has("council"), "what was said at the fire goes up with them, once")
	check(s.raid.tour.is_empty() or not s.raid.tour.has("council"), "and the floor is the same floor")


## Every greeting on both bodies: both feet stay, nothing goes through the floor, and it ends about where it began.
func _moves() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var people: LiveFigures = LiveFigures.new()
	tree.root.add_child(people)
	for kind: String in ["star", "star_her"]:
		var looks: PackedByteArray = StarLook.plain()
		StarLook.put(looks, "body", int(kind == "star_her"))
		for what: String in ["greet_bow", "greet_fist", "greet_heart", "greet_raise", "greet_brow"]:
			var moved: float = 0.0
			var was: Vector3 = Vector3.INF
			var far: float = 0.0
			var low: float = INF
			for i: int in 100:
				people.begin()
				people.add(kind + what, [kind, "body_coat"] as Array[String], 0, Vector3.ZERO, what, i / 60.0, Vector2(0, 1), 1.0 / 60.0, 0.0, 0.0, 0.0, 1.0, {"cut": ";;0!" + StarLook.text(looks)})
				people.finish(1.0 / 60.0)
				var hand: Vector3 = people.palm(kind + what, false)
				if i > 20:
					moved = maxf(moved, hand.distance_to(was))
				was = hand
				far = maxf(far, hand.y)
				low = minf(low, hand.y)
			check(moved < 0.12 and low > 0.4 and (far - low > 0.15 or what == "greet_bow"), "%s, %s: it is a movement and no jump (%.0f cm at once, from %.2f to %.2f m)" % [kind, what, moved * 100.0, low, far])
	check(people.sleeve_of("star_her" + "greet_brow") != null, "there is an arm to tie a band round")
	people.free()
