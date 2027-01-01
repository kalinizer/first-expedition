extends "res://tests/cases/x_home.gd"
## Small things that make somebody one person, and what follows between two of them (items 39 to 56, 73).


func title() -> String:
	return "Selves: haircuts, left hands, noises, diaries, questions, words, collections, patches"


func run() -> void:
	Sound.muted = true
	_left_hands()
	_haircuts()
	Sound.muted = false
	finished = true


## The day turns n times.
func _days(s: GameSession, n: int) -> void:
	for i: int in n:
		s.clock.hours += 24
		Selves.dawn(s)


func _left_hands() -> void:
	var s: GameSession = _home(4242, 40)
	var lefts: Array = s.heroes.filter(func(h: HeroData) -> bool: return Selves.left(s, h))
	check(lefts.size() >= 1 and lefts.size() <= 12, "a few are left-handed", str(lefts.size()))
	if lefts.is_empty():
		return
	var h: HeroData = lefts[0]
	check(h.visual.get("left", false) and Carriage.opts(h).get("left", false), "and the figure is told so")
	check(Selves.lines(s, h).has(Selves.table()["left_page"]), "their page says it")
	var old: Dictionary = h.to_dict()
	old.erase("selves")
	check(HeroData.from_dict(old).selves.is_empty(), "a save from before loads")


func _haircuts() -> void:
	var s: GameSession = _home(8123, 8)
	var who: HeroData = Selves.cutter(s)
	var before: Dictionary = {}
	for h: HeroData in s.heroes:
		before[h.hero_id] = LiveFigures.cut_of(h.visual, h.star_rank)
	_days(s, 40)
	var cut: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.selves.has("cut_by"))
	check(cut.size() >= 4 and not who.selves.has("cut_by"), "one of them cuts the others' hair, not their own", str(cut.size()))
	if cut.is_empty():
		return
	var h: HeroData = cut[0]
	check(LiveFigures.cut_of(h.visual, h.star_rank) != before[h.hero_id], "and it shows: the figure has another cut")
	check(" ".join(Selves.lines(s, h)).contains(who.given_name()), "their page says who did it", str(Selves.lines(s, h)))
	var again: GameSession = _home(8123, 8)
	_days(again, 40)
	check(bytes(again) == bytes(s), "the same seed gives the same haircuts")
