extends "res://tests/cases/TestCase.gd"
## What can be told with closed eyes, and what the cold and the dark show.


func title() -> String:
	return "Steps, doors, the gate, a lamp in the yard"


func run() -> void:
	_steps()
	_doors()
	_gate()
	_rooms()
	_tune()
	_lamp()
	finished = true


func _steps() -> void:
	var s: GameSession = account(9501, 10)
	var all: Dictionary = {}
	for h: HeroData in s.heroes:
		var g: Dictionary = Hearing.gait(h)
		same(g, Hearing.gait(h), "the same person always walks the same")
		check(g["pitch"] > 0.7 and g["pitch"] < 1.2 and g["every"] > 0.35, "and it is still a step")
		all["%.2f %.2f" % [g["pitch"], g["every"]]] = true
	check(all.size() >= s.heroes.size() - 1, "hardly two of them walk alike", str(all.size()))
	var h: HeroData = s.heroes[0]
	h.persistent_injuries.clear()
	var was: Dictionary = Hearing.gait(h)
	h.persistent_injuries.append("torn_leg")
	check(Hearing.gait(h)["lame"] > 0.0 and Hearing.gait(h)["every"] > was["every"], "a hurt leg is heard")
	for i: String in Hearing.LEGS:
		check((Tables.table("injuries") as Dictionary).has(i), "and there is such a wound: " + i)


func _doors() -> void:
	var s: GameSession = account(9502, 4)
	var h: HeroData = s.heroes[0]
	h.stress = 10.0
	check(Hearing.door(h, true)["db"] < Hearing.door(h, false)["db"], "a door is shut more gently while others sleep")
	h.stress = 80.0
	check(Hearing.door(h, true)["db"] > -8.0, "and not at all gently by somebody who has had enough")
	h.artisan_aptitudes["blacksmithing"] = 0
	var slow: float = Hearing.beat(h)
	h.artisan_aptitudes["blacksmithing"] = 100
	check(Hearing.beat(h) > slow + 0.1, "a good smith has a quicker hammer")


func _gate() -> void:
	var s: GameSession = account(9503, 5)
	var five: Array[HeroData] = s.heroes.slice(0, 5)
	five[0].visual["body"] = "body_mail"
	var full: Array[Dictionary] = Hearing.homecoming(five, 0)
	var less: Array[Dictionary] = Hearing.homecoming(five.slice(0, 3), 2)
	var steps: Callable = func(l: Array[Dictionary]) -> int: return l.filter(func(n: Dictionary) -> bool: return n["name"] == "step_stone").size()
	same([steps.call(full), steps.call(less)], [15, 9], "one can count who came home")
	check(full.any(func(n: Dictionary) -> bool: return n["name"] == "laugh") and not less.any(func(n: Dictionary) -> bool: return n["name"] == "laugh"), "nobody laughs when somebody is missing")
	check(less[0]["pitch"] < full[0]["pitch"], "and the gate is slower")
	var sorted: bool = true
	for i: int in range(1, full.size()):
		sorted = sorted and full[i]["at"] >= full[i - 1]["at"]
	check(sorted, "one after the other")
	for n: Dictionary in full + less:
		check(not Sound.versions(n["name"]).is_empty(), "it is recorded: " + str(n["name"]))
	same(Hearing.homecoming([] as Array[HeroData], 5).filter(func(n: Dictionary) -> bool: return n["name"] != "doors").size(), 0, "when nobody comes the gate is all there is")


func _rooms() -> void:
	var s: GameSession = raid(9504, 1)
	same(Hearing.echo(s.raid.bp), 0.0, "nothing answers under the open sky")
	check(Hearing.under_snow(1.0, 1.0) < -10.0 and Hearing.under_snow(1.0, 0.0) == 0.0, "snow takes what is far and leaves what is near")
	Sound._buses()
	Sound.room(0.8)
	var near: int = AudioServer.get_bus_index("Effects")
	check(AudioServer.is_bus_effect_enabled(near, 0), "a hall answers")
	Sound.room(0.0)
	check(not AudioServer.is_bus_effect_enabled(near, 0), "and outside it is over")


func _tune() -> void:
	var s: GameSession = account(9505, 3)
	var t: Array[Dictionary] = Hearing.taken_up(s.heroes[0])
	same(t.size(), 10, "six notes, and four of them again from somebody else")
	same([t[6]["n"], t[9]["n"]], [t[0]["n"], t[3]["n"]], "it is the same tune")
	check(t[6]["at"] > t[5]["at"] + 1.0, "after a while")


func _lamp() -> void:
	var c: ThreeTerraceCitadel = ThreeTerraceCitadel.new()
	c._standing_lamps = {"lamp_at": [], "lamp_color": [], "lamp_count": 2}
	for i: int in 28:
		c._standing_lamps["lamp_at"].append(Vector4.ZERO)
		c._standing_lamps["lamp_color"].append(Vector4.ZERO)
	c.burning_lamps = c._standing_lamps
	c.carry_lamp(Vector3(3, 1, 4))
	same([c.burning_lamps["lamp_count"], c.burning_lamps["lamp_at"][2].x, c._standing_lamps["lamp_at"][2].x], [3, 3.0, 0.0], "a lamp in a hand is one more, and the others stay as they are")
	c.carry_lamp(Vector3.INF)
	same(c.burning_lamps["lamp_count"], 2, "and it is gone with them")
	c.free()
