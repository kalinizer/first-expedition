class_name FirstDaysRun extends ClimbRun
## The body of tests/FirstDays.gd: the player of ClimbRun, stopped after so many days, with the mornings counted.

var _lines: Array[Dictionary] = []


func run(a: PackedStringArray) -> void:
	var n: int = int(a[0]) if a.size() > 0 else 5
	var days: int = int(a[1]) if a.size() > 1 else 40
	var from: int = int(a[2]) if a.size() > 2 else 1
	EventBus.lobby_note.connect(func(text: String, tone: String) -> void: _lines.append({"text": text, "tone": tone}))
	for i: int in n:
		_days(from + i, days, a.has("lines"))


func _days(seed_value: int, days: int, show: bool) -> void:
	var s: GameSession = GameSession.create(seed_value, "Standard")
	HomeDimension.begin(s)
	var bot: TestBot = TestBot.new(s)
	var out: Dictionary = {"trials": 0, "promoted": 0}
	var notes: Array[int] = []
	var cards: Array[int] = []
	var raised: Dictionary = {}
	while s.clock.day() <= days and s.floors_cleared < TowerGenerator.top_floor():
		var asked: int = 0
		_answer(s, raised)
		_morning(s, bot, out)
		var level: float = bot.average_level()
		var f: int = s.floors_cleared + 1
		var goal: int = _patrol(s, level) if f > 1 and (bot.squad().size() < 5 or level < _ready_for(s, f)) else f
		var hurt: int = s.heroes.filter(func(h: HeroData) -> bool: return not h.persistent_injuries.is_empty() or h.stress > 60.0).size()
		if hurt * 2 <= s.heroes.size():
			bot.go(goal)
		if not s.decision.is_empty():             # what coming home asks
			asked += 1
			raised[s.decision["id"]] = int(raised.get(s.decision["id"], 0)) + 1
		_answer(s, raised)
		_morning(s, bot, out)
		while s.clock.hour_of_day() != 5 and s.busy() == "":
			s.advance_hour()
		_lines.clear()
		if s.busy() == "":
			s.wait_until_dawn()
		else:
			bot.manage()
			s.wait_until_dawn()
		if not s.decision.is_empty():
			asked += 1
			raised[s.decision["id"]] = int(raised.get(s.decision["id"], 0)) + 1
		notes.append(_lines.size())
		cards.append(asked)
		if show:
			print("  DAY %d, floor %d" % [s.clock.day(), s.floors_cleared])
			for l: Dictionary in _lines:
				print("     [%s] %s" % [l["tone"], l["text"]])
			if not s.decision.is_empty():
				print("     CARD ", s.decision["id"])
	var arcs: Array = Arcs.done(s) + Arcs.open(s)
	var kinds: Dictionary = {}
	for x: Dictionary in arcs:
		kinds[x["id"]] = int(kinds.get(x["id"], 0)) + 1
	print("FIRST seed %d floor %d dead %d | arcs %d %s | cards a day, first ten %s | lines at dawn %s | most %d | cards %s" % [seed_value, s.floors_cleared, s.memorial.fallen.size(), arcs.size(), kinds,
		cards.slice(0, 10), notes.slice(0, 10), notes.max(), raised])


## Not always the first answer: every way of a card is taken in turn.
func _answer(s: GameSession, raised: Dictionary) -> void:
	if s.decision.is_empty():
		return
	var ways: Array = s.decision_choices().filter(func(c: Dictionary) -> bool: return s.choice_problem(c) == "")
	if not ways.is_empty():
		s.resolve_decision(ways[int(raised.get(s.decision["id"], 0)) % ways.size()]["id"])
