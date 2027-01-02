extends "res://tests/cases/TestCase.gd"
## Somebody goes out for a year and comes back. See Wanderer.


func title() -> String:
	return "Wanderer: away for a year, and another one when they are back"


func run() -> void:
	var s: GameSession = account(9631, 8)
	calm(s)
	check(Wanderer.find(s, s.heroes).is_empty(), "nobody asks who has just come")
	s.clock.hours += 24 * 20
	for h: HeroData in s.heroes:
		h.stress = 5.0
		h.loyalty = 70.0
		h.persistent_injuries.clear()
	s.mourning.clear()
	var who: Dictionary = Wanderer.find(s, s.heroes)
	check(not who.is_empty(), "after some weeks somebody does")
	check(Wanderer.find(s, s.heroes.slice(0, 4)).is_empty(), "nobody can be spared from a small house")
	var h: HeroData = s.hero(who["subject"])
	var friend: HeroData = s.heroes[0] if s.heroes[0] != h else s.heroes[1]
	s.bonds.ties.clear()
	s.bonds.bind(h, friend, "bonded", "Close", "t")
	s.decision = {"id": "wander", "subject": h.hero_id, "friend": "", "values": {"subject": h.given_name()}, "title": "", "text": ""}
	var level: int = h.level
	var hair: String = Dna.pick(Dna.of(h.visual), "hair")
	check(s.resolve_decision("go")["ok"], "the gate is held open")
	check(s.hero(h.hero_id) == null and s.bonds.ties.is_empty(), "they are gone, and so is nobody's friend for now")
	check(s.memorial.of(h.hero_id).is_empty(), "that is not a death")
	check(Wanderer.find(s, s.heroes).is_empty(), "one at a time")
	var t: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.clock.hours += 24 * Wanderer.WROTE
	Wanderer.dawn(t)
	check(Wanderer.away(t)["wrote"] and t.hero(h.hero_id) == null, "a card comes, and nobody with it")
	t.clock.hours += 24 * Wanderer.year()
	Wanderer.dawn(t)
	var b: HeroData = t.hero(h.hero_id)
	check(b != null, "a year later they stand at the gate")
	if b != null:
		check(b.level > level and b.stress == 0.0 and Dna.pick(Dna.of(b.visual), "hair") != hair, "older, rested and with other hair (level %d, before %d)" % [b.level, level])
		check(t.bonds.bonded_partners(b.hero_id).has(friend.hero_id), "their friend is still their friend")
		check(b.given_name() == h.given_name() and b.hero_id == h.hero_id, "it is the same person")
	check(Wanderer.away(t).is_empty(), "and nobody is out any more")
	t.decision = {}
	t.wait_until_dawn()
	check(t.hero(h.hero_id) != null, "the house goes on with them")
	s = account(9632, 8)
	s.decision = {"id": "wander", "subject": s.heroes[0].hero_id, "friend": "", "values": {"subject": "x"}, "title": "", "text": ""}
	s.resolve_decision("stay")
	check(s.heroes.size() == 8 and Wanderer.away(s).is_empty() and (s.hearth["wandered"] as Array).has(s.heroes[0].hero_id), "or they stay, and do not ask again")
	finished = true
