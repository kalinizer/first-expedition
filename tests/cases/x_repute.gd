extends TestCase
## What newcomers have heard about the Master before they arrive.


func title() -> String:
	return "A reputation that newcomers have already heard of"


func run() -> void:
	var s: GameSession = account(31)
	calm(s)
	var plain: Dictionary = Repute.counts(s)
	check(Repute.said(s).is_empty() and plain.values().all(func(n: int) -> bool: return n == 0), "nobody has heard anything about somebody new")
	s.clock.hours = 24 * 20
	var today: int = s.clock.day()
	var h: HeroData = s.heroes[0]
	h.personality_traits.clear()
	_dead(s, h, 6, "Killed by a goblin", 3, today - 2)
	check(_kinds(s) == ["spends"], "six dead in the Tower: that is what is told", str(Repute.said(s)))
	check(float(Repute.heard(s, h)["loyalty"]) < 0.0 and float(Repute.heard(s, h)["stress"]) > 0.0, "and whoever arrives trusts less and worries more")
	var usual: float = Repute.heard(s, h)["stress"]
	h.personality_traits.assign(["Timid"])
	check(float(Repute.heard(s, h)["stress"]) > usual, "a timid one more")
	h.personality_traits.assign(["Reckless"])
	check(float(Repute.heard(s, h)["stress"]) < usual, "a reckless one hardly")
	h.personality_traits.clear()
	s.clock.hours += 24 * 15
	check(not _kinds(s).has("spends"), "two weeks later nobody tells it any more")
	s.floors_cleared = 4
	check(_kinds(s) == ["brings"] and float(Repute.heard(s, h)["loyalty"]) > 0.0, "a climb without dead is told as well")
	_dead(s, h, 1, Revolt.words("cause"), 0, s.clock.day())
	check(_kinds(s).has("hangs"), "somebody put to death")
	s.memorial.fallen.clear()
	_dead(s, h, 2, "Synthesised into somebody", 0, s.clock.day())
	check(_kinds(s).has("feeds"), "and those given to others")
	s.memorial.fallen.clear()
	s.spared = {3: 4}
	h.personality_traits.assign(["Vengeful"])
	var grim: float = Repute.heard(s, h)["loyalty"]
	h.personality_traits.assign(["Tender-Hearted"])
	check(_kinds(s).has("spares") and float(Repute.heard(s, h)["loyalty"]) > grim, "mercy means one thing to the gentle and another to the vengeful")
	_dead(s, h, 40, "Killed by a goblin", 3, s.clock.day())
	_dead(s, h, 40, "Synthesised into somebody", 0, s.clock.day())
	h.personality_traits.assign(["Timid"])
	var worst: Dictionary = Repute.heard(s, h)
	var most: Dictionary = Repute.rules()["most"]
	check(absf(worst["loyalty"]) <= float(most["loyalty"]) and absf(worst["stress"]) <= float(most["stress"]), "however bad, it only goes so far", str(worst))
	check(Repute.said(s).size() == 2, "nobody tells more than two things about a stranger")
	var before: float = h.stress
	Repute.arrive(s, h)
	check(h.stress > before and str(s.notes[-1]["text"]).begins_with(h.given_name()), "it is said aloud on the day they come", str(s.notes[-1]))
	var back: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
	same(Repute.said(back), Repute.said(s), "a save needs nothing for it")
	var fine: bool = true
	for r: Dictionary in Repute.said(s):
		fine = fine and not str(r["why"]).contains("%")
	check(fine, "and every reason is a whole sentence")
	finished = true


func _kinds(s: GameSession) -> Array:
	return Repute.said(s).map(func(r: Dictionary) -> String: return r["kind"])


func _dead(s: GameSession, h: HeroData, n: int, cause: String, floor_num: int, day: int) -> void:
	for i: int in n:
		s.memorial.record_death(h, "Ashfall", day, cause, floor_num)
