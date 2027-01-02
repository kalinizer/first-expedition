class_name GameSession extends RefCounted
## One account, start to finish, with no scene attached. Every button in the client ends up in one of
## the methods here, and so do the tests, so what is tested is what is played.
##
## Commands return {ok: bool, reason: String, ...}. reason is ready to show to the player.

const CLOSET: int = 8                     # outfits that can be kept
const FIRST_SQUAD: int = 5
const RAID_HOURS: int = 3
const HUNGRY: float = 30.0
const POST_ACTIVITY: Dictionary = {"barracks": "Rest", "yard": "Train", "smithy": "Craft", "mess": "Cook", "infirmary": "Heal",
	"workshop": "Build", "altar": "Compose", "dig": "Dig", "tactics": "Study", "arena": "Spar"}
const DIG_SLOTS: int = 3
const OK: Dictionary = {"ok": true, "reason": ""}
const LOG_LIMIT: int = 80
const CLEAN_REST: int = 5                 # days between two times of asking what to do about a good day

var root: int = 0
var difficulty: String = "Standard"
var clock: DilationClock = DilationClock.new()
var citadel: CitadelState = CitadelState.new()
var bonds: SocialBondManager = SocialBondManager.new()
var memorial: MemorialArchive = MemorialArchive.new()
var heroes: Array[HeroData] = []
var closet: Array[String] = []            # outfits the Master has kept, as StarLook writes them. They outlive whoever wore them
var cursors: Dictionary = {}              # stream name -> how many times it has been used
var taken_names: Dictionary = {}
var floors_cleared: int = 0
var renown: int = 0
var opened: Array[String] = []          # buildings whose condition has been met once. It stays met if the numbers drop again
var hearth: Dictionary = {}               # evenings, roofs, debts and songs, see Hearth
var mourning: Dictionary = {}             # hero id -> hours of grief left
var stories: Array[Dictionary] = []       # deaths and rescues as the living tell them, see Witness
var beds: Dictionary = {}                 # who sleeps where, see Beds
var grief_for: Dictionary = {}            # hero id -> {id, name, kind, weight}: who the grief is for, see Grief.mourn()
var collapsed: Dictionary = {}            # dimension id -> true
var notes: Array[Dictionary] = []         # {at, text, tone}
var raid: CombatSimulator = null
var raid_squad: Array[String] = []
var last_fight: Dictionary = {}           # the last expedition, to be looked at again. See Rewatch
var trip: Dictionary = {}                 # several floors in one go, see Trip
var spared: Dictionary = {}               # floor -> how many were let go there, see Mercy
var raid_start: Dictionary = {}           # what the squad looked like on the way in
var orders: Array[Array] = []              # what the Master has done in this fight, in order, with its ticks. Not saved. See FightRecord
var report: Dictionary = {}               # the last debrief, until it has been read
var dawning: bool = false                 # while a dawn is being worked out. Not saved
var away_minutes: int = 0                 # how long the last absence was, on the Master's own clock. Not kept
var decision: Dictionary = {}             # the choice waiting for the Master
var trial: Dictionary = {}                # a finished Promotion trial not yet watched
var ruins: Dictionary = {}                # ruin id -> {state, labour, uses, rested_until}
var mock: Dictionary = {}                 # a practice fight: {side, people: [hero rows as they walked in]}
var last_mock_day: int = 0
var told: Dictionary = {}                 # event id, or "id hero_id" -> {day, times}, so that nothing comes round too soon

# --- what came after stage 1 ---
var support: Array[String] = []          # Party 2, while an expedition is out
var codex: Array[Dictionary] = []        # pages of the Archive: {id, day, and from for an Engraving}. See Codex.gd
var lid: Dictionary = {}                  # who is being waited for since Floor 1, and what was written since. See WhyUs.gd
var ways: Dictionary = {}                 # lamp oil, Unlit Stars, writs and the hard climbs, see StarRoad
var traces: Dictionary = {}               # floor -> {day, who}: what was found there besides the fight. See Trace.gd
var last_dispatch: int = -1               # in-world hour of the last Trainee Dispatch contract
var sent_away: Array[Dictionary] = []     # {id, name, rival, doctrine, day, friend, wrote, hero, met}: people who left for another lobby, see KnownMasters
var haunted: Dictionary = {}              # hero id -> {name, nights}: who a fractured mind still talks to
var last_rank: int = 0                    # my place on the board at the last dawn, 0 before the first
var gentle_start: bool = false            # late things wait until they have a use. Accounts older than this have seen them, see shows_from()
var undo_log: Array = []                # what was arranged today and can be taken back, see Undo
var undoing: int = 0                    # a command inside another is part of it. Never saved
var greeted: bool = false                # the first person has asked where they are
var lullaby: Dictionary = {}             # a song begun by one and finished by another, see Lullaby
var everyone: String = ""                # an order to the whole settlement, until dawn: "train", "rest" or ""
var patrol_day: int = 0                   # the day patrols_today counts for
var patrols_today: int = 0                # patrols that brought something home on that day
var doors_day: int = 0                    # the day doors_used counts for, dawn to dawn. See SideDoors.gd
var doors_used: Array[String] = []        # side doors somebody has been through on it
var rank_hidden: bool = false             # the world chose its own difficulty and has not shown it yet. See WorldRank.gd
var base_level: int = 1                   # the last level of the base that was announced. See BaseLevel.gd
var crest: Dictionary = {}               # {shape, cloth, sign} or {} while there is none, see Crest
var base_name: String = ""               # what the Master called it, or "" for the name it came with
var named_day: int = 0
var name_read: bool = false               # people have seen the sign, and it stays

var known: Dictionary = {}               # how the three Masters you know stand with you, see KnownMasters
var left: Dictionary = {}                # who was left behind up there by one of them, see LeftBehind
var grudge: Dictionary = {}              # who got away hurt and remembers, see Grudge
var nemesis: Dictionary = {}             # who has a weapon that was one of ours, see Nemesis
var deeds: Dictionary = {}               # what is told of the Master: deed -> days, see Reputation
var called: Dictionary = {}              # the name people on the road have for the Master, see Reputation
var wish: Dictionary = {}                # what the fairy wants and what she said she would do, see FairyWish
var village: Dictionary = {}             # houses of people round the base, see Village
var village_last: int = 0                # the day somebody of them last asked to come in
var company: Dictionary = {}             # what the company has said and what turned out, see Company
var season: Dictionary = {}              # the one that is on, those that were, and when the next is asked, see Seasons

# Rebuilt from the seed, never saved
var atlas: Array[DimensionData] = []
var worlds: Dictionary = {}
var home: Dictionary = {}                 # see HomeWorld.gd
var world: Dictionary = {}                # see OneWorld.gd; empty in accounts whose people come from many worlds

var peopled: bool = false                # its people decide which weapons are common. Not in saves from before build 30, see Peoples.arm
var one_world: bool = true                # everybody comes from the seed's own world. False only in older saves
var lived: bool = false                  # its world has a history that can be found out. Only accounts that began with one. See Annals.gd
var mornings: Dictionary = {}            # what they get up early for, see Mornings.gd
var accounts: Dictionary = {}            # what the survivors tell at home, see Accounts.gd
var taken: Dictionary = {}               # somebody they dragged off, and how long there is, see Taken.gd
var parleys: Dictionary = {}             # land -> the day a band there was paid or saw through a threat, see Parley
var caches: Dictionary = {}              # floor -> what a squad left there, see Cache.gd
var trodden: Dictionary = {}             # what stays on the floors of every visit, see Trodden.gd
var mesh: Dictionary = {}                 # what really happened, and what each of them holds of it: see core/mesh/Deeds.gd and Minds.gd
var rift: Dictionary = {}                 # the crack to another Master, see RiftRaidManager
var book: Dictionary = {}                 # see BackwardQuest
var ending: Dictionary = {}               # see LastDoor
var course: Dictionary = {}               # where the island is, see Course
var ambitions: Dictionary = {}            # what everybody wants out of all this, see Ambition
var star_news: Dictionary = {}            # the latest promotion, while somebody may mind, see AfterStar
var watched: Dictionary = {}              # who has a gift from something in the Tower, see Watchers
var bosses: Dictionary = {}               # what chieftains who lived remember, see BossMemory
var mastery: Dictionary = {}              # what the Master has become good at, see Mastery
var market: Dictionary = {}               # prices, stalls and shops of the village, see Market
var wild: Dictionary = {}                 # what lives on the floors while nobody is there, see Wild
var wishes: Array = []                   # what the dead asked of their friends, see LastWish.gd
var echoes: Dictionary = {}              # how the bosses were beaten, and the one that stands there again, see Echo.gd
var testroom: Dictionary = {}            # the side room that asks something of people, see TestRooms.gd
var rivals: Dictionary = {}              # what has happened between you and the other Masters, see RivalLife.gd
var vows: Dictionary = {}                # what somebody has sworn before going up, see Vows.gd
var recipes: Dictionary = {}             # what of all that can be cooked, see Pot.gd
var salin: Dictionary = {}               # words made of what people lived through, see core/salin/Salin.gd. Empty: it is switched off
var pairs: Dictionary = {}               # moves two people have found together, see Pairs.gd
var offer: Dictionary = {}               # you said that nobody hurt goes up, see Reading.gd
var lore: Dictionary = {}                # what has been found out of it and what came of that. See Lore.gd
var maps: bool = false                   # plain floors are rooms to explore, see Wilds. A fight that began on a strip ends on it
var tower_air: bool = false              # the Tower's air follows the world's ending. Only accounts that began with it
var strike: Dictionary = {}              # your word to people who refused together, or the strike after you broke it. See Strike.gd
var proposals: Array[Dictionary] = []    # what officers would do and may not. See Proposals.gd
var evolve: Dictionary = {}              # what the house and the peoples of the Tower have learned: {v, folk, custom}, see Folk and Custom
var saga: Dictionary = {}                 # how far the stories of this world have come. See Saga.gd
var saga_plan: Dictionary = {}            # rebuilt from the seed, never saved
var threads: Array[Dictionary] = []       # decided, and still to come back. See Chains.gd
var recent: Array[Dictionary] = []        # {kind, day, a, b, and words}: what people talk to each other about. See Talk.gd


static func create(seed_value: int, diff: String, whole: bool = true) -> GameSession:
	var s: GameSession = GameSession.new()
	s.one_world = whole
	s.root = seed_value
	s.difficulty = diff
	s.gentle_start = true
	s.bonds.announce = s.say
	s.citadel.stock["healing_potion"] = 1      # left in the store by whoever was here before: neither is sold for Gems
	s.citadel.stock["barricade"] = 1
	s._build_atlas()
	return s


## The first moment of a new account. An empty difficulty leaves it to the world.
static func begin(seed_value: int, diff: String) -> GameSession:
	var s: GameSession = GameSession.create(seed_value, WorldRank.of(seed_value) if diff == "" else diff)
	s.rank_hidden = diff == ""
	Peoples.arm(s)
	HomeDimension.begin(s)
	OneWorld.begin(s)
	WhyUs.begin(s)
	return s


## Whether something that waits for this many cleared floors is shown yet.
func shows_from(floors: int) -> bool:
	return not gentle_start or floors_cleared >= floors


func _build_atlas() -> void:
	if one_world:
		world = OneWorld.generate(root)
		atlas.assign(world["towns"])
		for w: DimensionData in atlas:
			worlds[w.dimension_id] = w
		home = OneWorld.ground(root, world)
		worlds[home["dimension"]] = home["world"]
		return
	atlas = MultiverseGenerator.generate(root)
	for w: DimensionData in atlas:
		worlds[w.dimension_id] = w
	home = HomeWorld.generate(root, worlds)
	worlds[home["dimension"]] = home["world"]     # a world like the others, but never in the banner


func rank_known() -> bool:
	return not rank_hidden or floors_cleared > 0


func world_of(h: HeroData) -> DimensionData:
	return worlds[h.home_dimension_id]


func hero(id: String) -> HeroData:
	for h: HeroData in heroes:
		if h.hero_id == id:
			return h
	return null


## The next stream for a kind of event. Each use has its own number, so order across kinds never matters.
func _next_stream(tag: String) -> DeterministicStream:
	var n: int = int(cursors.get(tag, 0)) + 1
	cursors[tag] = n
	return DeterministicStream.derive(root, tag, n)


## small: it happens most mornings, so it is not what a morning is about. See Today.
func say(text: String, tone: String = "plain", small: bool = false) -> void:
	notes.append({"at": clock.label(), "text": text, "tone": tone, "about": _about(text)})
	if small:
		notes[-1]["small"] = true
	if dawning:
		notes[-1]["dawn"] = true
	if notes.size() > LOG_LIMIT:
		notes.pop_front()
	EventBus.lobby_note.emit(text, tone)


## Who a line is about, or else which place, so that the Master can be taken there: the first of the living it names.
func _about(text: String) -> String:
	var first: int = text.length()
	var out: String = ""
	for h: HeroData in heroes:
		var at: int = _word_at(text, h.given_name())
		if at >= 0 and at < first:
			first = at
			out = h.hero_id
	if out == "":
		for id: String in CitadelState.rows():
			if _word_at(text, str(CitadelState.rows()[id]["name"])) >= 0:
				return id
	return out


static func _word_at(text: String, word: String) -> int:
	var at: int = text.find(word)
	while at >= 0:
		var end: String = text.substr(at + word.length(), 1)
		if (at == 0 or not _is_letter(text[at - 1])) and (end == "" or not _is_letter(end)):
			return at
		at = text.find(word, at + 1)
	return -1


static func _is_letter(c: String) -> bool:
	return c.to_lower() != c.to_upper()


static func no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


func busy() -> String:
	if GoingHome.closed(self):
		return GoingHome.table()["shut"]
	if raid != null:
		return "The squad is still in the Tower"
	if not trial.is_empty():
		return "The Promotion Chamber is sealed"
	if not decision.is_empty():
		return "They are waiting for your decision"
	return ""


# ------------------------------------------------------------------ people

## Who needs a bed. Whoever has stopped going up lives in a small house of their own, or a base would fill up with people who stay
## and nobody could come after them.
func sleepers() -> int:
	return heroes.filter(func(h: HeroData) -> bool: return not Enough.stopped(h)).size()


func beds_left() -> int:
	return citadel.housing_cap() - sleepers()


func overcrowded() -> bool:
	return sleepers() > citadel.housing_cap()


func summon_cost(banner: String) -> int:
	var off: float = Tables.economy("plaza_discount") * (citadel.level("plaza") - 1)
	return roundi(float(Tables.table("banners")[banner]["cost"]) * (1.0 - off - BaseLevel.gives(self, "summon")))


func can_summon(banner: String) -> String:
	var writ: int = StarRoad.writ_star(banner)
	if writ == 0 and not HeroCaller.BANNERS.has(banner):
		return "There is no such banner"
	if busy() != "":
		return busy()
	if writ > 0:
		return "Someone is sleeping on the floor. Make room first" if overcrowded() else "You have no such writ" if StarRoad.writs(self, writ) < 1 else ""
	var b: Dictionary = Tables.table("banners")[banner]
	if overcrowded():
		return "Someone is sleeping on the floor. Make room first"
	if int(citadel.get(b["currency"])) < summon_cost(banner):
		return "Needs %d %s" % [summon_cost(banner), str(b["currency"]).capitalize()]
	return ""


func summon(banner: String) -> Dictionary:
	var why: String = can_summon(banner)
	if why != "":
		return no(why)
	var writ: int = StarRoad.writ_star(banner)
	var least: int = writ if writ > 0 else StarRoad.least(self)
	if writ > 0:
		banner = "normal"
	else:
		var b: Dictionary = Tables.table("banners")[banner]
		citadel.set(b["currency"], int(citadel.get(b["currency"])) - summon_cost(banner))
	var index: int = int(cursors.get("HERO", 0)) + 1
	cursors["HERO"] = index
	# A first squad always has somebody who looks after the others: if the first four do not, the fifth does
	var alone: bool = index == FIRST_SQUAD and not heroes.any(func(o: HeroData) -> bool: return HeroCaller.SUPPORT.has(o.weapon["kind"]))
	var h: HeroData = HeroCaller.summon(root, difficulty, banner, index, atlas, taken_names, alone, Course.calls(self, index), least)
	_welcome(h)
	if writ > 0:
		if h.star_rank >= writ:
			StarRoad.add_writ(self, writ, -1)
		else:                             # the one who remembers being a Master comes as they are, whatever was asked for
			say(StarRoad.words("anomaly"))
	StarRoad.came(self, h)
	Unlit.called(self)
	Mastery.did(self, "welcome", 2.0)
	return {"ok": true, "reason": "", "hero": h}


## Somebody from a house round the base comes in: like a summon, from the world of that house, and for nothing.
func come_in(house: String) -> HeroData:
	var index: int = int(cursors.get("HERO", 0)) + 1
	cursors["HERO"] = index
	var h: HeroData = HeroCaller.villager(root, difficulty, index, atlas, int(village[house]["world"]), taken_names)
	Village.settle(self, h, house)
	_welcome(h, false)                       # they have heard nothing on the road: they lived here
	Village.tie(self, h, house)
	return h


func levy_available() -> bool:
	var ready: int = 0
	for h: HeroData in heroes:
		ready += int(h.combat_ready() and Psyche.refuses_deployment(h) == "")
	return busy() == "" and ready < 3 and beds_left() > 0 \
		and citadel.gold < summon_cost("normal")


func emergency_levy() -> Dictionary:
	if not levy_available():
		return no("Only when fewer than three can fight and you cannot afford a summon")
	var index: int = int(cursors.get("HERO", 0)) + 1
	cursors["HERO"] = index
	var h: HeroData = HeroCaller.levy(root, difficulty, index, atlas, taken_names)
	_welcome(h)
	return {"ok": true, "reason": "", "hero": h}


## by_road: they came the way everybody comes, and heard what is said there. Not so whoever was carried home.
func _welcome(h: HeroData, by_road: bool = true) -> void:
	var others: Array[Dictionary] = []                # nobody new looks like somebody you have, or somebody you lost
	for o: HeroData in heroes:
		others.append(o.visual)
	var at_home: Array[Dictionary] = others.duplicate()
	for f: Dictionary in memorial.fallen:
		others.append(f["visual"])
	if h.visual.has("hair"):
		var from: Variant = worlds.get(h.home_dimension_id)
		Looks.apart(h.visual, at_home, MultiverseGenerator.culture_of(from) if from is DimensionData else {}, DeterministicStream.derive(root, "APART", h.summon_index))
	h.visual["face"] = FaceGenes.settle(h.visual, DeterministicStream.derive(root, "FACE", h.summon_index).next_u64(), others)
	h.visual["mark"] = FaceGenes.mark_for(int(h.visual["face"]))
	h.visual["look"] = Looks.choose(FaceGenes.of(h.visual)["slight"], DeterministicStream.derive(root, "LOOK", h.summon_index))
	h.visual["cut"] = Looks.cut_apart(h.visual, at_home, DeterministicStream.derive(root, "CUT", h.summon_index))
	var people: String = Peoples.raised(root, one_world, h)
	h.visual.merge(Peoples.adorns(people, h))
	var folk: String = Peoples.wears(people, h)
	if folk != "":
		h.visual["folk"] = folk          # only pictures read it. Written down, so that whoever came before keeps what they wear
	heroes.append(h)
	if heroes.size() >= 5 and Salin.on(self, "word"):
		SalinFight.begin(self)           # so that the ready-made word can be looked at before the first fight
	h.add_composure(Neighbours.gives(citadel, "composure"))      # they see the names first, and that somebody keeps them
	h.arrived_day = clock.day()
	h.unshown = Masters.lost_arts(self)
	if citadel.level("plaza") >= 2:
		h.taste_known = true
		h.trait_known = true
	Before.arrive(self, h)                    # first, because a family has one name
	WhyUs.arrive(self, h)
	if by_road:
		Reputation.arrive(self, h)
	Reading.arrive(self, h)
	Quirks.arrive(self, h)
	Selves.arrive(self, h)
	if Mastery.level(self, "welcome") > 0:
		h.add_loyalty(Mastery.gives(self, "welcome"))
	EventBus.hero_summoned.emit(h)
	bonds.on_arrival(h, heroes, worlds)
	if heroes.size() == 1 and memorial.fallen.is_empty():     # the first one arrives as somebody, not as a number
		var habit: String = Nature.habit(h)
		say("%s %s%s" % [h.given_name(), habit.left(1).to_lower(), habit.substr(1)])
	if overcrowded():
		say("%s has no bed. The floor will do for one night, and everyone knows whose fault it is." % h.given_name(), "bad")
	note_openings()


func dismiss(id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are already gone")
	if not h.feats.has("levied"):              # what a levy brings along is worth nothing, and levies are free
		_strip(h)
	elif h.feats.has("armed") or not h.armour.is_empty():      # but what they were given here is not theirs to take away
		_strip(h, h.feats.has("armed"))
	Deeds.note(self, "gate", [h.hero_id])
	_remove(h)
	bonds.forget(id)
	for o: HeroData in heroes:
		o.add_loyalty(-3.0)
	Reputation.note(self, "gate")
	say("%s was sent out of the gate. There is nothing outside the gate." % h.given_name(), "bad")
	return OK


## What somebody leaving had on them goes back on the rack, with their name.
func _strip(h: HeroData, weapon: bool = true) -> void:
	if weapon:
		var kept: Dictionary = h.weapon.duplicate()
		kept["durability"] = h.equipped_weapon_durability
		citadel.armory.append(kept)
	if not h.armour.is_empty():
		var worn: Dictionary = h.armour.duplicate()
		worn["owner"] = h.hero_name
		worn["worn_by"] = {"trim": h.visual.get("trim", 0)}
		citadel.armours.append(worn)


## What somebody leaves behind who did not carry it into a fight: it goes on the rack, with their name on it.
func leave_things(h: HeroData) -> void:
	var left: Dictionary = memorial.recover(h, world_of(h).world_name)
	memorial.recovered.erase(left)
	citadel.armory.append(left)
	if not h.armour.is_empty():
		h.armour["owner"] = h.hero_name
		h.armour["worn_by"] = {"trim": h.visual.get("trim", 0)}
		citadel.armours.append(h.armour.duplicate())


## Somebody who fell in the fight that is just being counted. They are still on the list until it is their turn, and mourn nobody.
func fell_too(id: String) -> bool:
	return raid != null and raid.units.any(func(u: CombatUnit) -> bool: return u.dead and u.hero != null and u.hero.hero_id == id)


## lost: false for somebody dragged off alive. What only a real goodbye ends waits then, see Taken.
func _remove(h: HeroData, lost: bool = true) -> void:
	heroes.erase(h)
	for k: String in told.keys():
		if k.ends_with(h.hero_id):
			told.erase(k)
	mourning.erase(h.hero_id)
	grief_for.erase(h.hero_id)
	haunted.erase(h.hero_id)
	if lost:
		Masters.left(self, h)
	Officers.left(self, h)
	Proposals.left(self, h)
	Revolt.left(self, h)
	if lost:
		Village.gone(self, h)


func assign_hero_to_station(id: String, station: String) -> Dictionary:
	return Undo.around(self, "%s to the %s" % [_called(id), _post_name(station)], _assign_hero_to_station.bind(id, station))


func _assign_hero_to_station(id: String, station: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are gone")
	var places: Dictionary = {"barracks": 99, "yard": citadel.slots("yard"), "smithy": citadel.slots("smithy"),
		"mess": citadel.slots("mess"), "infirmary": 99,
		"workshop": citadel.slots("workshop"), "altar": citadel.slots("altar"), "tactics": citadel.slots("tactics"),
		"arena": citadel.slots("arena"), "dig": DIG_SLOTS}
	if not places.has(station):
		return no("Nobody works there")
	if station == "dig" and crew_job() == "":
		return no("There is nothing to dig or clear. Choose a ruin first")
	if citadel.levels.has(station) and not citadel.built(station):
		return no("The %s is not built yet" % CitadelState.rows()[station]["name"])
	if h.station == station:
		return OK
	var held_back: String = _post_problem(h, station)
	if held_back != "":
		return no(held_back)
	var there: int = 0
	for o: HeroData in heroes:
		there += int(o.station == station)
	if there >= int(places[station]):
		return no("No room left there")
	h.station = station
	if station == "infirmary":
		Reading.noticed(self, h)
	if station == "barracks":
		h.feats["kept_back"] = clock.day()       # by hand: no officer finds them something to do
	else:
		h.feats.erase("kept_back")
	Ties.ordered(self, h, station)
	LobbyLife.begin(self, h, POST_ACTIVITY[station], "nothing" if station == "barracks" else "wound" if station == "infirmary" and not h.persistent_injuries.is_empty() else "bandages" if station == "infirmary" else "post")
	return OK


# ------------------------------------------------------------------ everybody at once

## "train" or "rest" until dawn, "work" for their own posts again. Says how many went.
## why: a reason out of data/regard.json, or "" for none.
func order_everyone(what: String, why: String = "") -> Dictionary:
	if Regard.reason_problem(self, what, why) != "":
		return no(Regard.reason_problem(self, what, why))
	var r: Dictionary = _everyone_now(what)
	if r["ok"]:
		Regard.ordered(self, what, why)
	return r


func _everyone_now(what: String) -> Dictionary:
	if what == "eat":                  # a plate that was eaten does not go back into the pot
		return _order_everyone(what)
	var said: String = {"train": "everyone to train", "rest": "everyone to bed", "work": "everyone to their posts"}.get(what, what)
	return Undo.around(self, said, _order_everyone.bind(what))


func _order_everyone(what: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	if what == "eat":
		return _call_to_table()
	if what != "work" and not LobbyUtilityAI.WHOLE.has(what):
		return no("Nobody knows how to do that")
	everyone = "" if what == "work" else what
	var went: int = 0
	for h: HeroData in heroes:
		if raid != null and raid_squad.has(h.hero_id):
			continue
		if what != "work":
			Ties.ordered(self, h, what)
		if what == "work":
			if h.persistent_injuries.is_empty():
				LobbyLife.begin(self, h, POST_ACTIVITY.get(h.station, "Rest"), "nothing" if h.station == "barracks" else "post")
				went += 1
		elif LobbyUtilityAI.obeys(h, what) and Revolt.refuses(self, h) == "":
			LobbyLife.begin(self, h, LobbyUtilityAI.WHOLE[what], "order")
			went += 1
	return {"ok": true, "reason": "", "went": went, "of": heroes.size()}


## A meal now, for whoever is hungry. Half a ration each, the same plate as at any other hour.
func _call_to_table() -> Dictionary:
	var hungry: Array[HeroData] = heroes.filter(func(h: HeroData) -> bool: return h.hunger >= HUNGRY)
	if hungry.is_empty():
		return no("Nobody is hungry")
	hungry.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.hunger > b.hunger)
	var went: int = 0
	for h: HeroData in hungry:
		if citadel.rations < 0.5:
			break
		LobbyLife.begin(self, h, "Eat", "called")
		_eat(h)
		went += 1
	if went == 0:
		return no("There is nothing to eat")
	return {"ok": true, "reason": "", "went": went, "of": hungry.size()}


## What the fairy would do about the empty posts: [{id, name, station}]. Only people with nothing to do, each where they are
## best, the kitchen first. Nothing happens until fill_posts().
func post_plan() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var idle: Array[HeroData] = heroes.filter(func(h: HeroData) -> bool:
		return h.station == "barracks" and h.persistent_injuries.is_empty() and h.fatigue < 80.0 and not Strike.out(self, h.hero_id) and not (raid != null and raid_squad.has(h.hero_id)))
	for post: String in ["mess", "smithy", "workshop", "yard", "tactics"]:
		if not citadel.built(post):
			continue
		var free: int = citadel.slots(post) - heroes.filter(func(h: HeroData) -> bool: return h.station == post).size()
		var trade: String = {"mess": "cooking", "smithy": "blacksmithing", "workshop": "carpentry"}.get(post, "")
		idle.sort_custom(func(a: HeroData, b: HeroData) -> bool:
			var x: float = float(a.artisan_aptitudes.get(trade, -a.level))
			var y: float = float(b.artisan_aptitudes.get(trade, -b.level))
			return x > y if x != y else a.hero_id < b.hero_id)
		if post != "yard":
			free = mini(free, 1)             # one pair of hands each, the rest learn to stay alive
		for h: HeroData in idle.duplicate():
			if free > 0 and _post_problem(h, post) == "":
				out.append({"id": h.hero_id, "name": h.given_name(), "station": post})
				idle.erase(h)
				free -= 1
	return out


## Takes back the last thing arranged today, see Undo.
func undo() -> Dictionary:
	return Undo.back(self)


## True once, on the first day, when one person has arrived and nobody has asked anything yet.
func would_greet() -> bool:
	return not greeted and decision.is_empty() and raid == null and heroes.size() == 1 and heroes[0].expeditions == 0 and floors_cleared == 0 and memorial.fallen.is_empty() and clock.day() == 1


## The first choice there is, within the first minute: what the one who has just arrived is told.
func greet() -> Dictionary:
	if not would_greet():
		return no("Nobody is waiting to be told where they are")
	greeted = true
	var h: HeroData = heroes[0]
	var values: Dictionary = {"subject": h.given_name(), "fairy": Tables.word("fairy")}
	for ev: Dictionary in Tables.table("events")["events"]:
		if ev["when"] == "arrival":
			decision = {"id": ev["id"], "subject": h.hero_id, "friend": "", "values": values, "title": str(ev["title"]).format(values), "text": str(ev["text"]).format(values)}
	return OK


func _called(id: String) -> String:
	var h: HeroData = hero(id)
	return "somebody" if h == null else h.given_name()


func _post_name(station: String) -> String:
	if CitadelState.rows().has(station):
		return str(CitadelState.rows()[station]["name"])
	return {"dig": "ruins", "infirmary": "cots"}.get(station, station)


func fill_posts() -> Dictionary:
	return Undo.around(self, "filling the posts", _fill_posts)


func _fill_posts() -> Dictionary:
	if busy() != "":
		return no(busy())
	var went: int = 0
	for row: Dictionary in post_plan():
		went += int(assign_hero_to_station(row["id"], row["station"])["ok"])
	return {"ok": true, "reason": "", "went": went, "of": went} if went > 0 else no("Every post that needs somebody has somebody")


# ------------------------------------------------------------------ building, forging, mending

## plot is the ground to raise a new building on, from citadel.spots_for(). "" leaves it where it always stood.
func upgrade_facility(station: String, plot: String = "") -> Dictionary:
	return Undo.around(self, "building the %s" % _post_name(station), _upgrade_facility.bind(station, plot))


func _upgrade_facility(station: String, plot: String = "") -> Dictionary:
	if busy() != "":
		return no(busy())
	if not CitadelState.rows().has(station):
		return no("There is no such building")
	if build_lock(station) != "":
		return no(build_lock(station))
	if plot != "" and not citadel.spots_for(station).has(plot):
		return no("That ground is taken")
	plot = ground_for(station, plot)
	if plot == "" and HomeDimension.planned(citadel.dimension) and HomePlan.buildings().has(station) and not citadel.built(station):
		return no("There is no open ground for it. Move something first")
	var cost: int = build_cost(station, plot)
	if cost < 0:
		return no("Nothing more to build here yet")
	if not citadel.upgrade(station, cost):
		return no("Needs %d Gold" % cost)
	if plot != "":
		citadel.plots[station] = plot
	var hands: HeroData = carpenter()
	if hands != null:
		hands.fatigue = minf(100.0, hands.fatigue + 15.0)
	Garden.make_way(citadel)
	note_level()
	renown += int(Tables.economy("renown_building"))
	Mastery.did(self, "building", 3.0)
	var called: String = CitadelState.rows()[station]["name"]
	if citadel.level(station) == 1:
		told["built"] = {"day": clock.day(), "times": 1, "what": called}      # somebody will want to see it, see Mornings
	say(("%s%s is built." % ["" if called.contains(" and ") else "The ", called]) if citadel.level(station) == 1 else
		"%s raised to level %d." % [called, citadel.level(station)], "good")
	return OK


## Puts buildings where the Master wants them, all of it or nothing.
func lay_out(laid: Dictionary) -> Dictionary:
	return Undo.around(self, "the buildings moved", _lay_out.bind(laid))


func _lay_out(laid: Dictionary) -> Dictionary:
	var before: Dictionary = citadel.laid
	var bad: String = Layout.settle(citadel, laid)
	if bad != "":
		return no(bad)
	Place.moved(self, before)
	return OK


## What a building is made of, or all of them. Looks only.
func dress_building(id: String, part: String, choice: String) -> Dictionary:
	return Undo.around(self, "a new look for the buildings", _dress_building.bind(id, part, choice))


func _dress_building(id: String, part: String, choice: String) -> Dictionary:
	var bad: String = Dress.choose(citadel, id, part, choice)
	return no(bad) if bad != "" else OK


## Furniture inside a building, see Inside.
func move_inside(id: String, thing: String, x: int, z: int, deg: int) -> Dictionary:
	return Undo.around(self, "the furniture moved", _move_inside.bind(id, thing, x, z, deg))


func _move_inside(id: String, thing: String, x: int, z: int, deg: int) -> Dictionary:
	var bad: String = Inside.put(citadel, id, thing, x, z, deg)
	return no(bad) if bad != "" else OK


## Paths, fences, lamps, flowers: all of what there shall be, and what is new of it is paid.
func lay_garden(list: Array) -> Dictionary:
	return Undo.around(self, "paths and garden", _lay_garden.bind(list))


func _lay_garden(list: Array) -> Dictionary:
	var bad: String = Garden.settle(citadel, list, floors_cleared)
	return no(bad) if bad != "" else OK


func keep_layout(called: String) -> Dictionary:
	var bad: String = Layout.keep(citadel, called)
	return no(bad) if bad != "" else OK


## What the level of the base adds to other things. After anything that raises it, and after loading.
func _apply_level() -> void:
	citadel.extra_beds = int(BaseLevel.gives(self, "beds"))
	memorial.extra_slots = 5 * (citadel.level("memorial") - 1) + int(BaseLevel.gives(self, "wall"))


func note_level() -> void:
	_apply_level()
	while base_level < BaseLevel.level(self):
		base_level += 1
		say("The base is level %d now. %s." % [base_level, BaseLevel.levels()[base_level - 1]["text"]], "good")


func set_crest(shape: int, cloth: int, sign: String) -> Dictionary:
	return Crest.put(self, shape, cloth, sign)


func name_base(typed: String) -> Dictionary:
	return BaseLevel.give_name(self, typed)


# ------------------------------------------------------------------ what opens a building

func _count(what: String) -> int:
	match what:
		"floors":
			return floors_cleared
		"people":
			return heroes.size()
		"three_stars":
			return heroes.filter(func(h: HeroData) -> bool: return h.star_rank >= 3).size()
		"deaths":
			return memorial.fallen.size()
		"finds":
			return ruins.values().filter(func(r: Dictionary) -> bool: return r["state"] == RuinEngine.OPEN).size()
	push_error("Unknown opening condition: " + what)
	return 0


## The first way of opening it that is true now, or {}.
func _way_open(station: String) -> Dictionary:
	for way: Dictionary in CitadelState.rows()[station].get("opens", []):
		if way.keys().all(func(k: String) -> bool: return _count(k) >= int(way[k])):
			return way
	return {}


func _way_words(way: Dictionary, progress: bool) -> String:
	var parts: PackedStringArray = []
	for k: String in way:
		var n: int = int(way[k])
		match k:
			"floors":
				parts.append("Floor %d is cleared" % n)
			"people":
				parts.append("%d people live here%s" % [n, " (%d now)" % heroes.size() if progress and heroes.size() < n else ""])
			"three_stars":
				parts.append("someone here has three stars")
			"deaths":
				parts.append("someone here has died")
			"finds":
				parts.append("something under the terraces is dug out")
	return " and ".join(parts)


## Why it cannot be built yet, in words, or "". What already stands is never locked.
func build_lock(station: String) -> String:
	if not citadel.built(station) and CitadelState.rows().has(station) and not Wards.open(citadel, Wards.least_ward(citadel, station)):
		return "It belongs on the %s, and that is still a ruin." % Wards.row(Wards.least_ward(citadel, station))["name"]
	var ways: Array = CitadelState.rows()[station].get("opens", [])
	if ways.is_empty() or citadel.built(station) or opened.has(station) or not _way_open(station).is_empty():
		return ""
	return "Opens once %s." % ", or once ".join(PackedStringArray(ways.map(func(w: Dictionary) -> String: return _way_words(w, true))))


## Remembers what has opened, and says so once somebody has been up the Tower or been lost.
func note_openings() -> void:
	for id: String in CitadelState.rows():
		var way: Dictionary = _way_open(id)
		if way.is_empty() or opened.has(id):
			continue
		opened.append(id)
		if not citadel.built(id) and (floors_cleared > 0 or not memorial.fallen.is_empty()):
			say("The %s can be built now: %s." % [CitadelState.rows()[id]["name"], _way_words(way, false)], "good")


## Whoever is at the Workshop and knows most about wood, or null.
func carpenter() -> HeroData:
	var best: HeroData = null
	for h: HeroData in heroes:
		if h.station == "workshop" and (best == null or int(h.artisan_aptitudes["carpentry"]) > int(best.artisan_aptitudes["carpentry"])):
			best = h
	return best


## Two buildings whose plans survived in this account's rubble. They cost 30% less, always. Which two is the seed's choice.
func old_plans() -> Array[String]:
	var all: Array = CitadelState.rows().keys().filter(func(k: String) -> bool: return int(CitadelState.rows()[k]["build_cost"]) > 0)
	all.sort()
	var out: Array[String] = []
	out.assign(DeterministicStream.derive(root, "PLANS", 0).shuffled(all).slice(0, 2))
	return out


## The ground a new building would go on: the one asked for, or, once the neighbour has chosen, the one left over.
func ground_for(station: String, plot: String = "") -> String:
	if HomeDimension.planned(citadel.dimension):
		if plot != "" or citadel.built(station) or not HomePlan.buildings().has(station):
			return plot
		var open: Array[String] = citadel.spots_for(station)
		return open[0] if not open.is_empty() else ""
	if plot == "" and not citadel.built(station) and citadel.plots.has(CitadelState.partner(station)):
		return citadel.spots_for(station)[0]
	return plot


## What building costs today. A good carpenter saves up to a quarter of it. -1 when there is nothing left to buy.
func build_cost(station: String, plot: String = "") -> int:
	var cost: int = citadel.upgrade_cost(station)
	plot = ground_for(station, plot)
	var hands: HeroData = carpenter()
	if cost > 0 and old_plans().has(station):
		cost = roundi(cost * 0.07) * 10
	if cost > 0 and (citadel.side_at(plot) if plot != "" else citadel.side_of(station)) == "stairs":
		cost = roundi(cost * (1.0 - float(CitadelState.ground()["stairs_discount"])) / 10.0) * 10      # the stone does not have to be carried far
	if cost > 0:
		cost = roundi(cost * HomeDimension.times(self, "build") / 10.0) * 10
	if cost > 0 and Mastery.level(self, "building") > 0:
		cost = roundi(cost * (1.0 - Mastery.gives(self, "building")) / 10.0) * 10
	if cost <= 0 or hands == null:
		return cost
	return roundi(cost * (1.0 - 0.25 * float(hands.artisan_aptitudes["carpentry"]) / 100.0 * able_to_work(hands)) / 10.0) * 10


func best_smith() -> HeroData:
	var best: HeroData = null
	for h: HeroData in heroes:
		if h.station == "smithy" and (best == null or int(h.artisan_aptitudes["blacksmithing"]) > int(best.artisan_aptitudes["blacksmithing"])):
			best = h
	return best


func can_forge(kind: String = "sword") -> String:
	if busy() != "":
		return busy()
	if best_smith() == null:
		return "Put someone in the Smithy first"
	var price: Dictionary = ForgeEngine.price(kind)
	if citadel.gold < int(price["gold"]):
		return "Needs %d Gold" % int(price["gold"])
	if citadel.scrap < int(price["scrap"]):
		return "Needs %d Scrap" % int(price["scrap"])
	return ""


func forge_weapon(kind: String, heat: float) -> Dictionary:
	var why: String = can_forge(kind)
	if why != "":
		return no(why)
	citadel.gold -= int(ForgeEngine.price(kind)["gold"])
	citadel.scrap -= int(ForgeEngine.price(kind)["scrap"])
	var smith: HeroData = best_smith()
	if ForgeEngine.is_armour(kind):
		var a: Dictionary = ForgeEngine.forge_armour(kind, smith, clampf(heat, 0.0, 1.0), citadel.power("smithy"), _next_stream("FORGE"))
		citadel.armours.append(a)
		smith.fatigue = minf(100.0, smith.fatigue + 12.0)
		return {"ok": true, "reason": "", "weapon": a}
	var w: Dictionary = ForgeEngine.forge(kind, smith, clampf(heat, 0.0, 1.0), citadel.power("smithy"), _next_stream("FORGE"), citadel.blueprints.has(kind))
	citadel.armory.append(w)
	smith.fatigue = minf(100.0, smith.fatigue + 12.0)
	return {"ok": true, "reason": "", "weapon": w}


func equip(id: String, armory_index: int) -> Dictionary:
	return Undo.around(self, "a weapon for %s" % _called(id), _equip.bind(id, armory_index))


func _equip(id: String, armory_index: int) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null or armory_index < 0 or armory_index >= citadel.armory.size():
		return no("That is not on the rack")
	var w: Dictionary = citadel.armory[armory_index]
	citadel.armory.remove_at(armory_index)
	_hand_over(h, w)
	return OK


## What the enemies of another Tower know goes round in this one too: a code somebody gave you, see Rumour.
func hear(code: String) -> Dictionary:
	return Rumour.hear(self, code)


## A designed face, for the design tool; no screen of the game offers it. Looks only: nothing in a fight or in anybody's head reads it.
func restyle(id: String, dna: String) -> Dictionary:
	var h: HeroData = hero(id)
	var genes: PackedByteArray = Dna.read(dna)
	if h == null:
		return no("They are not here")
	if genes.is_empty():
		return no("That is not DNA")
	Dna.give(h.visual, genes)
	return OK


## What somebody wears and looks like, as StarLook writes it. "" gives them their old self back. Looks only: no rule anywhere reads it.
func dress_up(id: String, code: String) -> Dictionary:
	var h: HeroData = hero(id)
	if h == null:
		return no("They are not here")
	if code == "":
		h.visual.erase("wardrobe")
		return OK
	if StarLook.read(code).is_empty():
		return no("That is not a look")
	h.visual["wardrobe"] = code
	return OK


## An outfit goes into the closet of the base, and out of it. Whoever wears it next may be somebody else.
func keep_outfit(code: String) -> Dictionary:
	if StarLook.read(code).is_empty():
		return no("That is not a look")
	if closet.has(code):
		return no("It hangs there already")
	if closet.size() >= CLOSET:
		return no("The closet is full")
	closet.append(code)
	return OK


func drop_outfit(number: int) -> Dictionary:
	if number < 0 or number >= closet.size():
		return no("There is no such outfit")
	closet.remove_at(number)
	return OK


## The Master points somebody down one of the two roads of what they carry. It stands once its first technique has woken.
func choose_road(id: String, road: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are not here")
	var why: String = Roads.problem(h, road)
	if why != "":
		return no(why)
	var glad: bool = Roads.leaning(h) == road
	h.roads[h.weapon["kind"]] = road
	h.feats.erase("road_news")
	h.add_loyalty(2.0 if glad else -3.0)
	say(("%s had been hoping you would say that. %s it is." if glad else "%s would have gone the other way. %s, then, because you say so.") % [h.given_name(), Roads.taken(h)["name"]], "good" if glad else "plain")
	return OK


## Asks the best person here to teach them. ok with taken false: they were asked, and said no. See Masters.
func ask_to_teach(id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	return _practised(Masters.ask(self, hero(id)), "training") if hero(id) != null else no("They are not here")


## Puts something from the rack on somebody. What they wore before goes back on it.
func wear(id: String, index: int) -> Dictionary:
	return Undo.around(self, "armour for %s" % _called(id), _wear.bind(id, index))


func _wear(id: String, index: int) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null or index < 0 or index >= citadel.armours.size():
		return no("That is not on the rack")
	var a: Dictionary = citadel.armours[index]
	citadel.armours.remove_at(index)
	if not h.armour.is_empty():
		citadel.armours.append(h.armour)
	h.armour = a
	h.visual["body"] = "body_" + str(Tables.table("heroes")["armours"][a["kind"]]["body"])
	return OK


## New pages in the Archive, if anything that happened is worth one.
func _read_pages() -> void:
	var fresh: Array[String] = Codex.catch_up(self)
	if not fresh.is_empty():
		say("The Archive has a page it did not have before: %s." % fresh[0] if fresh.size() == 1 else "The Archive has %d pages it did not have before." % fresh.size(), "good")


func _hand_over(h: HeroData, w: Dictionary) -> void:
	var old: Dictionary = h.weapon.duplicate()
	old["durability"] = h.equipped_weapon_durability
	citadel.armory.append(old)
	h.equipped_weapon_durability = float(w.get("durability", 100.0))
	Masters.from_weapon(self, h, w)
	if h.feats.has("levied"):
		h.feats["armed"] = 1
	h.weapon = w
	h.visual["main"] = "main_" + str(w["look"])
	h.visual["off"] = h.off_hand(str(w.get("off", "off_kite" if h.star_rank >= 2 else "off_round")))


func repair(id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are gone")
	if best_smith() == null:
		return no("Put someone in the Smithy first")
	if h.equipped_weapon_durability >= 99.0:
		return no("Nothing to repair")
	if citadel.gold < int(Tables.economy("repair_gold")):
		return no("Needs %d Gold" % int(Tables.economy("repair_gold")))
	citadel.gold -= int(Tables.economy("repair_gold"))
	h.equipped_weapon_durability = 100.0
	return OK


## method: "tonic" takes a day off every injury; "brace" halves what a broken limb costs.
func treat(id: String, method: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null or h.persistent_injuries.is_empty():
		return no("Nothing to treat")
	if method == "tonic":
		if citadel.gold < int(Tables.economy("tonic_gold")):
			return no("Needs %d Gold" % int(Tables.economy("tonic_gold")))
		citadel.gold -= int(Tables.economy("tonic_gold"))
		_mend(h, 24.0, true)
		h.add_loyalty(2.0)
		return OK
	for i: String in h.persistent_injuries:
		if bool(Tables.table("injuries")[i]["brace"]) and not h.braced.has(i):
			if best_smith() == null:
				return no("Put someone in the Smithy first")
			if citadel.gold < int(Tables.economy("brace_gold")) or citadel.scrap < int(Tables.economy("brace_scrap")):
				return no("Needs %d Gold and %d Scrap" % [int(Tables.economy("brace_gold")), int(Tables.economy("brace_scrap"))])
			citadel.gold -= int(Tables.economy("brace_gold"))
			citadel.scrap -= int(Tables.economy("brace_scrap"))
			h.braced.append(i)
			h.injury_care[i] = true
			return OK
	return no("A brace only helps a broken limb")


# ------------------------------------------------------------------ wounds: who lies where, how fast it closes

## Cots at the back of the Mess Hall. One more for each level of it.
func cots() -> int:
	return int(Wounds.rules()["cots"]) + citadel.level("mess") - 1


func patients() -> Array[HeroData]:
	var out: Array[HeroData] = []
	for h: HeroData in heroes:
		if h.station == "infirmary" and not h.persistent_injuries.is_empty():
			out.append(h)
	return out


## Whoever is posted to the cots without a wound of their own, or null.
func healer() -> HeroData:
	for h: HeroData in heroes:
		if h.station == "infirmary" and h.persistent_injuries.is_empty():
			return h
	return null


## Hours of healing in one hour. station asks what it would be somewhere else.
func healing_rate(h: HeroData, station: String = "") -> float:
	var r: Dictionary = Wounds.rules()["rates"]
	var at: String = station if station != "" else h.station
	var rate: float = float(r["work"])
	if at == "infirmary":
		rate = float(r["cot"]) * maxf(1.0, citadel.power("mess"))
		var tends: HeroData = healer()
		if tends != null:
			rate *= 1.0 + float(r["healer"]) + float(r["healer_skill"]) * float(tends.artisan_aptitudes.get("alchemy", 0))
			rate *= Traits.times(tends, "tends")
	elif at == "barracks":
		rate = float(r["rest"])
	return rate * maxf(0.2, 1.0 + h.effect("heal_rate")) * HomeDimension.times(self, "heal")


## In-world hours until the last wound has closed.
func recovery_hours(h: HeroData, station: String = "") -> float:
	var most: float = 0.0
	for id: String in h.persistent_injuries:
		most = maxf(most, float(h.injury_hours[id]))
	return most / healing_rate(h, station)


## "Back on their feet in 2 days", or "" for someone who is well. Every list that names a person can show it.
func recovery_text(h: HeroData) -> String:
	return "Back on their feet in %s" % Wounds.span(recovery_hours(h)) if not h.persistent_injuries.is_empty() else ""


## Everything wrong with someone, worst first: {id, name, kind, severity, grade, hours_left, days_left, effect, treated, braced, from, stops}.
func wounds_of(h: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in h.persistent_injuries:
		var row: Dictionary = Wounds.row(id)
		var hours: float = float(h.injury_hours[id]) / healing_rate(h)
		var grade: int = h.wound_grade(id)
		out.append({"id": id, "name": row["name"], "kind": row["kind"], "severity": Wounds.grade_row(grade)["name"], "grade": grade,
			"hours_left": hours, "days_left": ceili(hours / 24.0), "effect": Wounds.words(row["effects"], Wounds.scale(h, id)),
			"treated": h.injury_care.has(id), "braced": h.braced.has(id), "from": str(h.injury_from.get(id, "")),
			"stops": row["stops"] if grade >= Wounds.SERIOUS else []})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["grade"] > b["grade"] if a["grade"] != b["grade"] else a["hours_left"] > b["hours_left"])
	return out


## 0.2 to 1: how much work the body still allows.
func able_to_work(h: HeroData) -> float:
	var able: float = 1.0
	for id: String in h.persistent_injuries:
		able += float(Wounds.row(id)["labor"]) * float(Wounds.grade_row(h.wound_grade(id))["scale"])
	return maxf(able, 0.2)


## Why a wounded person cannot take this post, or why there is no cot for them. "" when they can.
func _post_problem(h: HeroData, station: String) -> String:
	if station != "infirmary" and station != "barracks" and Revolt.refuses(self, h) != "":
		return Revolt.refuses(self, h)
	if station == "infirmary":
		if h.persistent_injuries.is_empty():
			return "One pair of hands at the cots is enough" if healer() != null else ""
		return "Every cot is taken" if patients().size() >= cots() else ""
	for w: Dictionary in wounds_of(h):
		if (w["stops"] as Array).has(station):
			return "%s cannot do that with %s" % [h.given_name(), Tables.a_or_an(str(w["name"]).to_lower())]
	return ""


func _to_cot(h: HeroData) -> void:
	h.station = "infirmary" if patients().size() < cots() else "barracks"


## Free cots go to whoever was hurt worst. The one the Master is about to be asked about waits for the answer.
func _fill_cots(hurt: Dictionary, asked: String) -> void:
	var line: Array[HeroData] = []
	for id: String in hurt:
		if id != asked and hero(id) != null:
			line.append(hero(id))
	line.sort_custom(func(a: HeroData, b: HeroData) -> bool: return recovery_hours(a, "barracks") > recovery_hours(b, "barracks"))
	for h: HeroData in line:
		_to_cot(h)


func _mend(h: HeroData, hours: float, cared: bool) -> void:
	if cared:
		h.see_to_wounds()
	var had: int = h.lasting_marks.size()
	for id: String in h.heal_injuries(hours):
		say("%s's %s has healed." % [h.given_name(), str(Wounds.row(id)["name"]).to_lower()], "good")
	for m: String in h.lasting_marks.slice(had):
		say("%s will carry it for good. %s: %s." % [h.given_name(), Wounds.mark_row(m)["name"], Wounds.mark_row(m)["text"]], "bad")
	if h.persistent_injuries.is_empty() and h.station == "infirmary":
		h.station = "barracks"
		say("%s is back on their feet." % h.given_name(), "good")


## What going up hurt did to the wounds they went up with: {worse: injury id or "", mark: id or ""}.
func _strain(h: HeroData, rng: DeterministicStream) -> Dictionary:
	var out: Dictionary = {"worse": "", "mark": ""}
	for id: String in raid_start[h.hero_id].get("wounds", []):
		if h.persistent_injuries.has(id) and rng.chance(Wounds.strain_risk(h, id)):
			out["worse"] = id
			var m: String = Wounds.worsen(h, id)
			out["mark"] = m if m != "" else out["mark"]
			say("%s's %s tore open on the way." % [h.given_name(), str(Wounds.row(id)["name"]).to_lower()], "bad")
	return out


## The Master asks somebody what they know of something, and lays a piece in front of somebody who has it wrong. See Inquiry.gd.
func ask_about(deed_id: int, id: String) -> Dictionary:
	return _practised(Inquiry.ask(self, deed_id, id), "talking")


func set_right(deed_id: int, id: String, piece: String) -> Dictionary:
	return _practised(Inquiry.put(self, deed_id, id, piece), "talking")


## Something the Master did that worked, see Mastery.
func _practised(r: Dictionary, craft: String) -> Dictionary:
	if r["ok"]:
		Mastery.did(self, craft)
	return r


## What somebody remembers of a school that is over, and somebody trying to put it together again. See Origins.gd.
func ask_school(lost_id: String, id: String) -> Dictionary:
	return _practised(Origins.recall(self, lost_id, id), "digging")


func try_school(lost_id: String, id: String, when: String, then: String) -> Dictionary:
	return _practised(Origins.put_together(self, lost_id, id, when, then), "digging")


func send_food(side: String) -> Dictionary:
	return Holdings.send(self, side)


func steer(land: int) -> Dictionary:
	return Course.steer(self, land)


## Somebody nobody called, from a world that still stands. Nobody when none does.
func walk_in() -> HeroData:
	var towns: Array[DimensionData] = atlas.filter(func(d: DimensionData) -> bool: return not collapsed.has(d.dimension_id))
	if towns.is_empty():
		return null
	var index: int = int(cursors.get("HERO", 0)) + 1
	cursors["HERO"] = index
	var h: HeroData = HeroCaller.villager(root, difficulty, index, atlas, towns[index % towns.size()].dimension_id, taken_names)
	_welcome(h)
	return h


## Out of a town that went dark under the island.
func up_the_ladder(town: DimensionData) -> HeroData:
	var index: int = int(cursors.get("HERO", 0)) + 1
	cursors["HERO"] = index
	var h: HeroData = HeroCaller.villager(root, difficulty, index, atlas, town.dimension_id, taken_names)
	_welcome(h)
	return h


func market_buy(good: String, n: int) -> Dictionary:
	return Undo.around(self, "what was bought", _market_buy.bind(good, n))


func _market_buy(good: String, n: int) -> Dictionary:
	return Market.buy(self, good, n)


func market_sell(good: String, n: int) -> Dictionary:
	return Undo.around(self, "what was sold", _market_sell.bind(good, n))


func _market_sell(good: String, n: int) -> Dictionary:
	return Market.sell(self, good, n)


## Who of them says something over the dead. Before the third day is out, see Burial.
func speak_for(dead: String, who: String) -> Dictionary:
	return Burial.speak_for(self, dead, who)


func strike_name(dead: String) -> Dictionary:
	return Burial.strike(self, dead)


func say_goodbye(id: String) -> Dictionary:
	return Selves.say_goodbye(self, id)


func read_diary(id: String) -> Dictionary:
	return Selves.read_diary(self, id)


func answer_question(id: String, n: int) -> Dictionary:
	return Selves.answer(self, id, n)


func name_place(dead: String, place: String) -> Dictionary:
	return Marking.name_place(self, dead, place)


## Once after each expedition that cost somebody. kind: "honours", "words" or "none".
func hold_funeral(kind: String) -> Dictionary:
	var row: Dictionary = Grief.funeral_row(kind)
	if row.is_empty() or report.is_empty() or (report["dead"] as Array).is_empty() or report.has("funeral"):
		return no("There is nobody to bury")
	if citadel.rations < float(row["rations"]):
		return no("Needs %d rations" % int(row["rations"]))
	Grief.hold(self, kind)
	for d: Dictionary in report["dead"]:
		Witness.funeral(self, d["id"])
	if kind == "honours":
		for d: Dictionary in report["dead"]:
			for h: HeroData in heroes:
				if (grief_for.get(h.hero_id, {}) as Dictionary).get("id", "") == d["id"]:
					h.remember({"kind": "funeral", "day": clock.day(), "who": str(d["name"]).get_slice(" ", 0), "who_id": d["id"]})
	report["funeral"] = kind
	return OK


# ------------------------------------------------------------------ gifts

## Every gift, with why it cannot be bought now in "locked" ("" when it can).
func gift_catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g: Dictionary in GiftEngine.table()["gifts"]:
		var row: Dictionary = g.duplicate()
		row["locked"] = "" if citadel.level("gifts") >= int(g["pavilion"]) else \
			"Needs the Gifting Pavilion" if int(g["pavilion"]) == 1 else "Needs the Gifting Pavilion, level %d" % int(g["pavilion"])
		out.append(row)
	return out


func give_gift(hero_id: String, gift_id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(hero_id)
	var g: Dictionary = {}
	for row: Dictionary in gift_catalog():
		if row["id"] == gift_id:
			g = row
	if h == null or g.is_empty():
		return no("Choose a person and a gift")
	if g["locked"] != "":
		return no(g["locked"])
	if h.last_gift_day == clock.day():
		return no("One gift a day. More than that looks like a bribe")
	if int(citadel.get(g["currency"])) < int(g["cost"]):
		return no("Needs %d %s" % [int(g["cost"]), str(g["currency"]).capitalize()])
	citadel.set(g["currency"], int(citadel.get(g["currency"])) - int(g["cost"]))
	Regard.gave(self)
	var r: Dictionary = GiftEngine.give(h, g, clock.day(), _next_stream("GIFT"))
	if r["reaction"] == "loved":
		h.remember({"kind": "gift", "day": clock.day(), "what": g["name"]})
	Talk.note(self, "gift" if r["reaction"] == "loved" else "gift_plain", h.hero_id, "", {"what": g["name"]})
	say(r["line"], "good" if r["reaction"] == "loved" else "plain")
	r["ok"] = true
	r["reason"] = ""
	return r


# ------------------------------------------------------------------ stones, wood and glass

## Whoever stands at the Composition Altar, or null.
func alchemist() -> HeroData:
	return _at_post("altar", "alchemy")


func _at_post(station: String, aptitude: String) -> HeroData:
	var best: HeroData = null
	for h: HeroData in heroes:
		if h.station == station and (best == null or int(h.artisan_aptitudes[aptitude]) > int(best.artisan_aptitudes[aptitude])):
			best = h
	return best


func composition_chance() -> float:
	return CompositionEngine.chance(alchemist(), citadel.level("altar"))


func can_compose() -> String:
	if busy() != "":
		return busy()
	if not citadel.built("altar"):
		return "The Composition Altar is not built yet"
	for e: String in CompositionEngine.ELEMENTS:
		if int(citadel.elements[e]) < 1:
			return "Needs one Lower %s Stone" % e.capitalize()
	return ""


## One of each goes in whether or not it works.
func compose_stone() -> Dictionary:
	if can_compose() != "":
		return no(can_compose())
	var p: float = composition_chance()
	for e: String in CompositionEngine.ELEMENTS:
		citadel.elements[e] = int(citadel.elements[e]) - 1
	var worked: bool = _next_stream("COMPOSE").chance(p)
	citadel.stones += int(worked)
	say("The stones took. One Attribute Stone." if worked else "The stones went grey and fell apart.", "good" if worked else "bad")
	return {"ok": true, "reason": "", "success": worked, "chance": p}


## Workshop goods, each with "locked" and who would make it in "maker".
func workshop_catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: Dictionary in Tables.table("workshop")["items"]:
		var row: Dictionary = i.duplicate()
		var hand: HeroData = _at_post("workshop", i["skill"])
		row["maker"] = hand.given_name() if hand != null else ""
		row["count"] = int(citadel.stock.get(i["id"], 0))
		row["locked"] = "The workshop is not built yet" if not citadel.built("workshop") else "Put someone in the workshop first" if hand == null else \
			"Needs %d Gold" % int(i["gold"]) if citadel.gold < int(i["gold"]) else \
			"Needs %d Scrap" % int(i["scrap"]) if citadel.scrap < int(i["scrap"]) else ""
		out.append(row)
	return out


## A good pair of hands makes a better bow, and now and then a second potion from the same pot.
func craft_item(id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	for i: Dictionary in workshop_catalog():
		if i["id"] != id:
			continue
		if i["locked"] != "":
			return no(i["locked"])
		citadel.gold -= int(i["gold"])
		citadel.scrap -= int(i["scrap"])
		var hand: HeroData = _at_post("workshop", i["skill"])
		var rng: DeterministicStream = _next_stream("CRAFT")
		var skill: float = float(hand.artisan_aptitudes[i["skill"]]) / 100.0
		hand.fatigue = minf(100.0, hand.fatigue + 8.0 / (1.0 + Neighbours.gives(citadel, "craft")))
		_learn_trade(hand, i["skill"], 4)
		if i["makes"] == "stock":
			var made: int = 1 + int(rng.chance(skill * 0.3 * citadel.power("workshop") + Neighbours.gives(citadel, "craft")))
			citadel.stock[id] = int(citadel.stock.get(id, 0)) + made
			return {"ok": true, "reason": "", "item": id, "count": made, "weapon": {}}
		var w: Dictionary = {
			"name": i["name"], "kind": i["makes"], "look": ForgeEngine.NAMES[i["makes"]][0], "mark": "Made by " + hand.given_name(),
			"quality": 1.05 + skill * 0.22 * citadel.power("workshop"), "maker": hand.hero_name, "history": "", "bosses": 0,
			"durability": 100.0, "effects": {},
		}
		if id == "shield_set":
			w["effects"] = {"damage_taken": -0.08}
			w["off"] = "off_kite"
		citadel.armory.append(w)
		return {"ok": true, "reason": "", "item": id, "count": 1, "weapon": w}
	return no("Nobody here can make that")


## Potions in the base. In the Tower they go through the combat shop.
func use_item(hero_id: String, item_id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(hero_id)
	if h == null:
		return no("They are gone")
	if int(citadel.stock.get(item_id, 0)) < 1:
		return no("There is none on the shelf")
	if Vows.fasts(self, h):
		return no(str(Vows.table()["no_draught"]).format({"who": h.given_name()}))
	match item_id:
		"calming_potion":
			if h.stress < 5.0:
				return no("%s is calm already" % h.given_name())
			h.add_stress(-25.0)
		"healing_potion":
			if h.persistent_injuries.is_empty():
				return no("Nothing to treat")
			_mend(h, 36.0, true)
			h.add_loyalty(2.0)
		_:
			return no("That is for the Tower")
	citadel.stock[item_id] = int(citadel.stock[item_id]) - 1
	return OK


## Work teaches the trade: a point of aptitude for every 20 hours.
func _learn_trade(h: HeroData, trade: String, hours: int = 1) -> void:
	var k: String = "hours_" + trade
	h.add_feat(k, hours)
	var tried: int = int(h.feats.get("tried_" + trade, 0))
	if tried < Appraisal.TRADE_HOURS:
		h.add_feat("tried_" + trade, hours)
		if tried + hours >= Appraisal.TRADE_HOURS and Appraisal.trade_news(h, trade) != "":
			say(Appraisal.trade_news(h, trade), "good")
	while int(h.feats[k]) >= 20:
		h.feats[k] = int(h.feats[k]) - 20
		h.artisan_aptitudes[trade] = mini(100, int(h.artisan_aptitudes.get(trade, 0)) + 1)


# ------------------------------------------------------------------ what is under the terraces

func ruin_state(id: String) -> Dictionary:
	return ruins.get(id, RuinEngine.fresh())


## What the people with shovels are at: the id of a ruin, "ward", "land", "clear" or "".
func crew_job() -> String:
	if Wards.site(citadel) > 0:
		return "ward"
	if _dig_site() != "":
		return _dig_site()
	return "land" if not Outland.site(citadel).is_empty() else "clear" if Garden.to_clear(citadel) >= 0 else ""


## The work is done. Whoever was at it puts the shovel down.
func crew_home() -> void:
	for o: HeroData in heroes:
		if o.station == "dig":
			o.station = "barracks"
			o.add_loyalty(3.0)


## Ground outside the old wall, see Outland. way: which corner of the wall it lies at.
func take_land(way: int) -> Dictionary:
	return Outland.start(self, way)


func use_land(which: int, use: String) -> Dictionary:
	return Outland.make(self, which, "" if use == "open" else use)


func restore_ward(ward: int) -> Dictionary:
	return Wards.start(self, ward)


func _dig_site() -> String:
	for id: String in ruins:
		if ruins[id]["state"] == RuinEngine.DIGGING:
			return id
	return ""


## {id, name, terrace, state, progress, cost, text, use, locked}. use says what use_ruin() would do now, locked why it cannot.
func ruin_sites() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in RuinEngine.table()["sites"]:
		var st: Dictionary = ruin_state(r["id"])
		var row: Dictionary = {"id": r["id"], "name": r["name"], "terrace": int(r["terrace"]), "state": st["state"], "cost": int(r["cost"]),
			"progress": clampf(float(st["labour"]) / float(r["labour"]), 0.0, 1.0), "text": r["text"], "use": "", "locked": ""}
		if st["state"] == RuinEngine.OPEN:
			row["use"] = _ruin_use(r["id"])
			row["locked"] = _ruin_problem(r["id"])
		out.append(row)
	return out


func start_dig(id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var r: Dictionary = RuinEngine.row(id)
	if r.is_empty():
		return no("There is nothing there")
	if ruin_state(id)["state"] != RuinEngine.BURIED:
		return no("That one is open already" if ruin_state(id)["state"] == RuinEngine.OPEN else "They are already digging there")
	if not Wards.open(citadel, int(r["terrace"])):
		return no("Nobody can get up to it. The stairs are broken")
	if crew_job() == "ward":
		return no("The crew is clearing the way up. One site at a time")
	if crew_job() == "land":
		return no("The crew is at the new wall. One site at a time")
	if _dig_site() != "":
		return no("One hole at a time")
	if citadel.gold < int(r["cost"]):
		return no("Needs %d Gold" % int(r["cost"]))
	citadel.gold -= int(r["cost"])
	var st: Dictionary = RuinEngine.fresh()
	st["state"] = RuinEngine.DIGGING
	ruins[id] = st
	Mastery.did(self, "digging", 3.0)
	say("Props and shovels bought. Send up to %d people to dig." % DIG_SLOTS)
	return OK


func _dig(h: HeroData, able: float) -> void:
	var id: String = _dig_site()
	if id == "":
		h.station = "barracks"
		return
	var st: Dictionary = ruins[id]
	st["labour"] = float(st["labour"]) + RuinEngine.labour_of(h, able) * HomeDimension.times(self, "dig") * (1.0 + Mastery.gives(self, "digging"))
	if float(st["labour"]) < float(RuinEngine.row(id)["labour"]):
		return
	st["state"] = RuinEngine.OPEN
	renown += int(Tables.economy("renown_ruin"))
	say("They have broken through. The %s is open." % RuinEngine.row(id)["name"], "good")
	crew_home()
	if id == "lost_forge":
		_read_plate()


func _read_plate() -> void:
	for kind: String in RuinEngine.plate_order(root):
		if not citadel.blueprints.has(kind):
			citadel.blueprints.append(kind)
			say("A plate from the old forge can be read again: %s." % RuinEngine.table()["blueprints"][kind]["name"], "good")
			return


func _ruin_use(id: String) -> String:
	match id:
		"bloodline_altar":
			return "Send one person in. It may wake what sleeps in them, and it hurts."
		"lost_forge":
			return "Clean another plate for %d Attribute Stone." % int(RuinEngine.table()["plate_stones"])
	return "Open a door for %d Attribute Stones. Someone is asleep behind it." % int(RuinEngine.table()["pod_stones"])


func _ruin_problem(id: String, h: HeroData = null) -> String:
	var t: Dictionary = RuinEngine.table()
	var st: Dictionary = ruin_state(id)
	if st["state"] != RuinEngine.OPEN:
		return "It is still buried"
	match id:
		"bloodline_altar":
			if clock.hours < int(st["rested_until"]):
				return "It has gone quiet. Try again in %d hours" % (int(st["rested_until"]) - clock.hours)
			if h != null and h.engraving_awake:
				return "Theirs is awake already"
			if h != null and h.feats.has("altar_dark"):
				return "It stayed dark for %s, and it will again" % h.given_name()
		"lost_forge":
			if citadel.blueprints.size() >= (t["blueprints"] as Dictionary).size():
				return "Every plate has been read"
			if citadel.stones < int(t["plate_stones"]):
				return "Needs %d Attribute Stone" % int(t["plate_stones"])
		"stasis_crypt":
			if int(st["uses"]) >= int(t["pods"]):
				return "Both doors are open. Nobody else is down there"
			if beds_left() < 1:
				return "Nowhere for them to sleep"
			if citadel.stones < int(t["pod_stones"]):
				return "Needs %d Attribute Stones" % int(t["pod_stones"])
	return ""


## {result: "awake"|"stirred"|"nothing"|"blueprint"|"survivor", hero?, kind?}
func use_ruin(id: String, hero_id: String = "") -> Dictionary:
	if busy() != "":
		return no(busy())
	if RuinEngine.row(id).is_empty():
		return no("There is nothing there")
	var h: HeroData = hero(hero_id)
	if id == "bloodline_altar" and h == null:
		return no("Choose who goes in")
	if _ruin_problem(id, h) != "":
		return no(_ruin_problem(id, h))
	var t: Dictionary = RuinEngine.table()
	var st: Dictionary = ruins[id]
	st["uses"] = int(st["uses"]) + 1
	var out: Dictionary = {"ok": true, "reason": "", "result": ""}
	match id:
		"bloodline_altar":
			st["rested_until"] = clock.hours + int(t["altar_rest_hours"])
			h.add_stress(22.0)
			h.add_sanity(-3.0)
			if h.dormant_engraving == "":
				h.trait_known = true
				h.add_feat("altar_dark")
				out["result"] = "nothing"
				say((["The altar stayed dark for {who}. There is nothing in there but {who}.", "{who} came back up and said it was a cellar.",
					"{who} stood in there until the lamp went out. Nothing answered."][int(st["uses"]) % 3] as String).format({"who": h.given_name()}))
			else:
				var p: float = float(t["altar_chance"]) + float(t["altar_step"]) * int(h.feats.get("altar_visits", 0))
				h.add_feat("altar_visits")
				out["result"] = "awake" if _try_attune(h, p, _next_stream("DIG_USE")) else "stirred"
		"lost_forge":
			citadel.stones -= int(t["plate_stones"])
			_read_plate()
			out["result"] = "blueprint"
			out["kind"] = citadel.blueprints[-1]
		"stasis_crypt":
			citadel.stones -= int(t["pod_stones"])
			var index: int = int(cursors.get("HERO", 0)) + 1
			cursors["HERO"] = index
			var woken: HeroData = HeroCaller.sleeper(root, int(st["uses"]), index, home["world"], taken_names)
			_welcome(woken)
			say("%s sat up, looked at the sky, and asked how long. Nobody answered." % woken.given_name(), "good")
			out["result"] = "survivor"
			out["hero"] = woken
	return out


## Why this person cannot go down to that depth now, their own no included, or "". See AltarDescent.
func seek_problem(id: String, depth: String) -> String:
	var h: HeroData = hero(id)
	if h == null:
		return "Choose who goes down"
	if AltarDescent.depth(depth).is_empty():
		return "There is no such place"
	if busy() != "":
		return busy()
	if h.engraving_awake:
		return "Theirs is awake already"
	if _ruin_problem("bloodline_altar") != "":            # asked without them: dark on the steps says nothing about further down
		return _ruin_problem("bloodline_altar")
	return AltarDescent.refusal(h, depth)


func seek_engraving(id: String, depth: String) -> Dictionary:
	var why: String = seek_problem(id, depth)
	if why != "":
		return no(why)
	ruins["bloodline_altar"]["uses"] = int(ruins["bloodline_altar"]["uses"]) + 1
	ruins["bloodline_altar"]["rested_until"] = clock.hours + int(AltarDescent.rules()["rest_hours"])
	var out: Dictionary = AltarDescent.go(self, hero(id), depth, _next_stream("ENGRAVE"))
	_read_pages()
	note_openings()
	return OK.merged(out)


# ------------------------------------------------------------------ who lives where, and who is watching

## People on a terrace, against the beds there.
func terrace_free(terrace: int) -> int:
	var n: int = citadel.terrace_beds(terrace)
	for h: HeroData in heroes:
		n -= int(h.terrace == terrace)
	return n


## Keeps an eye on one of them, or no longer: see Arcs.
func follow(hero_id: String) -> Dictionary:
	if hero(hero_id) == null:
		return no("They are not here")
	Arcs.follow(self, "" if Arcs.followed(self) == hero_id else hero_id)
	return OK


func assign_terrace(hero_id: String, terrace: int) -> Dictionary:
	return Undo.around(self, "%s moving house" % _called(hero_id), _assign_terrace.bind(hero_id, terrace))


func _assign_terrace(hero_id: String, terrace: int) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(hero_id)
	if h == null:
		return no("They are gone")
	if terrace < 1 or terrace > 3:
		return no("There are three terraces")
	if h.terrace == terrace:
		return OK
	if not Wards.open(citadel, terrace):
		return no("The %s is still a ruin" % CitadelState.terrace_row(terrace)["name"])
	if terrace == 3 and not citadel.built("quarters"):
		return no("The Vanguard Quarters are not built yet")
	if terrace > 1 and terrace_free(terrace) < 1:
		return no("No room left on the %s" % CitadelState.terrace_row(terrace)["name"])
	var before: int = h.terrace
	var down: bool = terrace < before
	h.terrace = terrace
	# A better bed is good news once. Otherwise carrying somebody up in steps and down in one go washes the fear off them
	var first: bool = terrace > int(h.feats.get("best_terrace", 1))
	if down:
		h.add_loyalty(-9.0)
		h.add_stress(6.0)
	elif first:
		h.add_loyalty(4.0)
		h.add_stress(-4.0)
	h.feats["best_terrace"] = maxi(maxi(terrace, before), int(h.feats.get("best_terrace", 1)))
	if down:
		say("%s carried their things back down the stairs. Everyone found somewhere else to look." % h.given_name(), "bad")
	return OK


## What has been found out about somebody so far. See Appraisal.read().
func appraise(hero_id: String) -> Dictionary:
	var h: HeroData = hero(hero_id)
	return Appraisal.read(h, _anomaly_watching(h)) if h != null else {}


func _anomaly_watching(h: HeroData) -> bool:
	return heroes.any(func(o: HeroData) -> bool: return o.is_anomaly and o != h and o.station in ["barracks", "yard", "arena"])


## Ids of rookies the Self-Aware Anomaly has marked: a high ceiling, or an Engraving still asleep.
## The Anomaly has to be in the courtyard, the yard or the arena to look at anyone.
func appraisal_eye() -> Array[String]:
	var out: Array[String] = []
	var watcher: HeroData = null
	for h: HeroData in heroes:
		if h.is_anomaly and h.station in ["barracks", "yard", "arena"]:
			watcher = h
	if watcher == null:
		return out
	for h: HeroData in heroes:
		if h != watcher and h.star_rank <= 2 and (h.growth_ceiling - h.star_rank >= 3 or (h.dormant_engraving != "" and not h.engraving_awake)):
			out.append(h.hero_id)
	return out


func rankings() -> Array[Dictionary]:
	return RivalMasters.board(root, clock.day(), "You", renown, rivals.get("more", {}))


func my_rank() -> int:
	for r: Dictionary in rankings():
		if r["you"]:
			return r["rank"]
	return RivalMasters.COUNT + 1


func rank_of(who: String) -> int:
	for r: Dictionary in rankings():
		if r["name"] == who and not r["you"]:
			return r["rank"]
	return 0


## What the other Masters did in the last days, newest first. See RivalLife.news().
func rival_news(days: int = 7) -> Array[Dictionary]:
	return RivalLife.news(self, days)


## The Trainee Dispatch contract on the table. See TraineeDispatch.offer().
func dispatch_offer() -> Dictionary:
	return TraineeDispatch.offer(self)


func dispatch_trainee(id: String) -> Dictionary:
	return no(busy()) if busy() != "" else TraineeDispatch.dispatch(self, id)


## Takes somebody off the roster who is alive and somewhere else. Their weapon goes with them, and whoever loved them stays.
func send_away(h: HeroData, rival: String, doctrine: String) -> void:
	var friends: Array[String] = bonds.bonded_partners(h.hero_id)
	Deeds.note(self, "sent_away", [h.hero_id], {"by": rival})
	sent_away.append({"id": h.hero_id, "name": h.hero_name, "rival": rival, "doctrine": doctrine, "day": clock.day(),
		"friend": friends[0] if not friends.is_empty() else "", "wrote": false, "hero": h.to_dict()})
	RivalLife.joined(self, h, rival)
	_remove(h)
	for id: String in friends:
		var o: HeroData = hero(id)
		if o != null:
			o.add_stress(12.0)
			o.add_loyalty(-8.0)
			Grief.mourn(self, o, h, "squad", "gone")
	bonds.forget(h.hero_id)


## The fairy's own view of a squad, before the door opens. See FairyVoice.advice().
func squad_advice(floor_num: int, squad: Array[String]) -> Array[String]:
	var out: Array[String] = FairyVoice.advice(self, floor_num, squad)
	if Strike.warns(self):            # a fact, so it is said on any seed
		out.push_front(str(Strike.table()["text"]["warn"]))
	return out


## Lets her say something about what just happened, and remembers that she did.
func fairy_says(moment: String, tone: String = "plain") -> String:
	var words: String = FairyVoice.line(self, moment)
	if words != "":
		_note_event({"id": "fairy " + moment, "subject": ""})
		say(words, tone)
	return words


## Surplus stones go to another Master for gold. The price moves every day.
func stone_price() -> int:
	return RivalMasters.stone_price(root, clock.day())


func sell_stones(count: int = 1) -> Dictionary:
	return Undo.around(self, "stones sold", _sell_stones.bind(count))


func _sell_stones(count: int = 1) -> Dictionary:
	if busy() != "":
		return no(busy())
	if count < 1 or citadel.stones < count:
		return no("Not that many stones")
	citadel.stones -= count
	citadel.gold += count * stone_price()
	return {"ok": true, "reason": "", "gold": count * stone_price()}


# ------------------------------------------------------------------ the irreversible things

func _panic_scale() -> float:
	return 1.25 if difficulty != "Standard" else 1.0


func synthesis_forecast(host: HeroData, fodder: HeroData) -> Dictionary:
	var f: Dictionary = SynthesisEngine.forecast(host, fodder, bonds)
	f["panic"] = float(f["panic"]) * _panic_scale()
	return f


## Why these two cannot go on the Pad, or nothing.
func synthesis_problem(host: HeroData, fodder: HeroData) -> String:
	if House.bars(citadel, "synthesis"):
		return "Your own rule forbids it"
	if busy() != "":
		return busy()
	if host == null or fodder == null or host == fodder:
		return "Choose two different people"
	if fodder.feats.has("levied"):
		return "The Pad does not take levies"      # they are free, so this would be free power
	if fodder.guarded:
		return "%s is protected. You can lift that on their page" % fodder.given_name()
	return ""


func commit_synthesis(host_id: String, fodder_id: String) -> Dictionary:
	return synthesize(host_id, [fodder_id] as Array[String])


## What several at once would give and cost: exactly the sum of doing it one after the other.
func synthesize_forecast(host: HeroData, gone: Array[HeroData]) -> Dictionary:
	var out: Dictionary = {}
	var after: HeroData = HeroData.from_dict(host.to_dict())         # somebody who is grown in the middle of it learns nothing from the rest
	for fodder: HeroData in gone:
		var f: Dictionary = SynthesisEngine.forecast(after, fodder, bonds)
		f["panic"] = float(f["panic"]) * _panic_scale()
		after.gain_xp(int(f["xp"]))
		if out.is_empty():
			out = f
			continue
		for k: String in SynthesisEngine.STATS:
			for n: int in 2:
				out["stats"][k][n] += f["stats"][k][n]
		for k: String in ["xp", "sanity", "panic"]:
			out[k] += f[k]
		out["harmonised"] = out["harmonised"] or f["harmonised"]
		for x: String in f["traits"]:
			if not (out["traits"] as Array).has(x):
				(out["traits"] as Array).append(x)
	return out


## Why these cannot go on the Pad together, or nothing.
func synthesize_problem(host: HeroData, gone: Array[HeroData]) -> String:
	if gone.size() > SynthesisEngine.AT_ONCE:
		return "The Pad takes %d at a time" % SynthesisEngine.AT_ONCE
	for i: int in gone.size():
		if gone.find(gone[i]) != i:
			return "Nobody can be used up twice"
		var why: String = synthesis_problem(host, gone[i])
		if why != "":
			return why
	return "" if not gone.is_empty() else synthesis_problem(host, null)


## Everybody on the list is spent on the one who stays, one after the other, at the price each of them always had. All of them or nobody.
func synthesize(host_id: String, fodder_ids: Array[String]) -> Dictionary:
	var host: HeroData = hero(host_id)
	var gone: Array[HeroData] = []
	for id: String in fodder_ids:
		gone.append(hero(id))
	var why: String = synthesize_problem(host, gone)
	if why != "":
		return no(why)
	Revolt.broke(self, "revolt_pad")
	FairyWish.broke(self, "pad")
	var each: Array[Dictionary] = []
	for fodder: HeroData in gone:
		each.append(_use_up(host, fodder))
	fairy_says("synthesis", "bad")
	var out: Dictionary = each[-1].duplicate(true)
	for r: Dictionary in each.slice(0, -1):
		for k: String in SynthesisEngine.STATS:
			out["stats"][k] += r["stats"][k]
		for k: String in ["share", "xp", "levels", "sanity", "panic"]:
			out[k] += r[k]
		for k: String in ["trait", "fragment", "note"]:
			if out[k] == "":
				out[k] = r[k]
	out["share"] = float(out["share"]) / each.size()
	out["each"] = each
	out["ok"] = true
	out["reason"] = ""
	return out


func _use_up(host: HeroData, fodder: HeroData) -> Dictionary:
	Reading.seen(self, "pad", false, heroes.map(func(o: HeroData) -> String: return o.hero_id))
	var result: Dictionary = SynthesisEngine.commit(host, fodder, bonds, _next_stream("SYNTHESIS"), _panic_scale())
	_strip(fodder)
	memorial.record_death(fodder, world_of(fodder).world_name, clock.day(), "Synthesised into " + host.hero_name, 0, {"way": "pad", "into": host.hero_id}.merged(Grief.remembered(self, fodder, host)))
	var friends: Array[String] = bonds.bonded_partners(fodder.hero_id)
	Deeds.note(self, "synthesis", [fodder.hero_id], {"to": [host.hero_id]})      # while their friends are still their friends
	_remove(fodder)
	citadel.lobby_panic = clampf(citadel.lobby_panic + float(result["panic"]), 0.0, 100.0)
	for o: HeroData in heroes:
		if o == host:
			continue
		var close: bool = friends.has(o.hero_id)
		o.add_stress(float(result["panic"]) * (1.0 if close else 0.5))
		o.add_loyalty(-28.0 if close else -8.0)
		o.add_sanity(-10.0 if close else -2.0)
		if close:
			Grief.mourn(self, o, fodder, "friend")
	bonds.forget(fodder.hero_id)
	say("%s went into the Synthesis Pad. %s came out." % [fodder.given_name(), host.given_name()], "bad")
	if result["trait"] != "":
		say("%s has a new habit. It used to be %s's." % [host.given_name(), fodder.given_name()])
	if result["note"] == "Ego Fracture":
		haunted[host.hero_id] = {"name": fodder.given_name(), "nights": 12}
		say("%s answers to two names now." % host.given_name(), "bad")
	result["id"] = fodder.hero_id
	result["name"] = fodder.given_name()
	return result


## with: what they take along, words of StarRoad with spaces between, "" for nothing.
func start_promotion(id: String, with: String = "") -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are gone")
	var why: String = PromotionEngine.problem(h, citadel.stones)
	if why != "":
		return no(why)
	if Ties.refusal(self, h) != "":          # nothing is changed by a no: a server only hears of what was done
		return no("%s says no. \"%s\"" % [h.given_name(), Ties.refusal(self, h)])
	var along: PackedStringArray = with.split(" ", false)
	why = StarRoad.problem(self, h, along)
	if why != "":
		return no(why)
	citadel.stones -= StarRoad.cost(h, along)
	if along.has(StarRoad.BLANK):
		ways["blank"] = StarRoad.count(self, "blank") - 1
		h.growth_ceiling = h.star_rank + 1
	trial = PromotionEngine.run(h, world_of(h), _next_stream("PROMOTION"), StarRoad.steadier(along))
	trial["oil"] = along.has(StarRoad.OIL)      # only burnt if it comes to that
	trial["name"] = h.hero_name
	trial["visual"] = h.visual.duplicate()
	trial["rooms"] = Depths.rooms(self, h)
	if trial["success"]:
		var before: int = Recollection.open_count(h)
		PromotionEngine.ascend(h)
		if Recollection.open_count(h) > before:
			trial["recall"] = Recollection.line(h, world_of(h), Recollection.open_count(h) - 1)
		h.remember({"kind": "promoted", "day": clock.day(), "star": h.star_rank})
		trial["star"] = h.star_rank
		trial["visual_after"] = h.visual.duplicate()
		renown += int(Tables.economy("renown_star")) * h.star_rank
		var second: HeroData = hero(bonds.rival_of(h.hero_id))
		if second != null:
			second.add_stress(8.0)
			trial["rival"] = second.given_name()
		trial["engraving"] = EngravingData.find(h.dormant_engraving).display_name if h.engraving_awake else ""
	else:
		trial["star"] = h.star_rank
		trial["inside"] = true           # nobody knows yet, and there is still somebody to be found, see conclude_promotion()
	return {"ok": true, "reason": "", "trial": trial}


## The one thing the Master may say to somebody in there, see Depths.
func speak_in_chamber(word: String) -> Dictionary:
	var why: String = Depths.problem(trial, word)
	if why != "":
		return no(why)
	Depths.say(trial, word, hero(trial["hero_id"]))
	return {"ok": true, "reason": ""}


## One room of the dark is behind them, and the Master's light was on what was real in it, or not. See Depths.
func face_room(room: int, found: bool) -> Dictionary:
	var why: String = Depths.room_problem(trial, room)
	if why != "":
		return no(why)
	Depths.face(trial, room, found, hero(trial["hero_id"]))
	return {"ok": true, "reason": ""}


## Whoever the chamber would have kept: gone, or, when somebody lit the whole way for them, back as they were.
func _out_of_the_dark(t: Dictionary, h: HeroData) -> void:
	if Depths.lit_out(t):
		t["back"] = true
		if not Depths.all_faced(t):
			ways["oil"] = maxi(0, StarRoad.count(self, "oil") - 1)
			t["burnt"] = true
		h.add_stress(float(Depths.table()["back"]["stress"]))
		h.remember({"kind": "came_out", "day": clock.day()})
		return
	memorial.record_death(h, world_of(h).world_name, clock.day(), "Did not come out of the Promotion Chamber", 0,
		{"way": "chamber", "how": "The doors opened on an empty room.", "mourners": _grieve(h, ""),
			"unfinished": "" if Nature.goal_done(h) else str(Nature.goal(h)["left"]), "bed": h.terrace})
	Deeds.note(self, "chamber", [h.hero_id])
	Nature.inherit(self, h)
	Mornings.buried(self, h)
	leave_things(h)
	_remove(h)
	bonds.forget(h.hero_id)


## Called when the doors open on screen. The result was fixed and saved when they closed.
func conclude_promotion() -> Dictionary:
	if trial.is_empty():
		return no("The chamber is empty")
	var t: Dictionary = trial
	trial = {}
	var h: HeroData = hero(t["hero_id"])
	if t.get("inside", false) and h != null:
		_out_of_the_dark(t, h)
		h = hero(t["hero_id"])
	var back: bool = t.get("back", false)
	if t["success"] and h != null:
		Deeds.note(self, "promoted", [h.hero_id], {"what": str(int(t["star"]))})
		AfterStar.promoted(self, h)
	EventBus.promotion_completed.emit(h, t["success"], t["star"])
	say(("%s walked out with a new star." if t["success"] else "%s walked out. No star, but they walked out." if back else "The doors opened on an empty room. %s is gone.") % t["name"],
		"good" if t["success"] or back else "bad")
	if t.get("rival", "") != "":
		say("%s heard about it before the doors were shut again, and has gone to practise." % t["rival"])
	_read_pages()
	if not back:
		fairy_says("promotion_ok" if t["success"] else "promotion_lost", "good" if t["success"] else "bad")
	note_openings()
	return {"ok": true, "reason": "", "trial": t}


## A formal bout. Any two people, no quarrel needed. What they really are shows in the arena.
func spar(a_id: String, b_id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	if not citadel.built("arena"):
		return no("The Sparring Arena is not built yet")
	var a: HeroData = hero(a_id)
	var b: HeroData = hero(b_id)
	if a == null or b == null or a == b:
		return no("Choose two different people")
	for h: HeroData in [a, b]:
		if not h.persistent_injuries.is_empty():
			return no("%s is hurt" % h.given_name())
		if h.fatigue > 75.0:
			return no("%s is too tired" % h.given_name())
		if int(h.feats.get("spar_day", 0)) == clock.day():
			return no("%s has already fought today" % h.given_name())
	var known: Array = [a.trait_known, b.trait_known]
	var feud: bool = bonds.feuding(a_id, b_id)
	var rivals: bool = bonds.rival_of(a_id) == b_id
	var r: Dictionary = _fight_duel(a, b, false)
	var xp: int = roundi(45.0 * citadel.power("arena") * (1.5 if rivals else 1.0) * (1.0 + Neighbours.gives(citadel, "drill")) * (1.0 + Mastery.gives(self, "training")))
	r["friends_now"] = bonds.bout(a, b)
	r["revealed"] = []
	for i: int in 2:
		var h: HeroData = [a, b][i]
		h.gain_xp(xp)
		h.fatigue = minf(100.0, h.fatigue + 18.0)
		h.feats["spar_day"] = clock.day()
		h.add_composure(0.5)
		if not known[i]:
			h.trait_known = true
			r["revealed"].append(h.hero_id)
	var won: HeroData = hero(r["winner"])
	var lost: HeroData = b if won == a else a
	r["xp"] = xp
	Mastery.did(self, "training")
	if won.star_rank < lost.star_rank:
		won.add_loyalty(6.0)
		won.add_stress(-6.0)
		say("%s put %s on the sand, one star against %d. %s Nobody downstairs will talk about anything else." % [won.given_name(), lost.given_name(), lost.star_rank, r["decided"]], "good")
	else:
		bonds.spend_time(a, b, 8.0)
		say("%s beat %s in the arena. %s They shook hands%s" % [won.given_name(), lost.given_name(), r["decided"], ", which is new." if feud else "."])
	return r


## Somebody who has stopped goes up once more, because you asked.
func ask_back(id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are not here")
	if Enough.back_problem(h) != "":
		return no(Enough.back_problem(h))
	Enough.ask_back(self, h)
	return OK


func duel(a_id: String, b_id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var a: HeroData = hero(a_id)
	var b: HeroData = hero(b_id)
	if a == null or b == null or not bonds.feuding(a_id, b_id):
		return no("They have nothing to settle")
	return _fight_duel(a, b)


## What each thing multiplies somebody's chance in a bout by. "skill" is what they are on a good day.
func _duel_form(h: HeroData) -> Dictionary:
	var d: Dictionary = Tables.table("bonds")["duel"]
	var grades: int = 0
	for id: String in h.persistent_injuries:
		grades += h.wound_grade(id)
	return {
		"skill": h.strength + h.dexterity + h.stamina + h.level * 1.5 + h.skill_level(h.main_skill()) * 2.0,
		"composure": 1.0 + (h.composure - 50.0) * float(d["composure"]),
		"fatigue": 1.0 - float(d["tired"]) * h.fatigue / 100.0,
		"wounds": maxf(0.3, 1.0 - float(d["wound"]) * grades),
	}


## The thing that told most in the winner's favour, as a sentence.
func _decided(won: HeroData, lost: HeroData, mine: Dictionary, theirs: Dictionary) -> String:
	var best: String = ""
	var top: float = 1.02                # less than 2% either way decides nothing
	for k: String in mine:
		var edge: float = float(mine[k]) / float(theirs[k])
		if edge > top:
			top = edge
			best = k
	match best:
		"skill":
			return "%s is simply the better fighter." % won.given_name()
		"composure":
			return "%s kept a cooler head." % won.given_name()
		"fatigue":
			return "%s was too tired to keep it up." % lost.given_name()
		"wounds":
			return "%s was already hurt." % lost.given_name()
	return "It could have gone either way."


func _fight_duel(a: HeroData, b: HeroData, in_yard: bool = true) -> Dictionary:
	var rng: DeterministicStream = _next_stream("DUEL")
	var fa: Dictionary = _duel_form(a)
	var fb: Dictionary = _duel_form(b)
	var sa: float = fa.values().reduce(func(x: float, y: float) -> float: return x * y, 1.0)
	var sb: float = fb.values().reduce(func(x: float, y: float) -> float: return x * y, 1.0)
	var won: HeroData = a if rng.chance(sa / (sa + sb)) else b
	var lost: HeroData = b if won == a else a
	var why: String = _decided(won, lost, fa if won == a else fb, fb if won == a else fa)
	won.add_stress(-6.0)
	lost.add_stress(8.0)
	won.gain_xp(25)
	lost.gain_xp(25)
	if rng.chance(0.3 if in_yard else 0.08):
		lost.add_injury("deep_gash", Wounds.SERIOUS if in_yard else Wounds.LIGHT, "%s, in the %s" % [won.given_name(), "yard" if in_yard else "arena"])
	bonds.settle(a.hero_id, b.hero_id)
	Talk.note(self, "duel" if in_yard else "spar", won.hero_id, lost.hero_id)
	if in_yard:
		say("%s and %s fought it out in the yard. %s won: %s They will stand in one line now." % [a.given_name(), b.given_name(), won.given_name(), why], "feud")
		Hearth.sorry(self, won.hero_id, "fought", 0, b.hero_id if won == a else a.hero_id)
	return {"ok": true, "reason": "", "winner": won.hero_id, "decided": why}


# ------------------------------------------------------------------ the Tower

func highest_open_floor() -> int:
	return mini(floors_cleared + 1, TowerGenerator.top_floor())


## Who will not go, and why: {hero_id: tag}. Empty means the squad can leave.
func squad_objections(squad: Array[String], leader_id: String) -> Dictionary:
	var out: Dictionary = {}
	var leader: HeroData = hero(leader_id)
	for id: String in squad:
		var tag: String = Revolt.refuses(self, hero(id))
		if tag == "":
			tag = Psyche.refuses_deployment(hero(id))
		if tag == "" and Strike.out(self, id):
			tag = "[On strike]"
		if tag != "":
			out[id] = tag
	if leader != null and leader.loyalty >= 75.0:
		return out        # a leader they respect can keep two enemies in line
	for i: int in squad.size():
		for j: int in range(i + 1, squad.size()):
			if bonds.feuding(squad[i], squad[j]):
				out[squad[j]] = Psyche.SWORN_ENEMY
	return out


## The floor as the Tactical Post knows it. Ambushes are only on the map when someone who has seen a
## hundred floors reads it: the Self-Aware Anomaly, leading.
func floor_preview(floor_num: int, leader_id: String = "", mission: String = "", two_stairs: bool = false) -> FloorBlueprint:
	var bp: FloorBlueprint = TowerGenerator.blueprint(root, floor_num, difficulty, floor_num <= floors_cleared, mission, tower_air, Wild.mood(self, floor_num, mission), maps and not two_stairs)
	var leader: HeroData = hero(leader_id)
	if bp != null and (leader == null or not leader.is_anomaly):
		bp.enemy_squad_definitions.assign(bp.enemy_squad_definitions.filter(func(w: Dictionary) -> bool: return not w["ambush"]))
	if bp != null and mission == "" and maps and not two_stairs and Twists.known(self, floor_num) != "":
		bp.intro = "%s %s" % [bp.intro, Twists.known(self, floor_num)]
	return bp


func _plan_problem(plan: Dictionary, squad: Array[String]) -> String:
	if plan.is_empty():
		return ""
	if not citadel.built("tactics"):
		return "Plans need the Tactical Post"
	for g: Dictionary in plan.get("groups", []):
		for id: String in g["heroes"]:
			if not squad.has(id):
				return "The plan names someone who is not going"
	return ""


## What each of them would carry into this fight, see Bearing.
func _sways(floor_num: int, people: Array[HeroData], leader_id: String = "") -> Dictionary:
	var squad: Array = people.map(func(h: HeroData) -> String: return h.hero_id)
	var out: Dictionary = {}
	for h: HeroData in people:
		out[h.hero_id] = Bearing.sway(self, h, squad, floor_num, leader_id)
		var ways: Dictionary = Habits.for_fight(h, Drill.known_by(h, people))
		if not ways.is_empty():
			out[h.hero_id]["ways"] = ways
	return out


## Why somebody will fight differently just now, ready to show: "Grieving Tomas: slower to obey, more afraid".
## Give the squad being picked to see what going together would add.
func reasons(hero_id: String, squad: Array[String] = [], floor_num: int = 0, leader_id: String = "") -> Array[String]:
	var h: HeroData = hero(hero_id)
	var out: Array[String] = []
	if h != null:
		for part: Dictionary in Bearing.parts(self, h, squad, floor_num, leader_id):
			out.append(part["text"])
	return out


func _set_up_raid(floor_num: int, people: Array[HeroData], leader_id: String, stream: String, plan: Dictionary, side: String, mission: String = "", two_stairs: bool = false, hard: bool = false) -> void:
	orders.clear()
	mastery.erase("calls")
	raid = CombatSimulator.new()
	raid.minds = _next_stream("MINDS")
	raid.ctl.tactics_level = citadel.level("tactics")
	raid.mood = Wild.mood(self, floor_num, mission) if stream == "RAID" else Lore.mood(self, floor_num, mission)
	var bp: FloorBlueprint = TowerGenerator.blueprint(root, floor_num, difficulty, floor_num <= floors_cleared, mission, tower_air, raid.mood, maps and not two_stairs)
	raid.setup(StarRoad.harden(bp) if hard else bp, people, leader_id, bonds,
		difficulty, _next_stream(stream), memorial.grief_factor(), plan, side, _sways(floor_num, people, leader_id))
	raid.mind["lessons"] = memorial.lessons()
	if hard:
		raid.mind["hard"] = true
	if stream == "RAID" and int(hearth.get("council", 0)) == floor_num:          # they talked about it at the fire, see Scenes
		raid.mind["council"] = true
		hearth.erase("council")
	raid.mind.merge(Drill.for_fight(people))
	var folk: Dictionary = Folk.for_fight(self, floor_num)
	if not folk.is_empty():
		raid.mind["folk"] = folk
	Stolen.bring(self, raid, floor_num)
	if stream == "RAID":
		Nemesis.wait_for(self, mission)
		Grudge.wait_for(self, mission)
		BossMemory.wait_for(self, mission)
		RiftRaidManager.wait_for(self)
		LeftBehind.wait_for(self, mission)
		Taken.wait_for(self, mission)
		Cache.wait_for(self, mission)
		Marking.hush(self, people)
		Selves.ready(self, people)
		for h: HeroData in people:
			Ties.ordered(self, h, "tower", {"floor": floor_num})
		Ground.lay(self)
		Wild.lay(self)
		Twists.lay(self, mission)
		BossWays.lay(self, mission)
		Surprise.lay(self, mission)
		Theirs.lay(self, mission)
		Oddities.lay(self, mission)
		Pairs.bring(self)
		Pot.bring(self)
		Errands.wait_for(self, mission)
		Keepers.wait_for(self, mission)
		if Turn.fits(raid.bp) and raid.twist.is_empty():
			Turn.draw(raid, _next_stream("TURN"))
		Mercy.remember(self, DeterministicStream.derive(root, "MERCY", int(cursors["RAID"])))
		Parley.lay(self)
		Vows.bring(self)
		Echo.wait_for(self, mission)
		WayBack.lay(self, mission)
		Salin.lay(self)
	Trace.lay(raid, traces)


## A practice fight on copies of real people. Nobody dies of it. side is who the Master commands.
func start_mock(floor_num: int, squad: Array[String], leader_id: String, plan: Dictionary = {}, side: String = "heroes") -> Dictionary:
	if busy() != "":
		return no(busy())
	if not citadel.built("tactics"):
		return no("The Tactical Post is not built yet")
	if floor_num > highest_open_floor() or floor_num < 1:
		return no("Nobody has seen that floor yet")
	if squad.is_empty() or squad.size() > 5:
		return no("Choose one to five people")
	if side != "heroes" and side != "monsters":
		return no("Choose a side")
	if _plan_problem(plan, squad) != "":
		return no(_plan_problem(plan, squad))
	var people: Array[HeroData] = []
	mock = {"side": side, "people": []}
	for id: String in squad:
		var h: HeroData = hero(id)
		if h == null or squad.count(id) > 1:
			mock = {}
			return no("Someone on that list is not here")
		people.append(HeroData.from_dict(h.to_dict()))
		mock["people"].append(h.to_dict())
	raid_squad.assign(squad)
	raid_start = {}
	_set_up_raid(floor_num, people, leader_id, "MOCK", plan, side)
	return OK


## The last expedition once more from a moment of it, with the Master free to do otherwise. Practice: on copies, for nothing.
func fight_from(ticks: int) -> Dictionary:
	if busy() != "":
		return no(busy())
	if not Rewatch.ready(self):
		return no("There is no fight to go back to")
	if ticks < 0 or ticks >= int(last_fight["end"]["ticks"]):
		return no("It was over by then")
	var sim: CombatSimulator = Rewatch.open(self)
	while sim.ticks < ticks and sim.outcome == "":
		sim.tick()
	if sim.outcome != "":
		return no("It was over by then")
	sim.replaying = false
	sim.log.clear()
	sim.log_at = 0
	sim.mock = true
	sim.mock_side = "heroes"
	mock = {"side": "heroes", "people": (last_fight["people"] as Array).duplicate(true), "again": true}
	raid = sim
	raid_start = {}
	raid_squad.clear()
	for u: CombatUnit in sim.units:
		if u.hero != null and u.team == 0:
			raid_squad.append(u.hero.hero_id)
	return OK


## Ends the account well: everybody goes home. See GoingHome.
func close_house() -> Dictionary:
	return GoingHome.close(self)


## The floor that is the same for everybody this week, with five people who are lent. week: see Weekly.number.
func start_weekly(week: int) -> Dictionary:
	if Weekly.problem(self, week) != "":
		return no(Weekly.problem(self, week))
	Weekly.begin(self, week)
	return OK


## Ends a practice fight. Once a day it teaches something, and a thoughtful leader respects being asked.
func _finish_mock() -> Dictionary:
	var side: String = mock["side"]
	var held: bool = raid.outcome == "clear"
	var won: bool = held == (side == "heroes")
	var r: Dictionary = {"mock": true, "side": side, "won": won, "floor": raid.bp.floor_number, "floor_name": raid.bp.floor_name,
		"outcome": raid.outcome, "first_clear": false, "seconds": raid.time, "timeline": raid.timeline.duplicate(true), "dead": [],
		"survivors": raid_squad.duplicate(), "injured": {}, "relics": [], "gains": {}, "rows": []}
	Weekly.ends(self, r)
	var fresh: bool = last_mock_day != clock.day() and not mock.has("week") and not mock.has("again")
	if not mock.has("week") and not mock.has("again"):
		Mastery.fought(self)
		Mastery.rehearsed(self, raid.bp.floor_number)
		last_mock_day = clock.day()
	for u: CombatUnit in raid.units:
		if u.hero == null:
			continue
		var h: HeroData = hero(u.hero.hero_id)
		if h == null:
			continue
		var trust: float = 0.0
		if fresh:
			h.add_composure(0.6)
			if u.leader and (h.taste == "Scholarly" or h.has_trait("Cautious") or int(h.artisan_aptitudes.get("tactics", 0)) >= 50):
				trust = 6.0 if won else 3.0
				h.add_loyalty(trust)
		r["rows"].append({"id": h.hero_id, "name": h.given_name(), "xp": 0, "levels": 0, "kills": u.hero.kills - h.kills,
			"stress_from": h.stress, "stress_to": h.stress, "injury": "", "damage": roundi(u.damage_dealt), "helped": roundi(u.helped), "loyalty": trust, "fell": u.dead})
	var counts: bool = not mock.has("again")
	raid = null
	mock = {}
	raid_squad.clear()
	report = r
	if counts:
		advance_hour()
	return {"ok": true, "reason": "", "report": r}


# ------------------------------------------------------------------ buying help in the middle of a fight

## Workshop goods on the shelf are used before gems are. "locked" says why an item would be wasted now.
func combat_shop() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rows: Dictionary = Tables.table("shop")["items"]
	for id: String in rows:
		# A cure for poison is only on the shelf where there is poison. The id stays, for raids saved with it
		if id == "antidote_craft" and not (raid != null and raid.shop_use(id) == ""):
			continue
		var row: Dictionary = (rows[id] as Dictionary).duplicate()
		row["id"] = id
		row["shelf"] = str(Tables.table("workshop")["in_the_tower"].get(id, ""))
		row["in_stock"] = int(citadel.stock.get(row["shelf"], 0))
		row["price"] = 0 if row["in_stock"] > 0 or row.get("made", false) else Twists.price(raid, int(row["gems"]))
		row["empty"] = row["in_stock"] <= 0 and row.get("made", false)
		row["locked"] = raid.shop_use(id) if raid != null else ""
		out.append(row)
	return out


func buy_in_raid(item_id: String, at: Vector2) -> Dictionary:
	if raid == null or raid.outcome != "":
		return no("Nobody is in the Tower")
	if not mock.is_empty():
		return no("Not in a practice fight")
	for i: Dictionary in combat_shop():
		if i["id"] != item_id:
			continue
		if i["empty"]:
			return no("None on the shelf. The Workshop makes them")
		if citadel.gems < int(i["price"]):
			return no("Needs %d Gems" % int(i["price"]))
		var noted: int = raid.log.size()
		var r: Dictionary = raid.apply_shop(item_id, at)
		if not r["ok"]:
			raid.log.resize(noted)             # nothing was sold, so there is nothing to see again
			return r
		if int(i["in_stock"]) > 0:
			citadel.stock[i["shelf"]] = int(citadel.stock[i["shelf"]]) - 1
		else:
			citadel.gems -= int(i["price"])
		return _written(r, ["buy", item_id, at.x, at.y])
	return no("The shop does not carry that")


## Why somebody cannot hold the portal, or "". They do not fight, so they need no courage, only two good arms.
func support_objection(id: String) -> String:
	var h: HeroData = hero(id)
	if h == null:
		return "Not here"
	if not h.persistent_injuries.is_empty():
		return "Wounded"
	if Strike.out(self, id):
		return "On strike"
	return "Too tired" if h.fatigue > 80.0 else ""


## second is Party 2: up to five who hold the portal. They reach people who would be left behind and bind one wound each, and
## come home tired, having seen who did not come back. See docs/DEPARTURES.md for why they do not fight.
func start_expedition(floor_num: int, squad: Array[String], leader_id: String, plan: Dictionary = {}, second: Array[String] = [], mission: String = "", stair: bool = false, hard: bool = false) -> Dictionary:
	if busy() != "":
		return no(busy())
	if _plan_problem(plan, squad) != "":
		return no(_plan_problem(plan, squad))
	if SideDoors.is_door(floor_num):
		if SideDoors.problem(self, floor_num) != "":
			return no(SideDoors.problem(self, floor_num))
	elif floor_num > highest_open_floor() or floor_num < 1:
		return no("Clear Floor %d first" % highest_open_floor())
	if mission != "" and not missions_open(floor_num).has(mission):
		return no("There is nothing like that on this floor yet")
	if hard and StarRoad.hard_problem(self, floor_num, mission, stair and not second.is_empty()) != "":
		return no(StarRoad.hard_problem(self, floor_num, mission, stair and not second.is_empty()))
	if squad.is_empty() or squad.size() > 5:
		return no("Choose one to five people")
	var members: Array[HeroData] = []
	for id: String in squad:
		var h: HeroData = hero(id)
		if h == null or members.has(h):
			return no("Someone on that list is not here")
		if not Selves.sick(h).is_empty():
			return no("%s is ill and is not going anywhere" % h.given_name())
		members.append(h)
	var refusals: Dictionary = squad_objections(squad, leader_id)
	if not refusals.is_empty():
		var first: String = refusals.keys()[0]
		return {"ok": false, "reason": "%s will not go. %s" % [hero(first).given_name(), refusals[first]], "refusals": refusals}
	if second.size() > 5:
		return no("Five at the portal at most")
	for id: String in second:
		if squad.has(id) or second.count(id) > 1:
			return no("Nobody can be in two places")
		if hero(id) != null and not Selves.sick(hero(id)).is_empty():
			return no("%s is ill and is not going anywhere" % hero(id).given_name())
		if support_objection(id) != "":
			return no("Somebody at the portal cannot go: %s" % support_objection(id).to_lower())
	var up: bool = stair and not second.is_empty()
	var others: Array[HeroData] = []
	if up:
		if mission != "" or SideDoors.is_door(floor_num) or not OtherStair.open(TowerGenerator.blueprint(root, floor_num, difficulty, floor_num <= floors_cleared, "", tower_air)):
			return no("There is no other stair on this floor")
		var wont: Dictionary = squad_objections(second, second[0])
		if not wont.is_empty():
			var one: String = wont.keys()[0]
			return {"ok": false, "reason": "%s will not go. %s" % [hero(one).given_name(), wont[one]], "refusals": wont}
		for id: String in second:
			others.append(hero(id))
		second = []
	raid_squad.assign(squad)
	raid_squad.append_array(others.map(func(h: HeroData) -> String: return h.hero_id))
	Revolt.broke(self, "revolt_dead")
	FairyWish.broke(self, "door")
	support.assign(second)
	raid_start = {}
	for id: String in second:
		LobbyLife.begin(self, hero(id), "Tower", "tower")
	for h: HeroData in members + others:
		LobbyLife.begin(self, h, "Tower", "tower")
		h.expeditions += 1
		_set_out(h)
	Strike.going_in(self)
	Regard.went_out(self)
	_set_up_raid(floor_num, members, leader_id, "RAID", plan, "", mission, up, hard)
	Winter.eat(self, floor_num, members.size())
	raid.slighted = HighStars.slighted(members, leader_id)
	if up:
		OtherStair.begin(self, others, TowerGenerator.blueprint(root, floor_num, difficulty, floor_num <= floors_cleared, "", tower_air, raid.mood))
		Winter.eat(self, floor_num, others.size())
	raid.keepers.assign(second)
	_fill_bench()
	if not raid.night.is_empty():
		raid.night["who"] = _captive().to_dict()
	if SideDoors.is_door(floor_num):
		SideDoors.enter(self, floor_num)
	Above.begin(self)
	Trip.begin(self)                     # before Rewatch: it keeps them as they walk in
	Rewatch.begin(self)
	return OK


## Who is in the cage this time: somebody of this world who was never summoned. The next one is somebody else.
func _captive() -> HeroData:
	var n: int = int(cursors.get("FREED", 0))
	var rng: DeterministicStream = DeterministicStream.derive(root, "NIGHT", 1000 + n)
	return HeroCaller.captive(rng, atlas, n, taken_names)


func turn_decree(id: String) -> Dictionary:
	return House.turn(self, id)


## Sends people into the side room, in the order of what there is to do. See TestRooms.
func enter_test_room(people: Array[String]) -> Dictionary:
	return TestRooms.enter(self, people)


## Asks somebody to take back what they have sworn, see Vows.
func ask_not_to_swear(id: String) -> Dictionary:
	return Vows.ask_not_to(self, id)


func appoint(office: String, id: String) -> Dictionary:
	return Officers.appoint(self, office, id) if id != "" else Officers.dismiss(self, office)


func issue_tactical_arrow(from: Vector2, to: Vector2, part: String = "") -> Dictionary:
	if raid == null:
		return no("Nobody is in the Tower")
	return _written(raid.issue_tactical_arrow(from, to, part), ["arrow", from.x, from.y, to.x, to.y, part])


func shift_formation(to: String) -> Dictionary:
	return _written(CombatRules.shift(raid, to), ["shift", to]) if raid != null else no("Nobody is in the Tower")


## Those at the portal step in for whoever has fallen. From here on they are part of the squad, with everything that means.
func send_reserve() -> Dictionary:
	if raid == null:
		return no("Nobody is in the Tower")
	var r: Dictionary = Reserve.send(raid)
	for id: String in r["went"]:
		support.erase(id)
		raid_squad.append(id)
		hero(id).expeditions += 1
		_set_out(hero(id))
	return _written(r, ["reserve"])


func _set_out(h: HeroData) -> void:
	raid_start[h.hero_id] = {"level": h.level, "stress": h.stress, "kills": h.kills, "bosses": int(h.weapon.get("bosses", 0)), "wounds": h.persistent_injuries.duplicate()}


func _fill_bench() -> void:
	for id: String in raid.keepers:
		if hero(id) != null:
			raid.bench[id] = hero(id)


func give_command(on: bool) -> Dictionary:
	return _written(HandOver.order(raid, on), ["lead", int(on)]) if raid != null else no("Nobody is in the Tower")


func write_on_wall(text: String) -> Dictionary:
	return Regard.write(self, text)


## What you write on the map of a floor, and the short way to it. See Trodden.
func note_floor(f: int, text: String) -> Dictionary:
	return Trodden.note(self, f, text)


func pin_map(f: int, x: int, y: int, text: String) -> Dictionary:
	return Trodden.pin(self, f, x, y, text)


func unpin_map(f: int, i: int) -> Dictionary:
	return Trodden.unpin(self, f, i)


func take_short(f: int, on: bool) -> Dictionary:
	return Trodden.choose(self, f, on)


func fit_camp(f: int, what: String) -> Dictionary:
	return Trodden.fit(self, f, what)


func say_sorry() -> Dictionary:
	return Regard.say_sorry(self)


func hold_back(on: bool) -> Dictionary:
	return _written(Mercy.order(raid, on), ["hold", int(on)]) if raid != null else no("Nobody is in the Tower")


## Where they should look next, on a floor to explore. It costs nothing, see Explore.
func point_way(at: Vector2) -> Dictionary:
	return _written(Explore.point(raid, at), ["point", at.x, at.y]) if raid != null else no("Nobody is in the Tower")


## A fire on a floor to explore, see Camp.
func make_camp() -> Dictionary:
	return _written(Camp.order(raid), ["camp"]) if raid != null else no("Nobody is in the Tower")


## Something for whoever comes to this floor next, see Cache. Supplies come out of the larder at home.
func leave_here(kind: String) -> Dictionary:
	if raid == null:
		return no("Nobody is in the Tower")
	var price: int = int(Cache.table()["rations"]) if kind == Cache.SUPPLIES else 0
	if citadel.rations < price:
		return no("The larder is too empty for that")
	var r: Dictionary = Cache.order(raid, kind)
	if r["ok"]:
		citadel.rations -= price
	return _written(r, ["leave", kind])


## A place in the land that is good for more than standing on, see Ground.
func use_ground(i: int) -> Dictionary:
	return _written(Ground.order(raid, i), ["ground", i]) if raid != null else no("Nobody is in the Tower")


## A word out of what they lived through, see SalinFight. bluff: they are to do the opposite, see Theft.
func shout_word(id: String, bluff: bool = false) -> Dictionary:
	return _written(SalinFight.order(raid, id, bluff), ["salin", id, int(bluff)]) if raid != null else no("Nobody is in the Tower")


func salin_switch(what: String, to: bool) -> Dictionary:
	return Salin.switch(self, what, to) if raid == null else no("Not while somebody is in the Tower")


func name_moment(i: int, word: String) -> Dictionary:
	return SalinMoments.name_it(self, i, word)


func seat_table(seats: Array[String]) -> Dictionary:
	return SupperTable.seat(self, seats)


## What was really on the Master's screen: "hero id:from tick:to tick" for each stretch. See Oath.
func watched_fight(spans: Array[String]) -> Dictionary:
	return Oath.watched(self, spans)


func swear_oath(id: String) -> Dictionary:
	return Oath.swear(self, id)


## What to do about something nobody was told about, see Surprise.
func answer_surprise(i: int) -> Dictionary:
	return _written(Surprise.order(raid, i), ["surprise", i]) if raid != null else no("Nobody is in the Tower")


## How they get home once the goal is won, see WayBack.
func choose_way_back(i: int) -> Dictionary:
	return _written(WayBack.order(raid, i), ["wayback", i]) if raid != null else no("Nobody is in the Tower")


## An answer to a band that waits for one, see Parley. The gold goes from home, and only if they take it.
func answer_band(way: String) -> Dictionary:
	if raid == null:
		return no("Nobody is in the Tower")
	var price: int = Parley.price(raid) if way == "pay" else 0
	if citadel.gold < price:
		return no("There is not that much gold at home")
	var r: Dictionary = Parley.order(raid, way)
	if r["ok"] and r["taken"]:
		citadel.gold -= price
	return _written(r, ["parley", way])


func answer_duel(word: String) -> Dictionary:
	return _written(BossWays.order(raid, word), ["duel", word]) if raid != null else no("Nobody is in the Tower")


func rally_flare(at: Vector2) -> Dictionary:
	return _written(raid.rally_flare(at), ["flare", at.x, at.y]) if raid != null else no("Nobody is in the Tower")


func emergency_evacuate() -> Dictionary:
	return _written(raid.emergency_evacuate(), ["evac"]) if raid != null else no("Nobody is in the Tower")


## Slow time costs energy and moves the field, so it belongs to the record of the fight like any order.
## "" when an arrow can be aimed, otherwise why not.
func begin_aim() -> String:
	if raid == null:
		return "Nobody is in the Tower"
	var why: String = raid.begin_aim()
	if why == "":
		_written(OK, ["aim"])
	return why


func start_slow() -> bool:
	return raid != null and raid.ctl.start_slowmo() and _written(OK, ["slow"])["ok"]


func stop_slow() -> void:
	if raid != null and (raid.ctl.slowmo or raid.ctl.reserve > 0.0):
		raid.ctl.stop_slowmo()
		_written(OK, ["fast"])


## Puts an order that was taken into the record, with the tick it was given on.
func _written(result: Dictionary, order: Array) -> Dictionary:
	if result["ok"]:
		orders.append([raid.ticks] + order)
		Mastery.called(self, str(order[0]))
	return result


## Patrols that have already paid today.
func _patrols() -> int:
	return patrols_today if patrol_day == clock.day() else 0


## What the next patrol of a cleared floor pays today, in percent of a first patrol: gold, XP and rations.
func patrol_percent() -> int:
	var steps: Array = Tables.table("floors_1_20")["patrol"]["repeat"]
	var share: float = float(steps[mini(_patrols(), steps.size() - 1)])
	if _patrols() == 1:
		share = minf(1.0, share + BaseLevel.gives(self, "patrol"))
	return roundi(share * 100.0)


## What a cleared floor offers besides a plain patrol: a row of "missions", or "".
func mission_open(floor_num: int) -> String:
	return TowerGenerator.mission_of(floor_num) if floor_num <= floors_cleared else ""


func missions_open(floor_num: int) -> Array[String]:
	return TowerGenerator.missions_of(floor_num) if floor_num <= floors_cleared else [] as Array[String]


## Who has not reached the portal yet. See CombatSimulator.still_outside().
func still_outside() -> Array[Dictionary]:
	return raid.still_outside() if raid != null else [] as Array[Dictionary]


## Turns a finished fight into rewards, wounds, funerals and one decision.
func finish_expedition() -> Dictionary:
	if raid == null or raid.outcome == "":
		return no("It is not over")
	if not mock.is_empty():
		return _finish_mock()
	var stair: bool = OtherStair.held(raid)
	if raid.front != null:
		say(OtherStair.table()["text"]["said_held" if stair else "said_fell"], "good" if stair else "bad")
	OtherStair.join(raid)
	Rewatch.end(self)
	var found: Dictionary = Trace.bring_home(self)
	_read_pages()                        # an Engraving can wake in the fight that kills its owner
	var floor_num: int = SideDoors.place_of(raid.bp.floor_number)
	var beside: bool = SideDoors.is_door(floor_num)
	var first_clear: bool = raid.outcome == "clear" and floor_num > floors_cleared and not beside
	var rng: DeterministicStream = _next_stream("RAID")
	var r: Dictionary = {
		"floor": floor_num, "floor_name": raid.bp.floor_name, "outcome": raid.outcome, "first_clear": first_clear, "seconds": raid.time,
		"timeline": raid.timeline.duplicate(true), "dead": [], "survivors": [], "injured": {}, "relics": [], "gains": {},
	}
	Taken.after(self, r)
	r["decided"] = Aftermath.decided(raid)
	r["missed"] = Aftermath.missed(raid)
	if raid.outcome == "clear":
		Carry.won(raid)
	for u: CombatUnit in raid.units:
		if u.hero == null:
			continue
		if u.dead:
			_bury(u, floor_num, r)
		else:
			r["survivors"].append(u.hero.hero_id)
	if not found.is_empty():
		r["trace"] = found
	Explore.bring_home(self, r)
	Camp.bring_home(self, r)
	Pot.bring_home(self, r)
	Cache.bring_home(self)
	Surprise.bring_home(self, r)
	Finds.bring_home(self, r)
	Theirs.bring_home(self, r)
	Oddities.bring_home(self, r)
	Twists.bring_home(self, r)
	BossWays.bring_home(self)
	Parley.bring_home(self, r)
	Mercy.bring_home(self, r)
	Trodden.after(self, r)
	var word: String = Nemesis.after(self, r)
	if word != "":
		say(word, "good" if r.has("avenged") else "bad")
	Grudge.after(self, r)
	BossMemory.after(self)
	Bestiary.after(self)
	Ambition.after(self, r)
	RiftRaidManager.after(self, r)
	Keepers.after(self, r)
	LeftBehind.after(self)
	Reading.after(self, r)
	Accounts.after(self, r)
	Mornings.after(self, r)
	Hearth.after(self, r)
	Pairs.after(self, r)
	LastWish.after(self, r)
	Vows.after(self, r)
	Salin.after(self, r)
	var patrol: bool = raid.bp.patrol
	var pay: float = patrol_percent() / 100.0 if patrol else 1.0
	var repeat: bool = patrol and _patrols() > 0
	var mission: Dictionary = TowerGenerator.mission_row(raid.bp.mission)
	if raid.outcome == "clear":
		pay *= float(mission.get("quiet_pay" if NightWatch.quiet(raid) else "pay", 1.0))
	if beside and raid.outcome == "clear" and bool(SideDoors.row(floor_num).get("per_kill", false)):
		pay = _share_slain()
	if stair:
		pay *= 1.0 + float(OtherStair.table()["pay"])
	if patrol or beside:
		pay *= Seasons.pay(self, floor_num, raid_squad)
	r["pay"] = roundi(pay * 100.0)
	if raid.outcome == "clear" and beside:
		r["gains"] = SideDoors.pay(self, raid.bp, pay)
	elif raid.outcome == "clear":
		r["gains"] = _reward(raid.bp, first_clear, rng, pay)
		if first_clear:
			floors_cleared = floor_num
			if rank_hidden and floor_num == 1:
				say(WorldRank.rows()[difficulty]["text"], "plain" if difficulty == "Standard" else "bad")
			if floor_num == int(BaseLevel.rules()["after_floor"]):
				say(BaseLevel.rules()["open"])
			var lights: Dictionary = Tables.table("again")["lights"]
			if floor_num == 1 or floor_num % int(lights["every"]) == 0:
				say(str(lights["first" if floor_num == 1 else "more"]).format({"n": floor_num}))
			note_level()
			if floor_num == int(SideDoors.table()["after_floor"]):
				say(str(SideDoors.table()["text"]["opened"]).format({"fairy": Tables.word("fairy")}))
				SideDoors.morning(self)
		StarRoad.after(self, r, floor_num, first_clear)
	if raid.outcome == "clear" and not beside:      # the doors pay in everything except gems
		_elite_gems(r, pay)
	if not found.is_empty():
		r["gains"]["gems"] = int(r["gains"].get("gems", 0)) + int(found["gems"])
	var onward: float = Trip.pay(self, r)
	var share: float = 1.0 if raid.outcome == "clear" else 0.35 * _share_slain()
	var xp: int = roundi(float(raid.bp.reward["xp"]) * share * (1.0 if first_clear or beside or raid.outcome != "clear" else float(Tables.table("floors_1_20")["patrol"]["xp"])) * pay * (StarRoad.times(raid, "xp") if raid.outcome == "clear" else 1.0) * onward)
	var bandages: int = support.size()
	var rows: Array[Dictionary] = []
	for u: CombatUnit in raid.units:
		if u.hero == null or u.dead:
			continue
		var h: HeroData = u.hero
		var ups: int = h.gain_xp(roundi(xp * (1.0 + Enough.taught(self, h))))
		if raid.bp.patrol:
			h.add_feat("patrols")
		if raid.outcome == "clear":
			_faced(h, floor_num)         # before today's memories: a wound is not beaten by the fight that gave it
		h.fatigue = minf(100.0, h.fatigue + 35.0)
		h.hunger = minf(100.0, h.hunger + 20.0)
		LobbyLife.begin(self, h, "Rest", "back")
		if raid.outcome == "clear":
			h.add_loyalty(3.0)
		var strain: Dictionary = _strain(h, rng)
		var hurt: String = _wound(u, rng)
		if hurt != "":
			r["injured"][h.hero_id] = hurt
			if bandages > 0 and h.wound_grade(hurt) > Wounds.LIGHT:      # bound at the portal, before the walk home
				bandages -= 1
				h.injury_grade[hurt] = h.wound_grade(hurt) - 1
			if h.wound_grade(hurt) >= Wounds.SERIOUS and u.worst_by != "":
				var boss: bool = raid.units.any(func(m: CombatUnit) -> bool: return m.boss and m.kind == u.worst_by)
				h.remember({"kind": "wounded", "day": clock.day(), "floor": floor_num, "foe": u.worst_by, "boss": boss,
					"foe_name": "the " + u.worst_name if boss else Tables.a_or_an(u.worst_name)})
		rows.append({"id": h.hero_id, "name": h.given_name(), "xp": xp, "levels": ups, "kills": h.kills - int(raid_start[h.hero_id]["kills"]),
			"stress_from": raid_start[h.hero_id]["stress"], "stress_to": h.stress, "injury": hurt, "damage": roundi(u.damage_dealt), "helped": roundi(u.helped),
			"grade": h.wound_grade(hurt) if hurt != "" else 0, "worse": strain["worse"], "mark": strain["mark"]})
	r["rows"] = rows
	if raid.outcome == "clear" and (r["dead"] as Array).is_empty():
		Reputation.note(self, "home")
	_portal_party(r, xp)
	_after_the_fight(r)
	_learn_from_it(r, floor_num)
	_mend_feuds(r)
	_remember_the_fight(r, floor_num)
	Enough.came_home(self, r["survivors"])
	_tell_the_fight(r, floor_num)
	Talk.after_fight(self, r)
	Marking.after(self, r)
	Blame.after(self, r)
	Selves.after(self, r)
	Plea.after(self, r)
	Ties.after(self, r)
	Called.after(self, r)
	Changed.after(self, r)
	r["renown"] = {"clear": 100 * floor_num if first_clear else 15, "evacuated": 5, "wipe": 0}[raid.outcome]
	if not mission.is_empty():
		_after_the_mission(r, mission)
	Seasons.after(self, r)
	Saga.after(self, r)
	WhyUs.after(self, r)
	Lore.after(self, r)
	if beside:
		SideDoors.bring_home(self, r, pay)
	if repeat:
		r["renown"] = 0                  # the board hears about the first one
	r["renown"] += int(found.get("renown", 0))
	renown += int(r["renown"])
	if patrol and share > 0.0:
		patrols_today = _patrols() + 1
		patrol_day = clock.day()
	Taken.bring_home(self, r)
	Echo.bring_home(self, r)
	WayBack.bring_home(self, r)
	Wild.after(self, r)
	Origins.after(self, r)
	Watchers.after(self, r)
	Mastery.fought(self)
	Regard.after(self, r)
	Deeds.after(self, r)                 # last, while the raid is still there: the report has everything in it by now
	Arcs.look(self)
	Trip.after(self, r)
	raid = null
	raid_squad.clear()
	support.clear()
	report = r
	_read_pages()
	decision = Trip.asked(self, _next_decision(r))
	if not decision.is_empty():
		Today.asked(self, "after a fight")
	elif r["outcome"] == "clear" and r["dead"].is_empty():
		for h: HeroData in heroes:             # what "Say well done" does, on the days nobody has to be asked for it
			h.add_stress(-4.0)
	_fill_cots(r["injured"], str(decision.get("subject", "")))
	Reading.wounds(self, r)
	for d: Dictionary in r["dead"]:
		bonds.forget(d["id"])           # only now: the relic goes to whoever was closest
	for i: int in RAID_HOURS:
		advance_hour()
	r["fairy"] = fairy_says(FairyVoice.moment_of(r), "bad" if not r["dead"].is_empty() else "good" if r["outcome"] == "clear" else "plain")
	return {"ok": true, "reason": "", "report": r}


## Whatever they were there to keep. It stays with them either way.
func _after_the_mission(r: Dictionary, mission: Dictionary) -> void:
	var held: bool = r["outcome"] == "clear"
	r["mission"] = raid.bp.mission
	r["held"] = held
	r["mission_line"] = mission["done"] if held else mission["lost"] if r["outcome"] == "wipe" or not raid.bp.ward.is_empty() and float(raid.ward().get("hp", 1.0)) <= 0.0 else "They left it behind."
	r["renown"] = int(mission["renown"]) if held else 0
	if not raid.night.is_empty():
		_after_the_night(r, mission, held)
	for id: String in r["survivors"]:
		if held:
			hero(id).add_stress(-6.0)
			hero(id).add_loyalty(1.0)
	say(r["mission_line"], "good" if held else "bad")


## A quiet night is worth more than money. A loud one stays with whoever gave them away, and a cage left shut with everybody.
func _after_the_night(r: Dictionary, mission: Dictionary, held: bool) -> void:
	r["unseen"] = held and NightWatch.quiet(raid)
	if r["unseen"]:
		r["mission_line"] = mission["quiet"]
		r["renown"] = int(mission["quiet_renown"])
	if held and raid.night.has("who"):
		_freed(r, HeroData.from_dict(raid.night["who"]))
	for id: String in r["survivors"]:
		if r["unseen"]:
			hero(id).add_feat("quiet_nights")
		if not held:
			hero(id).add_stress(float(mission["left_stress"]))
	if (r["survivors"] as Array).has(raid.night["gave"]) and not (r["dead"] as Array).is_empty():
		hero(raid.night["gave"]).add_stress(10.0)
		say(str(mission["blame"]).format({"name": hero(raid.night["gave"]).given_name()}), "bad")


## The first one brought home stays, when there is a bed. The others have somebody to look for.
func _freed(r: Dictionary, who: HeroData) -> void:
	var first: bool = int(cursors.get("FREED", 0)) == 0
	cursors["FREED"] = int(cursors.get("FREED", 0)) + 1
	var stays: bool = first and beds_left() > 0
	var texts: Dictionary = TowerGenerator.mission_row("infiltration")
	r["freed"] = str(texts["stays" if stays else "leaves"]).format({"name": who.hero_name, "given": who.given_name(), "town": world_of(who).world_name})
	Reputation.note(self, "taken")
	if stays:
		taken_names[who.hero_name + "@" + str(who.home_dimension_id)] = true
		_welcome(who, false)
	say(r["freed"], "good")


## Party 2 comes home: a little wiser, tired, and shaken by every face that did not come through.
func _portal_party(r: Dictionary, xp: int) -> void:
	r["pulled"] = raid.timeline.filter(func(e: Dictionary) -> bool: return e["kind"] == "pulled")
	for id: String in support:
		var h: HeroData = hero(id)
		h.gain_xp(roundi(xp * 0.25))
		h.fatigue = minf(100.0, h.fatigue + 20.0)
		h.hunger = minf(100.0, h.hunger + 10.0)
		LobbyLife.begin(self, h, "Rest", "back")
		h.add_stress(8.0 * (r["dead"] as Array).size())
	for e: Dictionary in r["pulled"]:
		say("%s pulled %s through as it closed." % [hero(e["by"]).given_name(), hero(e["hero"]).given_name()], "good")


## What a fight leaves behind besides wounds: people who held next to each other, what each of them turned
## out to be made of, and a name for the weapon that did it.
func _after_the_fight(r: Dictionary) -> void:
	r["seen"] = []
	r["named"] = []
	var home_again: Array[CombatUnit] = raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and not u.dead)
	var back: Array[HeroData] = []
	for u: CombatUnit in home_again:
		if raid_start.has(u.hero.hero_id):
			back.append(u.hero)
	for line: String in HighStars.settle(back, raid.slighted):
		say(line, "bad")
	for i: int in home_again.size():
		var u: CombatUnit = home_again[i]
		for j: int in range(i + 1, home_again.size()):
			var close: bool = minf(u.lowest, home_again[j].lowest) < Appraisal.EDGE
			bonds.spend_time(u.hero, home_again[j].hero, 6.0 if close else 2.0)
		if u.lowest < Appraisal.EDGE:
			var ran: bool = raid.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "panic" and e["hero"] == u.hero.hero_id)
			var first: bool = not (u.hero.feats.has("edge_held") or u.hero.feats.has("edge_broke"))
			u.hero.add_feat("edge_broke" if ran else "edge_held")
			u.hero.trait_known = true
			if first:
				var line: String = ("%s lost their head up there, and came home anyway." if ran else "%s had nothing left and did not take one step back.") % u.hero.given_name()
				r["seen"].append({"id": u.hero.hero_id, "line": line})
				say(line, "plain" if ran else "good")
		if int(u.hero.weapon.get("bosses", 0)) > int(raid_start[u.hero.hero_id].get("bosses", 0)):
			if ForgeEngine.resonate(u.hero.weapon, _next_stream("RELIC")):
				r["named"].append({"id": u.hero.hero_id, "name": u.hero.weapon["name"]})
				say("They have given %s's weapon a name. %s." % [u.hero.given_name(), u.hero.weapon["epithet"]], "good")
			if raid.timeline.any(func(e: Dictionary) -> bool: return str(e["kind"]).begins_with("weapon_") and e["hero"] == u.hero.hero_id):
				say("%s does not put %s down any more. %s." % [u.hero.given_name(), u.hero.weapon["name"], HighStars.weapon_line(u.hero)], "good")


## What everybody who saw it will do differently next time, on both sides. See Habits, Drill and Folk.
func _learn_from_it(r: Dictionary, floor_num: int) -> void:
	r["learned"] = []
	var home_again: Array[HeroData] = []
	for u: CombatUnit in raid.units:
		if u.hero != null and not u.dead:
			home_again.append(u.hero)
			r["learned"].append_array(Habits.learn(u.hero, raid, u, clock.day()))
			r["learned"].append_array(Schools.learn(self, u.hero))
	r["learned"].append_array(Drill.learn(raid, home_again, clock.day(), heroes))
	r["learned"].append_array(Rumour.beaten(self, raid, floor_num))
	r["learned"].append_array(Folk.learn(self, raid, floor_num))
	r["learned"].append_array(Stolen.learn(self, raid, floor_num))


## Enemies sent up together come home strained. A hard one shared, at each other's side, is how it ends.
func _mend_feuds(r: Dictionary) -> void:
	var rule: Dictionary = SocialBondManager.rules()
	var home_again: Array[CombatUnit] = raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and not u.dead)
	for i: int in home_again.size():
		var a: CombatUnit = home_again[i]
		for j: int in range(i + 1, home_again.size()):
			var b: CombatUnit = home_again[j]
			if not bonds.feuding(a.hero.hero_id, b.hero.hero_id):
				continue
			for u: CombatUnit in [a, b]:
				u.hero.add_stress(float(rule["stress"]))
			var hard: bool = not (r["dead"] as Array).is_empty() or minf(a.lowest, b.lowest) < float(rule["mend_hard"])
			if raid.outcome != "wipe" and hard and float(a.beside.get(b.hero.hero_id, 0.0)) >= float(rule["mend_seconds"]):
				bonds.held_together(a.hero, b.hero)


## Winning a fight puts to rest the fear of what was in it, and of the place itself.
func _faced(h: HeroData, floor_num: int) -> void:
	for m: Dictionary in h.memories:
		if (m["kind"] == "saw_die" and int(m["floor"]) == floor_num) \
				or (m["kind"] == "wounded" and raid.units.any(func(u: CombatUnit) -> bool: return u.team == 1 and u.kind == m["foe"])):
			m["faced"] = true


## What the people who came home will not forget.
func _remember_the_fight(r: Dictionary, floor_num: int) -> void:
	for u: CombatUnit in raid.units:
		if u.hero == null or u.dead:
			continue
		var h: HeroData = u.hero
		var day: int = clock.day()
		if int(raid_start[h.hero_id]["kills"]) == 0 and h.kills > 0:
			h.remember({"kind": "first_kill", "day": day, "floor": floor_num})
		var saver: HeroData = hero(u.saved_by) if u.saved_by != "" else null
		if saver != null:
			h.remember({"kind": "saved", "day": day, "floor": floor_num, "who": saver.given_name(), "who_id": saver.hero_id})
		for d: Dictionary in r["dead"]:
			var who: String = str(d["name"]).get_slice(" ", 0)
			if d["killer"] != "the closing portal" and who_saw(r, d).has(h.hero_id):
				h.remember({"kind": "saw_die", "day": day, "floor": floor_num, "who": who, "who_id": d["id"], "faced": raid.outcome == "clear"})
			if u.gone and d["killer"] == "the closing portal":
				h.remember({"kind": "left", "day": day, "floor": floor_num, "who": who, "who_id": d["id"]})


## Who of those who came home was close enough to see it. On open land a squad is spread wide, and whoever was behind the wood only
## heard of it. At the portal everybody saw who was not there.
func who_saw(r: Dictionary, d: Dictionary) -> Array:
	if d["killer"] == "the closing portal":
		return (r["survivors"] as Array).duplicate()
	for e: Dictionary in r["timeline"]:
		if e["kind"] == "death" and e["hero"] == d["id"] and e.has("near"):
			return (r["survivors"] as Array).filter(func(id: String) -> bool: return (e["near"] as Array).has(id))
	return raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and not u.dead and u.saw.has(d["id"])).map(func(u: CombatUnit) -> String: return u.hero.hero_id)


## The stories that start here: each death as the survivors saw it, and who hauled whom out.
func _tell_the_fight(r: Dictionary, floor_num: int) -> void:
	for d: Dictionary in r["dead"]:
		var row: Dictionary = memorial.of(d["id"])
		var saw: Array = who_saw(r, d)
		var by: String = str(d["killer"])
		if raid.units.any(func(u: CombatUnit) -> bool: return u.boss and u.label == by):
			by = "the " + by               # a name, not a kind of thing
		Witness.death(self, d["id"], str(d["name"]).get_slice(" ", 0), by, floor_num, str(row.get("last_words", "")), saw, r["survivors"])
	for u: CombatUnit in raid.units:
		if u.hero == null or u.dead or u.saved_by == "":
			continue
		var saver: HeroData = hero(u.saved_by)
		if saver != null:
			Witness.rescue(self, u.hero, saver, floor_num)


## Their memories as sentences for the dossier, latest first: "Day 4: Saved by Lena on Floor 2."
func memory_lines(hero_id: String) -> Array[String]:
	var h: HeroData = hero(hero_id)
	var out: Array[String] = []
	if h == null:
		return out
	for i: int in range(h.memories.size() - 1, -1, -1):
		var m: Dictionary = h.memories[i]
		out.append("Day %d: %s." % [int(m["day"]), SideDoors.words(str(Tables.table("memories")["kinds"][m["kind"]]["line"]), int(m.get("floor", 0))).format(m)])
	return out


## An evacuation in the first second taught nobody anything.
func _share_slain() -> float:
	var met: int = 0
	var slain: int = 0
	for u: CombatUnit in raid.units:
		met += u.team
		slain += int(u.team == 1 and (u.dead or u.gone))
	return float(slain) / maxi(1, met)


func _bury(u: CombatUnit, floor_num: int, r: Dictionary) -> void:
	var h: HeroData = u.hero
	var killer: String = ""
	var death: Dictionary = {}
	for e: Dictionary in raid.timeline:
		if e["kind"] == "death" and e["hero"] == h.hero_id:
			killer = e["killer"]
			death = e
	r["dead"].append({"id": h.hero_id, "name": h.hero_name, "killer": killer, "visual": h.visual.duplicate(), "star": h.star_rank,
		"hit": str(death.get("hit", "")), "save": str(death.get("save", ""))})
	Lasting.mark_found(self, h)
	memorial.record_death(h, world_of(h).world_name, clock.day(), "Killed by %s, %s" % [killer, SideDoors.name_of(floor_num)], floor_num, {
		"spot": [snappedf(u.pos.x, 0.1), snappedf(u.pos.y, 0.1)],
		"killer": killer, "how": (Grief.how(h, killer, raid) + (" " + str(Enough.table()["text"]["died"]) if Enough.last_time(h) else "") + " " + Officers.for_the_wall(self, h) + " " + Reading.for_the_wall(self, h)).strip_edges(),
		"page": Grief.page(h, killer, raid), "last_words": Grief.last_words(h), "mourners": _grieve(h, killer),
		"unfinished": "" if Nature.goal_done(h) else str(Nature.goal(h)["left"]), "bed": h.terrace, "struck": false}.merged(Enough.for_the_wall(h)))
	var bearer: HeroData = hero(Carry.carrier(raid, h.hero_id))
	memorial.fallen.back().merge({"home": bearer != null, "carried_by": bearer.hero_id if bearer != null else "", "carried_name": bearer.given_name() if bearer != null else ""})
	memorial.fallen.back()["life"] = LifeStory.of(self, h)
	Keepsake.buried(self, h)
	memorial.fallen.back()["tomorrow"] = Tomorrow.of(self, h)
	if one_world and (r["dead"] as Array).size() == 1:      # once an expedition, however many it was
		say("As they do in %s: %s" % [world["name"], str(world["dead"])], "bond")
	Nature.inherit(self, h)
	LastWish.ask(self, h, r)
	Mornings.buried(self, h)
	for d: Dictionary in raid.drops:
		if d["hero"] == h.hero_id and d["taken"] and raid.outcome != "wipe":
			r["relics"].append(memorial.recover(h, world_of(h).world_name))
			if not h.armour.is_empty():          # carried home with them, and it still fits somebody
				h.armour["owner"] = h.hero_name
				h.armour["worn_by"] = {"trim": h.visual.get("trim", 0)}
				citadel.armours.append(h.armour.duplicate())
	_remove(h)
	EventBus.hero_died.emit(h, floor_num, killer)


## Returns who took it how, for the death scene.
func _grieve(h: HeroData, _killer: String) -> Array[Dictionary]:
	return Grief.spread(self, h)


func _reward(bp: FloorBlueprint, first: bool, rng: DeterministicStream, pay: float = 1.0) -> Dictionary:
	var p: Dictionary = Tables.table("floors_1_20")["patrol"]
	var g: Dictionary = {}
	for k: String in ["gold", "gems", "stones", "scrap", "rations"]:
		var n: float = float(bp.reward[k])
		if not first:
			n = float(rng.chance(float(p["stones"]))) if k == "stones" and n > 0.0 else n * float(p.get(k, 0.0)) if k != "stones" else 0.0
			if k in ["gold", "rations"]:
				n *= pay                 # after the same draws as ever
		elif k in ["gold", "gems"]:
			n *= WorldRank.pay(difficulty)
		if k in ["gold", "gems"] and BossWays.went(raid):
			n *= float(BossWays.row(raid)["pays"])         # it let you by, and kept what it had
		if k in ["gold", "stones"] and StarRoad.is_hard(raid):
			n = ceilf(n * StarRoad.times(raid, k))
		g[k] = roundi(n)
		citadel.set(k, citadel.get(k) + g[k])
	var found: Dictionary = CompositionEngine.spoils(bp.floor_number, first, DeterministicStream.derive(root, "COMPOSE", -int(cursors["RAID"])))
	for e: String in found:
		var n: int = int(found[e]) + int((bp.reward.get("elements", {}) as Dictionary).get(e, 0)) * int(first)
		g[e] = n
		citadel.elements[e] = int(citadel.elements[e]) + n
	return g


## What the ones the others make room for had on them.
func _elite_gems(r: Dictionary, pay: float) -> void:
	var span: Array = Tables.table("floors_1_20")["elite_gems"]
	var rng: DeterministicStream = DeterministicStream.derive(root, "ELITE", int(cursors["RAID"]))
	var got: int = 0
	for u: CombatUnit in raid.units:
		if u.team == 1 and u.elite != "" and not u.boss and u.dead:
			got += roundi(rng.range_i(int(span[0]), int(span[1])) * minf(1.0, pay))
	if got > 0:
		citadel.gems += got
		r["gains"]["gems"] = int(r["gains"].get("gems", 0)) + got
		r["elite_gems"] = got


func _wound(u: CombatUnit, rng: DeterministicStream) -> String:
	if u.lowest > 0.34 or not rng.chance(remap(clampf(u.lowest, 0.05, 0.34), 0.34, 0.05, 0.40, 0.95)):
		return ""
	var got: Dictionary = Wounds.roll(u.hero, u.lowest, Wounds.causes(raid.units), rng, u.worst_by, Anatomy.worst(u.parts))
	if got.is_empty():
		return ""
	# The wound names whoever really brought them that low, so the dossier and their memory agree
	u.hero.add_injury(got["id"], got["grade"], "%s, %s" % [u.worst_name if u.worst_name != "" else got["by"], SideDoors.name_of(raid.bp.floor_number)])
	u.hero.station = "barracks"
	return got["id"]


# ------------------------------------------------------------------ the decision afterwards

func go_on() -> Dictionary:
	return Trip.go_on(self)


func turn_back() -> Dictionary:
	return Trip.turn_back(self)


func _next_decision(r: Dictionary) -> Dictionary:
	if heroes.is_empty():
		return {}
	var survivors: Array = r["survivors"]
	var refused: Dictionary = {}
	for e: Dictionary in r["timeline"]:
		if e["kind"] == "refusal" and survivors.has(e["hero"]):
			refused = e
	for ev: Dictionary in Tables.table("events")["events"]:
		if ev["when"] in ["dawn", "revolt", "truth", "fairy", "village", "season", "saga", "errand", "read", "star", "watcher", "rift", "book", "ending", "arrival"]:      # those have a morning of their own
			continue
		var d: Dictionary = {"id": ev["id"], "subject": "", "friend": "", "values": {"fairy": Tables.word("fairy")}}
		match ev["when"]:
			"relic":
				if r["relics"].is_empty() or survivors.is_empty():
					continue
				var w: Dictionary = r["relics"][0]
				d["friend"] = _closest_to(w["owner_id"], survivors)
				d["values"].merge({"subject": str(w["owner"]).get_slice(" ", 0), "weapon": w["name"], "friend": hero(d["friend"]).given_name()})
			"left":
				if left.get("state", "") != "down" or survivors.is_empty():
					continue
				d.merge(LeftBehind.event(self, survivors.map(func(id: String) -> HeroData: return hero(id))), true)
			"wipe":
				if r["outcome"] != "wipe":
					continue
			"refusal":
				if refused.is_empty():
					continue
				d["subject"] = refused["hero"]
				d["values"].merge({"subject": hero(refused["hero"]).given_name(), "reason": {
					Psyche.PANICKED: "They say they never heard the order.",
					Psyche.DISTRUSTS: "They say it would have got them killed.",
					Psyche.SWORN: "They say they had sworn to stand there.",
					Psyche.PROTECTING: "They say someone needed them where they were."}[refused["tag"]]})
			"injury":
				if r["injured"].is_empty():
					continue
				d["subject"] = (r["injured"] as Dictionary).keys()[0]
				d["values"].merge({"subject": hero(d["subject"]).given_name(), "injury": str(Tables.table("injuries")[r["injured"][d["subject"]]]["name"]).to_lower()})
			"clean":
				if r["outcome"] != "clear" or not r["dead"].is_empty() or days_since("clean") < CLEAN_REST:
					continue
		if not Today.may_follow(self, ev["id"]):
			continue
		d["title"] = ev["title"]
		d["text"] = (_keepsake(ev, d, r["relics"][0]) if ev["when"] == "relic" else _words_for(ev)).format(d["values"])
		_note_event(d)
		return d
	return {}


## What is said over a weapon carried home. A line about who they were comes before the general ones, and the
## one heard least is picked, so two deaths running do not sound alike.
func _keepsake(ev: Dictionary, d: Dictionary, w: Dictionary) -> String:
	var id: String = w["owner_id"]
	var f: Dictionary = memorial.of(id)
	var tie: String = str(bonds.between(d["friend"], id).get("type", ""))
	var true_of_them: Dictionary = {
		"bonded": tie == "bonded", "rivals": tie == "rivals",
		"unfinished": str(f.get("unfinished", "")) != "",
		"first": int(f.get("expeditions", 0)) == 1,
		"words": str(f.get("last_words", "")) != "",
		"veteran": int(f.get("kills", 0)) >= 10,
		"bed": int(f.get("days", 0)) >= 5,
	}
	d["values"].merge({"unfinished": str(f.get("unfinished", "")), "words": str(f.get("last_words", "")),
		"kills": int(f.get("kills", 0)), "days": int(f.get("days", 0))})
	var ways: Dictionary = {}
	for tag: String in ev.get("facts", {}):
		if true_of_them.get(tag, false):
			ways[tag] = ev["facts"][tag]
	var general: Array = [ev["text"]] + (ev.get("more", []) as Array)
	for i: int in general.size():
		ways["general %d" % i] = general[i]
	var best: String = ""
	for tag: String in ways:
		if best == "" or _heard(tag) < _heard(best):
			best = tag
	told["keep " + best] = {"day": clock.day(), "times": _heard(best) + 1}
	return ways[best]


func _heard(tag: String) -> int:
	return int((told.get("keep " + tag, {}) as Dictionary).get("times", 0))


func _closest_to(dead_id: String, survivors: Array) -> String:
	for id: String in bonds.bonded_partners(dead_id):
		if survivors.has(id):
			return id
	var best: String = survivors[0]
	for id: String in survivors:
		if hero(id).loyalty > hero(best).loyalty:
			best = id
	return best


func decision_choices() -> Array:
	for ev: Dictionary in Tables.table("events")["events"]:
		if ev["id"] == decision.get("id", ""):
			return (ev["choices"] as Array).filter(func(c: Dictionary) -> bool: return not c.has("needs") or not decision["values"].get(c["needs"]) in [null, false, 0, ""]).map(func(c: Dictionary) -> Dictionary:
				var shown: Dictionary = c.duplicate()
				shown["hint"] = str(c["hint"]).format(decision["values"])
				shown["label"] = str(c["label"]).format(decision["values"])
				return shown)
	return []


func _choice_gold(choice: Dictionary) -> int:
	return int(choice.get("gold", 0)) + int(choice.get("gold_each", 0)) * int((decision["values"] as Dictionary).get("count", 0))


## "" when the choice can be made now, otherwise the reason it cannot.
func choice_problem(choice: Dictionary) -> String:
	if citadel.gold < _choice_gold(choice):
		return "Not enough Gold"
	if citadel.scrap < int(choice.get("scrap", 0)):
		return "Not enough scrap"
	if citadel.rations < float(choice.get("rations", 0)):
		return "Not enough rations"
	if bool(choice["effects"].get("enshrine", false)) and memorial.relics.size() >= memorial.slots():
		return "The Archive is full"
	if choice["effects"].has("home") and citadel.gold < int(decision["values"]["price"]):
		return "Not enough Gold"
	if choice["effects"].has("example"):
		return Revolt.example_problem(self, hero(decision["subject"]))
	return ""


func resolve_decision(choice_id: String) -> Dictionary:
	if decision.is_empty():
		return no("There is nothing to decide")
	var choice: Dictionary = {}
	for c: Dictionary in decision_choices():
		if c["id"] == choice_id:
			choice = c
	if choice.is_empty():
		return no("That is not one of the choices")
	if choice_problem(choice) != "":
		return no(choice_problem(choice))
	var e: Dictionary = choice["effects"]
	var subject: HeroData = hero(decision["subject"])
	var friend: HeroData = hero(decision["friend"])
	citadel.gold = maxi(0, citadel.gold + int(e.get("gold", 0)) - _choice_gold(choice))
	citadel.rations = maxf(0.0, citadel.rations + float(e.get("rations", 0.0)))
	citadel.scrap += int(e.get("scrap", 0)) - int(choice.get("scrap", 0))
	renown = maxi(0, renown + int(e.get("renown", 0)))
	citadel.lobby_panic = clampf(citadel.lobby_panic + float(e.get("panic", 0.0)), 0.0, 100.0)
	if not memorial.recovered.is_empty():
		var relic: Dictionary = memorial.recovered[0]
		if e.has("enshrine"):
			memorial.enshrine(relic)
		elif e.has("inherit"):
			memorial.recovered.erase(relic)
			relic["history"] = "Carried by %s until %s" % [relic["owner"], SideDoors.name_of(int(report.get("floor", 0)))]
			relic["quality"] = float(relic["quality"]) + 0.08
			if friend != null and friend.weapon["kind"] == relic["kind"]:
				_hand_over(friend, relic)
			else:
				citadel.armory.append(relic)
				if friend != null:
					say("%s cannot use %s. It hangs on the rack with their name under it." % [friend.given_name(), Tables.a_or_an(relic["kind"])])
		elif e.has("scrap"):
			memorial.recovered.erase(relic)
	# Anything else that came back goes on the rack, to be enshrined or used later
	for w: Dictionary in memorial.recovered.duplicate():
		memorial.recovered.erase(w)
		citadel.armory.append(w)
	if subject != null and e.has("tonic"):
		_mend(subject, 24.0, true)
	if subject != null and e.has("infirmary"):
		_to_cot(subject)
	if subject != null and e.has("worsen"):
		for i: String in subject.injury_hours:
			subject.injury_hours[i] = float(subject.injury_hours[i]) + 24.0
	for h: HeroData in heroes:
		if e.has("xp_all"):
			h.gain_xp(int(e["xp_all"]))
		for who: String in ["subject", "friend", "all", "angry"]:
			if e.has(who) and (who == "all" or (who == "angry" and h.loyalty < CourtyardEvents.ANGRY) or (who == "subject" and h == subject) or (who == "friend" and h == friend)):
				for k: String in e[who]:
					h.call("add_" + k, float(e[who][k]))
	if e.has("duel") and subject != null and friend != null:
		_fight_duel(subject, friend)
	if e.has("feud") and subject != null and friend != null and _next_stream("EVENT_CHOICE").chance(float(e["feud"])):
		bonds.bind(subject, friend, "sworn_enemies", "Bad Blood", str(e["feud_line"]).format(decision["values"]))
	if e.has("xp_pair"):
		for h: HeroData in [subject, friend]:
			if h != null:
				h.gain_xp(int(e["xp_pair"]))
	if e.has("closer") and subject != null and friend != null:
		bonds.bout(subject, friend)
		bonds.spend_time(subject, friend, float(e["closer"]))
	if e.has("practise") and subject != null:
		SkillFusionGraph.practise(subject, subject.main_skill(), int(e["practise"]))
	if e.has("attune") and subject != null:
		_try_attune(subject, float(e["attune"]) + 0.2 * int(subject.feats.get("mark_visits", 0)), _next_stream("EVENT_CHOICE"))
		subject.add_feat("mark_visits")
	if e.has("stones"):
		citadel.stones += int(e["stones"])
	if e.has("teach") and subject != null:
		for trade: String in e["teach"]:
			subject.artisan_aptitudes[trade] = mini(100, int(subject.artisan_aptitudes.get(trade, 0)) + int(e["teach"][trade]))
	if e.has("match") and subject != null:
		_match(subject)
	CourtyardEvents.also(self, e, subject, friend, decision["values"], decision["id"])
	if e.has("vow"):
		Strike.promise(self, subject, str((decision["values"] as Dictionary).get("want", "")))
	Dilemma.answer(self, e, subject, str((decision["values"] as Dictionary).get("dead", "")), str((decision["values"] as Dictionary).get("dead_id", "")))
	if e.has("wrote"):
		for gone: Dictionary in sent_away:
			if gone["rival"] == decision["values"]["rival"] and str(gone["name"]).begins_with(str(decision["values"]["who"])):
				gone["wrote"] = true
	if (e.has("sold") or e.has("sent")) and subject != null:
		if e.has("sold"):
			citadel.gold += int(decision["values"]["price"])
		send_away(subject, decision["values"]["rival"], "P2W Tyrant" if e.has("sold") else "Synthesis Grinder")
		say("%s packed in silence. %s sent a cart." % [subject.given_name(), decision["values"]["rival"]], "bad")
	if e.has("leave") and subject != null:
		Deeds.note(self, "walked", [subject.hero_id])
		_remove(subject)
		bonds.forget(subject.hero_id)
		say("%s walked out at first light and did not look back." % subject.given_name(), "bad")
	KnownMasters.answered(self, e, decision["id"], decision["values"])
	LeftBehind.answered(self, e)
	Revolt.answered(self, e, decision["id"], subject)
	Truth.answered(self, e, subject, decision["values"])
	Talk.answered(self, choice_id)
	Before.answered(self, decision, choice_id)
	Chains.begin(self, decision, choice_id)
	Finds.answered(self, e, decision)
	FairyWish.answered(self, e, decision)
	Village.answered(self, e, decision)
	AfterStar.answered(self, e, subject, friend)
	Watchers.answered(self, e, decision, subject)
	RiftRaidManager.answered(self, e)
	BackwardQuest.answered(self, e, subject)
	LastDoor.answered(self, e, decision)
	Reputation.answered(self, decision["id"], choice_id)
	Seasons.answered(self, e, decision)
	Saga.answered(self, e, decision)
	Errands.answered(self, e, decision)
	Regard.answers_lead(self, e, subject)
	Regard.answered(self)
	Reading.answered(self, e, subject, friend)
	Accounts.answered(self, e)
	Wanderer.answered(self, e, subject)
	decision = {}
	return OK


## A bout against a Purist's one-star, in front of everybody.
func _match(h: HeroData) -> void:
	var won: bool = _next_stream("DUEL").chance(CourtyardEvents.match_odds(h, clock.day()))
	h.gain_xp(60)
	h.fatigue = minf(100.0, h.fatigue + 15.0)
	renown = maxi(0, renown + (50 if won else -15))
	h.add_loyalty(6.0 if won else 1.0)
	h.add_stress(-6.0 if won else 10.0)
	say(("%s won, and helped them up. They bowed all the way to the gate." if won else "%s lost to somebody with a wooden sword and very good feet.") % h.given_name(),
		"good" if won else "bad")


## Wakes a dormant Engraving with some chance. Returns what happened, for the log and the altar.
func _try_attune(h: HeroData, chance: float, rng: DeterministicStream) -> bool:
	if h.dormant_engraving == "" or h.engraving_awake or not rng.chance(chance):
		say("%s reached for it and it was not there." % h.given_name())
		return false
	h.engraving_awake = true
	var e: String = EngravingData.find(h.dormant_engraving).display_name
	EventBus.engraving_awakened.emit(h, e)
	say("%s: %s is awake." % [h.given_name(), e], "good")
	return true


## Any weapon on the rack that once belonged to someone lost can still be enshrined.
func enshrine_from_armory(index: int) -> Dictionary:
	if busy() != "":
		return no(busy())
	if index < 0 or index >= citadel.armory.size() or not citadel.armory[index].has("owner"):
		return no("That never belonged to one of the fallen")
	if not memorial.enshrine(citadel.armory[index]):
		return no("The Archive is full")
	citadel.armory.remove_at(index)
	return OK


# ------------------------------------------------------------------ time

## Whether life at home stands still: a fight, a Promotion trial, a choice nobody has made, a debrief nobody has read.
func stands_still() -> bool:
	return busy() != "" or not report.is_empty()


## Real seconds with the app open, at the slow rate.
func feed_time(real_seconds: float) -> int:
	return _live(clock.feed(real_seconds)) if not stands_still() else 0


## Lobby seconds with somebody watching: real ones times the speed. Returns the hours that went by.
func feed_live(seconds: float) -> int:
	return _live(clock.feed_live(seconds)) if not stands_still() else 0


## A morning can end with a choice to make. Whatever was still due waits until it is made.
func _live(due: int) -> int:
	for i: int in due:
		if stands_still():
			clock.give_back(due - i)
			return i
		advance_hour()
	return due


## Time with the app closed. Stops at an empty larder, so nobody starves while you sleep.
var alone: bool = false              # this hour passes while the player is away; true only inside _hour_alone


func catch_up(now_unix: float) -> int:
	if raid != null:
		clock.last_seen_unix = now_unix    # the raid waits for you
		return 0
	away_minutes = clampi(int((now_unix - clock.last_seen_unix) / 60.0), 0, 9999999) if clock.last_seen_unix > 0.0 else 0
	var due: int = clock.feed_offline(now_unix)
	var done: int = 0
	for i: int in due:
		if citadel.rations <= 0.5:
			break
		_hour_alone()
		done += 1
	Regard.comes_back(self, away_minutes / 60.0)
	return done


func _hour_alone() -> void:
	Regard.wait_for_you(self, 1)
	alone = true
	advance_hour()
	alone = false


## The same on a device whose server has counted: so many hours here, so many minutes out there.
func was_away(hours: int, minutes: int) -> void:
	for i: int in hours:
		_hour_alone()
	away_minutes = minutes
	Regard.comes_back(self, minutes / 60.0)


func wait_until_dawn() -> Dictionary:
	if busy() != "":
		return no(busy())
	var n: int = clock.hours_until_dawn()
	for i: int in n:
		advance_hour()
	return {"ok": true, "reason": "", "hours": n}


func advance_hour() -> void:
	clock.hours += 1
	var rng: DeterministicStream = DeterministicStream.derive(root, "LOBBY", clock.hours)
	citadel.lobby_panic = maxf(0.0, citadel.lobby_panic - 1.1 - House.sum(citadel, "panic"))
	var veteran: bool = false
	var rested: bool = false
	for h: HeroData in heroes:
		rested = rested or h.terrace == 3
		veteran = veteran or (h.station == "yard" and h.star_rank >= 3)
	var taught: Dictionary = Masters.now(self)
	var early: Dictionary = Mornings.now(self, taught)
	for h: HeroData in heroes.duplicate():
		if raid != null and raid_squad.has(h.hero_id):
			continue
		var ctx: Dictionary = {
			"hour": clock.hour_of_day(), "panic": citadel.lobby_panic, "rations": citadel.rations, "overcrowded": overcrowded(),
			"has_friend": not bonds.bonded_partners(h.hero_id).is_empty(),
			"has_feud": not bonds.feuds_of(h.hero_id).is_empty() and int(h.feats.get("squared_day", 0)) != clock.day(),
			"grieving": int(mourning.get(h.hero_id, 0)) > 0, "order": everyone, "thinks": WhyUs.believes(self, h),
		}
		if taught.has(h.hero_id):
			LobbyLife.begin(self, h, taught[h.hero_id], "lesson", _lesson_with(h))
		elif early.has(h.hero_id):
			LobbyLife.begin(self, h, early[h.hero_id], "plan", Mornings.why(self, h.hero_id))
		else:
			LobbyLife.decide(self, h, ctx)
		_do_hour(h, veteran, rested, rng)
	Masters.hour(self, taught)
	Mornings.hour(self, early)
	_side_by_side()
	_company()
	Strike.hour(self)
	if clock.hour_of_day() == DilationClock.DAWN_HOUR:
		everyone = ""
		_dawn(rng)
		Mannerisms.dawn(self)
		Outland.dawn(self)
		Year.dawn(self)
		Wanderer.dawn(self)
	HomeDimension.hour(self)
	Beds.hour(self)
	Supper.hour(self)
	Hearth.hour(self)
	Household.hour(self)
	Week.hour(self)
	SmallWorks.hour(self)
	Scenes.hour(self)
	Earlier.hour(self)
	Regard.hour(self)
	note_openings()


## The other one of the two, for whoever teaches as much as for whoever learns.
func _lesson_with(h: HeroData) -> String:
	if not h.lessons.is_empty():
		return str(h.lessons["name"])
	for o: HeroData in heroes:
		if not o.lessons.is_empty() and o.lessons["id"] == h.hero_id:
			return o.given_name()
	return ""


## People posted together and both at work grow close, or, if they are enemies, worse.
func _side_by_side() -> void:
	var posts: Dictionary = {}          # station -> who is working there this hour
	for h: HeroData in heroes:
		if h.station != "barracks" and h.activity in ["Train", "Craft", "Cook", "Build", "Compose", "Dig", "Study", "Spar"] \
				and not (raid != null and raid_squad.has(h.hero_id)):
			posts.get_or_add(h.station, []).append(h)
	var hours: float = float(Tables.table("bonds")["work_hours"])
	for station: String in posts:
		var people: Array = posts[station]
		for i: int in people.size():
			for j: int in range(i + 1, people.size()):
				var a: HeroData = people[i]
				var b: HeroData = people[j]
				if bonds.feuding(a.hero_id, b.hero_id):
					bonds.grate(a.hero_id, b.hero_id, 1.0)
					a.add_stress(float(SocialBondManager.rules()["work_stress"]))
					b.add_stress(float(SocialBondManager.rules()["work_stress"]))
				else:
					bonds.spend_time(a, b, hours / (people.size() - 1))
					var with: Dictionary = Traits.pair(a, b)
					if not with.is_empty():
						a.add_stress(float(Traits.table()[with["kind"]]["stress"]))
						b.add_stress(float(Traits.table()[with["kind"]]["stress"]))


## The only way sanity comes back: not being alone.
func _company() -> void:
	var c: Dictionary = Tables.table("bonds")["company"]
	var supper: bool = clock.hour_of_day() == int(c["supper_hour"]) and citadel.rations > 0.5
	if clock.hour_of_day() == int(c["supper_hour"]):
		Witness.supper(self)
		Minds.supper(self)
	var tales: float = 0.0
	if supper:
		for h: HeroData in heroes:
			if not (raid != null and raid_squad.has(h.hero_id)):
				tales = minf(tales, Traits.sum(h, "supper"))       # two of them talk over each other
	for h: HeroData in heroes:
		if raid != null and raid_squad.has(h.hero_id):
			continue
		h.add_stress(tales)
		var near: bool = bonds.bonded_partners(h.hero_id).any(func(id: String) -> bool: return hero(id) != null and not (raid != null and raid_squad.has(id)))
		if not near:
			continue
		if h.activity == "Rest":
			h.add_sanity(float(c["rest"]))
		if supper:
			h.add_sanity(float(c["supper"]))


## An hour of a long shift. Past a point the hands stop listening, and tools are sharp.
func _long_hour(h: HeroData, rng: DeterministicStream) -> void:
	h.fatigue = minf(100.0, h.fatigue + 2.0)
	h.add_stress(0.8)
	h.add_loyalty(-0.25)
	if h.fatigue < 80.0 or h.activity == "Study" or not rng.chance(0.05):
		return
	var wound: String = "burn" if h.activity in ["Craft", "Cook", "Compose"] else "deep_gash"
	if h.persistent_injuries.has(wound):
		return
	h.add_injury(wound, Wounds.LIGHT)
	_to_cot(h)
	h.overtime = false
	h.add_loyalty(-4.0)
	say("%s was too tired to hold the tools, and was hurt. The long shifts are over for them." % h.given_name(), "bad")


## Long shifts, on or off.
func set_overtime(id: String, on: bool) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are gone")
	if on and not h.persistent_injuries.is_empty():
		return no("%s is hurt" % h.given_name())
	h.overtime = on
	return OK


## Protected people cannot be used up on the Synthesis Pad until you say otherwise. They may still be the one who stays.
func set_guarded(id: String, on: bool) -> Dictionary:
	var h: HeroData = hero(id)
	if h == null:
		return no("They are gone")
	h.guarded = on
	return OK


func answer_proposal(id: String, yes: bool) -> Dictionary:
	return Proposals.answer(self, id, yes)


func _eat(h: HeroData) -> void:
	citadel.rations = maxf(0.0, citadel.rations - 0.5 * House.times(citadel, "ration"))
	h.hunger = maxf(0.0, h.hunger - 60.0)
	h.fed = CitadelState.plate_for(citadel.fare, h.terrace)
	if Vows.fasts(self, h):              # bread and water: it fills, and that is all it does
		return
	h.add_stress(-1.0 - 2.0 * (h.fed - 0.3))
	h.add_loyalty(0.6 * (h.fed - 0.3))


## Under rested is whether anyone lives in the keep: those below work harder for it, or resent it.
func _do_hour(h: HeroData, veteran: bool, rested: bool, rng: DeterministicStream) -> void:
	var room: Dictionary = CitadelState.terrace_row(h.terrace)
	var rest: float = float(room["rest"])
	h.add_loyalty((float(room["loyalty"]) + House.loyalty(self, h)) / 24.0)
	h.add_stress(House.sum(citadel, "stress") / 24.0)
	var hopeful: bool = rested and h.terrace == 1 and h.loyalty >= 40.0
	if Wards.resents(self, h):
		h.add_loyalty(float(Wards.table()["grudge"]["loyalty"]) / 24.0)
	if rested and h.terrace == 1 and h.loyalty < 40.0 and not Wards.spared(self, h):
		h.add_loyalty(-0.8 / 24.0)
	h.hunger = minf(100.0, h.hunger + 4.2 * Traits.times(h, "hungers"))
	h.add_sanity(Traits.sum(h, "sanity_hour"))
	if h.hunger >= 95.0:
		h.add_stress(2.5)
		h.add_loyalty(-0.6)
	if overcrowded():
		h.add_stress(1.2)
	if citadel.lobby_panic > 30.0:
		h.add_stress(0.4)
	if citadel.side_of("quarters" if h.terrace == 3 and h.activity == "Rest" else h.station) == "far":
		h.add_stress(-float(CitadelState.ground()["far_calm"]))      # nobody walks past out here
	var able: float = able_to_work(h) * Traits.times(h, "works") * (Traits.times(h, "morning") if clock.hour_of_day() < 12 else 1.0)
	var was_tired: float = h.fatigue
	if h.activity in ["Craft", "Cook", "Build", "Compose", "Dig", "Study"]:
		h.add_stress(Traits.sum(h, "work_stress"))
	if h.overtime and LobbyUtilityAI.LONG_WORK.has(h.activity):
		able *= 1.35
		_long_hour(h, rng)
	match h.activity:
		"Train":
			var gain: float = 9.0 * citadel.power("yard") * able * (1.25 if h.inherited() else 1.0) * (1.25 if h.has_trait("Quick Study") else 1.0) * Traits.times(h, "learns") * House.times(citadel, "drill") * Officers.drill(self) * (1.1 if hopeful else 1.0) * HomeDimension.times(self, "learn")
			if veteran and h.star_rank <= 2:
				gain *= 2.0
			var second: HeroData = hero(bonds.rival_of(h.hero_id))
			if second != null and second.station == "yard":
				gain *= 1.2                  # nobody goes home first
			SkillFusionGraph.practise(h, h.main_skill(), roundi(gain))
			if bool(h.weapon_row().get("shield", false)):
				SkillFusionGraph.practise(h, "basic_shield", roundi(gain * 0.7))
				h.add_feat("blocks")
			else:
				SkillFusionGraph.practise(h, "focus", roundi(gain * 0.3))
				SkillFusionGraph.practise(h, "combat_instinct", roundi(gain * 0.15))
			h.add_feat("drill_hours")
			h.gain_xp(roundi(5.0 * citadel.power("yard") * able))
			h.fatigue = minf(100.0, h.fatigue + 6.0)
			_notice_potential(h)
		"Craft":
			h.fatigue = minf(100.0, h.fatigue + 5.0)
			_learn_trade(h, "blacksmithing")
			var worst: HeroData = null
			for o: HeroData in heroes:
				if o.equipped_weapon_durability < 100.0 and (worst == null or o.equipped_weapon_durability < worst.equipped_weapon_durability):
					worst = o
			if worst != null:
				worst.equipped_weapon_durability = minf(100.0, worst.equipped_weapon_durability
					+ 5.0 * able * (0.6 + float(h.artisan_aptitudes["blacksmithing"]) / 100.0) * citadel.power("smithy") * HomeDimension.times(self, "mend") / (1.0 + Neighbours.gives(citadel, "mend_time")))
			elif rng.chance(0.12 * able):
				Household.put(self, "scrap", 1.0)
		"Cook":
			h.fatigue = minf(100.0, h.fatigue + 4.0)
			_learn_trade(h, "cooking")
			var made: float = Tables.economy("rations_per_cook_hour") * able * (0.5 + float(h.artisan_aptitudes["cooking"]) / 100.0) * citadel.power("mess") * HomeDimension.times(self, "food")
			var cost: int = int(Tables.economy("ration_batch_gold"))
			if citadel.gold >= cost and citadel.rations < 60.0:
				citadel.gold -= cost
				Household.put(self, "pots", made, citadel.batch(float(h.artisan_aptitudes["cooking"]) / 100.0))
		"Eat":
			_eat(h)
			var saved: float = Neighbours.gives(citadel, "meal_rest", h.terrace)      # the part of the hour that is not spent on the way
			h.fatigue = maxf(0.0, h.fatigue - 12.0 * rest * saved)
		"Rest":
			rest *= Traits.times(h, "rests") * HomeDimension.times(self, "rest") * House.times(citadel, "rest") * (1.0 + Neighbours.gives(citadel, "sleep", h.terrace))
			rest *= 1.0 + 0.35 * (h.fed - 0.3)         # a good supper is half the night's sleep
			h.fatigue = maxf(0.0, h.fatigue - 12.0 * rest)
			h.add_stress(-1.6 * rest)
		"Heal":
			if h.persistent_injuries.is_empty():      # no wound of their own: they are the one with the bandages
				h.fatigue = minf(100.0, h.fatigue + 3.0)
				_learn_trade(h, "alchemy")
			else:
				var calm: float = 1.0 + Neighbours.gives(citadel, "cots")
				h.fatigue = maxf(0.0, h.fatigue - 8.0 * calm)
				h.add_stress(-1.2 * calm)
		"Talk":
			h.add_stress(-1.8)
			var other: HeroData = rng.pick(heroes)
			if other != h:
				bonds.spend_time(h, other, 2.0)
		"Own", "Stroll":
			h.add_stress(-1.2 * (1.0 + Neighbours.gives(citadel, "ease")))
		"Help":
			h.add_stress(-0.8)
			h.fatigue = minf(100.0, h.fatigue + 2.0)
			var with: HeroData = hero(str(h.doing.get("with", "")))
			if with != null:
				bonds.spend_time(h, with, 1.6)
				with.fatigue = maxf(0.0, with.fatigue - 1.0)
		"Mourn":
			mourning[h.hero_id] = int(mourning.get(h.hero_id, 0)) - 2
			h.add_stress(-1.5 - memorial.relics.size() * 0.3)
		"Duel":
			# Nobody settles it behind the Master's back. They square up, and at dawn it is brought to you
			var foe: HeroData = hero(bonds.feuds_of(h.hero_id)[0])
			if foe != null and not (raid != null and raid_squad.has(foe.hero_id)):
				h.feats["squared_day"] = clock.day()
				foe.feats["squared_day"] = clock.day()
				h.add_stress(3.0)
				if days_since("square") >= 2:      # it happens more often than anybody mentions it
					var ways: Array = LobbyLife.rules()["squares"]
					say(str(ways[int((told.get("square", {}) as Dictionary).get("times", 0)) % ways.size()]).format({"a": h.given_name(), "b": foe.given_name()}), "feud")
					_note_event({"id": "square", "subject": ""})
		"Brood":
			h.add_stress(0.4)
			h.add_loyalty(-0.4)
			h.fatigue = maxf(0.0, h.fatigue - 4.0)
		"Build", "Compose", "Study":
			h.fatigue = minf(100.0, h.fatigue + 3.0)
			_learn_trade(h, {"Build": ["carpentry", "alchemy"][clock.hours % 2], "Compose": "alchemy", "Study": "tactics"}[h.activity])
		"Dig":
			h.fatigue = minf(100.0, h.fatigue + 5.5)
			if crew_job() == "ward":
				Wards.work(self)
			elif crew_job() == "land":
				Outland.work(self)
			elif crew_job() == "clear":
				Garden.work(self)
			else:
				_dig(h, able)
		"Spar":
			h.fatigue = minf(100.0, h.fatigue + 5.0)
			SkillFusionGraph.practise(h, h.main_skill(), roundi(6.0 * citadel.power("arena") * able * (1.0 + Neighbours.gives(citadel, "drill"))))
			SkillFusionGraph.practise(h, "combat_instinct", roundi(3.0 * citadel.power("arena") * able * (1.0 + Neighbours.gives(citadel, "drill"))))
			_notice_potential(h)
		"Petition":
			h.add_stress(-0.8)
			if days_since("petition") >= 3 and rng.chance(0.2):
				_note_event({"id": "petition", "subject": ""})
				say([ "%s asked %s when they can go home.", "%s has written another letter to you and given it to %s.", "%s wants to know what the contract says. %s says there is no contract."][
					int(told["petition"]["times"]) % 3] % [h.given_name(), Tables.word("fairy")], "bad")
	if h.fatigue > was_tired:
		h.fatigue = was_tired + (h.fatigue - was_tired) * Traits.times(h, "tires")
	if int(mourning.get(h.hero_id, 0)) > 0:
		mourning[h.hero_id] = int(mourning[h.hero_id]) - 1
	elif not (h.activity == "Rest" and LobbyLife.night(clock.hour_of_day())) and Nature.work_on_goal(h):      # nobody finishes a carving asleep
		h.add_sanity(4.0)
		say("%s: %s" % [h.given_name(), Nature.done_words(h)], "good")
	if int(mourning.get(h.hero_id, 0)) <= 0:
		grief_for.erase(h.hero_id)
	if not h.persistent_injuries.is_empty():
		_mend(h, healing_rate(h), h.station == "infirmary")
	if h.stress >= 100.0:
		h.stress = 68.0
		h.add_sanity(-10.0)
		h.add_loyalty(-6.0)
		h.add_composure(-3.0)
		say("%s broke down in the courtyard and would not say why." % h.given_name(), "bad")
		Talk.note(self, "breakdown", h.hero_id)
		if days_since("fairy breakdown") >= 2:
			fairy_says("breakdown", "bad")


## Talent shows with time in the yard. The Anomaly sees it at once.
func _notice_potential(h: HeroData) -> void:
	if h.trait_known:
		return
	h.add_feat("yard_hours")
	var eye: bool = false
	for o: HeroData in heroes:
		eye = eye or (o.is_anomaly and o.station == "yard" and o != h)
	if eye or int(h.feats["yard_hours"]) >= 20:
		h.trait_known = true
		var room: int = h.growth_ceiling - h.star_rank
		if h.star_rank <= 2 and (room >= 3 or (h.dormant_engraving != "" and room >= 1)):
			say("%s moves like someone who was meant for more than %s." % [h.given_name(), h.profession.to_lower()], "good")


## When the last town of a land has gone, everybody hears it: it is their world, whichever land they are from.
func _land_lost(town: DimensionData) -> void:
	if not one_world or atlas.any(func(w: DimensionData) -> bool: return w.land == town.land and not collapsed.has(w.dimension_id)):
		return
	for h: HeroData in heroes:
		h.add_stress(5.0)
	var left: int = OneWorld.standing(self)
	say("The last lights in %s went out. " % town.land + ("That was all of %s. There is only here now." % town.whole if left == 0
		else "What is left of %s is %d land%s." % [town.whole, left, "" if left == 1 else "s"]), "bad")


## The hour a world goes dark. The time nobody was here does not count against it.
func ends_at(w: DimensionData) -> int:
	return w.collapse_clock_ticks + int(hearth.get("waited", 0))


func _dawn(rng: DeterministicStream) -> void:
	dawning = true
	BaseLevel.dawn(self)
	Wards.dawn(self)
	citadel.gold += RivalMasters.stipend(my_rank())
	var due: int = daily_upkeep()
	if citadel.gold >= due:
		citadel.gold -= due
	else:
		citadel.gold = 0
		for h: HeroData in heroes:
			h.add_loyalty(-4.0)
		say("There was not enough gold for wages and coal.", "bad")
	House.teach(self)
	for h: HeroData in heroes:
		h.boots = ""                       # washed by morning
	if citadel.rations < heroes.size():
		say("The larder is nearly empty. Put someone in the Mess Hall.", "bad")
	for w: DimensionData in atlas:
		if LastDoor.held(self):
			break
		if clock.hours >= ends_at(w) and not collapsed.has(w.dimension_id):
			collapsed[w.dimension_id] = true
			EventBus.collapse_clock_expired.emit(w.dimension_id)
			for h: HeroData in heroes:
				if h.home_dimension_id == w.dimension_id:
					h.add_stress(35.0)
					say("%s is gone. %s felt it before the message came." % [w.world_name, h.given_name()], "bad")
					if h.composure >= 60.0:
						h.add_feat("world_lost")
						h.add_composure(6.0)
						say("%s asked for the whetstone, and has not put it down." % h.given_name(), "good")
			_land_lost(w)
			Course.town_lost(self, w)
		elif ends_at(w) - clock.hours in range(48, 72) and heroes.any(func(h: HeroData) -> bool: return h.home_dimension_id == w.dimension_id):
			say("The client has three days left on the clock for %s. Somebody here was born there." % w.world_name, "bad")
	if heroes.size() >= 2 and rng.chance(0.25):
		var a: HeroData = rng.pick(heroes)
		var b: HeroData = rng.pick(heroes)
		if a != b:
			bonds.spend_time(a, b, 8.0)
	_new_rivals(rng)
	_ghosts(rng)
	_told_you()
	Traits.dawn(self)
	for h: HeroData in heroes:
		if h.feats.has("road_news") and not Roads.taken(h).is_empty():
			h.feats.erase("road_news")
			say("%s has found their own way with a weapon. %s: %s" % [h.given_name(), Roads.taken(h)["name"], Roads.taken(h)["text"]], "good")
	Masters.dawn(self)
	Custom.dawn(self)
	Schools.dawn(self)
	Origins.dawn(self)
	Selves.dawn(self)
	_read_pages()
	RivalLife.dawn(self)
	_weekly_board()
	_board_moved()
	SideDoors.morning(self)
	Week.morning(self)
	HouseName.dawn(self)
	GoingHome.dawn(self)
	Officers.dawn(self)
	Grudge.dawn(self)
	BossMemory.dawn(self)
	Reputation.dawn(self)
	FairyWish.dawn(self)
	Village.dawn(self)
	Market.dawn(self)
	Mastery.dawn(self)
	Watchers.dawn(self)
	RiftRaidManager.dawn(self)
	BackwardQuest.dawn(self)
	Course.dawn(self)
	Witness.dawn(self)
	Ambition.dawn(self)
	Seasons.dawn(self)
	Saga.dawn(self)
	Errands.dawn(self)
	Reading.dawn(self)
	Accounts.dawn(self)
	Mornings.dawn(self)
	Finds.dawn(self)
	Taken.dawn(self)
	Wild.dawn(self)
	Cache.dawn(self)
	Trodden.dawn(self)
	Pairs.dawn(self)
	LastWish.dawn(self)
	Keepsake.dawn(self)
	Lullaby.dawn(self)
	Unlit.dawn(self)
	Mourning.dawn(self)
	Quirks.dawn(self)
	Selves.dawn(self)
	Called.dawn(self)
	Minds.dawn(self)
	Arcs.look(self)
	Vows.dawn(self)
	Salin.dawn(self)
	Echo.dawn(self)
	TestRooms.dawn(self)
	var down: Dictionary = LeftBehind.dawn(self)
	Proposals.dawn(self)
	var urgent: Dictionary = Revolt.dawn(self)
	if decision.is_empty() and trial.is_empty() and raid == null:
		if urgent.is_empty():
			urgent = down
		if urgent.is_empty():
			urgent = WhyUs.asks(self)
		if urgent.is_empty():
			urgent = Truth.dawn(self)
		var ordinary: bool = urgent.is_empty() and Today.may_ask(self)      # in the first days one question is enough
		if ordinary:
			for ask: Callable in [Company.dawn, FairyWish.asks, Seasons.asks, AfterStar.asks, Watchers.asks, LastDoor.asks, BackwardQuest.asks,
					RiftRaidManager.asks, Village.asks, Saga.asks, Accounts.asks, Reading.asks, Errands.asks]:
				if urgent.is_empty():
					urgent = ask.call(self)
		if not urgent.is_empty():
			_ask(urgent)
		elif ordinary:
			_morning()
	dawning = false
	EventBus.day_started.emit(clock.day())


## One secret a morning at most, and only from somebody who has decided you may have it.
func _told_you() -> void:
	for h: HeroData in heroes:
		if Recollection.ready_to_tell(h) and not (raid != null and raid_squad.has(h.hero_id)):
			h.add_feat("secret_told")
			say("%s told you something, and asked you not to repeat it: %s" % [h.given_name(), h.secret], "good")
			return


## What somebody remembers of home so far. See Recollection.
func recollections(hero_id: String) -> Array[String]:
	var h: HeroData = hero(hero_id)
	return Recollection.known(h, world_of(h)) if h != null else [] as Array[String]


func _morning() -> void:
	var found: Dictionary = CourtyardEvents.roll(self, clock.day())
	Chains.tidy(self, found)
	if found.is_empty():
		if days_since("fairy dawn") >= FairyVoice.CHATTER_DAYS and heroes.size() > 0:
			fairy_says("dawn")
		return
	_ask(found)


## Puts one morning to the Master.
func _ask(found: Dictionary) -> void:
	for ev: Dictionary in Tables.table("events")["events"]:
		if ev["id"] == found["id"]:
			decision = found
			var title: String = str(ev["title"]).format(found["values"])
			decision["title"] = title.left(1).to_upper() + title.substr(1)
			decision["text"] = _words_for(ev).format(found["values"])
	_note_event(decision)
	Today.asked(self, "at dawn")


## Now and then two people with the same weapon notice each other.
func _new_rivals(rng: DeterministicStream) -> void:
	if not rng.chance(0.22):
		return
	var people: Array = rng.shuffled(heroes)
	for i: int in people.size():
		for j: int in range(i + 1, people.size()):
			var a: HeroData = people[i]
			var b: HeroData = people[j]
			if a.station == "yard" and b.station == "yard" and bonds.may_be_rivals(a, b):
				bonds.bind(a, b, "rivals", "Rivals", str(rng.pick(Tables.table("bonds")["rivalries"])).format({"a": a.given_name(), "b": b.given_name()}))
				return


## A fractured mind keeps the other one company for some nights.
func _ghosts(rng: DeterministicStream) -> void:
	for id: String in haunted.keys():
		var h: HeroData = hero(id)
		haunted[id]["nights"] = int(haunted[id]["nights"]) - 1
		if h == null or int(haunted[id]["nights"]) <= 0:
			haunted.erase(id)
		elif rng.chance(0.35):
			h.add_stress(9.0)
			h.add_sanity(-2.0)
			say("%s set two places at breakfast. The other one was for %s." % [h.given_name(), haunted[id]["name"]], "bad")


## Somebody passed you in the night, or you passed them. Only ever one name, the nearest.
func _board_moved() -> void:
	var rows: Array[Dictionary] = rankings()
	var me: int = my_rank()
	if last_rank > 0 and me != last_rank and renown > 0:
		var other: Dictionary = rows[me - 2] if me > last_rank else rows[me]
		if shows_from(RivalMasters.BOARD_FROM):
			say(("%s is past you on the board. %s You are number %d." if me > last_rank else "You are past %s on the board. %s You are number %d.") % [
				other["name"], other["line"], me], "bad" if me > last_rank else "good", true)
		if me < last_rank:
			RivalLife.passed(self, other["name"])
	last_rank = me


## Every seventh dawn the board is read out. A place on it is worth Gems, the only steady source of them.
func _weekly_board() -> void:
	if clock.day() % 7 != 1 or clock.day() < 7:
		return
	var rows: Array[Dictionary] = rankings()
	var me: int = my_rank()
	var gems: int = RivalMasters.prize(me)
	citadel.gems += gems
	if not shows_from(RivalMasters.BOARD_FROM):       # the Gems come all the same
		say("%d Gems came from the client for the week." % gems, "good")
		return
	say("The week's board is out. You are number %d of %d, %s. %d Gems came with it." % [me, rows.size(),
		"just ahead of %s" % rows[me]["name"] if me < rows.size() else "behind %s" % rows[me - 2]["name"], gems], "good" if me < rows.size() else "plain")


func days_since(event: String) -> int:
	return clock.day() - int(told[event]["day"]) if told.has(event) else 9999


## The next way of saying it. The first time is always the main text.
func _words_for(ev: Dictionary) -> String:
	var ways: Array = [ev["text"]] + (ev.get("more", []) as Array)
	return ways[int((told.get(ev["id"], {}) as Dictionary).get("times", 0)) % ways.size()]


func _note_event(d: Dictionary) -> void:
	d["asked"] = clock.hours
	for k: String in [d["id"], "%s %s" % [d["id"], d["subject"]]] if d["subject"] != "" else [d["id"]]:
		told[k] = {"day": clock.day(), "times": int((told.get(k, {}) as Dictionary).get("times", 0)) + 1}


## Gold due at the next dawn: wages, better rooms, and coal for what has been built.
func daily_upkeep() -> int:
	var due: int = int(Tables.economy("upkeep_per_hero")) * heroes.size()
	for h: HeroData in heroes:
		due += int(CitadelState.terrace_row(h.terrace)["upkeep"])
	for id: String in CitadelState.rows():
		if int(CitadelState.rows()[id]["build_cost"]) > 0:
			due += int(Tables.economy("facility_upkeep")) * citadel.level(id)
	return roundi(due * (1.0 - BaseLevel.gives(self, "wages")))


# ------------------------------------------------------------------ save

func to_dict() -> Dictionary:
	var people: Array[Dictionary] = []
	for h: HeroData in heroes:
		people.append(h.to_dict())
	return {
		"root": root, "difficulty": difficulty, "clock": clock.to_dict(), "citadel": citadel.to_dict(), "bonds": bonds.to_dict(),
		"memorial": memorial.to_dict(), "heroes": people, "cursors": cursors.duplicate(), "taken_names": taken_names.duplicate(),
		"one_world": one_world, "peopled": peopled, "rivals": rivals.duplicate(true), "salin": salin.duplicate(true), "vows": vows.duplicate(true), "echoes": echoes.duplicate(true), "testroom": testroom.duplicate(true), "tower_air": tower_air, "maps": maps, "lived": lived, "lore": lore.duplicate(true), "offer": offer.duplicate(true), "taken": taken.duplicate(true), "caches": caches.duplicate(true), "trodden": trodden.duplicate(true), "parleys": parleys.duplicate(true), "pairs": pairs.duplicate(true), "recipes": recipes.duplicate(true), "wishes": wishes.duplicate(true), "mesh": mesh.duplicate(true), "wild": wild.duplicate(true), "market": market.duplicate(true), "mastery": mastery.duplicate(true), "bosses": bosses.duplicate(true), "ambitions": ambitions.duplicate(true), "rift": rift.duplicate(true), "book": book.duplicate(true), "ending": ending.duplicate(true), "course": course.duplicate(true), "star_news": star_news.duplicate(), "watched": watched.duplicate(true), "accounts": accounts.duplicate(true), "mornings": mornings.duplicate(true), "hearth": hearth.duplicate(true), "beds": beds.duplicate(true), "floors_cleared": floors_cleared, "renown": renown, "opened": opened.duplicate(), "mourning": mourning.duplicate(), "grief_for": grief_for.duplicate(true), "collapsed": collapsed.duplicate(),
		"notes": notes.duplicate(true), "raid": raid.to_dict() if raid != null else {}, "raid_squad": raid_squad.duplicate(),
		"raid_start": raid_start.duplicate(true), "report": report.duplicate(true), "decision": decision.duplicate(true),
		"trial": trial.duplicate(true), "ruins": ruins.duplicate(true), "mock": mock.duplicate(true), "last_mock_day": last_mock_day,
		"told": told.duplicate(true),
		"closet": closet.duplicate(), "support": support.duplicate(), "codex": codex.duplicate(true), "traces": traces.duplicate(true), "ways": ways.duplicate(true), "lid": lid.duplicate(true), "last_dispatch": last_dispatch, "sent_away": sent_away.duplicate(true), "last_rank": last_rank, "gentle_start": gentle_start,
		"everyone": everyone, "patrol_day": patrol_day, "patrols_today": patrols_today, "doors_day": doors_day, "doors_used": doors_used.duplicate(),
		"base_generator_version": HomeDimension.version(citadel.dimension), "rank_hidden": rank_hidden, "base_level": base_level, "base_name": base_name, "crest": crest.duplicate(), "named_day": named_day, "name_read": name_read,
		"haunted": haunted.duplicate(true), "stories": stories.duplicate(true),
		"threads": threads.duplicate(true), "nemesis": nemesis.duplicate(true), "known": known.duplicate(true), "left": left.duplicate(true), "grudge": grudge.duplicate(true),
		"deeds": deeds.duplicate(true), "called": called.duplicate(), "wish": wish.duplicate(true), "company": company.duplicate(true), "village": village.duplicate(true), "village_last": village_last, "saga": saga.duplicate(true), "season": season.duplicate(true), "recent": recent.duplicate(true),
		"strike": strike.duplicate(true), "proposals": proposals.duplicate(true), "evolve": evolve.duplicate(true),
		"last_fight": last_fight.merged({"log": raid.log.duplicate(true), "hand": raid.hand_left.duplicate()}, true) if raid != null and raid.recording else last_fight, "spared": spared.duplicate(), "trip": trip.duplicate(true),
		"undo_log": undo_log.duplicate(true), "greeted": greeted, "lullaby": lullaby.duplicate(true),
	}


static func from_dict(d: Dictionary) -> GameSession:
	var s: GameSession = GameSession.create(d["root"], d["difficulty"], d.get("one_world", false))
	if d.get("peopled", false) == true and s.one_world:
		Peoples.arm(s)
	s.tower_air = d.get("tower_air", false)
	s.maps = d.get("maps", true)             # an older account has them from its next door on
	s.lived = d.get("lived", false)
	s.clock.from_dict(d["clock"])
	s.citadel.from_dict(d["citadel"])
	s.bonds.from_dict(d["bonds"])
	s.memorial.from_dict(d["memorial"])
	for row: Dictionary in d["heroes"]:
		s.heroes.append(HeroData.from_dict(row))
	s.wishes = (d.get("wishes", []) as Array).duplicate(true)
	for k: String in ["cursors", "rivals", "salin", "vows", "echoes", "testroom", "taken_names", "mourning", "grief_for", "collapsed", "raid_start", "report", "decision", "trial", "ruins", "mock", "told", "haunted", "known", "left", "grudge", "deeds", "called", "wish", "company", "village", "season", "strike", "last_fight", "spared", "saga", "lore", "offer", "taken", "caches", "trodden", "parleys", "pairs", "recipes", "mesh", "wild", "market", "mastery", "bosses", "ambitions", "rift", "book", "ending", "course", "star_news", "watched", "accounts", "mornings", "hearth", "lid", "ways", "beds", "lullaby", "trip"]:
		s.set(k, (d.get(k, {}) as Dictionary).duplicate(true))
	s.village_last = int(d.get("village_last", 0))
	s.undo_log = (d.get("undo_log", []) as Array).duplicate(true)
	s.greeted = d.get("greeted", false)
	s.last_mock_day = d.get("last_mock_day", 0)
	s.nemesis = (d.get("nemesis", {}) as Dictionary).duplicate(true)
	s.support.assign(d.get("support", []))
	s.closet.assign((d.get("closet", []) as Array).filter(func(c: Variant) -> bool: return c is String and not StarLook.read(c).is_empty()).slice(0, CLOSET))
	s.codex.assign((d.get("codex", []) as Array).duplicate(true))
	s.traces = (d.get("traces", {}) as Dictionary).duplicate(true)
	s.last_dispatch = d.get("last_dispatch", -1)
	s.last_rank = d.get("last_rank", 0)
	s.gentle_start = d.get("gentle_start", false)
	s.stories.assign((d.get("stories", []) as Array).duplicate(true))
	s.threads.assign((d.get("threads", []) as Array).duplicate(true))
	s.recent.assign((d.get("recent", []) as Array).duplicate(true))
	s.proposals.assign((d.get("proposals", []) as Array).duplicate(true))
	Officers.from_branch(s, d.get("officers", {}))
	var learned: Dictionary = Habits._dict(d.get("evolve"))
	if not learned.is_empty():
		s.evolve = {"v": int(Ways.table()["version"]), "folk": Folk.sound(learned.get("folk")), "custom": Custom.sound(learned.get("custom")), "schools": Schools.sound(learned.get("schools")), "towers": Rumour.sound(learned.get("towers"))}
	s.patrol_day = d.get("patrol_day", 0)
	s.everyone = str(d.get("everyone", ""))
	s.patrols_today = d.get("patrols_today", 0)
	s.doors_day = d.get("doors_day", 0)
	s.doors_used.assign(d.get("doors_used", []))
	s.sent_away.assign((d.get("sent_away", []) as Array).duplicate(true))
	Seasons.tune(s)
	s.heroes.assign(s.heroes.filter(func(h: HeroData) -> bool: return s.memorial.of(h.hero_id).is_empty()))     # nobody is both
	s.floors_cleared = d["floors_cleared"]
	s.rank_hidden = d.get("rank_hidden", false)
	s.base_level = d.get("base_level", BaseLevel.level(s))       # an older save has reached its level without a word
	s.base_name = d.get("base_name", "")
	s.crest = Crest.read(d.get("crest", {}))
	s.named_day = d.get("named_day", 0)
	s.name_read = d.get("name_read", false)
	s._apply_level()
	s.opened.assign(d.get("opened", []))
	s.renown = d["renown"]
	s.notes.assign((d["notes"] as Array).duplicate(true))
	s.raid_squad.assign(d["raid_squad"])
	if not (d["raid"] as Dictionary).is_empty():
		var by_id: Dictionary = {}
		for h: HeroData in s.heroes:
			by_id[h.hero_id] = h
		for row: Dictionary in s.mock.get("people", []):
			by_id[row["hero_id"]] = HeroData.from_dict(row)      # a practice fight has its own bodies
		var lent: bool = s.mock.has("week")
		s.raid = CombatSimulator.from_dict(d["raid"], Weekly.blueprint(int(s.mock["week"])) if lent else TowerGenerator.blueprint(s.root, d["raid"]["floor"], s.difficulty, d["raid"]["patrol"], d["raid"].get("mission", ""), s.tower_air, d["raid"].get("mood", {}), not (d["raid"].get("tour", {}) as Dictionary).is_empty()), by_id, SocialBondManager.new() if lent else s.bonds, "Standard" if lent else s.difficulty)
		if not (d["raid"].get("front", {}) as Dictionary).is_empty():
			OtherStair.restore(s.raid, d["raid"]["front"], TowerGenerator.blueprint(s.root, d["raid"]["floor"], s.difficulty, d["raid"]["patrol"], "", s.tower_air, d["raid"].get("mood", {})), by_id, s.bonds, s.difficulty)
		if StarRoad.is_hard(s.raid):
			StarRoad.harden(s.raid.bp)
		s._fill_bench()
		Rewatch.resume(s)
	if not d.has("ways"):
		StarRoad.catch_up(s)
	return s
