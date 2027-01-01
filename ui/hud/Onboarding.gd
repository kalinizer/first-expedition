class_name Onboarding extends RefCounted
## What the fairy shows a new Master, and when. Everything here is worked out from the account itself,
## so nothing has to be saved and nothing can get stuck. It only decides what to point at: a building
## that has not been introduced still works if someone walks into it.

## In the order they are introduced: [id, what she says the first time].
const SYSTEMS: Array[Array] = [
	["yard", "That is the Training Yard. Hold someone, drop them on it, and they will practise until told otherwise."],
	["mess", "They eat, unfortunately. One pair of hands in the Mess Hall keeps everybody fed."],
	["memorial", "The shelf by the plaza is the Memorial Archive. I hope you will not need it. You will need it."],
	["smithy", "The Smithy is warm. Put someone in it and we can forge, and mend what broke up there."],
	["gift", "You may give people things now. Tap someone and choose Gift. They all like something."],
	["synthesis", "The violet circle on the Middle Terrace is the Synthesis Pad. One stays and the others go in. I am required to mention it."],
	["promotion", "The doors on the High Keep are the Promotion Chamber. One goes in, at the end of what they can be."],
	["dig", "There is something under the rubble. Press Ruins and give someone a shovel."],
	["workshop", "We could raise a workshop. Bows, shields, and potions that help people sleep."],
	["altar", "Those little coloured stones want a Composition Altar. Three of them make one worth having."],
	["ranking", "The other Masters have noticed you. There is a board in the Archive. Do not look at the top yet."],
	["arena", "There is room on the High Keep for a Sparring Arena. People show more when someone is watching."],
	["tactics", "A Tactical Post would let you draw the plan before the door opens. I would like that."],
	["gifts", "A Gifting Pavilion, perhaps. Good gifts do not come out of a drawer."],
	["quarters", "The Vanguard Quarters are for the five you cannot lose. The others will notice who sleeps there."],
]

const MASTERS_FROM: int = RivalMasters.BOARD_FROM      # until then there is enough to do at home. The board goes on moving, and pays, all the same

static var _told: Dictionary = {}        # account seed -> {id: true}; kept on the device, so a tip is said once for good
static var _looked: Dictionary = {}      # account seed -> true once a dossier has been read


static func been_up(s: GameSession) -> bool:
	if s.floors_cleared > 0 or s.renown > 0 or not s.memorial.fallen.is_empty():
		return true
	return s.heroes.any(func(h: HeroData) -> bool: return h.expeditions > 0)


const WORLD_FROM: int = 10                     # until then the world is only what somebody has asked for or told


static func revealed(s: GameSession, id: String) -> bool:
	if ["plaza", "barracks", "infirmary"].has(id):
		return true
	if CitadelState.rows().has(id) and int(CitadelState.rows()[id]["build_cost"]) > 0:
		return s.build_lock(id) == ""            # built, or open to build: data/facilities.json says when
	if id.begins_with("plot:"):
		return been_up(s)
	match id:
		"yard", "mess", "memorial":
			return been_up(s)
		"smithy", "gift":
			return s.floors_cleared >= 1
		"synthesis":
			return s.floors_cleared >= 1 and s.heroes.size() >= 4 or s.floors_cleared >= 2
		"promotion":
			return s.floors_cleared >= 2 or s.heroes.any(func(h: HeroData) -> bool: return h.at_level_cap())
		"dig":
			return s.floors_cleared >= 2 or Wards.site(s.citadel) > 0
		"ward2", "ward3":
			return revealed(s, "dig") if s.gentle_start else been_up(s)      # broken stairs mean nothing before there is digging
		"atlas":                                     # the Archive's pages on the world and its finds
			return not Errands.open(s).is_empty() or Saga.any_told(s) or (s.floors_cleared >= WORLD_FROM if s.gentle_start else s.shows_from(1))
		"codex":
			return s.shows_from(1) or not s.codex.is_empty()
		"market":
			return s.shows_from(Market.SHOWN_FROM) or not (s.market.get("shops", {}) as Dictionary).is_empty()
		"house":
			return s.shows_from(3) or not s.citadel.officers.is_empty() or not s.citadel.decrees.is_empty()
		"towers":
			return s.shows_from(3) or not Rumour.lines(s).is_empty()
		"ranking":
			return s.floors_cleared >= MASTERS_FROM
	return s.floors_cleared >= 3


## What has been said about this account already. One this device has never heard of starts with everything it has,
## so nobody gets the tour of a place they have lived in.
static func _said(s: GameSession) -> Dictionary:
	if s.heroes.is_empty() and not been_up(s) and _told.has(s.root) and not (_told[s.root] as Dictionary).is_empty():
		_told.erase(s.root)                   # the same seed begun again
		_keep(s.root, {})
	if not _told.has(s.root):
		var c: ConfigFile = ConfigFile.new()
		c.load(Sound.settings_path)
		_told[s.root] = {}
		if c.has_section_key("tips", str(s.root)) and not (s.heroes.is_empty() and not been_up(s)):
			for id: String in c.get_value("tips", str(s.root)):
				_told[s.root][id] = true
		else:
			if been_up(s):
				for row: Array in SYSTEMS:
					if revealed(s, row[0]):
						_told[s.root][row[0]] = true
			_keep(s.root, _told[s.root])
	return _told[s.root]


static func _keep(root: int, said: Dictionary) -> void:
	var c: ConfigFile = ConfigFile.new()
	c.load(Sound.settings_path)
	c.set_value("tips", str(root), said.keys())
	c.save(Sound.settings_path)


## The next thing worth introducing, or "". Marks it as told.
static func next_news(s: GameSession) -> String:
	var said: Dictionary = _said(s)
	for row: Array in SYSTEMS:
		if CitadelState.rows().has(row[0]) and int(CitadelState.rows()[row[0]]["build_cost"]) > 0 and not been_up(s):
			continue                             # the first day is for the five people, not for carpentry
		if revealed(s, row[0]) and not said.has(row[0]):
			said[row[0]] = true
			_keep(s.root, said)
			return row[1]
	return ""


static func read_someone(s: GameSession) -> void:
	_looked[s.root] = true


## Able to go up, counted the way the Emergency levy counts it.
static func _fit(h: HeroData) -> bool:
	return h.combat_ready() and Psyche.refuses_deployment(h) == ""


## "Maren heals in 2 days" for whoever is held back by wounds and will close them first, or "". It is the
## same number the roster shows, for the post they are in now.
static func healing_news(s: GameSession) -> String:
	var first: HeroData = null
	for h: HeroData in s.heroes:
		if not _fit(h) and not h.persistent_injuries.is_empty() and (first == null or s.recovery_hours(h) < s.recovery_hours(first)):
			first = h
	return "" if first == null else "%s heals in %s" % [first.given_name(), Wounds.span(s.recovery_hours(first))]


## With fewer than three fit to fight: the next step the rules allow this minute, or "".
static func shorthanded(s: GameSession) -> String:
	if not been_up(s) or s.busy() != "" or s.heroes.filter(_fit).size() >= 3:
		return ""
	if s.beds_left() > 0 and (s.can_summon("normal") == "" or s.can_summon("advanced") == ""):
		return "Summon someone at the Plaza"
	var heals: String = healing_news(s)
	if s.levy_available():
		return "Take the Emergency levy" if heals == "" else "Levy, or wait: " + heals
	# Waiting on an empty larder breaks people, so food comes first when somebody can actually make it
	if s.citadel.rations < s.heroes.size() * 1.5 and s.citadel.gold >= int(Tables.economy("ration_batch_gold")) \
			and not s.heroes.any(func(h: HeroData) -> bool: return h.station == "mess") \
			and s.heroes.any(func(h: HeroData) -> bool: return h.persistent_injuries.is_empty()):
		return "Give the Mess Hall a cook"
	if heals != "":
		return "Wait: " + heals
	if s.heroes.any(func(h: HeroData) -> bool: return h.stress >= 95.0):
		return "Wait until dawn and let them rest"
	return ""


## The question of the whole game, beside the next step for as long as there is a next step to be told.
static func wonder(s: GameSession) -> String:
	if s.heroes.is_empty() or not s.decision.is_empty() or s.lid.is_empty():
		return ""
	var q: String = WhyUs.question(s)
	return "" if q == goal(s) else q


## One line that says what to do next, and when the Master can find their own way, the one thing nobody can answer yet.
static func goal(s: GameSession) -> String:
	var posts: Array = s.heroes.map(func(h: HeroData) -> String: return h.station)
	if not s.decision.is_empty():
		return "They are waiting for your answer"
	if not been_up(s):
		if s.heroes.size() == 1 and not _looked.has(s.root):     # one person first, before there are five of them
			return "Tap %s and see who they are" % s.heroes[0].given_name()
		if s.heroes.size() < 5 and s.can_summon("normal") == "":
			return "Summon five people, %d of 5" % s.heroes.size()
		return "Open the door to Floor 1"
	var short: String = shorthanded(s)
	if short != "":
		return short
	if s.floors_cleared == 0:
		return "Clear Floor 1"
	if s.floors_cleared == 1:
		if not _looked.has(s.root) and posts.count("barracks") == posts.size():
			return "Tap someone and see who they are"
		if not posts.has("yard"):
			return "Drop someone on the Training Yard"
		if not posts.has("mess"):
			return "Give the Mess Hall a cook"
		return "Clear Floor 2"
	if s.floors_cleared == 2:
		if not posts.has("smithy") and s.heroes.size() >= 4:
			return "Put a smith in the Smithy"
		return "Drill for a day or two, then Floor 3"
	if not Seasons.now(s).is_empty():
		return "%s, day %d of %d" % [Seasons.row(Seasons.now(s)["id"])["name"], Seasons.day_of(s), int(Seasons.table()["days"])]
	return WhyUs.question(s)
