class_name Wanderer extends RefCounted
## Somebody asks to go and see what is out there. They go with your word or stay with it, and nobody else ever leaves like this at the same
## time. A year of this world later they are back, and not quite the one who left: other hair, a few levels, and one thing they have
## become. What tied them to the others is kept for them.
##
## GameSession.hearth["wanderer"]  {hero: as in a save, name, left, back: day, ties, wrote: bool}. hearth["wandered"]: [ids] of those who have been.

const HERE: int = 14                     # days before anybody asks
const HOUSE: int = 6                     # with fewer than that nobody can be spared, and they know it
const WROTE: int = 11
const WORTH: int = 900
const WAYS: Array[String] = ["hard", "calm", "craft"]
const BACK: Dictionary = {
	"hard": "{a} is back. They have carried stones for a year, in a country where nobody asked their name.",
	"calm": "{a} is back. They sat by a river for most of it. They say that it was enough.",
	"craft": "{a} is back, with other hands. Somebody out there taught them, and wanted nothing for it."}


static func away(s: GameSession) -> Dictionary:
	return s.hearth.get("wanderer", {})


static func year() -> int:
	return int(Tables.table("year")["days"]) * 4


## Somebody who has been here for a while, is well, owes nobody anything and wants nothing. {} or what CourtyardEvents makes of it.
static func find(s: GameSession, people: Array) -> Dictionary:
	if not away(s).is_empty() or people.size() < HOUSE:
		return {}
	for h: HeroData in people:
		if s.clock.day() - h.arrived_day >= HERE and h.arrived_day > 0 and h.stress < 35.0 and h.loyalty >= 45.0 and h.persistent_injuries.is_empty() \
				and not (s.hearth.get("wandered", []) as Array).has(h.hero_id) and int(s.mourning.get(h.hero_id, 0)) <= 0 and h.activity != "Tower":
			return CourtyardEvents._event(h)
	return {}


static func answered(s: GameSession, e: Dictionary, h: HeroData) -> void:
	if not e.has("wander") or h == null:
		return
	(s.hearth.get_or_add("wandered", []) as Array).append(h.hero_id)
	if e["wander"] != "go":
		return
	var ties: Array = s.bonds.ties.filter(func(t: Dictionary) -> bool: return t["a"] == h.hero_id or t["b"] == h.hero_id).map(func(t: Dictionary) -> Dictionary: return t.duplicate(true))
	h.cot = -1
	h.station = "barracks"
	s.hearth["wanderer"] = {"hero": h.to_dict(), "name": h.given_name(), "left": s.clock.day(), "back": s.clock.day() + year(), "ties": ties, "wrote": false}
	s._remove(h, false)
	s.bonds.forget(h.hero_id)
	s.say("%s went out through the gate at first light, and looked back twice." % h.given_name(), "bond")


static func dawn(s: GameSession) -> void:
	var w: Dictionary = away(s)
	if w.is_empty():
		return
	if not w["wrote"] and s.clock.day() >= int(w["left"]) + WROTE:
		w["wrote"] = true
		s.say("A card from %s. There is a mountain on it, and the words: \"Do not wait with supper.\"" % w["name"], "bond")
	if s.clock.day() >= int(w["back"]) and s.raid == null:
		_comes_back(s, w)


static func _comes_back(s: GameSession, w: Dictionary) -> void:
	s.hearth.erase("wanderer")
	var h: HeroData = HeroData.from_dict(w["hero"])
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "GOING", DeterministicStream.hash_text("wander " + h.hero_id))
	h.stress = 0.0
	h.fatigue = 35.0
	h.activity = "Rest"
	h.gain_xp(WORTH)
	var d: PackedByteArray = Dna.of(h.visual)
	var old: String = Dna.pick(d, "hair")
	var others: Array = ["long", "half", "pony", "braid", "topknot", "crop", "shag", "waves"].filter(func(c: String) -> bool: return c != old)
	Dna.put_pick(d, "hair", rng.pick(others))
	Dna.give(h.visual, d)
	var way: String = rng.pick(WAYS)
	match way:
		"hard":
			h.strength += 2
		"calm":
			h.add_composure(12.0)
			h.add_sanity(20.0)
		"craft":
			var trade: String = rng.pick(h.artisan_aptitudes.keys()) if not h.artisan_aptitudes.is_empty() else "smithing"
			h.artisan_aptitudes[trade] = mini(100, int(h.artisan_aptitudes.get(trade, 0)) + 25)
	s.heroes.append(h)
	for t: Dictionary in w["ties"]:                 # whoever they were close to has not forgotten it
		if s.hero(t["b"] if t["a"] == h.hero_id else t["a"]) != null:
			s.bonds.ties.append(t)
	for o: HeroData in s.heroes:
		if s.bonds.bonded_partners(h.hero_id).has(o.hero_id):
			o.add_stress(-10.0)
	s.say(str(BACK[way]).format({"a": h.given_name()}), "good")
