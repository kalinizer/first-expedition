class_name CombatSimulator extends RefCounted
## The whole expedition on a flat plane, in fixed steps, with no scene and no node.
## The arena scene only draws what is in here. Same blueprint + squad + stream + orders = same fight.

const SEES: float = 9.0                  # whoever is this close to a death has seen how it happened, see Accounts
const DT: float = 0.05
const MOVE_ORDER_TIME: float = 7.0
const HOLD_TIME: float = 1.6
## Places round a melee target, as angles from +x. +z is towards the camera, so 90 is in front of the
## target on screen and -90 is behind it. The sides come first: there nobody covers anybody.
const RING: Array[float] = [0.0, 180.0, 40.0, 140.0, -40.0, -140.0, 90.0, -90.0]
## How far in depth each archer or mage stands from the line to the target.
const LANES: Array[float] = [0.0, 1.7, -1.7, 3.4, -3.4, 5.1, -5.1]
## Two people cover each other on screen when they are closer than this, sideways and in depth.
const ROOM_X: float = 1.05
const ROOM_Z: float = 1.55
const AMBUSH_TIME: float = 5.0            # how long the bonus of a sprung ambush lasts
const AMBUSH_POWER: float = 1.4          # only while somebody else has the enemy's attention
const AMBUSH_PATIENCE: float = 25.0
const SCAVENGE_REACH: float = 8.0
## Each second inside: share of full health lost, and durability lost.
const HAZARDS: Dictionary = {"acid": {"hurt": 0.02, "wear": 3.0}, "magma": {"hurt": 0.05, "wear": 4.0},
	"poison": {"hurt": 0.03, "wear": 0.0}, "frost": {"hurt": 0.015, "wear": 0.5}, "fire": {"hurt": 0.05, "wear": 1.0}}
## What a formation is good for, besides where people stand. Loose has no bonus while things go well: it is what
## saves people when the boss swings.
const FORMATIONS: Dictionary = {
	"loose": {"sidestep": 0.10, "text": "Loose: room to move. More people step out of a big swing by themselves."},
	"line":  {"taken": 0.82, "text": "Line: 18% less damage for anyone with a friend close by."},
	"wedge": {"rush": 1.25, "text": "Wedge: 25% more damage in the first seconds of every wave."},
	"column": {"shots": 0.70, "march": 1.2, "text": "Column: narrow and quick. Arrows and fire do 30% less to it."}}
const TIRED_POWER: float = 0.18           # what complete exhaustion costs, see HeroData.tired()
const TIRED_SPEED: float = 0.15
const RUSH_TIME: float = 7.0
const SHOULDER: float = 2.8              # how close a friend has to be for the line to hold
const FRIEND_REACH: float = 4.0          # a bonded friend this near is worth this much less to be afraid of
const FRIEND_CALM: float = 8.0
const DREAD_REACH: float = 6.0          # how close the thing that hurt them has to be, a boss is felt anywhere
const PERIL: float = 0.3                # under this share of health, help that arrives is remembered
const KEEPER_REACH: float = 6.0          # how far from the closing portal somebody can still be grabbed
const BACKSTAB: float = 1.35             # what an Assassin does to somebody who is busy
const SLY_LOST: float = 2.5              # and how much further away they seem
const MEND_REACH: float = 7.0            # what a Priest does
const MEND_REST: float = 6.0
const MEND_SHARE: float = 1.4
const PORTAL_PACE: float = 1.35          # running for the way out
const PANIC_PACE: float = 1.1            # running without thinking
const KNIGHT_PULL: float = 1.4           # metres nearer than they are, in the eyes of a monster
const KNIGHT_TAKEN: float = 0.92
const RESOLVE_POWER: float = 0.05        # for people whose world has ended, and who decided to mind
const WARN_REST: float = 25.0
const WARD_PULL: float = 6.0             # metres nearer than it is, in the eyes of whoever came for it
const WARD_HELD: float = 1.5             # but nobody walks past a fighter who is this close
const WARD_GUARD: float = 0.45           # how much a hero minds a monster being far from what they guard
const WARD_LEASH: float = 6.8            # how far from it blades go to meet somebody
const WAGON_WALK: float = 4.5            # somebody has to be this near for the wagon to roll
const WAGON_FEAR: float = 4.0            # and no monster this near
const MEND_FROM: float = 0.75            # a carpenter leaves the fight for something this worn
const MEND_WOOD: int = 40                # Carpentry it takes
const MEND_TOUCH: float = 1.7
const WARD_GRIEF: float = 12.0
## What people do for each other. Each is rare or short, so the odds of a fight barely move.
const SHIELD_REACH: float = 2.4          # how near a friend has to be to step in
const SHIELD_PERIL: float = 0.45         # under this share of health they need it
const SHIELD_SHARE: float = 0.8          # what the blow is worth to the one who saw it coming
const SHIELD_HOLD: float = 0.9
const FREEZE_TIME: float = 1.5           # where somebody died in front of them
const FREEZE_SIGHT: float = 6.0          # it takes hold when the fighting gets this close
const KNEEL_TIME: float = 1.4
const QUAKE_WIDE: float = 2.4
const NEAR: float = 3.0                  # who counts as close, for those who fight better alone or in a crowd
const COMPANY: float = 3.5               # how far somebody covers or lifts the people beside them
const TEND_FROM: float = 0.75            # under this share of health a bandager comes over
const TEND_REACH: float = 2.2
const TEND_WALK: float = 9.0
const SHELTER: float = 0.30
const WALLED: float = 0.3                 # what a wall of somebody with five stars takes off a blow
const SHELTER_TIME: float = 4.0
const RALLY: float = 0.20
const RALLY_TIME: float = 6.0
const FAILING: float = 0.4
const SCORCHED: float = 0.15             # burnt this far down, somebody goes in and ends it
const BLEED_TIME: float = 3.0            # a wound loses about a third of what is left in it every second
const CHILLED: float = 0.6
const CHILL_TIME: float = 2.5
const MOURN_WAIT: float = 9.0            # a won fight waits this long, at most, for somebody to reach a body
const SLOT_THINK: float = 0.5
const PLAINER: float = 0.12              # how much likelier they get out of a blow on the second look
const HOLDS: float = 1.4                 # seconds somebody who got out of trouble stays out, unless it follows
const WAY_KEPT: float = 0.8              # seconds a corner on the way is kept in mind
const THROUGH: float = 1.8               # seconds somebody runs through fire that cannot be walked round
const IN_THE_FIRE: float = 6.0           # metres further an enemy seems who stands in it, to somebody with a blade
const PLANTED: float = 1.6               # seconds somebody keeps the ground they have taken before they look for better
const ELBOWS: float = 0.45               # how much they put up with there, see _crowding
const BACK_OFF: float = 2.4              # metres an archer goes back in one go, and then stands and shoots
const TO_A_BLADE: float = 9.0            # metres to a friend with a blade worth backing towards
const OFF_THE_BOW: float = 1.6            # how much sooner a blade takes on whoever stands in front of an archer
const ON_THE_TOES: float = 1.6
const BACK_REST: float = 2.6             # seconds until they do it again
const MY_OWN: float = 2.4                # metres nearer whoever they are on already seems
const ON_IT: float = 2.4                 # metres further an enemy seems for each friend too many already on it
const SEE_IT_THROUGH: float = 1.5        # and anybody they can hit from where they stand
const SWING_WIND: float = 4.4            # breath a second of swinging takes, before stamina and armour
const SHOT_WIND: float = 0.55            # a bow or a staff takes this share of it
const BLOCK_WIND: float = 3.0
const PARRY_WIND: float = 15.0
const ACT_WIND: float = 15.0
const WIND_BACK: float = 2.0             # a second, while fighting
const WIND_REST: float = 9.0             # a second, two and a half seconds after the last blow
const WINDED_AT: float = 10.0
const WINDED_UNTIL: float = 45.0
const WINDED_SLOW: float = 1.35
const FLARE_WIND: float = 30.0
const FLANK: float = 1.15                # a blow from the side or behind, whoever deals it
const NARROW: float = 1.3                # this near an opening in a wall nobody can get round you
const CRUSHED_BOSS: float = 0.5         # one of those knocks a boss out of what it was doing, and no longer than that
const PARRIED: float = 1.8               # how long a raider reels when a shield met the blow
const MISSED: float = 1.2                # and when it met nothing
const ACT_REACH: float = 5.0
const STAND_TIME: float = 4.0
const STAND_PULL: float = 5.0
const PIN_TIME: float = 2.5
const FIRE_WIDE: float = 2.4
const ROUTED: String = "Runs"
const HUNTS: String = "Hunts the hurt"
const STALK_PULL: float = 7.0            # metres nearer somebody at the back seems to a cutpurse
const RALLY_REACH: float = 6.0           # how far a standard carries
const STUCK: String = "Stuck fast"
const PACK_REACH: float = 5.5            # goblins count who is still standing this near them
const PACK_FRONT: float = 2.2            # and would rather not stand where a shield is
const ROUT_TIME: float = 3.0
const CULL_PULL: float = 6.0             # metres nearer somebody at death's door seems to a raider
const LAME_PULL: float = 1.5             # and somebody whose arm hangs or who drags a leg
const ELBOW_ROOM: float = 3.6            # nearer than this and whoever fights from afar moves off between shots
const LEAD_PULL: float = 1.4             # how much the leader's choice of enemy counts with the rest
const LEAD_ROOM: int = 2                 # and how many may already be on it, the leader included
const PEEL_PULL: float = 2.2             # getting an enemy off somebody badly hurt
const CHASE_REACH: float = 5.0           # nobody runs further than this from the rest after one enemy
const FALL_BACK: float = 0.32            # under this share of health they look for somebody to stand behind
const FALL_BACK_TIME: float = 2.4
const FALL_BACK_REST: float = 12.0
const FALL_BACK_REACH: float = 9.0
const EDGE_SPEED: float = 0.9            # metres a second that people edge apart
const EDGE_WALKING: float = 1.7          # more while walking, so that nobody marches behind somebody else

var bp: FloorBlueprint
var difficulty: String = "Standard"
var rng: DeterministicStream
var minds: DeterministicStream = DeterministicStream.new()   # who loses heart, apart from the blows
var ctl: InterferenceController = InterferenceController.new()
var bonds: SocialBondManager
var grief: float = 1.0

var units: Array[CombatUnit] = []
var shots: Array[Dictionary] = []        # arrows and firebolts in the air
var telegraphs: Array[Dictionary] = []   # boss attacks about to land
var hunter: Dictionary = {}              # see Nemesis: who waits here with a weapon that was one of ours
var keeper: Dictionary = {}              # see Keepers: who is paid to stand here
var mood: Dictionary = {}                # how the history of this world stands on this floor, see Lore.mood
var grudge: Dictionary = {}              # see Grudge: who comes for one of them
var guest: Dictionary = {}               # see LeftBehind: somebody nobody here wants to kill
var guest_hero: HeroData = null          # who that is, read from guest when it is asked for
var drops: Array[Dictionary] = []        # weapons of the dead, on the ground
var time: float = 0.0
var ticks: int = 0
var next_uid: int = 0
var next_wave: int = 0
var quiet: float = 0.0                   # seconds since the last monster died
var reinforce_in: float = 0.0
var keepers: Array[String] = []          # who holds the portal: Party 2. Each can reach one person who would be left behind
var outcome: String = ""                 # "", "clear", "wipe", "evacuated"
var timeline: Array[Dictionary] = []     # what the debrief is built from
var events: Array[Dictionary] = []       # this tick's happenings for the view; cleared every tick
var plan: Dictionary = {}                # what the Master drew before the door opened
var front: CombatSimulator = null       # the second squad's own fight, see OtherStair
var slighted: Array[String] = []         # whose one condition was broken at the door, see HighStars
var mock: bool = false                   # a wargame in the Tactical Post, on copies
var mock_side: String = ""               # "heroes" or "monsters": whom the Master commands in it
var structures: Array[Dictionary] = []   # {id, kind, pos, hp, max_hp, radius}
var taken: Dictionary = {}               # somebody they may drag off, have dragged off or hold here, see Taken
var tour: Dictionary = {}                # where they have been on a floor to explore, see Explore
var trace: Dictionary = {}                   # what lies here that no goal mentions. See Trace.gd
var ground_weapons: Array[Dictionary] = []   # {kind, look, pos}
var boss_parts: Array[Dictionary] = []   # {id, name, hp, max_hp, broken, effect}
var bought: Array[String] = []           # Combat Shop items already used in this raid
var mind: Dictionary = {}                # the squad's plan and what its dead have taught it, see SquadMind
var busy_form: bool = false               # a technique is being carried out this very moment, see Forms
var rush: float = 0.0                    # seconds left of a wedge's first charge
var night: Dictionary = {}               # an infiltration, see NightWatch. Empty in every other fight
var winter: Dictionary = {}              # fires, ice and whether it is blowing, see Winter. Empty below Floor 21
var shift_rest: float = 0.0              # seconds until somebody can call the next formation for nothing
var chained: Dictionary = {}             # id of a chain -> how often it came off
var turn: Dictionary = {}                # a goal that changes on the way, see Turn
var twist: Dictionary = {}               # what is wrong with this floor beside who lives there, see Twists
var boss_way: Dictionary = {}            # what kind of somebody its boss is, see BossWays
var mercy: Dictionary = {}               # the order to hold back, see Mercy
var bench: Dictionary = {}               # who stands at the portal and could step in, see Reserve
var recording: bool = false              # every order is written down, see Rewatch
var led: bool = false                    # an order that one of the squad gives, see HandOver
var replaying: bool = false              # and here they are read back
var log: Array[Dictionary] = []
var log_at: int = 0
var hand_left: Array = []                # energy and slow time as the last step left them
var _doing: String = ""                  # the technique whose blows are landing right now
var _friends: Dictionary = {}            # uid -> the units of whoever they are bonded to; worked out when first needed
var _warned: Dictionary = {}             # what the fairy has already called out -> when
var body_seed: int = 0                   # where blows land, see Anatomy
var gives: bool = false                  # whether a part can take too much. A fight begun in an older build ends by its own rules
var _told: int = 0                       # how many of them the last tick already announced
var record: Dictionary = {}               # what is said about the fight afterwards, see Aftermath. Never read by the fight
var _marked: float = 0.0                  # how long the blow that is landing now was marked, for whoever was under it then


func setup(blueprint: FloorBlueprint, squad: Array[HeroData], leader_id: String, bond_manager: SocialBondManager,
		diff: String, stream: DeterministicStream, grief_factor: float, battle_plan: Dictionary = {}, side: String = "",
		sways: Dictionary = {}) -> void:
	bp = blueprint
	difficulty = diff
	rng = stream
	body_seed = stream.state             # only read: where a blow lands must not change what happens, see Anatomy
	gives = Anatomy.giving
	bonds = bond_manager
	grief = grief_factor
	plan = battle_plan.duplicate(true)
	mock = side != ""
	mock_side = side
	var fighters: Array[CombatUnit] = []
	for h: HeroData in squad:
		var u: CombatUnit = CombatUnit.new()
		u.uid = next_uid
		next_uid += 1
		u.team = 0
		u.hero = h
		u.label = h.given_name()
		u.leader = h.hero_id == leader_id
		u.sway = sways.get(h.hero_id, {})
		_refresh(u)
		u.hp = u.max_hp
		units.append(u)
		fighters.append(u)
	for u: CombatUnit in fighters:
		u.pos = (bp.spawn_point() + _formation_place(u)).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
		if bp.land != null:
			_keep_inside(u, bp.spawn_point())   # nobody starts in a wall, or behind one
		u.last_pos = u.pos
	if not bp.ward.is_empty():
		_build(bp.ward["kind"], Vector2(float(bp.ward["at"][0]), float(bp.ward["at"][1])), float(bp.ward["hp"]), float(bp.ward["radius"]))
	for at: Vector2 in bp.barricades:
		_build("barricade", at, bp.barricade_hp)
	if not bp.guards.is_empty():
		NightWatch.begin(self)
	Winter.begin(self)
	Explore.begin(self)
	_spawn_due_waves()


## One number from the formation in use, or the value that changes nothing. Practice monsters have no formation.
func _shape(key: String, none: float = 1.0) -> float:
	return float((FORMATIONS[plan.get("formation", "loose")] as Dictionary).get(key, none)) if not plan.is_empty() else none


## Where somebody stands in the squad, relative to its middle. +x is towards the enemy.
func _formation_place(u: CombatUnit) -> Vector2:
	var alive: bool = units.size() > 5 and not bench.is_empty()      # with a second squad behind them, the places of the dead are filled
	var melee: bool = u.style == "melee"
	var i: int = 0
	var seat: int = 0
	for o: CombatUnit in units:
		if o.team != 0 or alive and not o.active() and o != u:
			continue
		if (o.style == "melee") == melee:
			if o == u:
				seat = i
			i += 1
	var row: int = seat                  # counted through the whole squad, fighters first
	for o: CombatUnit in units:
		row += int(not melee and o.team == 0 and o.style == "melee" and (not alive or o.active()))
	seat = mini(seat, 4)
	row = mini(row, 5)
	match str(plan.get("formation", "loose")):
		"line":        # everyone abreast, fighters in the middle, archers one step back on the ends
			return Vector2(1.6 if melee else -0.6, [0.0, 1.6, -1.6, 3.2, -3.2][mini(row, 4)])
		"wedge":       # the first fighter at the tip
			return Vector2([2.6, 1.3, 1.3, 0.0, 0.0][seat], [0.0, 1.5, -1.5, 3.0, -3.0][seat]) if melee else Vector2(-1.2, [0.0, 1.7, -1.7, 3.4, -3.4][seat])
		"column":      # narrow, for gaps
			return Vector2(2.4 - row * 1.05, 0.5 if row % 2 == 0 else -0.5)            # five fit between the front and the wall behind
	if melee:
		# Zigzag, not a straight file: seen from above and in front, a file hides everyone but the first
		return Vector2([1.9, 0.9, 0.9, 1.9, 1.9][seat], [0.0, 1.6, -1.6, 3.0, -3.0][seat])
	return Vector2(-0.8, [0.9, -0.9, 2.5, -2.5, 0.0][seat])


## Recomputed whenever something about the hero changes mid-fight.
func _refresh(u: CombatUnit) -> void:
	var h: HeroData = u.hero
	h.forget_sums()
	var broken: bool = h.weapon_broken() or u.scavenged != "" or u.special_cd.has("bare")
	var w: Dictionary = hand_row(u)
	u.style = w["style"]
	u.swing = w["anim"]
	u.reach = float(w["range"]) * (float(bp.air.get("shots", 1.0)) if w["style"] != "melee" else 1.0)
	u.max_hp = h.max_hp()
	if not broken:
		u.power = (float(w["atk"]) * float(h.weapon["quality"]) + float(h.get(w["stat"]))) * (1.0 + h.skill_level(w["skill"]) * 0.04)
	else:
		u.power = (float(w["atk"]) + float(h.get(w["stat"]))) * float(w.get("power", 0.8))
		if u.scavenged == "":
			u.power *= 1.0 + h.effect("bare_power")
	u.power *= (1.0 + h.effect("power") + (RESOLVE_POWER if h.feats.has("world_lost") else 0.0) + float(u.sway.get("power", 0.0))) * (1.0 - TIRED_POWER * h.tired())
	if u.style == "magic" and bought.has("torch_mastery"):
		u.power *= 1.0 + float(shop_rows()["torch_mastery"]["fire_power"])
	var shield: bool = bool(w.get("shield", false))
	u.armor = h.star_rank * 1.2 + (1.5 if shield else 0.0) + h.armour_worth()
	u.interval = float(w["interval"]) / (1.0 + h.dexterity * 0.010)
	u.speed = (2.7 + h.dexterity * 0.02) * (1.0 + h.effect("speed") + (float(shop_rows()["basic_riding"]["speed"]) if bought.has("basic_riding") else 0.0)) * (1.0 - TIRED_SPEED * h.tired()) * (1.0 - h.armour_drag())
	u.crit = 0.04 + h.dexterity * 0.004 + h.effect("crit")
	u.dodge = 0.02 + h.dexterity * 0.004 + h.skill_level("combat_instinct") * 0.008 + h.effect("dodge") + (0.05 if h.has_trait("Cautious") else 0.0)
	u.block = 0.20 + h.skill_level("basic_shield") * 0.015 if shield else 0.0
	Anatomy.still_gone(u)
	Styles.makes_do(u)


## What is in their hands right now: their own weapon, something picked up, or nothing.
static func hand_row(u: CombatUnit) -> Dictionary:
	if u.scavenged != "":
		return u.borrowed if not u.borrowed.is_empty() else Tables.table("floors_1_20")["scavenged"][u.scavenged]
	return u.hero.weapon_row() if not u.hero.weapon_broken() and not u.special_cd.has("bare") else Tables.table("floors_1_20")["barehanded"]


## A Knight is only a Knight with a sword in hand, their own or one off the ground.
static func _knightly(u: CombatUnit) -> bool:
	return u.hero.hero_class == "Knight" and hand_kind(u) == "sword"


## An Assassin is only one with a dagger in hand.
static func _sly(u: CombatUnit) -> bool:
	return u.hero.hero_class == "Assassin" and hand_kind(u) == "dagger"


## The kind of weapon in hand, for weak points. "none" when bare.
static func hand_kind(u: CombatUnit) -> String:
	return u.hero.weapon["kind"] if not u.hero.weapon_broken() and u.scavenged == "" and not u.special_cd.has("bare") else str(hand_row(u)["kind"])


## Whether a kind of weapon fits the gap in a boss's armor: the kind itself, or one that works like it.
static func finds_weak_point(kind: String, gap: String) -> bool:
	return kind == gap or str((Tables.table("heroes")["weapons"] as Dictionary).get(kind, {}).get("like", "")) == gap


static func shop_rows() -> Dictionary:
	return Tables.table("shop")["items"]


# ------------------------------------------------------------------ queries

func unit(uid: int) -> CombatUnit:
	if uid < 0:
		return null
	if uid < units.size() and units[uid].uid == uid:       # nobody is ever taken off the list, so this is where they are
		return units[uid]
	for u: CombatUnit in units:
		if u.uid == uid:
			return u
	return null


## Asked dozens of times a step, so the answer is kept until somebody falls, leaves or arrives. It is not to be changed.
func living(team: int) -> Array[CombatUnit]:
	return in_it(team).duplicate()


## The same, shared and read-only, for the fight itself.
func in_it(team: int) -> Array[CombatUnit]:
	if _living_at != CombatUnit.leavings or _living_of != units.size():
		_living_at = CombatUnit.leavings
		_living_of = units.size()
		for side: int in 2:
			var out: Array[CombatUnit] = []
			for u: CombatUnit in units:
				if u.team == side and not u.dead and not u.gone:
					out.append(u)
			out.make_read_only()
			_living[side] = out
	return _living[team]


var _living: Array = [[], []]
var _living_at: int = -1
var _living_of: int = -1


func the_boss() -> CombatUnit:
	for u: CombatUnit in units:
		if u.boss:
			return u
	return null


## The enemies there is anything to do about: not one that is under the snow or lost in it.
func in_sight() -> Array[CombatUnit]:
	return living(1).filter(func(m: CombatUnit) -> bool: return not m.hidden and not Parley.parted(m))


func _nearest(to: Vector2, list: Array[CombatUnit]) -> CombatUnit:
	var best: CombatUnit = null
	var least: float = INF
	for u: CombatUnit in list:
		var far: float = u.pos.distance_squared_to(to)
		if best == null or far < least:
			best = u
			least = far
	return best


func _leader_calm() -> float:
	for u: CombatUnit in units:
		if u.leader and u.active():
			return float(u.hero.artisan_aptitudes.get("tactics", 0)) * 0.08 + (6.0 if u.hero.is_anomaly else 0.0)
	return 0.0


## The Self-Aware Anomaly at the head of the squad, while they stand.
func anomaly_leads() -> bool:
	if mock_side == "monsters":
		return false                     # they are on the other side of the table
	for u: CombatUnit in units:
		if u.leader and u.active():
			return u.hero.is_anomaly
	return false


## Somebody with five stars at the head of the squad needs fewer words.
func officer_leads() -> bool:
	return mock_side != "monsters" and units.any(func(u: CombatUnit) -> bool: return u.leader and u.active() and u.hero.star_rank >= InterferenceController.OFFICER_STAR)


## What an arrow costs now. A better Tactical Post makes every order cheaper, the Anomaly more so.
func arrow_cost() -> float:
	return (ctl.arrow_price() - (InterferenceController.OFFICER if officer_leads() else 0.0)) * (InterferenceController.RELAY_SHARE if anomaly_leads() else 1.0)


## "" when an arrow can be sent now, otherwise the reason it cannot. Screens ask this before they slow time.
func order_problem() -> String:
	if outcome != "" or ctl.evac_called:
		return "Too late for that"
	if ctl.ce >= arrow_cost() or relay_ready():
		return ""
	return "Not enough Command Energy"


## Starts aiming an arrow: "" when it can be sent, otherwise the reason it cannot. Slows time only with the
## energy the arrow does not need, so whatever could be aimed can be sent. ctl.stop_slowmo() ends it.
func begin_aim() -> String:
	var why: String = order_problem()
	if why == "":
		ctl.start_aim(arrow_cost())
	return why


## With no energy left, the Anomaly can still pass one order on, and then needs a while.
func relay_ready() -> bool:
	return anomaly_leads() and ctl.relay_cd <= 0.0


## A leader with real tactical insight (above 60) shortens the wait between flares, by up to 30%.
func flare_wait() -> float:
	for u: CombatUnit in units:
		if u.leader and u.active():
			return ctl.flare_rest() * (1.0 - clampf((float(u.hero.artisan_aptitudes.get("tactics", 0)) - 60.0) * 0.0075, 0.0, 0.3))
	return ctl.flare_rest()


## 0 to 100: how bad it looks to walk to that spot.
func danger_at(p: Vector2) -> float:
	var d: float = 0.0
	for m: CombatUnit in in_it(1):
		var away: float = m.pos.distance_to(p)
		if away < 5.0:
			d += float(MonsterFactory.row(m.kind)["threat"]) * 9.0 * (1.0 - away / 10.0)
	for t: Dictionary in telegraphs:
		if _inside(t, p):
			d += 35.0
	return clampf(d, 0.0, 100.0)


# ------------------------------------------------------------------ orders

## Returns {ok, reason, obeyed: [uid], refused: {uid: tag}}.
func issue_tactical_arrow(from: Vector2, to: Vector2, target_part_id: String = "") -> Dictionary:
	if order_problem() != "":
		return {"ok": false, "reason": order_problem()}
	Rewatch.note(self, "arrow", [from, to, target_part_id])
	Parley.broken(self)
	var relayed: bool = not ctl.spend(arrow_cost())
	if relayed:
		# The Anomaly knows what you were about to say, and says it
		ctl.relay_cd = InterferenceController.RELAY_COOLDOWN
		ctl.ce = 0.0
	if mock_side == "monsters":
		return _order_monsters(from, to.clamp(Vector2(1, 1), bp.size - Vector2(1, 1)))
	if Twists.swallows(self, from, to, target_part_id, relayed):
		events.append({"t": "arrow", "from": from, "to": to, "ok": true, "relayed": relayed, "part": "", "who": []})
		return {"ok": true, "reason": "", "obeyed": [], "refused": {}, "relayed": relayed, "late": ""}
	BossWays.ordered(self, to)
	return arrow_lands(from, to, target_part_id, relayed)


## It is heard. In fog that is a while after it was given, see Twists.
func arrow_lands(from: Vector2, to: Vector2, target_part_id: String, relayed: bool) -> Dictionary:
	var goal: Vector2 = to.clamp(Vector2(1, 1), bp.size - Vector2(1, 1))
	var late: String = Aftermath.too_late(self, from, InterferenceController.ARROW_REACH)
	var piece: Dictionary = CombatRules.part(self, target_part_id)
	var aim: bool = not piece.is_empty() and not piece["broken"] and the_boss() != null and the_boss().active()
	var called: Array[CombatUnit] = []
	for u: CombatUnit in in_it(0):
		if u.pos.distance_to(from) <= InterferenceController.ARROW_REACH:
			called.append(u)
	if called.is_empty():
		var n: CombatUnit = _nearest(from, in_it(0))
		if n != null:
			called.append(n)
	var out: Dictionary = {"ok": true, "reason": "", "obeyed": [], "refused": {}}
	var there: float = maxf(0.0, danger_at(goal) - _leader_calm() - (InterferenceController.RELAY_CALM if relayed else 0.0))
	for u: CombatUnit in called:
		# Nobody argues about being sent somewhere safer than where they stand
		var danger: float = there if there > danger_at(u.pos) else there * 0.3
		var tag: String = Psyche.PANICKED if u.panic > 0.0 else Psyche.judge_order(
			u.hero, u.fear, danger, _ally_in_need(u, goal, false), _ally_in_need(u, goal, true), float(u.sway.get("obey", 0.0)))
		if tag == "" and Vows.refuses(self, u, goal):
			tag = Psyche.SWORN
		if tag == "":
			var spread: Vector2 = (u.pos - from).limit_length(1.6)
			u.order_pos = (goal + spread).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
			u.order_left = MOVE_ORDER_TIME
			u.aim_part = target_part_id if aim else ""
			if aim:
				u.order_left = float(CombatRules.rules("parts")["aim_time"])
				u.order_pos = CombatRules.stand_for(self, u, the_boss(), piece)
			_step_out(u)
			u.order_was_scary = u.fear > 40.0 and u.hero.composure < 50.0
			u.target = -1
			u.windup = -1.0
			u.dodge_left = 0.0
			NightWatch.ordered(self, u, goal)
			out["obeyed"].append(u.uid)
		else:
			out["refused"][u.uid] = tag
			_refuse(u, tag)
	out["relayed"] = relayed
	out["late"] = late
	Aftermath.reached(self, out["obeyed"], (out["refused"] as Dictionary).keys())
	Trace.sent(self, goal, out["obeyed"])
	events.append({"t": "arrow", "from": from, "to": goal, "ok": not (out["obeyed"] as Array).is_empty(), "relayed": relayed, "part": target_part_id if aim else "", "who": (out["obeyed"] as Array).duplicate()})
	return out


## In a wargame the Master may play the other side. Painted goblins do not argue.
func _order_monsters(from: Vector2, goal: Vector2) -> Dictionary:
	var out: Dictionary = {"ok": true, "reason": "", "obeyed": [], "refused": {}}
	var called: Array[CombatUnit] = in_it(1).filter(func(m: CombatUnit) -> bool: return m.pos.distance_to(from) <= InterferenceController.ARROW_REACH)
	if called.is_empty() and not in_it(1).is_empty():
		called.append(_nearest(from, in_it(1)))
	for u: CombatUnit in called:
		u.order_pos = (goal + (u.pos - from).limit_length(1.6)).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
		u.order_left = MOVE_ORDER_TIME
		u.windup = -1.0
		out["obeyed"].append(u.uid)
	events.append({"t": "arrow", "from": from, "to": goal, "ok": not called.is_empty()})
	return out


func _ally_in_need(u: CombatUnit, goal: Vector2, bonded_only: bool) -> bool:
	var partners: Array[String] = bonds.bonded_partners(u.hero.hero_id)
	for a: CombatUnit in in_it(0):
		if a == u or _estranged(u, a) or (bonded_only and not partners.has(a.hero.hero_id)):
			continue
		if a.ratio() < 0.4 and a.pos.distance_to(u.pos) < 5.0 and a.pos.distance_to(goal) > 3.5:
			return true
	return false


func _refuse(u: CombatUnit, tag: String) -> void:
	u.tag = tag
	u.tag_left = 2.6
	events.append({"t": "refuse", "uid": u.uid, "tag": tag})
	timeline.append({"at": time, "kind": "refusal", "hero": u.hero.hero_id, "name": u.label, "tag": tag})
	EventBus.order_refused.emit(u.hero, tag)


func rally_flare(at: Vector2) -> Dictionary:
	if outcome != "" or ctl.evac_called:
		return {"ok": false, "reason": "Too late for that"}
	if ctl.flare_cd > 0.0:
		return {"ok": false, "reason": "Flare ready in %d s" % ceili(ctl.flare_cd)}
	if ctl.ce < InterferenceController.FLARE_COST:
		return {"ok": false, "reason": "Not enough Command Energy"}
	Rewatch.note(self, "flare", [at])          # only what is really done: a server never hears of the rest
	ctl.spend(InterferenceController.FLARE_COST)
	ctl.flare_cd = flare_wait()
	var freed: int = 0
	var late: String = Aftermath.too_late(self, at, InterferenceController.FLARE_RADIUS)
	var saw_it: Array[int] = []
	for u: CombatUnit in in_it(1 if mock_side == "monsters" else 0):
		if u.pos.distance_to(at) <= InterferenceController.FLARE_RADIUS:
			saw_it.append(u.uid)
			if u.hero == null:
				u.flare = InterferenceController.FLARE_TIME
				continue
			freed += int(u.panic > 0.0)
			u.panic = 0.0
			u.flare = InterferenceController.FLARE_TIME
			u.hero.add_stress(-5.0)
			u.wind = minf(wind_top(u), u.wind + FLARE_WIND)
			u.winded = u.winded and u.wind < WINDED_UNTIL
			u.special_cd["act"] = 0.0
			u.special_cd["urged"] = 3.0  # whatever they were saving, now is the time
	if not night.is_empty():
		NightWatch.shine(self, at)
	events.append({"t": "flare", "at": at})
	timeline.append({"at": time, "kind": "flare", "freed": freed})
	Aftermath.reached(self, saw_it)
	return {"ok": true, "reason": "", "freed": freed, "late": late}


func emergency_evacuate() -> Dictionary:
	if mock:
		return {"ok": false, "reason": "Nobody can be lost on this table"}
	if outcome != "" or not ctl.can_retreat():
		return {"ok": false, "reason": "Too late for that"}
	Rewatch.note(self, "evac", [])          # only what is really done: a server never hears of the rest
	var mid: Vector2 = Vector2.ZERO
	var squad: Array[CombatUnit] = in_it(0)
	for u: CombatUnit in squad:
		mid += u.pos / squad.size()
	_open_portal(mid)
	timeline.append({"at": time, "kind": "evac"})
	return {"ok": true, "reason": ""}


func _open_portal(mid: Vector2) -> void:
	# Behind the squad, on their own side of any wall, so nobody has to run through the enemy
	var room: int = bp.room_of(mid)
	if bp.rooms.is_empty():
		var left_edge: float = 1.4 if room == 0 else float(bp.walls[room - 1]["x"]) + 1.4
		ctl.portal = Vector2(maxf(mid.x - 4.5, left_edge), clampf(mid.y, 1.5, bp.size.y - 1.5))
	else:                                # on open ground, away from whoever is nearest
		var foe: CombatUnit = _nearest(mid, in_it(1))
		var away: Vector2 = (mid - foe.pos).normalized() if foe != null else Vector2.LEFT
		ctl.portal = bp.land.beside(mid + away * 4.5, mid)
	ctl.portal_left = InterferenceController.PORTAL_TIME
	ctl.evac_called = true
	if not night.is_empty():
		NightWatch.shine(self, ctl.portal)
	events.append({"t": "portal", "at": ctl.portal})


## What this visit is about: the stone or the wagon. Empty on every other floor. setup() builds it first.
func ward() -> Dictionary:
	return structures[0] if not bp.ward.is_empty() and not structures.is_empty() else {}


func _ward_stands() -> bool:
	return not ward().is_empty() and float(ward()["hp"]) > 0.0


func ward_home() -> bool:
	return not bp.ward.has("pace") or ward().is_empty() or (ward()["pos"] as Vector2).x >= bp.ward_end()


## A wagon rolls while somebody walks with it and nothing is close enough to stop it.
func _tick_ward(dt: float) -> void:
	if not _ward_stands() or ward_home() or ctl.evac_called:
		return
	var at: Vector2 = ward()["pos"]
	if in_it(1).any(func(m: CombatUnit) -> bool: return m.pos.distance_to(at) < WAGON_FEAR):
		return
	if in_it(0).any(func(u: CombatUnit) -> bool: return u.panic <= 0.0 and u.pos.distance_to(at) < WAGON_WALK):
		ward()["pos"] = Vector2(minf(at.x + float(bp.ward["pace"]) * dt, bp.ward_end()), at.y)


## Between two attacks the stone gives a little back.
func _rest_by_ward() -> void:
	if not _ward_stands() or not bp.ward.has("rest"):
		return
	for u: CombatUnit in in_it(0):
		if u.hp < u.max_hp:
			u.hp = minf(u.max_hp, u.hp + u.max_hp * float(bp.ward["rest"]))
			events.append({"t": "heal", "uid": u.uid, "from": u.uid})


## Nothing left to stay for: the way home opens by itself, and it costs nothing but what was lost.
func _ward_lost() -> void:
	var mid: Vector2 = Vector2.ZERO
	var squad: Array[CombatUnit] = in_it(0)
	for u: CombatUnit in squad:
		u.hero.add_stress(WARD_GRIEF)
		mid += u.pos / squad.size()
	if not ctl.evac_called and not squad.is_empty():
		_open_portal(mid)


## While the portal is open, everyone who has not reached it, the furthest first:
## {id, name, metres, seconds, panicked, frozen, will_make_it}. seconds is what they need if nothing stops them.
func still_outside() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if ctl.portal_left <= 0.0:
		return out
	for u: CombatUnit in in_it(0):
		var metres: float = _portal_metres(u)
		var run: float = maxf(0.0, metres - 0.8)
		var frozen: bool = u.panic > 0.0 and not u.flees
		var seconds: float = run / (u.speed * PORTAL_PACE)
		if frozen:
			seconds += u.panic
		elif u.panic > 0.0:
			var while_panicked: float = minf(run, u.speed * PANIC_PACE * u.panic)
			seconds = while_panicked / (u.speed * PANIC_PACE) + (run - while_panicked) / (u.speed * PORTAL_PACE)
		out.append({"id": u.hero.hero_id, "name": u.label, "metres": metres, "seconds": seconds, "panicked": u.panic > 0.0,
			"frozen": frozen, "will_make_it": seconds <= ctl.portal_left})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["seconds"] > b["seconds"])
	var hands: int = keepers.size()
	for i: int in range(out.size() - 1, -1, -1):          # the nearest first, as in _tick_portal
		if hands > 0 and not out[i]["will_make_it"] and out[i]["metres"] <= KEEPER_REACH:
			out[i]["will_make_it"] = true
			hands -= 1
	return out


## A Combat Shop item. The session has checked and takes the Gems only when this says ok.
func apply_shop(item_id: String, at: Vector2) -> Dictionary:
	var row: Dictionary = shop_rows().get(item_id, {})
	if row.is_empty():
		return {"ok": false, "reason": "The shop does not sell that"}
	if outcome != "" or ctl.evac_called:
		return {"ok": false, "reason": "Too late for that"}
	if bought.has(item_id):
		return {"ok": false, "reason": "One of each in a raid"}
	if shop_use(item_id) != "":
		return {"ok": false, "reason": shop_use(item_id)}
	var spot: Vector2 = at.clamp(Vector2(1.2, 1.2), bp.size - Vector2(1.2, 1.2))
	Rewatch.note(self, "shop", [item_id, at])
	match item_id:
		"healing_draught":
			var near: Array[CombatUnit] = in_it(0).filter(func(u: CombatUnit) -> bool: return u.pos.distance_to(spot) <= float(row["radius"]) and u.hp < u.max_hp and not Vows.dry(self, u))
			if near.is_empty():
				return {"ok": false, "reason": "Nobody hurt is standing there"}
			for u: CombatUnit in near:
				u.hp = minf(u.max_hp, u.hp + u.max_hp * float(row["heal"]))
		"nerve_draught":
			for u: CombatUnit in in_it(0):
				if Vows.dry(self, u):
					continue
				u.panic = 0.0
				u.special_cd["steady"] = float(row["steady"])
				u.hero.add_stress(float(row["stress"]))
		"spare_weapons":
			var bare: Array[CombatUnit] = in_it(0).filter(func(u: CombatUnit) -> bool: return u.hero.weapon_broken())
			for u: CombatUnit in bare:
				u.hero.equipped_weapon_durability = float(row["durability"])
				u.scavenged = ""
		"field_barricade":
			for m: CombatUnit in in_it(1):
				if m.pos.distance_to(spot) < 1.4:
					return {"ok": false, "reason": "Something is standing there"}
			_build("barricade", spot, float(row["hp"]))
	bought.append(item_id)
	for u: CombatUnit in in_it(0):
		_refresh(u)
	events.append({"t": "shop", "id": item_id, "at": spot})
	timeline.append({"at": time, "kind": "shop", "what": row["name"]})
	return {"ok": true, "reason": ""}


## "" when an item would do something now, otherwise why it would be wasted. Nobody sells a Master a cure for
## poison on a floor with none.
func shop_use(item_id: String) -> String:
	match item_id:
		"healing_draught":
			return "" if in_it(0).any(func(u: CombatUnit) -> bool: return u.hp < u.max_hp and not Vows.dry(self, u)) else "Nobody is hurt"
		"spare_weapons":
			return "" if in_it(0).any(func(u: CombatUnit) -> bool: return u.hero.weapon_broken()) else "Nobody's weapon is broken"
		"antidote_craft":
			return "" if bp.hazards.any(func(z: Dictionary) -> bool: return z["kind"] in ["acid", "poison"]) else "Nothing on this floor is poisoned"
	return ""


func _build(kind: String, at: Vector2, hp: float, radius: float = 1.1) -> Dictionary:
	var top: int = -1
	for s: Dictionary in structures:
		top = maxi(top, int(s["id"]))
	var s: Dictionary = {"id": top + 1, "kind": kind, "pos": at, "hp": hp, "max_hp": hp, "radius": radius}
	structures.append(s)
	if kind == "barricade":
		events.append({"t": "barricade", "at": at})
	return s


func structure(id: int) -> Dictionary:
	for s: Dictionary in structures:
		if int(s["id"]) == id:
			return s
	return {}


# ------------------------------------------------------------------ the step

## One twentieth of a second of the player's time. During slow-mo the field moves a quarter as far.
func tick() -> void:
	# Orders arrive between ticks. Keep what they announced, or the view never hears of a flare.
	if replaying:
		Rewatch.before(self)
	events.assign(events.slice(_told))
	_told = 0
	if outcome != "":
		return
	if recording:
		Rewatch.before(self)
	ticks += 1
	for u: CombatUnit in units:
		if u.hero != null:
			u.hero.begin_sums()
	_step()
	Selves.shout(self)
	for u: CombatUnit in units:
		if u.hero != null:
			u.hero.end_sums()


func _step() -> void:
	if ctl.reserve > 0.0:
		ctl.reserve = arrow_cost()       # the price changes if the Anomaly falls while the finger is down
	var dt: float = DT * ctl.tick_real(DT)
	time += dt
	ctl.flare_cd = maxf(0.0, ctl.flare_cd - dt)
	ctl.relay_cd = maxf(0.0, ctl.relay_cd - dt)
	if in_it(0).any(func(u: CombatUnit) -> bool: return u.windup >= 0.0):
		rush = maxf(0.0, rush - dt)      # counted from the first blow, not from the horn
	shift_rest = maxf(0.0, shift_rest - dt)
	_spawn_due_waves()
	_reinforce(dt)
	_tick_ward(dt)
	Turn.tick(self, dt)
	Twists.tick(self, dt)
	BossWays.tick(self, dt)
	Mercy.tick(self)
	HandOver.tick(self)
	Marks.tick(self, dt)
	Trace.tick(self, dt)
	Above.tick(self, dt)
	Explore.tick(self, dt)
	Ground.tick(self)
	OtherStair.tick(self)
	Salin.tick(self, dt)
	if not night.is_empty():
		NightWatch.tick(self, dt)
	_tick_telegraphs(dt)
	var calm: float = _leader_calm()
	SquadMind.think(self)
	for u: CombatUnit in units.duplicate():
		if not u.active():
			u.state_time += dt
			continue
		u.last_pos = u.pos
		var all_luck: DeterministicStream = rng
		var own_luck: DeterministicStream = Fate.luck(self, u)
		if own_luck != null:
			rng = own_luck               # so that one change does not shuffle everybody else's luck
		_tick_timers(u, dt)
		if u.team == 0:
			_tick_mind(u, dt, calm)
			_count_beside(u, dt)
			_think_hero(u, dt)
		elif u.active():             # a wound may just have finished them
			_think_monster(u, dt)
		if own_luck != null:
			Fate.keep(self, u, own_luck)
			rng = all_luck
	_tick_shots(dt)
	Lands.tick(self, dt)
	_tick_hazards(dt)
	_push_apart()
	_tick_portal(dt)
	Mishaps.last_one(self)
	Oddities.tick(self)
	Styles.salute(self)
	Styles.fetches(self)
	Theirs.tick(self)
	Theirs.wade(self, DT)
	Halves.tick(self)
	_check_end(dt)
	_look_out()
	_told = events.size()
	Rewatch.after(self)


func _spawn_due_waves() -> void:
	while next_wave < bp.enemy_squad_definitions.size():
		if Turn.holds_back(self):
			return
		if Explore.on(self) and not Explore.due(self):
			return
		var w: Dictionary = bp.enemy_squad_definitions[next_wave]
		if Explore.on(self):
			pass                         # they are where they are, and it was their turn
		elif w.has("after_alarm"):
			if NightWatch.since(self) < float(w["after_alarm"]):
				return
		elif w["after_clear"]:
			if not in_it(1).is_empty() or quiet < 1.8:
				return
		else:
			var lead: float = 0.0
			for u: CombatUnit in in_it(0):
				lead = maxf(lead, u.pos.x)
			if lead < float(w["at_x"]) or time < float(w["at_t"]):
				return
		var band: Array[CombatUnit] = []
		var coming: Array = (w["units"] as Array).duplicate()
		if int(grudge.get("uid", 0)) == -1:
			_gives_way(coming, grudge["kind"], float(MonsterFactory.row(grudge["kind"])["threat"]) * float(Grudge.table()["worth"]))
		if Keepers.due(self):
			_gives_way(coming, keeper["kind"], float(MonsterFactory.row(keeper["kind"])["threat"]) * float(Keepers.table()["worth"]))
		if int(guest.get("uid", 0)) == -1:
			_gives_way(coming, "", float(MonsterFactory.row(LeftBehind.KIND)["threat"]))
		for s: Dictionary in Mercy.who_comes(self, coming):
			var m: CombatUnit = _spawn(s["kind"], s["at"], s.get("elite", ""))
			m.lurker = w["ambush"]
			m.band = next_wave
			m.hp *= float(s.get("worn", 1.0))
			var fed: float = Cache.fed(self, w) * Surprise.worn(self, w)
			m.max_hp *= maxf(1.0, fed)
			m.hp *= fed
			band.append(m)
		Turn.arrived(self, band)
		if int(hunter.get("uid", 0)) == -1 and not (w["units"] as Array).is_empty():
			Nemesis.enter(self, w["units"][0]["at"])
		if int(grudge.get("uid", 0)) == -1 and not (w["units"] as Array).is_empty():
			Grudge.enter(self, w["units"][0]["at"])
		if Keepers.due(self) and not (w["units"] as Array).is_empty():
			Keepers.enter(self, w["units"][0]["at"])
		if int(guest.get("uid", 0)) == -1 and not (w["units"] as Array).is_empty():
			LeftBehind.enter(self, w["units"][0]["at"])
		if w["ambush"]:
			# Whoever has died in this place before knows where they come from
			var foreseen: bool = anomaly_leads() or Mercy.warned(self) or bool(tour.get("warned", false)) or mind.get("council", false) or Theirs.sneezes(self)
			events.append({"t": "ambush", "foreseen": foreseen})
			timeline.append({"at": time, "kind": "ambush", "foreseen": foreseen})
			_warn("ambush")
			if not foreseen:
				Styles.surprised(self)
			for u: CombatUnit in in_it(0):
				u.hero.add_stress(1.0 if foreseen else 5.0)
		if next_wave > 0:
			_rest_by_ward()
		next_wave += 1
		quiet = 0.0
		rush = RUSH_TIME
		Parley.meet(self, w, band)
		Theirs.arrived(self, w, band)


## Whoever comes for a reason of their own comes instead of others who are as dangerous together, best of the same kind.
## A fight is not lost for a story.
func _gives_way(coming: Array, kind: String, worth: float) -> void:
	while worth > 0.0 and coming.size() > 1:
		var out: Dictionary = {}
		for s: Dictionary in coming:
			if str(s.get("elite", "")) == "" and not bool(MonsterFactory.row(s["kind"]).get("boss", false)) and (out.is_empty() or s["kind"] == kind and out["kind"] != kind):
				out = s
		if out.is_empty():
			return
		coming.erase(out)
		worth -= float(MonsterFactory.row(out["kind"])["threat"])


func _spawn(kind: String, at: Vector2, elite: String = "") -> CombatUnit:
	var m: CombatUnit = MonsterFactory.create(kind, next_uid, at, bp.floor_number, difficulty, bp, elite)
	next_uid += 1
	units.append(m)
	if m.boss:
		_give_parts(m)
		BossMemory.enter(self, m)
		BossWays.enter(self, m)
	RiftRaidManager.enter(self, m)
	Lands.spawned(self, m)
	events.append({"t": "spawn", "uid": m.uid})
	return m


func _give_parts(m: CombatUnit) -> void:
	boss_parts.clear()
	for p: Dictionary in MonsterFactory.row(m.kind).get("parts", []):
		var hp: float = m.guard_max if p["hit"] == "guard" else float(p["hp"]) * m.max_hp / float(MonsterFactory.row(m.kind)["hp"])
		boss_parts.append({"id": p["id"], "name": p["name"], "hp": hp, "max_hp": hp, "broken": false, "effect": p.get("effect", {}), "hit": p["hit"]})


## What the loss of parts has done to one of his moves. 1.0 when nothing is lost.
func part_factor(key: String) -> float:
	var f: float = 1.0
	for p: Dictionary in boss_parts:
		if p["broken"]:
			f *= float(p["effect"].get(key, 1.0))
	return f


func _hit_part(boss: CombatUnit, by: CombatUnit, dmg: float) -> void:
	var from: Vector2 = (by.pos - boss.pos).normalized()
	var where: String = "shots" if by.style != "melee" else "flank" if boss.facing.dot(from) < 0.55 else ""
	for p: Dictionary in boss_parts:
		if p["broken"] or p["hit"] != where:
			continue
		p["hp"] = float(p["hp"]) - dmg
		if float(p["hp"]) <= 0.0:
			_break_part(boss, p, by)


## A blink in which the picture stands still. The fight itself does not wait.
func _hitstop(why: String) -> void:
	events.append({"t": "hitstop", "time": float(CombatRules.rules("hitstop")[why])})


func _break_part(boss: CombatUnit, p: Dictionary, by: CombatUnit) -> void:
	p["hp"] = 0.0
	p["broken"] = true
	boss.power *= float(p["effect"].get("power", 1.0))
	boss.windup = -1.0
	boss.stagger = maxf(boss.stagger, float(MonsterFactory.row(boss.kind).get("part_stagger", 1.4)))
	_hitstop("part")
	events.append({"t": "part_break", "uid": boss.uid, "id": p["id"], "name": p["name"]})
	if p["hit"] != "guard":
		timeline.append({"at": time, "kind": "part", "hero": by.hero.hero_id, "name": by.label, "what": p["name"]})


## Past the time limit the portals open and do not close again.
func _reinforce(dt: float) -> void:
	if bp.mission_mode == "Survival" or Turn.ground(self) != Vector2.INF or time < bp.time_limit_sec or (next_wave >= bp.enemy_squad_definitions.size() and in_it(1).is_empty()):
		return                           # nobody walks into a fight that is already won
	reinforce_in -= dt
	if reinforce_in <= 0.0:
		reinforce_in = 8.0
		events.append({"t": "overrun"})
		for i: int in 2 + int((time - bp.time_limit_sec) / 24.0):
			_spawn("goblin", Vector2(bp.size.x - 1.5, rng.range_f(2.0, bp.size.y - 2.0)) if bp.rooms.is_empty() else bp.spawn_point() + Vector2(rng.range_f(-2.0, 2.0), rng.range_f(-2.0, 2.0)))


func _tick_timers(u: CombatUnit, dt: float) -> void:
	u.cooldown = maxf(0.0, u.cooldown - dt * (CHILLED if float(u.special_cd.get("chilled", 0.0)) > 0.0 else 1.0))
	u.stagger = maxf(0.0, u.stagger - dt)
	u.flare = maxf(0.0, u.flare - dt)
	u.order_left = maxf(0.0, u.order_left - dt)
	u.dodge_left = maxf(0.0, u.dodge_left - dt)
	u.way_left = maxf(0.0, u.way_left - dt)
	u.tag_left = maxf(0.0, u.tag_left - dt)
	u.ambush = maxf(0.0, u.ambush - dt)
	u.state_time += dt
	if u.tag_left <= 0.0:
		u.tag = str(MonsterFactory.elites()[u.elite]["name"]) if u.elite != "" else ""
	for k: String in u.special_cd:
		u.special_cd[k] = maxf(0.0, float(u.special_cd[k]) - dt)
	CombatRules.steady(u, dt)
	if u.team == 0:
		_breathe(u, dt)
		u.alone = 0.0 if WarBand.beside(self, u, Lived.NEAR) > 0 else u.alone + dt
	elif u.bleed > 0.0 and u.active():
		var lost: float = minf(u.bleed, (u.bleed / BLEED_TIME + 1.0) * dt)
		u.bleed -= lost
		u.hp -= lost
		unit(u.bleed_by).damage_dealt += lost
		if u.hp <= 0.0:
			_kill_monster(u, unit(u.bleed_by))


## Breath comes back slowly in a fight and fast out of it. A tired person has less to begin with.
func _breathe(u: CombatUnit, dt: float) -> void:
	var back: float = WIND_BACK if float(u.special_cd.get("strained", 0.0)) > 0.0 else WIND_REST
	u.wind = minf(wind_top(u), u.wind + back * float(bp.air.get("breath", 1.0)) * (1.0 - u.cold * 0.005) * dt)
	if u.winded and u.wind >= WINDED_UNTIL:
		u.winded = false
	if u.winded and u.tag == "":
		u.tag = Psyche.WINDED
		u.tag_left = 0.3


static func wind_top(u: CombatUnit) -> float:
	return 100.0 - u.hero.fatigue * 0.3 - u.cold * 0.5


func _strain(u: CombatUnit, cost: float) -> void:
	u.special_cd["strained"] = 2.5
	u.wind = maxf(0.0, u.wind - cost)
	if u.wind < WINDED_AT and not u.winded:
		u.winded = true
		_warn("winded", {"name": u.label, "uid": u.uid})


## In the opening of a wall there is no side to come from.
func _narrow(p: Vector2) -> bool:
	if not bp.rooms.is_empty():
		return bp.land.narrow(p)
	return bp.walls.any(func(w: Dictionary) -> bool: return absf(p.x - float(w["x"])) < NARROW)


func _in_mud(p: Vector2) -> bool:
	return bp.mud.any(func(m: Vector3) -> bool: return p.distance_to(Vector2(m.x, m.y)) < m.z)


func _tick_mind(u: CombatUnit, dt: float, calm: float) -> void:
	var h: HeroData = u.hero
	var menace: float = float(u.sway.get("fear", 0.0)) - calm
	var boss: CombatUnit = the_boss()
	if boss != null and boss.active():
		menace += 12.0 if boss.pos.distance_to(u.pos) < 6.0 else 6.0
	menace += float(u.special_cd.get("dread", 0.0)) * 3.4
	if bought.has("torch_mastery"):
		menace -= float(shop_rows()["torch_mastery"]["calm"])
	if u.ratio() < 0.5:
		menace -= h.effect("low_hp_calm")
	if u.flare > 0.0:
		menace -= 28.0
	for a: CombatUnit in in_it(0):
		if a != u and a.hero.effect("steady_aura") != 0.0 and a.pos.distance_to(u.pos) < 5.0 + a.hero.effect("carry"):
			menace -= a.hero.effect("steady_aura")
	if _friend_beside(u):
		menace -= FRIEND_CALM
	var near_calm: Dictionary = u.sway.get("near", {})
	var dread: Dictionary = u.sway.get("dread", {})
	if not near_calm.is_empty():
		for a: CombatUnit in in_it(0):
			if a != u and near_calm.has(a.hero.hero_id) and a.pos.distance_to(u.pos) < FRIEND_REACH:
				menace -= float(near_calm[a.hero.hero_id])
	for foe: String in dread:
		if in_it(1).any(func(m: CombatUnit) -> bool: return m.kind == foe and (m.boss or m.pos.distance_to(u.pos) < DREAD_REACH)):
			menace += float(dread[foe])
	if not night.is_empty():
		menace += NightWatch.menace(self, u)
	u.fear = Psyche.fear(h, u.ratio(), u.deaths_seen, menace)
	if u.panic > 0.0:
		u.panic = maxf(0.0, u.panic - dt)
		u.tag = Psyche.PANICKED
		u.tag_left = 0.2
		return
	if float(u.special_cd.get("nerve", 0.0)) > 0.0:
		return
	u.special_cd["nerve"] = 1.0
	if u.fear > 45.0:
		_practise(u, "focus", 3)      # holding while afraid is how composure is trained
	var nerve: float = NightWatch.nerve(self)
	if u.fear > nerve and float(u.special_cd.get("steady", 0.0)) <= 0.0 and rng.chance((u.fear - nerve + 6.0) / 140.0):
		u.panic = rng.range_f(2.4, 4.2)
		u.flees = h.has_trait("Timid") or rng.chance(0.4)
		if NightWatch.quiet(self) and not u.flees:
			u.panic = NightWatch.ROOTED
		u.windup = -1.0
		u.order_left = 0.0
		_step_out(u)
		events.append({"t": "panic", "uid": u.uid})
		timeline.append({"at": time, "kind": "panic", "hero": h.hero_id, "name": u.label})
		Vows.panicked(self, u)


## Whether this is somebody they are at war with, and were made to share a line with anyway.
static func _estranged(u: CombatUnit, o: CombatUnit) -> bool:
	return (u.sway.get("estranged", []) as Array).has(o.hero.hero_id)


func _count_beside(u: CombatUnit, dt: float) -> void:
	if (u.sway.get("estranged", []) as Array).is_empty() or in_it(1).is_empty():
		return
	for a: CombatUnit in in_it(0):
		if a != u and _estranged(u, a) and a.pos.distance_to(u.pos) < FRIEND_REACH:
			u.beside[a.hero.hero_id] = float(u.beside.get(a.hero.hero_id, 0.0)) + dt


## Whether somebody they are bonded to is fighting next to them.
func _friend_beside(u: CombatUnit) -> bool:
	if not _friends.has(u.uid):
		var ids: Array[String] = bonds.bonded_partners(u.hero.hero_id)
		_friends[u.uid] = units.filter(func(a: CombatUnit) -> bool: return a.team == 0 and a != u and ids.has(a.hero.hero_id))
	for a: CombatUnit in _friends[u.uid]:
		if a.active() and a.pos.distance_to(u.pos) < FRIEND_REACH:
			return true
	return false


## Who a Priest or a bandager would see to next, within so many metres. null when nobody needs it.
func _worst_off(u: CombatUnit, reach: float, under: float) -> CombatUnit:
	var worst: CombatUnit = null
	for a: CombatUnit in in_it(0):
		if not _estranged(u, a) and not a.hidden and a.ratio() < under and a.pos.distance_to(u.pos) < reach and (worst == null or a.ratio() < worst.ratio()):
			worst = a
	return worst


## Somebody with a satchel goes to the wounded instead of waiting for them. True while on the way.
func _tend(u: CombatUnit, dt: float) -> bool:
	if u.hero.effect("mend") <= 0.0 or float(u.special_cd.get("mend", 0.0)) > 1.0 or u.ratio() < FALL_BACK:
		return false
	var who: CombatUnit = _worst_off(u, TEND_WALK, TEND_FROM)
	if who == null or who == u or who.pos.distance_to(u.pos) < TEND_REACH + u.hero.effect("mend_reach") or not bp.together(who.pos, u.pos):
		return false
	_walk(u, who.pos, dt, 1.1)
	return true


## Gives health back and says who did it. Somebody pulled back from the edge remembers.
func _give(from: CombatUnit, to: CombatUnit, amount: float) -> void:
	if to != from and to.ratio() < PERIL and to.saved_by == "":
		to.saved_by = from.hero.hero_id
	var before: float = to.hp
	to.hp = minf(to.max_hp, to.hp + amount)
	from.helped += to.hp - before
	if from.hero.effect("mend_guard") > 0.0:
		to.special_cd["bound_up"] = 5.0
		to.sway["bound"] = from.hero.effect("mend_guard")
	events.append({"t": "heal", "uid": to.uid, "from": from.uid})


## A Priest mends whoever is worst off within reach, instead of throwing fire. So does anybody with a satchel, closer by.
func _mend(u: CombatUnit) -> bool:
	var h: HeroData = u.hero
	var tends: bool = h.effect("mend") > 0.0 and not h.weapon_broken()
	if not tends and (h.hero_class != "Priest" or u.style != "magic") or u.cooldown > 0.0 or float(u.special_cd.get("mend", 0.0)) > 0.0:
		return false
	var worst: CombatUnit = _worst_off(u, TEND_REACH + h.effect("mend_reach"), TEND_FROM) if tends else _worst_off(u, MEND_REACH, 0.55)
	if worst == null:
		return false
	u.special_cd["mend"] = MEND_REST * (1.0 - h.effect("mend_haste"))
	u.cooldown = u.interval
	_refresh(u)
	var amount: float = u.power * (h.effect("mend") if tends else MEND_SHARE) * (1.0 + h.effect("mend_power"))
	if worst.ratio() < PERIL:
		amount *= 1.0 + h.effect("mend_peril")
	if h.effect("mend_spread") > 0.0:
		for a: CombatUnit in in_it(0):
			if a != worst and a.hp < a.max_hp and a.pos.distance_to(worst.pos) < TEND_REACH and not _estranged(u, a):
				_give(u, a, amount * h.effect("mend_spread"))
	_give(u, worst, amount)
	_face(u, worst.pos)
	u.blow = "call_up" if hand_kind(u) == "staff" else ""
	u.set_state(u.swing, true)
	h.add_feat("mends")
	_practise(u, h.main_skill() if tends else "focus", 5 if tends else 3)
	return true


## The fairy calls things out during a fight, on a Standard seed only. Changes nothing but the view.
func _warn(kind: String, words: Dictionary = {}) -> void:
	if difficulty != "Standard" or mock or time - float(_warned.get(kind, -99.0)) < WARN_REST:
		return
	_warned[kind] = time
	var line: String = str(Tables.table("home")["fight_warnings"][kind]).format(words)
	events.append({"t": "fairy", "kind": kind, "line": line})
	Aftermath.warned(self, kind, line, int(words.get("uid", -1)))


func _look_out() -> void:
	if ticks % 10 != 0 or outcome != "":
		return
	Aftermath.watch(self)
	var up: Array[CombatUnit] = in_it(0)
	var down: int = 0
	for u: CombatUnit in units:
		down += int(u.team == 0 and u.dead)
	if down >= 2 and ctl.can_retreat():
		_warn("dead")
	if bp.time_limit_sec - time < 30.0 and bp.mission_mode != "Survival":
		_warn("late")
	if float(mind.get("edge", 9.0)) < 0.25 and time - float(mind.get("since", 0.0)) > 3.0 and ctl.can_retreat():
		_warn("losing")
	if up.filter(func(u: CombatUnit) -> bool: return u.panic > 0.0).size() >= 2 and ctl.ce >= InterferenceController.FLARE_COST and ctl.flare_cd <= 0.0:
		_warn("panic")
	for u: CombatUnit in up:
		if u.ratio() < 0.2:
			_warn("low", {"name": u.label, "uid": u.uid})
		elif not u.hero.weapon_broken() and u.hero.equipped_weapon_durability < 8.0:
			_warn("weapon", {"name": u.label, "uid": u.uid})
	if _ward_stands() and float(ward()["hp"]) < float(ward()["max_hp"]) * 0.4:
		_warn("ward", {"name": bp.ward["name"]})
	if in_it(1).any(func(m: CombatUnit) -> bool: return MonsterFactory.row(m.kind).has("heals")):
		_warn("shaman")


func _think_hero(u: CombatUnit, dt: float) -> void:
	if u.panic > 0.0:
		var threat: CombatUnit = _nearest(u.pos, in_it(1))
		if u.flees and ctl.portal_left > 0.0:
			_walk(u, ctl.portal, dt, PANIC_PACE)     # even out of their mind they know which way is home
		elif u.flees and NightWatch.quiet(self):
			_walk(u, NightWatch.door(bp), dt, PANIC_PACE)
		elif u.flees and threat != null:
			_walk(u, _open_ground(u, threat.pos, 3.0), dt, PANIC_PACE)
		else:
			u.set_state("hit")
		return
	if ctl.portal_left > 0.0:
		u.windup = -1.0
		if Vows.lingers(self, u):
			u.set_state("idle")
		elif not Carry.held(self, u).is_empty() and Carry.turn(self, u, dt, true):
			pass
		elif not _go_back(u, dt, true) and not Carry.turn(self, u, dt, true):
			_walk(u, ctl.portal, dt, PORTAL_PACE)
		return
	if _frozen(u):
		return
	if u.stagger > 0.0:
		u.set_state("hit")
		return
	if Mishaps.held(self, u, dt):
		return
	if u.windup >= 0.0:
		u.windup -= dt
		Strings.turns(self, u)
		Onward.during(self, u, dt)
		if u.windup < 0.0:
			_land(u)
		return
	if u.dodge_left > 0.0 and u.pos.distance_to(u.dodge_plan) > 0.3:
		_walk(u, u.dodge_plan, dt, 1.25)
		u.special_cd["hold"] = u.dodge_left      # and not back into it before it has come down
		return
	if float(u.special_cd.get("shielding", 0.0)) > 0.0:
		u.set_state("block")
		return
	if not night.is_empty() and NightWatch.think_hero(self, u, dt):
		return
	if Salin.turn(self, u, dt):
		return
	if u.order_left > 0.0:
		CombatRules.aimed(self, u)
		if u.pos.distance_to(u.order_pos) > 0.7:
			_walk(u, u.order_pos, dt, lerpf(1.03, 1.27, u.hero.loyalty / 100.0))      # whoever trusts the Master does not hesitate
			return
		if u.order_left > HOLD_TIME and _nearest(u.order_pos, in_it(1)) != null and _nearest(u.order_pos, in_it(1)).pos.distance_to(u.order_pos) > 4.5:
			u.order_left = HOLD_TIME     # arrived and nothing to fight here: wait a moment, then use their own judgement
		if u.order_was_scary:
			u.order_was_scary = false
			u.hero.add_stress(8.0)       # obeyed while afraid: the bill comes afterwards
	if Parley.on(self):
		if not _off_the_fire(u, dt):
			Parley.turn(self, u, dt)
		return
	var foes: Array[CombatUnit] = BossWays.foes(self, u, Mishaps.foes(Mercy.foes(self, u)))
	if Trace.attend(self, u, dt):
		return
	if (u.order_left <= 0.0 or Twists.hands_full(self, u)) and Twists.turn(self, u, foes, dt):
		return
	if u.order_left <= 0.0 and Turn.runs(self, u, foes):
		_advance(u, dt)
		return
	if u.order_left <= 0.0 and _follow_plan(u, foes, dt):
		return
	if u.order_left <= 0.0 and _baiting(u, foes):
		u.set_state("idle")
		return
	if u.order_left <= 0.0 and Grab.turn(self, u, foes, dt):
		return
	if u.order_left <= 0.0 and Ground.turn(self, u, dt) or Pairs.turn(self, u):
		return
	if u.order_left <= 0.0 and _repair(u, foes, dt):
		return
	if foes.is_empty() and next_wave >= bp.enemy_squad_definitions.size() and (_go_back(u, dt, false) or Carry.turn(self, u, dt, false)):
		return
	if u.order_left <= 0.0 and Winter.warms_up(self, u, foes, dt):
		return
	if foes.is_empty():
		_advance(u, dt)
		return
	if u.order_left <= 0.0 and _off_the_fire(u, dt):
		return
	if u.order_left <= 0.0 and (_fall_back(u, foes, dt) or SquadMind.step_out(self, u, foes, dt)):
		return
	if u.order_left <= 0.0 and _tend(u, dt):
		return
	var sent: CombatUnit = CombatRules.aimed(self, u)
	var t: CombatUnit = sent if sent != null else _choose_for_hero(u, foes)
	u.target = t.uid
	if CombatRules.restocking(u):
		if not _back_off(u, t, dt, u.pos.distance_to(t.pos) - t.radius < 2.4):
			u.set_state("idle")
		return
	if HighStars.act(self, u, foes) or _mend(u) or _act(u, t, foes):
		return
	var gap: float = u.pos.distance_to(t.pos) - t.radius
	# Step back from a blade, but only while there is time to: otherwise a chase never ends
	if u.style != "melee":
		var near: CombatUnit = t             # whoever stands closest, whoever the arrow is meant for
		for m: CombatUnit in foes:
			if m.style == "melee" and u.pos.distance_to(m.pos) - m.radius < minf(ON_THE_TOES, u.pos.distance_to(near.pos) - near.radius) and bp.together(u.pos, m.pos):
				near = m
		var room: float = u.pos.distance_to(near.pos) - near.radius
		if _back_off(u, near, dt, room < 2.4 + 1.2 * Ways.of(u, t, "distance") and u.cooldown > u.interval * (0.55 if near == t else 0.2)):
			return
		if Heights.climb(self, u, t, foes, dt):
			return
	if Styles.throws(self, u, t, gap):
		return
	if gap <= u.reach and bp.together(u.pos, t.pos) or (u.style != "melee" and gap <= u.reach and bp.sees(u.pos, t.pos)):
		_face(u, t.pos)
		if u.cooldown <= 0.0 and not Ways.breathes(u, t):
			_swing(u)
		elif not Onward.loads(self, u, t, foes, dt):
			_settle(u, t, dt)
		return
	if u.order_left <= 0.0 and _ward_stands() and t.pos.distance_to(ward()["pos"]) > WARD_LEASH + (0.0 if u.style == "melee" else u.reach) \
			and foes.any(func(m: CombatUnit) -> bool: return m.style == "melee"):
		_advance(u, dt)                  # let them come: somebody has to stay. Bows that never come are gone after
		return
	if u.order_left > 0.0 and t.pos.distance_to(u.order_pos) > 4.5:
		u.set_state("idle")              # told to hold here, so hold
		return
	if u.order_left <= 0.0 and u.style == "melee" and u.cooldown <= 0.0 and gap > u.reach \
			and (u.team == 1 or str((plan.get("aggro", {}) as Dictionary).get(u.hero.hero_id, "nearest")) == "nearest"):
		for m: CombatUnit in foes:       # on the way to somebody else, but this one is standing right here
			if m != t and u.pos.distance_to(m.pos) - m.radius <= u.reach and bp.together(u.pos, m.pos) and not Ways.breathes(u, m):
				u.target = m.uid
				_face(u, m.pos)
				_swing(u)
				return
	if u.order_left <= 0.0 and float(u.special_cd.get("hold", 0.0)) > 0.0:
		_face(u, t.pos)
		u.set_state("idle")
		return
	var place: Vector2 = _place_at(u, t, dt)
	if u.order_left <= 0.0 and u.style == "melee" and t.ratio() > SCORCHED and not burning(place).is_empty():
		u.set_state("idle")              # nobody goes in after something the fire is already dealing with
		return
	_walk(u, place, dt, 1.0)


# ------------------------------------------------------------------ what they do for each other

## Something said on the field, over the head of whoever does it. Only the view reads it.
func _callout(u: CombatUnit, key: String, words: Dictionary, extra: Dictionary = {}) -> void:
	if time < float(mind.get("hushed", 0.0)) and key != "set_down":
		return                          # they went in without a word, see Marking
	words["who"] = u.label
	var e: Dictionary = {"t": "callout", "kind": key, "uid": u.uid, "text": str(Tables.table("farewell")["fight"][key]).format(words)}
	e.merge(extra)
	events.append(e)


## Badly hurt and with blades on them, they get behind a shield or to a Priest, if there is one. Not the Reckless.
func _fall_back(u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if Vows.stands(self, u):
		return false
	if float(u.special_cd.get("fall_back", 0.0)) <= 0.0:
		var on: Array[CombatUnit] = SquadMind.hunters(u, foes)
		if u.ratio() >= FALL_BACK + (0.0 if on.is_empty() else 0.12 * Ways.of(u, on[0], "care")) or float(u.special_cd.get("fell_back", 0.0)) > 0.0 or u.hero.has_trait("Reckless") \
				or not foes.any(func(m: CombatUnit) -> bool: return m.target == u.uid and m.pos.distance_to(u.pos) < 3.5):
			return false
		if _refuge(u) == null:
			return false
		u.special_cd["fall_back"] = FALL_BACK_TIME
		u.special_cd["fell_back"] = FALL_BACK_REST
		_step_out(u)
	var to: CombatUnit = _refuge(u)
	if to == null:
		u.special_cd["fall_back"] = 0.0
		return false
	var from: CombatUnit = _nearest(to.pos, foes)
	var goal: Vector2 = _behind(to, from.pos, 1.8)
	if u.pos.distance_to(goal) < 0.5:
		u.special_cd["fall_back"] = 0.0
		u.special_cd["hold"] = HOLDS
		return false
	u.tag = Psyche.FALLS_BACK
	u.tag_left = 0.3
	_walk(u, goal, dt, 1.15)
	return true


## Who a hurt person would go to: somebody steady in the same room with a shield, or a Priest.
func _refuge(u: CombatUnit) -> CombatUnit:
	return _nearest(u.pos, in_it(0).filter(func(a: CombatUnit) -> bool:
		return a != u and not a.hidden and a.panic <= 0.0 and a.ratio() > FALL_BACK + 0.15 and not _estranged(a, u) \
			and (a.block > 0.0 or a.hero.hero_class == "Priest" or a.hero.effect("mend") > 0.0) \
			and a.pos.distance_to(u.pos) < FALL_BACK_REACH and bp.together(a.pos, u.pos)))


## A place with somebody between it and the danger.
func _behind(who: CombatUnit, danger: Vector2, far: float) -> Vector2:
	var away: Vector2 = (who.pos - danger).normalized()
	return (who.pos + away * far).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))


## The one thing they can do beyond hitting, {} with nothing proper in their hands.
static func act_of(h: HeroData) -> Dictionary:
	if h.weapon_broken():
		return {}
	var all: Dictionary = Tables.table("heroes")["acts"]
	return all.get(h.hero_class if h.class_bonus().get("dormant", true) == false else "", all.get(h.weapon["kind"], {}))


func act_ready(u: CombatUnit) -> bool:
	return u.active() and not u.winded and u.wind >= ACT_WIND and float(u.special_cd.get("act", 0.0)) <= 0.0 and not act_of(u.hero).is_empty()


## Their own judgement of when it is worth it, or no judgement at all for a moment after a flare.
func _act(u: CombatUnit, t: CombatUnit, foes: Array[CombatUnit]) -> bool:
	_doing = str(act_of(u.hero).get("id", ""))
	var done: bool = _technique(u, t, foes)
	_doing = ""
	return done


func _technique(u: CombatUnit, t: CombatUnit, foes: Array[CombatUnit]) -> bool:
	if u.cooldown > u.interval * 0.5 or not act_ready(u):
		return false
	var row: Dictionary = act_of(u.hero)
	var urged: bool = float(u.special_cd.get("urged", 0.0)) > 0.0 or CombatRules.ready_for(u, t) or CombatRules.partner(self, u, t)
	var close: Array[CombatUnit] = foes.filter(func(m: CombatUnit) -> bool:
		return m.pos.distance_to(u.pos) - m.radius < u.reach + 0.6 and bp.together(m.pos, u.pos))
	if u.style == "melee" and close.has(t) == false and row["id"] in ["crush", "sweep", "flurry", "grapple"]:
		return false
	match row["id"]:
		"stand":
			var around: Array[CombatUnit] = foes.filter(func(m: CombatUnit) -> bool: return m.pos.distance_to(u.pos) < ACT_REACH)
			var worth: bool = around.any(func(m: CombatUnit) -> bool:
				var on: CombatUnit = unit(m.target)
				return on != null and on != u and on.team == 0 and on.ratio() < 0.6)
			if around.is_empty() or not urged and (not worth or u.ratio() < 0.4):
				return false
			u.special_cd["stand"] = STAND_TIME
			for m: CombatUnit in around:
				CombatRules.open(u, m, _doing)
			u.set_state("block", true)
		"sweep":
			if not urged and close.size() < 2 and not close.any(_gathering):
				return false
			u.set_state(u.swing, true)
			for m: CombatUnit in close:
				_strike(u, m, 0.6)
				if m.active() and not m.boss:
					var before: Vector2 = m.pos
					m.pos = (m.pos + (m.pos - u.pos).normalized() * 1.6).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
					_keep_inside(m, before)
					m.windup = -1.0
					m.stagger = maxf(m.stagger, 1.6 if _in_mud(m.pos) else 0.8)
		"crush":
			if not urged and t.hp < u.power * 2.5 and not _gathering(t):
				return false
			u.set_state(u.swing, true)
			_strike(u, t, 1.7)
			if t.active():
				t.windup = -1.0
				t.stagger = maxf(t.stagger, CRUSHED_BOSS if t.boss else 1.4)
		"quake":
			if not urged and close.size() < 2 and not close.any(_gathering):
				return false
			u.set_state(u.swing, true)
			events.append({"t": "burst", "at": u.pos, "radius": QUAKE_WIDE, "look": "dust"})
			for m: CombatUnit in foes:
				if m.pos.distance_to(u.pos) - m.radius < QUAKE_WIDE and bp.together(m.pos, u.pos):
					_strike(u, m, 0.5)
					if m.active():
						m.windup = -1.0
						m.stagger = maxf(m.stagger, CRUSHED_BOSS if m.boss else 1.3)
		"flurry":
			if not urged and t.hp < u.power * 1.5:
				return false
			u.set_state(u.swing, true)
			for i: int in 4:
				if t.active():
					_strike(u, t, 0.55)
		"grapple":
			if t.boss or not urged and t.hp < u.power * 2.0 and not _gathering(t):
				return false
			u.set_state(u.swing, true)
			_strike(u, t, 0.8)
			if t.active():
				t.windup = -1.0
				t.stagger = maxf(t.stagger, 2.4)
		"bolt":
			if t.pos.distance_to(u.pos) > u.reach or not bp.together(t.pos, u.pos):
				return false
			var way: Vector2 = (t.pos - u.pos).normalized()
			var hit: Array[CombatUnit] = foes.filter(func(m: CombatUnit) -> bool:
				var off: Vector2 = m.pos - u.pos
				return off.dot(way) > 0.0 and off.length() < u.reach + 1.5 and absf(off.cross(way)) < m.radius + 0.35 and bp.together(m.pos, u.pos))
			if not urged and hit.size() < 2 and t.hp < u.power * 2.0:
				return false
			_face(u, t.pos)
			u.set_state(u.swing, true)
			events.append({"t": "shoot", "uid": u.uid, "kind": u.style})
			for m: CombatUnit in hit:
				if m.active():
					_strike(u, m, 1.4)
		"frost":
			var spot: CombatUnit = null
			var group: int = 0
			for m: CombatUnit in foes:
				var n: int = foes.filter(func(o: CombatUnit) -> bool: return not o.boss and o.pos.distance_to(m.pos) < FIRE_WIDE).size()
				if m.pos.distance_to(u.pos) <= u.reach and n > group:
					group = n
					spot = m
			if spot == null or not urged and group < 2:
				return false
			var middle: Vector2 = spot.pos
			_face(u, middle)
			u.set_state(u.swing, true)
			events.append({"t": "burst", "at": middle, "radius": FIRE_WIDE, "look": "frost"})
			for m: CombatUnit in foes:
				if m.active() and not m.boss and m.pos.distance_to(middle) < FIRE_WIDE:
					m.windup = -1.0
					m.special_cd["pinned"] = PIN_TIME
					m.special_cd["chilled"] = PIN_TIME + 1.0
		"slip":
			if t.pos.distance_to(u.pos) > 3.5 or not bp.together(t.pos, u.pos) or not urged and (t.target == u.uid or t.target < 0):
				return false
			var from: Vector2 = u.pos
			u.pos = (t.pos - t.facing * (t.radius + 0.9)).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
			_keep_inside(u, from if bp.rooms.is_empty() else t.pos)
			_face(u, t.pos)
			u.set_state(u.swing, true)
			_strike(u, t, 1.8)
		"pin":
			var prey: CombatUnit = null
			for m: CombatUnit in foes:
				if m.boss or m.pos.distance_to(u.pos) > u.reach or float(m.special_cd.get("pinned", 0.0)) > 0.0:
					continue
				var on: CombatUnit = unit(m.target)
				if _gathering(m) or m.style == "melee" and (urged or on != null and on.team == 0 and (on == u or on.ratio() < 0.5) and m.pos.distance_to(on.pos) > 2.0):
					prey = m
					if _gathering(m):
						break
			if prey == null:
				return false
			_face(u, prey.pos)
			u.set_state(u.swing, true)
			events.append({"t": "shoot", "uid": u.uid, "kind": u.style})
			_strike(u, prey, 0.8)
			prey.windup = -1.0
			prey.stagger = maxf(prey.stagger, 0.5)
			prey.special_cd["pinned"] = PIN_TIME
		"fire":
			var best: CombatUnit = null
			var most: int = 0
			for m: CombatUnit in foes:
				var n: int = foes.filter(func(o: CombatUnit) -> bool: return o.pos.distance_to(m.pos) < FIRE_WIDE).size()
				if m.pos.distance_to(u.pos) <= u.reach and n > most:
					most = n
					best = m
			if best == null or not urged and most < 3:
				return false
			var at: Vector2 = best.pos
			_face(u, at)
			u.set_state(u.swing, true)
			events.append({"t": "burst", "at": at, "radius": FIRE_WIDE})
			for m: CombatUnit in foes:
				if m.active() and m.pos.distance_to(at) < FIRE_WIDE:
					_strike(u, m, 0.9)
		"keep":
			var hurt: Array[CombatUnit] = in_it(0).filter(func(a: CombatUnit) -> bool:
				return a.pos.distance_to(u.pos) < MEND_REACH and a.ratio() < (0.9 if urged else 0.6) and not _estranged(u, a))
			if hurt.size() < (1 if urged else 2):
				return false
			u.set_state(u.swing, true)
			for a: CombatUnit in hurt:
				_give(u, a, a.max_hp * 0.14)
		"triage":
			var hurt: Array[CombatUnit] = in_it(0).filter(func(a: CombatUnit) -> bool:
				return a.pos.distance_to(u.pos) < TEND_REACH + 1.8 + u.hero.effect("mend_reach") and a.ratio() < (0.9 if urged else 0.65) and not _estranged(u, a))
			if hurt.size() < (1 if urged else 2):
				return false
			u.set_state("cast", true)
			for a: CombatUnit in hurt:
				_give(u, a, a.max_hp * 0.08)
			u.hero.add_feat("mends")
		"shelter":
			var under: Array[CombatUnit] = in_it(0).filter(func(a: CombatUnit) -> bool: return a != u and a.pos.distance_to(u.pos) < COMPANY + u.hero.effect("carry"))
			if under.is_empty() or not urged and not under.any(func(a: CombatUnit) -> bool:
					return a.ratio() < 0.65 and foes.any(func(m: CombatUnit) -> bool: return m.target == a.uid and m.pos.distance_to(a.pos) < maxf(3.0, m.reach + 1.0))):
				return false
			u.special_cd["shelter"] = SHELTER_TIME
			for m: CombatUnit in foes:
				if m.pos.distance_to(u.pos) < ACT_REACH:
					CombatRules.open(u, m, _doing)
			u.set_state("block", true)
		"rally":
			var heard: Array[CombatUnit] = in_it(0).filter(func(a: CombatUnit) -> bool: return a != u and a.pos.distance_to(u.pos) < 6.0 + u.hero.effect("carry"))
			if heard.is_empty() or not urged and heard.size() < 2 and not heard.any(func(a: CombatUnit) -> bool: return a.panic > 0.0):
				return false
			u.special_cd["rally"] = RALLY_TIME * (1.0 + u.hero.effect("rally_long"))
			u.set_state("cast", true)
			for a: CombatUnit in heard:
				a.panic = 0.0
				a.hero.add_stress(-u.hero.effect("hearten"))
			u.hero.add_feat("rallies")
	u.special_cd["act"] = maxf(8.0, float(row["rest"]) - u.hero.skill_level(u.hero.main_skill()) * 0.5)
	u.special_cd["urged"] = 0.0
	if row["id"] in ["pin", "bolt"]:
		CombatRules.loose(self, u)
	u.cooldown = u.interval
	u.windup = -1.0
	_strain(u, ACT_WIND)
	events.append({"t": "act", "uid": u.uid, "id": row["id"], "name": row["name"]})
	return true


## Whether this hero is somebody u would risk something for.
func _dear(u: CombatUnit, id: String) -> bool:
	return bonds.bonded_partners(u.hero.hero_id).has(id) or (u.sway.get("guard", []) as Array).has(id) or u.saved_by == id


## Somebody where they lost a friend: they stop, once, when the fighting reaches them. An order or a flare ends it.
func _frozen(u: CombatUnit) -> bool:
	var haunt: Dictionary = u.sway.get("haunt", {})
	if haunt.is_empty():
		return false
	if not u.special_cd.has("froze"):
		var near: CombatUnit = _nearest(u.pos, in_it(1))
		if near == null or near.pos.distance_to(u.pos) > FREEZE_SIGHT or u.order_left > 0.0 or u.flare > 0.0:
			return false
		u.special_cd["froze"] = 0.0
		u.special_cd["frozen"] = FREEZE_TIME
		_step_out(u)
		_callout(u, "freeze", {"friend": haunt["name"]})
	if u.order_left > 0.0 or u.flare > 0.0:
		u.special_cd["frozen"] = 0.0
	if float(u.special_cd.get("frozen", 0.0)) <= 0.0:
		return false
	u.windup = -1.0
	u.set_state("idle")
	return true


## A friend steps into a blow meant for somebody badly hurt. Once a fight each. True when somebody did.
func _shielded(t: CombatUnit, raw: float, by: CombatUnit) -> bool:
	if t.ratio() >= SHIELD_PERIL or ctl.portal_left > 0.0:
		return false
	for a: CombatUnit in in_it(0):
		if a == t or a.special_cd.has("shield_used") or _estranged(a, t) or a.hidden or a.panic > 0.0 or a.stagger > 0.0 \
				or float(a.special_cd.get("frozen", 0.0)) > 0.0 or a.ratio() < t.ratio() + 0.2 or a.pos.distance_to(t.pos) > SHIELD_REACH \
				or not bp.together(a.pos, t.pos) or not (_dear(a, t.hero.hero_id) or a.hero.has_trait("Protective")):
			continue
		var also: CombatUnit = null            # somebody else who was on the way
		for b: CombatUnit in in_it(0):
			if b != t and b != a and also == null and b.panic <= 0.0 and b.stagger <= 0.0 and not b.hidden and not b.special_cd.has("shield_used") \
					and b.pos.distance_to(t.pos) <= SHIELD_REACH and bp.together(b.pos, t.pos) and _dear(b, t.hero.hero_id):
				also = b
		var from: Vector2 = a.pos
		a.special_cd["shield_used"] = 0.0
		a.special_cd["shielding"] = SHIELD_HOLD
		a.windup = -1.0
		a.pos = t.pos.lerp(by.pos, 0.5).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
		_keep_inside(a, t.pos)
		_face(a, by.pos)
		a.set_state("block", true)
		_callout(a, "shield", {"friend": t.label}, {"from": from, "over": t.uid})
		if t.ratio() < PERIL and t.saved_by == "":
			t.saved_by = a.hero.hero_id
		_hurt(a, raw * SHIELD_SHARE, by, true)
		if a.active():
			a.set_state("block", true)        # guard up, not reeling: they chose this
			if also != null:
				Mishaps.collide(self, a, also)
		return true
	return false


## Going back for a friend who fell, to bring home what they carried. With the portal open they only try when
## there is time to do it and still get out. False when there is nobody for them to go to.
func _go_back(u: CombatUnit, dt: float, leaving: bool) -> bool:
	if float(u.special_cd.get("kneel", 0.0)) > 0.0:
		u.set_state("idle")
		return true
	for d: Dictionary in drops:
		if d["taken"] or not _dear(u, d["hero"]):
			continue
		var other: CombatUnit = unit(int(d.get("by", -1)))
		if other != null and other != u and other.active() and other.panic <= 0.0:
			continue
		var at: Vector2 = d["at"]
		if leaving:
			var metres: float = maxf(0.0, u.pos.distance_to(at) - 2.0) + at.distance_to(ctl.portal)
			if not bp.together(at, u.pos) or metres / (u.speed * PORTAL_PACE) > ctl.portal_left - 0.4:
				continue
		if int(d.get("by", -1)) != u.uid:
			d["by"] = u.uid
			_step_out(u)
			_callout(u, "go_back", {"friend": _name_of(d["hero"])})
		if u.pos.distance_to(at) > 0.8:
			_walk(u, at, dt, PORTAL_PACE if leaving else 1.15)
		else:
			_take(u, d)
			u.special_cd["kneel"] = KNEEL_TIME
			_face(u, at)
			u.set_state("idle")
		return true
	return false


func _name_of(hero_id: String) -> String:
	for u: CombatUnit in units:
		if u.hero != null and u.hero.hero_id == hero_id:
			return u.label
	return "them"


func _take(u: CombatUnit, d: Dictionary) -> void:
	d["taken"] = true
	events.append({"t": "pickup", "uid": u.uid})
	if not _dear(u, d["hero"]):
		return
	for f: CombatUnit in units:
		if f.hero != null and f.hero.hero_id == d["hero"]:
			_callout(u, "has", {"friend": f.label, "what": f.hero.weapon["name"]})


## Whether a won fight should wait a moment longer: somebody is still on the way to a body, or kneeling by one.
func _mourning() -> bool:
	for u: CombatUnit in in_it(0):
		if float(u.special_cd.get("kneel", 0.0)) > 0.0:
			return true
		if u.panic <= 0.0 and drops.any(func(d: Dictionary) -> bool: return not d["taken"] and _dear(u, d["hero"])):
			return true
	return false


# ------------------------------------------------------------------ the plan

func _group_of(u: CombatUnit) -> Dictionary:
	for g: Dictionary in plan.get("groups", []):
		if (g["heroes"] as Array).has(u.hero.hero_id):
			return g
	return {}


## True while the drawn plan, and not their own judgement, moves this person.
func _follow_plan(u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if plan.is_empty() or u.path_i < 0:
		return false
	var g: Dictionary = _group_of(u)
	var path: Array = g.get("path", [])
	if path.is_empty():
		u.path_i = -1
		return false
	var near: CombatUnit = _nearest(u.pos, foes)
	var gap: float = near.pos.distance_to(u.pos) if near != null else INF
	var trap: bool = bool(g.get("ambush", false))
	if u.path_i < path.size():
		if gap < (3.0 if trap else maxf(4.5, u.reach)) or u.hp < u.max_hp * 0.98:
			u.path_i = -1                # contact: from here they think for themselves
			return false
		# People of one group walk side by side, not in one spot
		var seat: int = (g["heroes"] as Array).find(u.hero.hero_id)
		var goal: Vector2 = ((path[u.path_i] as Vector2) + Vector2(-0.35 * (seat % 2), [0.0, 1.6, -1.6, 3.0, -3.0][seat % 5])).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
		if u.pos.distance_to(goal) < 0.6 or bp.route(u.pos, goal).is_empty():
			u.path_i += 1
		else:
			_walk(u, goal, dt, 1.0)
		return true
	if not trap:
		u.path_i = -1
		return false
	# Lying in wait: until something comes close, a friend is in a fight nearby, or the wait gets too long
	u.waited += dt
	u.hidden = true
	u.set_state("idle")
	var friend_fights: bool = false
	for a: CombatUnit in in_it(0):
		friend_fights = friend_fights or (not a.hidden and a.hp < a.max_hp and a.pos.distance_to(u.pos) < 6.0)
	if gap < maxf(3.2, u.reach * 0.7) or friend_fights and gap < 9.0 or u.waited > AMBUSH_PATIENCE or u.hp < u.max_hp * 0.9:
		var uids: Array[int] = []
		# Without anyone in plain sight the enemy comes in looking for them, and nobody is surprised
		var bait: bool = in_it(0).any(func(a: CombatUnit) -> bool: return not a.hidden)
		for a: CombatUnit in in_it(0):
			if a == u or a.hidden and _group_of(a) == g:
				a.hidden = false
				a.path_i = -1
				a.ambush = AMBUSH_TIME if gap < 9.0 and bait else 0.0
				uids.append(a.uid)
		if gap < 9.0 and bait:
			events.append({"t": "ambush_sprung", "uids": uids})
			timeline.append({"at": time, "kind": "ambush_sprung", "name": u.label, "hero": u.hero.hero_id, "count": uids.size()})
			for m: CombatUnit in foes:
				if m.pos.distance_to(u.pos) < 4.0 and not m.boss:
					m.stagger = maxf(m.stagger, 1.0)
	return true


## While friends lie in wait, the rest are the bait: they stand where they are and let the enemy come.
func _baiting(u: CombatUnit, foes: Array[CombatUnit]) -> bool:
	var trap: bool = false
	for a: CombatUnit in in_it(0):
		trap = trap or (a != u and a.path_i >= 0 and not plan.is_empty() and bool(_group_of(a).get("ambush", false)))
	if not trap:
		return false
	var near: CombatUnit = _nearest(u.pos, foes)
	return near == null or near.pos.distance_to(u.pos) > maxf(3.5, u.reach)


## An order or a fright takes them out of whatever they were set to do.
func _step_out(u: CombatUnit) -> void:
	u.hidden = false
	u.path_i = -1


func _choose_for_hero(u: CombatUnit, foes: Array[CombatUnit]) -> CombatUnit:
	var best: CombatUnit = foes[0]
	var top: float = INF
	var partners: Array[String] = bonds.bonded_partners(u.hero.hero_id)
	var want: String = (plan.get("aggro", {}) as Dictionary).get(u.hero.hero_id, "nearest")
	var leader_at: Vector2 = u.pos
	var called: int = -1                 # whoever the leader is on, as long as they are in their right mind
	var others: Array[CombatUnit] = []
	for a: CombatUnit in in_it(0):
		if a.leader:
			leader_at = a.pos
			if a != u and a.panic <= 0.0:
				called = a.target
		if a != u and not a.hidden:
			others.append(a)
	if others.filter(func(a: CombatUnit) -> bool: return a.target == called).size() > LEAD_ROOM:
		called = -1                      # enough of them on it: more would only stand in each other's way
	var my_room: int = bp.room_of(u.pos)
	var warded: bool = _ward_stands()
	var ward_at: Vector2 = ward()["pos"] if warded else Vector2.ZERO
	var reckless: bool = u.hero.has_trait("Reckless")
	var protective: bool = u.hero.has_trait("Protective")
	for m: CombatUnit in foes:
		var s: float = u.pos.distance_to(m.pos)
		if my_room != bp.room_of(m.pos) if bp.land == null else not bp.land.together(u.pos, m.pos):
			s += 5.0
		if m.uid == u.target:
			s -= MY_OWN
		if want == "nearest" and u.pos.distance_to(m.pos) - m.radius <= u.reach:      # an order of the Master's comes before what is handy
			s -= SEE_IT_THROUGH          # nobody walks past a blade to get at another one
		if want == "nearest" and not m.boss:                   # whoever is on it already stays, the next one looks for somebody else
			var on_it: int = 0
			for a: CombatUnit in others:
				on_it += int(a.target == m.uid)
			s += ON_IT * maxi(0, on_it - _hands_for(u, m) + (0 if m.uid != u.target else -1))
		if m.special_cd.has("leaving"):
			s += 4.0                     # whoever still stands comes first
		s += LeftBehind.apart(self, u, m)
		if u.cold > 35.0 and m.special_cd.has("lure"):
			s -= 3.0                     # there is a light over there
		if u.style != "melee" and m.style != "melee":
			s -= 2.5
		if warded:
			s += m.pos.distance_to(ward_at) * WARD_GUARD
		if reckless and m.boss:
			s -= 3.0
		if u.style == "melee" and not bp.hazards.is_empty() and m.ratio() > SCORCHED and not burning(m.pos).is_empty():
			s += IN_THE_FIRE
		if u.sway.get("hunt", 0.0) > 0.0:
			s -= float(MonsterFactory.row(m.kind)["threat"]) * 2.0 * float(u.sway["hunt"])
		var victim: CombatUnit = unit(m.target)
		if victim != null and victim.team == 0 and victim != u:
			if partners.has(victim.hero.hero_id) or (u.sway.get("guard", []) as Array).has(victim.hero.hero_id):
				s -= 2.5
			elif protective and victim.ratio() < 0.5 and not _estranged(u, victim):
				s -= 2.0
			elif victim.ratio() < SHIELD_PERIL and not _estranged(u, victim):
				s -= PEEL_PULL
			elif u.style == "melee" and victim.style != "melee" and m.style == "melee" and m.pos.distance_to(victim.pos) < 2.4:
				s -= OFF_THE_BOW
		s -= SquadMind.pull(self, u, m, victim)
		if CombatRules.ready_for(u, m):
			s -= float(Tables.table("chain_reactions")["pull"])
		if m.uid == called:
			s -= LEAD_PULL
		s -= Ways.pull(u, m, victim, m.uid == called)
		if u.style == "melee" and not others.is_empty() and not reckless:
			s += maxf(0.0, m.pos.distance_to(_nearest(m.pos, others).pos) - SquadMind.leash(self, CHASE_REACH + 2.5 * Ways.of(u, m, "chase")))
		match want:
			"ranged":
				s -= 5.0 if m.style != "melee" else 0.0
			"weakest":
				s += m.hp / m.max_hp * 5.0
			"boss":
				s -= 4.0 if m.boss else 0.0
			"guard":
				s -= 4.0 if victim != null and victim.team == 0 and victim != u else 0.0
				s += (m.pos.distance_to(leader_at) * 0.4)
		if u.order_left > 0.0:
			s += m.pos.distance_to(u.order_pos) * 1.5
		if s < top:
			top = s
			best = m
	return best


## How many others are plenty on one enemy: what is left of it, measured in this one's blows. The rest see to somebody else.
func _hands_for(u: CombatUnit, m: CombatUnit) -> int:
	return clampi(floori(m.hp / maxf(1.0, u.power * 3.0)), 1, 2 if m.elite == "" else 4)


func _advance(u: CombatUnit, dt: float) -> void:
	if Explore.on(self):
		var to: Vector2 = Explore.place(self, u)
		if to == Vector2.INF or u.pos.distance_to(to) < 0.5:
			u.set_state("idle")
		else:
			_walk(u, to, dt, _shape("march") * WayBack.pace(self) * Twists.pace(self, u))
		return
	var last: bool = next_wave >= bp.enemy_squad_definitions.size()
	var shape: Vector2 = Vector2((0.6 if u.uid % 2 == 0 else -0.6) + (0.0 if u.style == "melee" else -2.4), (u.uid - 2) * 1.5)
	if str(plan.get("formation", "loose")) != "loose":
		shape = _formation_place(u)
	var goal: Vector2 = bp.objective_point() + shape
	if _ward_stands():                   # in front of what they are here for, and no further
		last = false
		goal = ((ward()["pos"] as Vector2) + Vector2(2.6, 0) + shape).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
	elif Turn.ground(self) != Vector2.INF:
		last = false
		goal = (Turn.ground(self) + shape * 0.7).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
	elif bp.mission_mode == "Survival":
		last = false
		goal = (bp.stand + shape).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
	# Do not leave the slow ones behind
	var rear: float = INF
	for a: CombatUnit in in_it(0):
		if not a.hidden:
			rear = minf(rear, a.pos.x)
	if last or Turn.ground(self) == Vector2.INF and u.pos.x > rear + (3.0 if _shape("march") > 1.0 else 4.5) or u.pos.distance_to(goal) < 0.6:
		u.set_state("idle")
		return
	_walk(u, goal, dt, _shape("march"))


func _think_monster(u: CombatUnit, dt: float) -> void:
	if u.stagger > 0.0:
		u.set_state("hit")
		return
	if Mishaps.held(self, u, dt):
		return
	if u.speed <= 0.0:                   # an egg has no opinions
		u.set_state("idle")
		return
	if NightWatch.think_guard(self, u, dt) or Parley.turn(self, u, dt) or Twists.mind(self, u, dt) or BossWays.mind(self, u, dt):
		return
	if u.windup < 0.0 and Salin.foe_turn(self, u, dt):
		return
	for t: Dictionary in telegraphs:
		if t["uid"] == u.uid:
			return                       # committed to the big swing
	if u.windup >= 0.0:
		u.windup -= dt
		Strings.turns(self, u)
		Onward.during(self, u, dt)
		if u.windup < 0.0:
			_land(u)
		return
	if WarBand.leaves(self, u, dt):
		return
	var foes: Array[CombatUnit] = BossWays.prey(self, u, Twists.prey(self, in_it(0).filter(func(h: CombatUnit) -> bool: return not h.hidden and not Theirs.unseen(self, h))))
	if u.order_left > 0.0 and u.pos.distance_to(u.order_pos) > 0.7:
		_walk(u, u.order_pos, dt, 1.15)  # the Master is playing their side of the table
		return
	if foes.is_empty():
		# Nobody to be seen. They go and look where the squad came in
		if u.style == "melee" and u.pos.distance_to(bp.spawn_point()) > 1.5:
			_walk(u, bp.spawn_point(), dt, 0.8)
		else:
			u.set_state("idle")
		return
	if Theirs.mind(self, u, foes) or Winter.acts(self, u, foes, dt):
		return
	if u.boss and _boss_special(u, foes):
		return
	if Lands.rings(self, u):
		return
	if MonsterFactory.row(u.kind).has("heals") and float(u.special_cd.get("mend", 0.0)) <= 0.0:
		for a: CombatUnit in in_it(1):
			if a != u and a.ratio() < 0.6 and a.pos.distance_to(u.pos) < 7.0:
				u.special_cd["mend"] = 6.0
				a.hp = minf(a.max_hp, a.hp + float(MonsterFactory.row(u.kind)["heals"]))
				u.set_state("weapon_swing", true)
				u.cooldown = 1.2
				events.append({"t": "heal", "uid": a.uid, "from": u.uid})
				return
	if _routed(u, foes, dt) or WarBand.cowers(self, u, foes, dt):
		return
	var way: String = way_of(u)
	var best: CombatUnit = null
	var top: float = INF
	for h: CombatUnit in foes:
		var s: float = u.pos.distance_to(h.pos) - (MY_OWN if h.uid == u.target else 0.0) - (1.0 if u.pos.distance_to(h.pos) - h.radius <= u.reach else 0.0) - (1.6 if h.block > 0.0 else 0.0) \
			- h.hero.effect("draw") - (KNIGHT_PULL if _knightly(h) else 0.0) + (SLY_LOST if _sly(h) else 0.0) \
			- (STAND_PULL if float(h.special_cd.get("stand", 0.0)) > 0.0 and u.pos.distance_to(h.pos) < ACT_REACH else 0.0)
		if not bp.together(u.pos, h.pos):
			s += 4.0
		if u.style == "ranged":
			s += h.armor * 0.5
		if float(h.special_cd.get("covering", 0.0)) > 0.0 and h.target == u.uid and u.pos.distance_to(h.pos) < ACT_REACH:
			s -= SquadMind.COVER_PULL    # he has put himself in the way
		if way == "cull":
			s -= (1.0 - h.ratio()) * CULL_PULL + (LAME_PULL if not h.gave.is_empty() else 0.0)
		if way == "stalk" and h.style != "melee":
			s -= STALK_PULL
		s -= WarBand.pull(self, u, h, way) + Ways.folk_pull(self, u, h) + Grudge.pull(self, u, h) + BossMemory.pull(self, u, h) + BossWays.pull(self, u, h)
		if s < top:
			top = s
			best = h
	var keeper: CombatUnit = CombatRules.holder(self, u, foes)
	if keeper != null:
		best = keeper
		CombatRules.held(self, u, keeper)
	else:
		u.held_by = -1
	u.target = best.uid
	var gap: float = u.pos.distance_to(best.pos) - best.radius
	if way == "cull" and best.ratio() < 0.5:
		u.tag = HUNTS
		u.tag_left = 0.3
	WarBand.mark(self, u, best, way)
	if keeper == null and _go_for_ward(u, best, dt):
		return
	if way == "hide" and WarBand.shelter(self, u, foes, dt) or way == "skirmish" and WarBand.find_shot(self, u, best, dt):
		return
	if (way == "skirmish" or way == "hide") and u.cooldown > u.interval * 0.3 and _keep_away(u, foes, way, dt):
		return
	if Heights.climb(self, u, best, foes, dt):
		return
	if _rush(u, best, foes):
		return
	if gap <= u.reach and (u.style != "melee" and bp.sees(u.pos, best.pos) or bp.together(u.pos, best.pos)):
		_face(u, best.pos)
		if u.cooldown <= 0.0 and _heavy(u, best, foes):
			return
		if u.cooldown <= 0.0:
			_swing(u)
		else:
			_settle(u, best, dt)
		return
	if u.style != "melee" and bp.land == null and not bp.together(u.pos, best.pos):
		u.set_state("idle")              # archers keep behind their wall until someone comes through it
		return
	var wall: Dictionary = _in_the_way(u, best.pos)
	if not wall.is_empty():
		_face(u, wall["pos"])
		u.block_id = wall["id"]
		if u.cooldown <= 0.0:
			_swing(u)
		else:
			u.set_state("idle" if u.state_time > 0.45 else u.state)
		return
	_walk(u, best.pos if u.boss else _place_at(u, best, dt), dt, 1.0)


## How this kind of monster fights: "pack", "skirmish", "cull", "hide", or "" for straight at the nearest.
static func way_of(u: CombatUnit) -> String:
	return str(MonsterFactory.row(u.kind).get("way", ""))


## A blow with everything behind it. It can be seen coming: a shield stops it, whoever has moved is not there, and
## being knocked about in the middle of it ends it. Either way he is open afterwards.
func _heavy(u: CombatUnit, at: CombatUnit, foes: Array[CombatUnit]) -> bool:
	var row: Dictionary = MonsterFactory.row(u.kind).get("heavy", {})
	if row.is_empty() or float(u.special_cd.get("heavy", 0.0)) > 0.0:
		return false
	u.special_cd["heavy"] = float(row["cooldown"])
	_telegraph({"uid": u.uid, "shape": "circle", "at": at.pos, "radius": row["radius"], "left": row["windup"], "total": row["windup"], "power": row["power"], "thrown": u.style != "melee", "blow": u.style == "melee"}.merged({"leaves": row["leaves"]} if row.has("leaves") else {}), foes)
	u.set_state("weapon_swing", true)
	return true


## A leap or a ride straight at somebody a few steps away. Seen coming like any other heavy blow, and a shield stops it.
func _rush(u: CombatUnit, at: CombatUnit, foes: Array[CombatUnit]) -> bool:
	var row: Dictionary = MonsterFactory.row(u.kind).get("rush", {})
	if row.is_empty() or u.cooldown > 0.0 or float(u.special_cd.get("rush", 0.0)) > 0.0:
		return false
	var far: float = u.pos.distance_to(at.pos)
	if far < float(row["from"]) or far > float(row["to"]) or not bp.together(u.pos, at.pos):
		return false
	_face(u, at.pos)
	var past: float = float(row.get("past", 0.8))
	if row.has("past"):                  # it does not mean to stop, unless there is no more floor
		while past > 0.8 and not Rect2(Vector2.ZERO, bp.size).has_point(u.pos + u.facing * (far + past)):
			past -= 0.5
	var ends: Vector2 = u.pos + u.facing * (far + past)
	if not bp.together(ends, u.pos):
		return false
	u.special_cd["rush"] = float(row["cooldown"])
	_telegraph({"uid": u.uid, "shape": "line", "at": u.pos, "dir": u.facing, "length": far + past, "width": row["width"], "left": row["windup"], "total": row["windup"],
		"power": row["power"]}, foes)
	u.set_state("block", true)
	return true


## How much more somebody's blows count because a standard is up near them.
func rallied(u: CombatUnit) -> float:
	for m: CombatUnit in units:
		if m.team == u.team and m != u and m.active():
			var more: float = float(MonsterFactory.row(m.kind).get("rally", 0.0)) if m.team == 1 else 0.0
			if more > 0.0 and m.pos.distance_to(u.pos) < RALLY_REACH:
				return more
	return 0.0


func _gathering(m: CombatUnit) -> bool:
	return telegraphs.any(func(t: Dictionary) -> bool: return t["uid"] == m.uid)


## Whether somebody has a shield up in the way of it.
func _meets(h: CombatUnit, from: CombatUnit) -> bool:
	return h.block > 0.0 and not h.winded and h.wind >= PARRY_WIND and h.panic <= 0.0 and h.stagger <= 0.0 \
		and h.facing.dot((from.pos - h.pos).normalized()) > 0.0


## Goblins are brave together. Asked whenever one of them falls: who has nobody left beside them runs, once.
## Not while a shaman or their chieftain is watching.
func _lose_heart(fallen: CombatUnit) -> void:
	if NightWatch.quiet(self):
		return                           # the others do not know yet
	for m: CombatUnit in in_it(1):
		if way_of(m) != "pack" or m.special_cd.has("rout") or m.pos.distance_to(fallen.pos) > PACK_REACH:
			continue
		var beside: bool = false
		for o: CombatUnit in in_it(1):
			if o != m and (o.boss or o.pos.distance_to(m.pos) < PACK_REACH) and float(o.special_cd.get("rout", 0.0)) <= 0.0:
				beside = true
		if not beside:
			m.special_cd["rout"] = ROUT_TIME
			m.windup = -1.0
			events.append({"t": "rout", "uid": m.uid})


func _routed(u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if float(u.special_cd.get("rout", 0.0)) <= 0.0:
		return false
	u.tag = ROUTED
	u.tag_left = 0.3
	_walk(u, _open_ground(u, _nearest(u.pos, foes).pos, 3.0), dt, PANIC_PACE)
	return true


## Between shots: away from whoever has come too close, or for a shaman behind the nearest body.
func _keep_away(u: CombatUnit, foes: Array[CombatUnit], way: String, dt: float) -> bool:
	var near: CombatUnit = _nearest(u.pos, foes)
	if near.pos.distance_to(u.pos) > ELBOW_ROOM + (1.5 if way == "hide" else 0.0) + 1.5 * Ways.folk(self, "keep_off"):
		return false
	var goal: Vector2 = _open_ground(u, near.pos, 2.0)
	if way == "hide":
		var body: CombatUnit = _nearest(u.pos, in_it(1).filter(func(m: CombatUnit) -> bool:
			return m != u and m.style == "melee" and bp.together(m.pos, u.pos) and float(m.special_cd.get("rout", 0.0)) <= 0.0))
		if body != null:
			goal = _behind(body, near.pos, 1.8)
	if goal.distance_to(u.pos) < 0.4:
		return false
	return _back_off(u, near, dt, true) if way != "hide" else _went(u, goal, dt, 0.95)


func _went(u: CombatUnit, goal: Vector2, dt: float, pace: float) -> bool:
	_walk(u, goal, dt, pace)
	return true


## One stretch back from a blade, to a place picked once, and there they stand. Without that they go half a step to and fro, or into a wall.
func _back_off(u: CombatUnit, from: CombatUnit, dt: float, wants: bool) -> bool:
	if float(u.special_cd.get("backing", 0.0)) <= 0.0:
		if not wants or float(u.special_cd.get("backed", 0.0)) > 0.0:
			return false
		u.dodge_plan = _open_ground(u, _behind_a_blade(u, from), BACK_OFF)
		u.special_cd["backed"] = BACK_REST
		if u.dodge_plan.distance_to(u.pos) < 0.9:
			return false                 # nowhere to go: better to shoot
		u.special_cd["backing"] = 1.2
	if u.pos.distance_to(u.dodge_plan) < 0.3:
		u.special_cd["backing"] = 0.0
		u.special_cd["planted"] = PLANTED
		return false
	var was: Vector2 = u.pos
	_walk(u, u.dodge_plan, dt, 0.95)
	if u.pos.distance_to(was) < u.speed * dt * 0.2:
		u.special_cd["backing"] = 0.0
	return true


## Where to back away from: the enemy, turned a little so that it leads past somebody with a blade.
func _behind_a_blade(u: CombatUnit, from: CombatUnit) -> Vector2:
	var away: Vector2 = u.pos - from.pos
	var best: float = TO_A_BLADE
	var to: Vector2 = Vector2.ZERO
	for a: CombatUnit in in_it(u.team):
		if a == u or a.style != "melee" or a.panic > 0.0 or not bp.together(u.pos, a.pos):
			continue
		var d: float = a.pos.distance_to(u.pos)
		if d < best and absf(away.angle_to(a.pos - u.pos)) < 1.9:         # not through the enemy
			best = d
			to = a.pos - u.pos
	if to == Vector2.ZERO:
		return from.pos
	return u.pos - (away.normalized() + to.normalized()).normalized()


## Straight away from the danger, or along the wall when there is a wall.
func _open_ground(u: CombatUnit, danger: Vector2, far: float) -> Vector2:
	var away: Vector2 = (u.pos - danger).normalized() if u.pos != danger else Vector2.RIGHT
	var goal: Vector2 = (u.pos + away * far).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
	if goal.distance_to(u.pos) > far * 0.5 and bp.together(goal, u.pos):
		return goal
	if bp.land != null:                  # as near to straight away as the country lets them
		for turn: float in [0.0, 0.7, -0.7, 1.3, -1.3, 1.9, -1.9]:
			goal = bp.land.beside(u.pos + away.rotated(turn) * far, u.pos)
			if goal.distance_to(u.pos) > far * 0.5:
				return goal
		return goal
	return Vector2(u.pos.x, clampf(u.pos.y + (far if u.pos.y < bp.size.y * 0.5 else -far), 0.8, bp.size.y - 0.8))


## Blades go for the stone or the wagon unless a fighter is in their face. Bows shoot at people.
func _go_for_ward(u: CombatUnit, near: CombatUnit, dt: float) -> bool:
	if not _ward_stands() or u.style != "melee" or u.boss:
		return false
	var at: Vector2 = ward()["pos"]
	var gap: float = u.pos.distance_to(at) - float(ward()["radius"])
	var man: float = u.pos.distance_to(near.pos) - near.radius
	if man < WARD_HELD and bp.together(u.pos, near.pos) or gap - WARD_PULL > man:
		return false
	var wall: Dictionary = _in_the_way(u, at)
	if wall.is_empty() and gap > u.reach:
		_walk(u, at, dt, 1.0)
		return true
	var hit: Dictionary = wall if not wall.is_empty() else ward()
	_face(u, hit["pos"])
	u.block_id = hit["id"]
	if u.cooldown <= 0.0:
		_swing(u)
	else:
		u.set_state("idle" if u.state_time > 0.45 else u.state)
	return true


## The best pair of hands for wood who is still up, or null.
func mender() -> CombatUnit:
	var best: CombatUnit = null
	for u: CombatUnit in in_it(0):
		var skill: int = int(u.hero.artisan_aptitudes.get("carpentry", 0))
		if skill >= MEND_WOOD and u.panic <= 0.0 and (best == null or skill > int(best.hero.artisan_aptitudes["carpentry"])):
			best = u
	return best


## A carpenter patches barricades and wagons in the middle of a fight. One at a time, and nobody else can.
## A stone cannot be mended, and neither can what has already fallen.
func _repair(u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if structures.is_empty() or mender() != u:
		return false
	var from: float = 1.0 if float(u.special_cd.get("mending", 0.0)) > 0.0 else MEND_FROM      # once started, finish it
	var job: Dictionary = {}
	for s: Dictionary in structures:
		var left: float = float(s["hp"]) / float(s["max_hp"])
		if s["kind"] in ["barricade", "wagon"] and left > 0.0 and left < from:
			from = left
			job = s
	var threat: CombatUnit = _nearest(u.pos, foes)
	if job.is_empty() or (threat != null and threat.pos.distance_to(u.pos) - threat.radius < threat.reach + 0.3 and threat.style == "melee"):
		return false
	var spot: Vector2 = (job["pos"] as Vector2) + Vector2(-float(job["radius"]) - 0.2, 0)      # from the safe side
	u.special_cd["mending"] = 1.5
	if u.pos.distance_to(spot) > 0.5 and u.pos.distance_to(job["pos"]) > MEND_TOUCH:
		_walk(u, spot, dt, 1.1)
		return true
	_face(u, job["pos"])
	var skill: float = float(u.hero.artisan_aptitudes["carpentry"])
	job["hp"] = minf(float(job["max_hp"]), float(job["hp"]) + float(job["max_hp"]) * (0.01 + skill * 0.0004) * dt)
	if u.state_time > 0.9 or u.state != "block":
		u.set_state("block", true)
		events.append({"t": "mend", "uid": u.uid, "id": job["id"]})
	if not timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "mended" and e["hero"] == u.hero.hero_id):
		timeline.append({"at": time, "kind": "mended", "hero": u.hero.hero_id, "name": u.label, "what": job["kind"]})
	return true


## The barricade between a monster and where it is going, once it has reached it.
func _in_the_way(u: CombatUnit, goal: Vector2) -> Dictionary:
	for s: Dictionary in structures:
		if s["kind"] != "barricade" or float(s["hp"]) <= 0.0:
			continue
		var v: Vector2 = (s["pos"] as Vector2) - u.pos
		var way: Vector2 = (goal - u.pos).normalized()
		if v.length() < float(s["radius"]) + u.radius + 0.5 and v.dot(way) > 0.0 and absf(v.cross(way)) < float(s["radius"]) and goal.distance_to(u.pos) > v.dot(way):
			return s
	return {}


func _hit_structure(id: int, amount: float) -> void:
	var s: Dictionary = structure(id)
	if s.is_empty() or float(s["hp"]) <= 0.0:
		return
	s["hp"] = maxf(0.0, float(s["hp"]) - amount)
	events.append({"t": "structure_hit", "id": id, "amount": roundi(amount)})
	if float(s["hp"]) <= 0.0:
		events.append({"t": "structure_down", "id": id})
		timeline.append({"at": time, "kind": "structure_down", "what": s["kind"]})
		if id == int(ward().get("id", -1)):
			_ward_lost()


## The patch of ground at p that hurts, or {}.
func burning(p: Vector2) -> Dictionary:
	for z: Dictionary in bp.hazards:
		if p.distance_to(z["pos"]) < float(z["radius"]):
			return z
	return {}


## Whoever finds themselves in it gets out by the shortest way, unless they were sent there.
func _off_the_fire(u: CombatUnit, dt: float) -> bool:
	var z: Dictionary = burning(u.pos)
	if z.is_empty() or float(u.special_cd.get("through", 0.0)) > 0.0:
		return false
	var out: Vector2 = (u.pos - (z["pos"] as Vector2)).normalized()
	_walk(u, (z["pos"] as Vector2) + (out if out != Vector2.ZERO else Vector2.LEFT) * (float(z["radius"]) + 0.5), dt, 1.15)
	return true


## People with their wits about them walk round a patch, not through it, unless it is where they are going.
func _round_the_fire(u: CombatUnit, before: Vector2, goal: Vector2, next: Vector2) -> bool:
	var round: bool = false
	for z: Dictionary in bp.hazards:
		var at: Vector2 = z["pos"]
		var rim: float = float(z["radius"]) + 0.05
		if before.distance_to(at) < rim - 0.05 or u.pos.distance_to(at) >= rim or goal.distance_to(at) < rim:
			continue
		var on: Vector2 = next if next.distance_to(at) >= rim else goal      # by the side the way leads on, where the way has bends
		var along: Vector2 = (before - at).normalized().orthogonal()
		var side: String = "round_a" if float(u.special_cd.get("round_a", 0.0)) > 0.0 else "round_b" if float(u.special_cd.get("round_b", 0.0)) > 0.0 \
			else "round_a" if along.dot(on - before) >= 0.0 else "round_b"
		u.special_cd[side] = 1.2         # one way round, not a step this way and a step that way
		if side == "round_b":
			along = -along
		u.pos = at + (before + along * before.distance_to(u.pos) - at).normalized() * maxf(rim, before.distance_to(at))
		round = true
	return round


## Acid and fire on the ground. Both eat weapons as well as people. A patch marked "all" burns monsters too, down to
## their last breath: somebody still has to finish it.
func _tick_hazards(dt: float) -> void:
	if bp.hazards.is_empty():
		return
	for m: CombatUnit in in_it(1):
		var under: Dictionary = burning(m.pos)
		if bool(under.get("all", false)) and not m.boss:
			m.hp = maxf(minf(m.hp, 1.0), m.hp - m.max_hp * float(HAZARDS[under["kind"]]["hurt"]) * dt)
	for u: CombatUnit in in_it(0):
		u.special_cd["scald"] = float(u.special_cd.get("scald", 1.0))
		if float(u.special_cd["scald"]) > 0.0:
			continue
		for z: Dictionary in bp.hazards:
			if u.pos.distance_to(z["pos"]) > float(z["radius"]):
				continue
			if z["kind"] in ["acid", "poison"] and bought.has("antidote_craft"):
				continue
			var bite: Dictionary = HAZARDS[z["kind"]]
			u.hp -= u.max_hp * float(bite["hurt"])
			u.lowest = minf(u.lowest, maxf(u.ratio(), 0.0))
			u.hero.add_stress(1.5)
			_wear(u, float(bite["wear"]))
			u.special_cd["scald"] = 1.0
			events.append({"t": "hazard", "kind": z["kind"], "at": u.pos, "uid": u.uid})
			if u.hp <= 0.0:
				_kill_hero(u, "the " + str(z["kind"]))
			break


# ------------------------------------------------------------------ places

## Where slot i round t is, for u. Melee fighters stand in a ring, the others on a fan of lines.
func _slot_pos(u: CombatUnit, t: CombatUnit, i: int) -> Vector2:
	if u.style == "melee":
		var a: float = deg_to_rad(RING[i])
		var far: float = t.radius + u.reach * 0.86
		return t.pos + Vector2(cos(a), sin(a)) * far
	var side: float = -1.0 if u.pos.x < t.pos.x else 1.0
	var z: float = LANES[i]
	var gap: float = (u.reach + t.radius) * 0.88
	if u.hero != null and u.hero.effect("near_power") > 0.0:
		gap = minf(gap, NEAR + t.radius * 0.5)               # the near arrow is loosed from near
	return t.pos + Vector2(side * sqrt(maxf(gap * gap - z * z, 1.0)), z)


## 0 when p is clear of o on screen, up to 1 when they stand in each other.
static func _crowding(p: Vector2, o: Vector2) -> float:
	return maxf(0.0, 1.0 - Vector2((p.x - o.x) / ROOM_X, (p.y - o.y) / ROOM_Z).length())


## The best free place around the target, thought about twice a second.
func _place_at(u: CombatUnit, t: CombatUnit, dt: float) -> Vector2:
	if not bp.rooms.is_empty() and not bp.together(u.pos, t.pos):
		return t.pos                     # first into the room, then around them
	u.slot_left -= dt
	var count: int = RING.size() if u.style == "melee" else LANES.size()
	if u.slot >= 0 and u.slot < count and u.slot_left > 0.0:
		return _slot_pos(u, t, u.slot)
	u.slot_left = SLOT_THINK
	var best: int = -1
	var top: float = INF
	var behind: bool = u.team == 1 and way_of(u) == "pack" and t.target != u.uid
	for i: int in count:
		var p: Vector2 = _slot_pos(u, t, i)
		var cost: float = p.distance_to(u.pos) - (1.8 if i == u.slot else 0.0)
		if not Rect2(0.6, 0.6, bp.size.x - 1.2, bp.size.y - 1.2).has_point(p) or not bp.together(p, t.pos) and u.style == "melee":
			cost += 12.0
		if u.team == 0 and not burning(p).is_empty():
			cost += 5.0
		if u.team == 0 and u.style == "melee":
			cost += Ways.place(u, t, p)
		if u.team == 1 and not behind and t.target != u.uid and t.facing.dot((p - t.pos).normalized()) > 0.25:
			cost += PACK_FRONT * Ways.folk(self, "surround")
		if behind and t.facing.dot((p - t.pos).normalized()) > 0.25:
			cost += PACK_FRONT
		for o: CombatUnit in units:
			if o == u or not o.active():
				continue
			var at: Vector2 = o.pos
			if o.team == u.team and o.target == u.target and o.slot >= 0 and o.style == u.style:
				at = _slot_pos(o, t, mini(o.slot, count - 1))
				if u.team == 0 and o.slot == i:
					cost += 6.0          # theirs already, however long their weapon is
			if o.boss:
				# He is as tall as two people: nobody can be seen behind him
				if p.y < o.pos.y and p.y > o.pos.y - 4.0 and absf(p.x - o.pos.x) < 1.9:
					cost += 7.0
			elif o != t:
				cost += 6.0 * _crowding(p, at)
		if cost < top:
			top = cost
			best = i
	u.slot = best
	return _slot_pos(u, t, best)


## Between blows they stand. They only look for another place when somebody is standing in them, or when they hunt in a
## pack and it is not them the prey is looking at, and then they keep the new one for a while.
func _settle(u: CombatUnit, t: CombatUnit, dt: float) -> void:
	if u.state in ["attack", "weapon_swing", "block", "hit"] and u.state_time <= 0.45:
		return
	if u.boss or u.order_left > 0.0 or float(u.special_cd.get("planted", 0.0)) > 0.0 or u.state != "walk" and _stands_well(u, t):
		u.set_state("idle")
		return
	var p: Vector2 = _place_at(u, t, dt)
	var was: Vector2 = u.pos
	if p.distance_to(u.pos) > (0.35 if u.state == "walk" else 0.7):
		_walk(u, p, dt, 0.75)
		_face(u, t.pos)
		if u.pos.distance_to(was) > u.speed * dt * 0.2:
			return
	u.special_cd["planted"] = PLANTED    # there, or held up on the way: good enough
	u.set_state("idle")


func _stands_well(u: CombatUnit, t: CombatUnit) -> bool:
	if u.team == 1 and way_of(u) == "pack" and t.target != u.uid and t.facing.dot((u.pos - t.pos).normalized()) > 0.25:
		return false
	if t.boss and u.pos.y < t.pos.y and u.pos.y > t.pos.y - 4.0 and absf(u.pos.x - t.pos.x) < 1.9:
		return false                     # nobody can be seen behind him
	if not burning(u.pos).is_empty():
		return false
	for o: CombatUnit in units:
		if o != u and o != t and o.active() and not o.boss and _crowding(u.pos, o.pos) > ELBOWS:
			return false
	return true


func _boss_special(u: CombatUnit, foes: Array[CombatUnit]) -> bool:
	var m: Dictionary = MonsterFactory.row(u.kind)
	if not u.enraged and u.ratio() <= float(m["phase2_at"]):
		u.enraged = true
		u.power *= float(m["phase2_power"])
		if boss_way.is_empty():              # otherwise it asks something else instead, see BossWays
			u.speed *= float(m["phase2_speed"])
		u.special_cd["roar"] = 0.0
		events.append({"t": "phase", "uid": u.uid})
		timeline.append({"at": time, "kind": "phase", "name": u.label})
		for i: int in (m["adds"] as Array).size():
			_spawn(m["adds"][i], Vector2(bp.size.x - 1.5, 3.0 + i * (bp.size.y - 6.0) / 2.0))
	if time < 5.0 or u.cooldown > 0.0:
		return false
	var near: CombatUnit = _nearest(u.pos, foes)
	var d: float = near.pos.distance_to(u.pos)
	if u.enraged and float(u.special_cd.get("roar", 0.0)) <= 0.0:
		u.special_cd["roar"] = float(m["roar"]["cooldown"])
		u.cooldown = float(m["roar"].get("stands", 1.2))
		u.set_state("block", true)
		events.append({"t": "roar", "uid": u.uid})
		timeline.append({"at": time, "kind": "roar", "name": u.label})
		Winter.roared(self, u)
		for h: CombatUnit in foes:
			if h.pos.distance_to(u.pos) < float(m["roar"]["radius"]):
				h.hero.add_stress(float(m["roar"]["stress"]))
				h.special_cd["dread"] = float(m["roar"]["fear"]) / 3.4 * part_factor("roar") * float(bp.boss_affix.get("fear", 1.0))
				h.special_cd["nerve"] = 0.0
		return true
	if m.has("call") and part_factor("call") > 0.0 and float(u.special_cd.get("call", 0.0)) <= 0.0 and in_it(1).size() < int(m["call"]["most"]):
		u.special_cd["call"] = float(m["call"]["cooldown"])
		u.cooldown = 1.2
		u.set_state("block", true)
		events.append({"t": "horn", "uid": u.uid})
		_warn("horn")
		for i: int in (m["call"]["spawn"] as Array).size():
			_spawn(m["call"]["spawn"][i], Vector2(bp.size.x - 1.2, bp.size.y * (0.3 + 0.4 * i)))
		return true
	if m.has("breath") and d > 2.6 and float(u.special_cd.get("breath", 0.0)) <= 0.0:
		var b: Dictionary = m["breath"]
		var aim: CombatUnit = foes[rng.range_i(0, foes.size() - 1)]
		u.special_cd["breath"] = float(b["cooldown"]) * (0.75 if u.enraged else 1.0)
		_face(u, aim.pos)
		_telegraph({"uid": u.uid, "shape": "line", "at": u.pos, "dir": u.facing, "length": b["length"], "width": b["width"], "left": b["windup"], "total": b["windup"],
			"power": float(b["power"]) * part_factor("breath"), "breath": true, "spill": b["spill"]}, foes)
		u.set_state("block", true)
		events.append({"t": "breath", "uid": u.uid})
		return true
	if m.has("rain") and part_factor("rain") > 0.0 and (u.enraged or not bool(m["rain"].get("raging", false))) and float(u.special_cd.get("rain", 0.0)) <= 0.0:
		var w: Dictionary = m["rain"]
		u.special_cd["rain"] = float(w["cooldown"])
		var marked: Array[CombatUnit] = foes.duplicate()
		for i: int in mini(int(w["count"]), foes.size()):
			var h: CombatUnit = marked.pop_at(rng.range_i(0, marked.size() - 1))
			_telegraph({"uid": u.uid, "shape": "circle", "at": h.pos, "radius": w["radius"], "left": float(w["windup"]) + 0.35 * i, "total": float(w["windup"]) + 0.35 * i,
				"power": float(w["power"]) * part_factor("rain")}.merged({"leaves": w["leaves"]} if w.has("leaves") else {}), foes)
		u.set_state("block", true)
		return true
	if d < 3.2 and float(u.special_cd.get("slam", 0.0)) <= 0.0:
		var s: Dictionary = m["slam"]
		u.special_cd["slam"] = float(s["cooldown"]) * (0.75 if u.enraged else 1.0)
		if BossMoves.chain(self, u, near, foes):
			return true
		_face(u, near.pos)
		_telegraph({"uid": u.uid, "shape": "circle", "at": near.pos, "radius": s["radius"], "left": s["windup"],
			"total": s["windup"], "power": float(s["power"]) * part_factor("slam"), "blow": true}, foes)
		u.set_state("weapon_swing", true)
		return true
	if BossMoves.leap(self, u, foes):
		return true
	if d > 4.0 and float(u.special_cd.get("charge", 0.0)) <= 0.0:
		var c: Dictionary = m["charge"]
		var prey: CombatUnit = foes[rng.range_i(0, foes.size() - 1)]
		u.special_cd["charge"] = float(c["cooldown"]) * (0.7 if part_factor("slam") < 1.0 else 1.0)
		_face(u, prey.pos)
		_telegraph({"uid": u.uid, "shape": "line", "at": u.pos, "dir": u.facing, "length": c["length"], "width": c["width"],
			"left": c["windup"], "total": c["windup"], "power": float(c["power"]) * part_factor("charge")}.merged({"leaves": c["leaves"], "stays": true} if c.has("leaves") else {}), foes)
		u.set_state("block", true)
		return true
	return false


func _inside(t: Dictionary, p: Vector2) -> bool:
	if t["shape"] == "circle":
		return p.distance_to(t["at"]) <= float(t["radius"]) + 0.3
	var rel: Vector2 = p - (t["at"] as Vector2)
	var along: float = rel.dot(t["dir"])
	return along > -0.5 and along < float(t["length"]) + 0.5 and absf(rel.cross(t["dir"])) < float(t["width"]) / 2.0 + 0.35


## A blow that can be seen coming.
func _telegraph(t: Dictionary, foes: Array[CombatUnit]) -> void:
	telegraphs.append(t)
	# Who could have been ordered out of it: under it now, with the energy there, and quick enough to get clear
	var clear: float = float(t["radius"]) if t["shape"] == "circle" else float(t["width"]) / 2.0
	t["under"] = [] if order_problem() != "" else foes.filter(func(h: CombatUnit) -> bool: return _inside(t, h.pos) and h.speed * float(t["left"]) >= clear + 0.3).map(func(h: CombatUnit) -> int: return h.uid)
	t["marked"] = float(t["left"])
	events.append({"t": "telegraph"})
	var line: bool = t["shape"] == "line"
	events.append({"t": "heavy_windup_telegraph", "uid": t["uid"], "shape": t["shape"], "origin": t["at"], "angle": (t["dir"] as Vector2).angle() if line else unit(t["uid"]).facing.angle(),
		"radius": float(t["length"]) if line else float(t["radius"]), "remaining_time": float(t["left"]), "blow": bool(t.get("blow", false)), "swing": str(t.get("swing", ""))})
	_warn("slam")
	_sidestep(t, foes, 0.0)


## Who sees it and gets out. Asked when the arm goes up and once more half way through, when it is plainer. The rest need an arrow.
func _sidestep(t: Dictionary, foes: Array[CombatUnit], plainer: float) -> void:
	for u: CombatUnit in foes:
		if not _inside(t, u.pos) or u.panic > 0.0 or u.dodge_left > 0.0 or plainer > 0.0 and u.stagger > 0.0:
			continue
		var p: float = plainer + 0.10 + u.hero.composure * 0.0030 + u.hero.skill_level("combat_instinct") * 0.03 - u.fear * 0.003 + _shape("sidestep", 0.0)
		if not rng.chance(p):
			continue
		var out: Vector2
		if t["shape"] == "circle":
			var dir: Vector2 = (u.pos - (t["at"] as Vector2)).normalized()
			out = (t["at"] as Vector2) + (dir if dir != Vector2.ZERO else Vector2.LEFT) * (float(t["radius"]) + 1.0)
		else:
			var side: Vector2 = (t["dir"] as Vector2).orthogonal()
			out = u.pos + side * (1.0 if (u.pos - (t["at"] as Vector2)).dot(side) >= 0.0 else -1.0) * (float(t["width"]) + 0.4)
		u.dodge_plan = out.clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
		u.dodge_left = float(t["left"]) + 0.2
		u.windup = -1.0
		_practise(u, "combat_instinct", 5)


func _tick_telegraphs(dt: float) -> void:
	for t: Dictionary in telegraphs.duplicate():
		var u: CombatUnit = unit(t["uid"])
		t["left"] = float(t["left"]) - dt
		if u.team == 1 and not t.has("again") and float(t["left"]) <= float(t.get("total", 0.0)) * 0.5:
			t["again"] = true
			_sidestep(t, in_it(0), PLAINER)
		if not t.has("after") and (not u.active() or u.stagger > 0.0):
			telegraphs.erase(t)
			continue
		if float(t["left"]) > 0.0:
			continue
		telegraphs.erase(t)
		for s: Dictionary in structures:
			if float(s["hp"]) > 0.0 and _inside(t, s["pos"]):
				_hit_structure(s["id"], u.power * float(t["power"]) * 6.0)
		var breath: bool = bool(t.get("breath", false))      # he stays where he is, and no shield is wide enough
		var stopped: CombatUnit = CombatRules.stops(self, u, t) if not breath and not t.has("ground") else null
		if stopped != null:              # it goes no further than whoever holds it
			t["length"] = maxf(0.3, (stopped.pos - (t["at"] as Vector2)).dot(t["dir"]) - stopped.radius - u.radius)
			CombatRules.held(self, u, stopped)
		var under: Array[CombatUnit] = in_it(0).filter(func(h: CombatUnit) -> bool: return h == stopped or _inside(t, h.pos))
		if not u.boss and not bool(t.get("thrown", false)):
			for h: CombatUnit in under:
				if _meets(h, u):
					_strain(h, PARRY_WIND)
					h.hero.add_feat("blocks")    # first, or a technique that waited for this one wakes a blow late
					_practise(h, "basic_shield", 12)
					h.set_state("block", true)
					_callout(h, "parry", {"foe": u.label}, {"by": u.uid})
					_hitstop("parry")
					u.stagger = PARRIED
					under.clear()        # stopped for whoever stood behind it as well
					break
			if under.is_empty():
				u.stagger = maxf(u.stagger, MISSED)
		for h: CombatUnit in under:
			_marked = float(t["marked"]) if (t.get("under", []) as Array).has(h.uid) else 0.0
			_hurt(h, u.power * float(t["power"]), u, true)
			_marked = 0.0
			Winter.touch(self, u, h)
			if h.active():
				h.stagger = maxf(h.stagger, 0.7)
				CombatRules.shake(self, h, float(CombatRules.rules("footing")["heavy"]))
		Lands.leaves(self, t)
		BossWays.came_down(self, u, under, t)
		if t["shape"] == "line" and not bool(t.get("stays", false)):
			u.pos = ((t["at"] as Vector2) + (t["dir"] as Vector2) * float(t["length"])).clamp(Vector2(1, 1), bp.size - Vector2(1, 1))
			if bp.land != null:
				_keep_inside(u, t["at"])
			u.set_state("weapon_swing", true)
		u.cooldown = 1.1
		BossMoves.came_down(self, u, t)
		events.append({"t": "impact", "by": u.uid, "at": (t["at"] as Vector2) + (t["dir"] as Vector2) * float(t["length"]) * 0.5 if breath or t.has("ground") else u.pos if t["shape"] == "line" else t["at"], "shape": t["shape"], "small": not u.boss})


# ------------------------------------------------------------------ hitting things

func _swing(u: CombatUnit) -> void:
	Strings.begin(self, u)
	u.windup = u.interval * 0.26 * u.tempo
	u.cooldown = u.interval * u.tempo
	if u.team == 0:
		if u.winded:
			u.cooldown *= WINDED_SLOW
		_strain(u, SWING_WIND * u.interval * (1.0 if u.style == "melee" else SHOT_WIND) * (1.0 + u.hero.armour_drag()) / (1.0 + u.hero.stamina * 0.01))
	u.set_state(u.swing, true)


func _land(u: CombatUnit) -> void:
	if u.block_id >= 0:
		_hit_structure(u.block_id, u.power * 2.0)
		u.block_id = -1
		return
	var t: CombatUnit = unit(u.target)
	if t == null or not t.active():
		return
	if u.style == "melee":
		if u.pos.distance_to(t.pos) - t.radius > u.reach + 0.7:
			Mishaps.overreaches(self, u)
			return
		_strike(u, t, u.tempo)
		if u.hero != null and u.hero.effect("double_strike") > 0.0 and t.active() and rng.chance(u.hero.effect("double_strike")):
			_strike(u, t, 0.6 * u.tempo)
		if u.hero != null and u.hero.effect("cleave") > 0.0:
			for m: CombatUnit in in_it(1):
				if m != t and m.pos.distance_to(u.pos) < u.reach + m.radius and u.facing.dot(m.pos - u.pos) > 0.0:
					_strike(u, m, 0.7 * u.tempo)
	else:
		var v: Vector2 = (t.pos - u.pos).normalized()
		shots.append({"from": u.uid, "to": t.uid, "at": u.pos + v * 0.5, "start": u.pos, "kind": "bolt" if u.style == "magic" else "arrow",
			"speed": 9.0 if u.style == "magic" else 14.0, "pierce": int(u.hero.effect("pierce_shots")) if u.hero != null else 0, "factor": u.tempo})
		if u.hero != null and u.hero.effect("double_strike") > 0.0 and rng.chance(u.hero.effect("double_strike")):
			var after: Dictionary = shots[-1].duplicate()
			after["at"] = u.pos - v * 0.6
			after["factor"] = 0.6 * u.tempo
			shots.append(after)
		events.append({"t": "shoot", "uid": u.uid, "kind": u.style})
		CombatRules.loose(self, u)
	if u.hero != null:
		if u.scavenged == "":
			_wear(u, 0.22)
		else:
			u.scavenged_hits -= 1
			if u.scavenged_hits <= 0:
				events.append({"t": "shatter", "uid": u.uid})
				u.scavenged = ""
				_refresh(u)


func _tick_shots(dt: float) -> void:
	for s: Dictionary in shots.duplicate():
		var from: CombatUnit = unit(s["from"])
		var t: CombatUnit = unit(s["to"])
		if not t.active() or t.team == 1 and t.hidden:
			shots.erase(s)
			continue
		var v: Vector2 = t.pos - (s["at"] as Vector2)
		var step: float = float(s["speed"]) * dt
		if v.length() > step + 0.25:
			s["at"] = (s["at"] as Vector2) + v.normalized() * step
			continue
		shots.erase(s)
		var all_luck: DeterministicStream = rng
		var own_luck: DeterministicStream = Fate.luck(self, from)
		if own_luck != null:
			rng = own_luck
		_shot_lands(s, from, t)
		if own_luck != null:
			Fate.keep(self, from, own_luck)
			rng = all_luck


func _shot_lands(s: Dictionary, from: CombatUnit, t: CombatUnit) -> void:
	if Twists.carries_off(self, s, from, t):
		return
	if s["kind"] == "bolt" and from.team == 0:
		var r: float = float(hand_row(from).get("burst", 1.3)) + from.hero.effect("burst_radius")
		events.append({"t": "burst", "at": t.pos, "radius": r, "look": "frost" if hand_kind(from) == "wand" else ""})
		from.hero.add_feat("casts")
		for m: CombatUnit in in_it(1):
			if m.pos.distance_to(t.pos) <= r + m.radius:
				_strike(from, m, (1.0 if m == t else 0.6) * float(s.get("factor", 1.0)))
		return
	if from.team == 0 and (s["start"] as Vector2).distance_to(t.pos) > 5.0:
		from.hero.add_feat("long_shots")
	_strike(from, t, float(s.get("factor", 1.0)) * Onward.cover(self, from, t))
	if s["kind"] == "thrown":
		Grab.landed(self, s, t)
	if from.team == 1 and MonsterFactory.row(from.kind).has("fear") and t.active():
		t.hero.add_stress(float(MonsterFactory.row(from.kind)["fear"]))
	if from.team == 1 and t.active() and MonsterFactory.row(from.kind).has("pins"):
		t.special_cd["pinned"] = float(MonsterFactory.row(from.kind)["pins"])
		t.tag = STUCK
		t.tag_left = t.special_cd["pinned"]
	if int(s["pierce"]) > 0:
		for m: CombatUnit in in_it(1):
			if m != t and m.pos.distance_to(t.pos) < 3.0:
				var n: Dictionary = s.duplicate()
				n["to"] = m.uid
				n["pierce"] = 0
				shots.append(n)
				break


## u hits t. Works both ways round.
func _strike(u: CombatUnit, t: CombatUnit, factor: float) -> void:
	if t.dead or t.team == 1 and t.hidden:
		return                           # there is nothing there but snow
	if t.team == 1 and ToldBoss.misses(self, u, t):
		return
	if u.team == 0:
		t = Theirs.before(self, u, t)
		if Styles.steps_back(self, u, t):
			return
		Styles.feints(self, u, t)
		_refresh(u)
	var dmg: float = u.power * factor * rng.range_f(0.85, 1.15) * (1.0 + Heights.edge(self, u.pos, t.pos)) * Twists.blow(self, u, t) * BossWays.blow(self, u, t)
	if u.team == 1:
		var row: Dictionary = MonsterFactory.row(u.kind)
		dmg *= (1.0 + rallied(u)) * Marks.power(self, u) * Echo.presses(self, u) * Theirs.power(self, u)
		var before: float = t.hp
		if row.has("backstab") and t.facing.dot((u.pos - t.pos).normalized()) < 0.0:
			dmg *= float(row["backstab"])
		_hurt(t, dmg, u, u.boss)
		Marks.hit(self, u, t, before)
		Winter.touch(self, u, t)
		if u.elite != "" and t.active():
			t.hero.add_stress(float(MonsterFactory.elites()[u.elite].get("stress", 0.0)))
		return
	var h: HeroData = u.hero
	dmg *= LeftBehind.hand(u, t)
	if u.ratio() < 0.5:
		dmg *= 1.0 + h.effect("low_hp_power")
	dmg *= (1.0 + _knack(u, t)) * Mercy.blow(self, u) * Styles.worth(self, u, t)
	var led: CombatUnit = _best_company(u, "lead")
	if led != null:
		led.helped += dmg * _worth_beside(led, "lead")
		dmg *= 1.0 + _worth_beside(led, "lead")
	var fresh: bool = t.hp >= t.max_hp
	if fresh:
		h.add_feat("first_blows")
	var combo: Dictionary = CombatRules.close(self, u, t, _doing)
	CombatRules.open(u, t, _doing)
	var crit: bool = rng.chance(u.crit) or bool(combo.get("crit", false))
	if crit:
		_hitstop("crit")
		dmg *= 1.7
		h.add_feat("crits")
	if u.ambush > 0.0:
		dmg *= AMBUSH_POWER
	if _sly(u) and t.target >= 0 and t.target != u.uid:
		dmg *= BACKSTAB + h.effect("backstab")
		h.add_feat("backstabs")
	if rush > 0.0:
		dmg *= _shape("rush")
	if t.flare > 0.0:
		dmg *= 0.7
	if t.boss and u.style != "melee":
		dmg *= part_factor("shot_damage")
	var front: bool = t.facing.dot((u.pos - t.pos).normalized()) > 0.25
	if not front and u.style == "melee" and not _narrow(t.pos):
		dmg *= FLANK + h.effect("flank")
		h.add_feat("flanks")
	if bool(combo.get("break_guard", false)):
		t.shield_down = true
		if t.guard > 0.0:
			t.guard = 0.01               # this blow is the one that breaks it
	var stuck: bool = CombatRules.stops_arrows(u, t, front)
	if stuck:
		dmg *= float(CombatRules.rules("arrow_shield")["share"])
		events.append({"t": "guard", "uid": t.uid})
	dmg *= CombatRules.open_to(t, u.style) * SalinFight.opening(t)
	if hand_kind(u) == "staff":
		Winter.burns(self, t)
	if t.guard > 0.0 and (front or bool(combo.get("break_guard", false))) and u.style != "magic":
		t.guard -= dmg * 0.8 * (1.0 + h.effect("guard_power")) * Styles.against_guard(u)
		for p: Dictionary in boss_parts:
			if t.boss and p["hit"] == "guard":
				p["hp"] = maxf(0.0, t.guard)
		if not stuck:
			dmg *= 0.25
		events.append({"t": "guard", "uid": t.uid})
		if t.guard > 0.0 and u.style == "melee":
			Mishaps.sticks(self, u, t)
		if t.guard <= 0.0:
			t.guard = 0.0
			t.armor = 0.0
			t.shield_down = true
			t.stagger = 2.6
			t.windup = -1.0
			events.append({"t": "guard_break", "uid": t.uid})
			if t.boss:
				timeline.append({"at": time, "kind": "guard", "hero": h.hero_id, "name": u.label})
			for p: Dictionary in boss_parts:
				if t.boss and p["hit"] == "guard":
					_break_part(t, p, u)
	elif t.boss and finds_weak_point(hand_kind(u), Echo.gap(self)):
		dmg *= 1.35
	if t.boss:
		dmg *= Echo.knows(self, u)
	dmg = maxf(1.0, dmg - t.armor * (1.0 - maxf(h.effect("armor_pierce"), float(combo.get("ignore_armor", 0.0)))))
	t.hp -= dmg
	if t.boss:
		BossWays.bears(self, t)
	u.damage_dealt += dmg
	Marks.struck(self, t, u, dmg)
	if t.boss:
		Echo.note(self, u, dmg)
	Lived.struck(u, t, dmg, not front, _doing != "", not combo.is_empty())
	t.scars[h.hero_id] = float(t.scars.get(h.hero_id, 0.0)) + dmg
	if t.boss:
		h.add_feat("boss_hits")
	if t.hp > 0.0:
		if t.boss:
			_hit_part(t, u, dmg)
		_leave_a_mark(u, t, dmg)
		CombatRules.shake(self, t, CombatRules.blow(u, factor))
		if u.style == "melee":
			Winter.slips(self, t, u, CombatRules.blow(u, factor))
	if combo.has("splash"):
		for m: CombatUnit in in_it(1):
			if m != t and not m.dead and m.pos.distance_to(t.pos) <= float(combo["splash_radius"]) + m.radius:
				m.hp -= dmg * float(combo["splash"])
				u.damage_dealt += dmg * float(combo["splash"])
				events.append({"t": "hit", "uid": m.uid, "by": u.uid, "amount": roundi(dmg * float(combo["splash"])), "crit": false, "part": "body", "from": Anatomy.way_from(t, m)})
				Anatomy.take(m, "body", dmg * float(combo["splash"]))
				if m.hp <= 0.0:
					_kill_monster(m, u)
	var part: String = Anatomy.struck(self, u, t)
	Anatomy.take(t, part, dmg)
	events.append({"t": "hit", "uid": t.uid, "by": u.uid, "amount": roundi(dmg), "crit": crit, "part": part, "from": Anatomy.way_from(u, t)})
	if not t.boss and t.windup < 0.0:
		t.set_state("hit", true)
	var own: bool = not h.weapon_broken() and u.scavenged == ""
	_practise(u, h.main_skill() if own else "combat_instinct", 4 if own else 2)
	if t.hp <= 0.0:
		_kill_monster(t, u)
	else:
		Twists.struck(self, t)
		Anatomy.gives(self, t, part, u)
		LeftBehind.yields(self, t, u)
		if t.active():
			Forms.struck(self, u, t, front, crit, fresh)
			if _doing == "":
				Styles.landed(self, u, t)


## How much harder this blow is because of who is where. See _effects_note in skills.json.
func _knack(u: CombatUnit, t: CombatUnit) -> float:
	var h: HeroData = u.hero
	var more: float = 0.0
	var duel: float = h.effect("duel")
	var crowd: float = h.effect("crowd")
	if duel > 0.0 or crowd > 0.0:
		var close: int = _close_to(u.pos)
		more += duel if close <= 1 else crowd * mini(close - 1, 3)
	if t.hp >= t.max_hp:
		more += h.effect("first_blow")
	if t.ratio() < FAILING:
		more += h.effect("finish")
	if t.boss:
		more += h.effect("boss_power")
	if u.style != "melee":
		var far: float = u.pos.distance_to(t.pos)
		if far > 5.0:
			more += h.effect("far_power")
		elif far - t.radius < 3.5:
			more += h.effect("near_power")
			h.add_feat("near_shots")
	return more


func _close_to(at: Vector2) -> int:
	return in_it(1).filter(func(m: CombatUnit) -> bool: return m.pos.distance_to(at) - m.radius < NEAR).size()


## The most any one friend close by gives them. Two lanterns are not twice the light.
func _from_company(u: CombatUnit, key: String) -> float:
	var a: CombatUnit = _best_company(u, key)
	return _worth_beside(a, key) if a != null else 0.0


func _best_company(u: CombatUnit, key: String) -> CombatUnit:
	var best: CombatUnit = null
	for a: CombatUnit in in_it(0):
		if a != u and a.panic <= 0.0 and _worth_beside(a, key) > (_worth_beside(best, key) if best != null else 0.0) \
				and a.pos.distance_to(u.pos) < COMPANY + a.hero.effect("carry") and not _estranged(u, a):
			best = a
	return best


## What standing beside somebody is worth right now: what they always give, and what they have just called out.
static func _worth_beside(a: CombatUnit, key: String) -> float:
	var called: float = SHELTER if key == "cover" and float(a.special_cd.get("shelter", 0.0)) > 0.0 else RALLY if key == "lead" and float(a.special_cd.get("rally", 0.0)) > 0.0 else 0.0
	return a.hero.effect(key) + called


## What a blow leaves on somebody who is still standing. Bosses bleed; nobody pushes them about.
func _leave_a_mark(u: CombatUnit, t: CombatUnit, dmg: float) -> void:
	var h: HeroData = u.hero
	var bleed: float = h.effect("bleed")
	if bleed > 0.0:
		t.bleed += dmg * bleed
		t.bleed_by = u.uid
		h.add_feat("bleeds")
	if t.boss:
		return
	var stun: float = h.effect("stun")
	if stun > 0.0 and rng.chance(stun):
		t.stagger = maxf(t.stagger, 0.8)
		t.windup = -1.0
		h.add_feat("stuns")
	var chill: float = h.effect("chill")
	if chill > 0.0 and rng.chance(chill):
		t.special_cd["chilled"] = CHILL_TIME
		h.add_feat("chills")
	var knock: float = h.effect("knock")
	if knock > 0.0 and rng.chance(knock):
		var before: Vector2 = t.pos
		t.pos += (t.pos - u.pos).normalized() * 1.1
		_keep_inside(t, before)
		t.windup = -1.0
		h.add_feat("knocks")


func _kill_monster(t: CombatUnit, by: CombatUnit) -> void:
	if t.dead:                           # an answer of somebody was quicker, see Forms
		return
	if LeftBehind.yields(self, t, by) or Mercy.spares(self, t, by) or Marks.rises(self, t):
		return
	LeftBehind.fell(self, t, by)
	Vows.slain(self, t)
	Grudge.fell(self, t, by)
	Keepers.fell(self, t, by)
	if _close_to(by.pos) >= 3:
		by.hero.add_feat("crowd_kills")
	Lived.killed(self, t, by)
	(record.get_or_add("slew", {}) as Dictionary)[str(t.uid)] = by.hero.hero_id      # read only once the fight is over, see Marking
	t.dead = true
	t.set_state("death", true)
	Mishaps.bloodies(self, by)
	by.hero.kills += 1
	by.hero.add_feat("kills")
	var toll: float = Traits.sum(by.hero, "kill_stress")
	by.hero.add_stress(toll if toll != 0.0 else -1.5)
	events.append({"t": "die", "uid": t.uid, "by": by.uid})
	Winter.fell(self, t)
	Marks.fell(self, t)
	_lose_heart(t)
	WarBand.thinned(self, t)
	Theirs.fell(self, t)
	if MonsterFactory.row(t.kind).has("rally"):      # the rag goes down, and for a moment nobody knows what they were doing
		for m: CombatUnit in in_it(1):
			if not m.boss and m.pos.distance_to(t.pos) < RALLY_REACH:
				m.stagger = maxf(m.stagger, 1.2)
				m.windup = -1.0
	var prey: CombatUnit = unit(t.target)
	if prey != null and prey.team == 0 and prey != by and prey.active() and prey.saved_by == "" and prey.ratio() < PERIL \
			and t.pos.distance_to(prey.pos) - prey.radius <= t.reach + 0.7:
		prey.saved_by = by.hero.hero_id
	for layer: String in MonsterFactory.row(t.kind).get("layers", ["main_cleaver"]):
		var l: String = layer.trim_suffix("_hob")
		if l.begins_with("main_") and (Tables.table("floors_1_20")["scavenged"] as Dictionary).has(l):
			Grab.drop(self, {"kind": Tables.table("floors_1_20")["scavenged"][l]["kind"], "look": l, "pos": t.pos})
			Mishaps.catches(self, t)
	if t.elite != "":                    # those who lead the others carry something for themselves
		Grab.drop(self, {"kind": Grab.FLASK, "look": Grab.FLASK, "pos": t.pos + Vector2(0.4, 0.2)})
	var bare: bool = by.hero.weapon_broken() and by.scavenged == ""
	if bare:
		_deed(by, "bare_kills")
	if by.ratio() < 0.35:
		_deed(by, "edge_kills")
	if t.lurker and not in_it(1).any(func(m: CombatUnit) -> bool: return m.lurker):
		for a: CombatUnit in in_it(0):
			if a.cornered:
				a.cornered = false
				_deed(a, "ambush_survived")
	if by.hero.effect("kill_heal") > 0.0:
		by.hp = minf(by.max_hp, by.hp + by.max_hp * by.hero.effect("kill_heal"))
	if t.boss:
		if bare:
			by.hero.add_feat("bare_boss_kills")
		by.hero.weapon["bosses"] = int(by.hero.weapon.get("bosses", 0)) + 1
		by.hero.weapon["history"] = "Killed %s" % t.label
		if not mock:
			var bond: String = HighStars.killed_with(by.hero)
			if bond != "":
				timeline.append({"at": time, "kind": "weapon_" + bond, "hero": by.hero.hero_id, "name": by.label})
		if int(by.hero.weapon["bosses"]) <= ForgeEngine.RESONANCE:
			by.hero.weapon["quality"] = float(by.hero.weapon["quality"]) + 0.05
		timeline.append({"at": time, "kind": "boss_kill", "hero": by.hero.hero_id, "name": by.label, "target": t.label})
		if not BossWays.fell(self, t):
			WarBand.leaderless(self)         # the rest have seen enough
	elif in_it(1).is_empty() and next_wave >= bp.enemy_squad_definitions.size():
		timeline.append({"at": time, "kind": "last_kill", "hero": by.hero.hero_id, "name": by.label, "target": t.label})
	Forms.on(self, by, "kill", t)


func _hurt(t: CombatUnit, raw: float, by: CombatUnit, heavy: bool) -> void:
	var h: HeroData = t.hero
	if not heavy and _shielded(t, raw, by):
		return
	if Styles.catches(self, t, by, heavy) or Styles.sees_third(self, t, by, heavy):
		return
	if not heavy and t.panic <= 0.0 and rng.chance(t.dodge * (0.5 if _in_mud(t.pos) else 1.0)):
		events.append({"t": "dodge", "uid": t.uid, "by": by.uid})
		Mishaps.overreaches(self, by)
		_practise(t, "combat_instinct", 5)
		h.add_feat("dodges")
		Forms.on(self, t, "dodge", by)
		if by.style == "melee" and h.effect("riposte") > 0.0 and rng.chance(h.effect("riposte")):
			_strike(t, by, 0.7)
		return
	var part: String = Anatomy.struck(self, by, t)
	var dmg: float = maxf(1.0, raw - t.armor - Anatomy.covered(t, part)) * CombatRules.open_to(t, by.style)
	var solid: float = 1.0
	var front: bool = t.facing.dot((by.pos - t.pos).normalized()) > 0.0
	if not front and by.style == "melee" and not by.boss and not _narrow(t.pos):
		dmg *= FLANK
	dmg *= Styles.covered(self, t, by)
	if t.block > 0.0 and front and not t.winded and t.panic <= 0.0 and t.stagger <= 0.0 and rng.chance(t.block * (0.7 if heavy else 1.0)):
		dmg *= 0.3
		solid = float(CombatRules.rules("footing")["blocked"])
		_strain(t, BLOCK_WIND)
		h.add_feat("blocks")
		_practise(t, "basic_shield", 7)
		_wear(t, 9.0 if by.boss else 0.8)
		if t.windup < 0.0:
			t.set_state("block", true)
		part = Anatomy.stopped_by(t)
		events.append({"t": "block", "uid": t.uid, "by": by.uid, "part": part, "from": Anatomy.way_from(by, t)})
		if part == "arm_l":
			Mishaps.sticks(self, by, t)
		if h.effect("block_stun") > 0.0 and by.style == "melee" and not by.boss and rng.chance(h.effect("block_stun")):
			by.stagger = maxf(by.stagger, 0.9)
			by.windup = -1.0
		if h.effect("counter_chance") > 0.0 and by.style == "melee" and rng.chance(h.effect("counter_chance")):
			_strike(t, by, 0.8)
		Forms.on(self, t, "block", by)
	elif t.windup < 0.0:
		t.set_state("hit", true)
	if float(t.special_cd.get("walled", 0.0)) > 0.0:
		dmg *= 1.0 - WALLED
	if float(t.special_cd.get("bared", 0.0)) > 0.0:
		dmg *= 1.0 + Forms.BARED
	dmg *= 1.0 + h.effect("damage_taken") - h.skill_level("pain_tolerance") * 0.015 + (0.12 if h.has_trait("Reckless") else 0.0)
	var roof: CombatUnit = _best_company(t, "cover")
	if roof != null:
		roof.helped += dmg * _worth_beside(roof, "cover")
		dmg *= 1.0 - _worth_beside(roof, "cover")
	if float(t.special_cd.get("bound_up", 0.0)) > 0.0:
		dmg *= 1.0 - float(t.sway.get("bound", 0.0))
	if _knightly(t):
		dmg *= KNIGHT_TAKEN
	if t.flare > 0.0:
		dmg *= 0.7
	if by.style != "melee":
		dmg *= _shape("shots")
	if _shape("taken") < 1.0 and in_it(0).any(func(a: CombatUnit) -> bool: return a != t and a.pos.distance_to(t.pos) < SHOULDER):
		dmg *= _shape("taken")
	var was: float = t.ratio()
	t.hp -= dmg
	var harm: Dictionary = record.get_or_add("harm", {})
	harm[by.label] = float(harm.get(by.label, 0.0)) + dmg
	Lived.hurt(self, t, by, heavy, was, dmg)
	t.last_part = part
	t.last_with = hand_kind(by) if by.hero != null else Wounds.harm_of(by.kind)
	t.last_was = was
	if solid == 1.0:                     # what was blocked wears them down, but it has broken nothing: that is what the shield is for
		Anatomy.take(t, part, dmg)
	events.append({"t": "hurt", "uid": t.uid, "by": by.uid, "amount": roundi(dmg), "part": part, "from": Anatomy.way_from(by, t), "heavy": heavy})
	h.add_stress(dmg / t.max_hp * 15.0)
	_practise(t, "pain_tolerance", 2)
	if t.ratio() < t.lowest:
		t.worst_by = by.kind
		t.worst_name = by.label
	t.lowest = minf(t.lowest, maxf(t.ratio(), 0.0))
	if t.ratio() < 0.2 and not t.cornered:
		t.cornered = in_it(1).any(func(m: CombatUnit) -> bool: return m.lurker)
	_maybe_awaken(t)
	if t.hp <= 0.0:
		_kill_hero(t, by.label, by.uid)
	else:
		Anatomy.gives(self, t, part, by)
		CombatRules.shake(self, t, float(CombatRules.rules("footing")["taken"]) * solid)
		Mishaps.knee(self, t)
		Forms.friend_hit(self, t, by)
		Stolen.struck(self, by, t)
		if by.style == "melee":
			Winter.slips(self, t, by, float(CombatRules.rules("footing")["taken"]) * solid)


## Engravings answer once an expedition, at the edge.
func _maybe_awaken(t: CombatUnit) -> void:
	var h: HeroData = t.hero
	var rule: Dictionary = Tables.table("engravings")["awaken"]
	if mock or t.awaken_rolled or h.engraving_awake or h.dormant_engraving == "" or t.ratio() > float(rule["hp_below"]) or h.stress < float(rule["stress_above"]):
		return
	t.awaken_rolled = true
	if not rng.chance(float(rule["chance"])):
		return
	h.engraving_awake = true
	_refresh(t)
	t.hp = maxf(t.hp, 0.0) + t.max_hp * float(rule["heal"])
	t.panic = 0.0
	var e: EngravingData = EngravingData.find(h.dormant_engraving)
	events.append({"t": "awaken", "uid": t.uid, "name": e.display_name})
	timeline.append({"at": time, "kind": "awaken", "hero": h.hero_id, "name": t.label, "what": e.display_name})
	EventBus.engraving_awakened.emit(h, e.display_name)


func _kill_hero(t: CombatUnit, killer: String, by: int = -1) -> void:
	if Taken.takes(self, t, killer):
		return
	t.dead = true
	t.hp = 0.0
	t.set_state("death", true)
	var struck: CombatUnit = unit(by)
	timeline.append({"at": time, "kind": "death", "hero": t.hero.hero_id, "name": t.label, "killer": killer, "by": by,
		"near": in_it(0).filter(func(a: CombatUnit) -> bool: return a != t and a.pos.distance_to(t.pos) <= SEES).map(func(a: CombatUnit) -> String: return a.hero.hero_id),
		"idle": in_it(0).filter(func(a: CombatUnit) -> bool: return a != t and a.pos.distance_to(t.pos) <= SEES / 2.0 and a.ratio() >= 0.75).map(func(a: CombatUnit) -> String: return a.hero.hero_id), "fear": t.fear,
		"part": t.last_part if struck != null else "", "with": t.last_with if struck != null else "", "was": t.last_was if struck != null else t.lowest,
		"winded": t.winded, "alone": t.alone, "ordered": t.order_left > 0.0,
		"doing": in_it(0).filter(func(a: CombatUnit) -> bool: return a != t and a.pos.distance_to(t.pos) <= SEES).map(func(a: CombatUnit) -> Dictionary:
			return {"id": a.hero.hero_id, "name": a.label, "state": a.state})})
	var death: Dictionary = timeline.back()
	death["marked"] = _marked
	Aftermath.fell(self, t, death)
	Plea.fell(self)
	events.append({"t": "hero_die", "uid": t.uid, "by": by, "why": "%s %s" % [death["hit"], death["save"]]})
	t.hidden = false
	drops.append({"hero": t.hero.hero_id, "at": t.pos, "taken": false})
	Lived.fell(self, t, by)
	EmptyPlace.fell(self, t)
	var partners: Array[String] = bonds.bonded_partners(t.hero.hero_id)
	var boss: CombatUnit = the_boss()
	for a: CombatUnit in in_it(0):
		a.deaths_seen += 1
		a.saw[t.hero.hero_id] = t.label
		if partners.has(a.hero.hero_id) and boss != null and boss.active():
			_deed(a, "bond_fell")
		var close: bool = partners.has(a.hero.hero_id)
		a.hero.add_stress((26.0 if close else 9.0) * grief)
		a.hero.add_sanity((-8.0 if close else -3.0) * grief * maxf(0.0, 1.0 - a.hero.effect("sanity_ward")))


func _wear(u: CombatUnit, amount: float) -> void:
	var h: HeroData = u.hero
	if h.weapon_broken() or bool(h.weapon_row().get("lasts", false)):
		return
	h.equipped_weapon_durability = maxf(0.0, h.equipped_weapon_durability - amount)
	if h.weapon_broken():
		h.forget_sums()
		h.add_stress(12.0 if h.effect("bare_power") <= 0.0 else 0.0)
		_refresh(u)
		events.append({"t": "shatter", "uid": u.uid})
		timeline.append({"at": time, "kind": "shatter", "hero": h.hero_id, "name": u.label, "what": h.weapon["name"]})


func _practise(u: CombatUnit, skill: String, points: int) -> void:
	if mock:
		return                           # a wargame teaches the leader, not the sword arm
	var r: Dictionary = SkillFusionGraph.practise(u.hero, skill, points)
	if r["leveled"] != "":
		timeline.append({"at": time, "kind": "skill", "hero": u.hero.hero_id, "name": u.label,
			"what": SkillFusionGraph.skill_name(skill), "level": u.hero.skill_level(skill)})
	_say_fused(u, r["fused"])


## Counts something remarkable, and sees whether it was the last thing a skill was waiting for.
func _deed(u: CombatUnit, feat: String) -> void:
	u.hero.add_feat(feat)
	if not mock:
		_say_fused(u, SkillFusionGraph.try_fuse(u.hero))


func _say_fused(u: CombatUnit, id: String) -> void:
	if id != "":
		var n: String = SkillFusionGraph.skill_name(id)
		_refresh(u)
		events.append({"t": "fusion", "uid": u.uid, "name": n})
		timeline.append({"at": time, "kind": "fusion", "hero": u.hero.hero_id, "name": u.label, "what": n})


# ------------------------------------------------------------------ moving

func _face(u: CombatUnit, p: Vector2) -> void:
	if p.distance_squared_to(u.pos) > 0.0001:
		u.facing = (p - u.pos).normalized()


func _walk(u: CombatUnit, goal: Vector2, dt: float, pace: float) -> void:
	if float(u.special_cd.get("pinned", 0.0)) > 0.0:
		u.set_state("idle")
		return
	u.ran = dt + (u.ran if time - u.ran_at < 0.3 else 0.0)
	u.ran_at = time
	var path: Array[Vector2] = []
	if bp.rooms.is_empty():
		path = bp.route(u.pos, goal)
	var next: Vector2 = path[0] if not path.is_empty() else goal if bp.rooms.is_empty() else bp.land.next(u.pos, goal)
	if not bp.rooms.is_empty() and next != goal:
		if u.way_left > 0.0 and u.way_on.distance_to(u.pos) > 0.35 and bp.land.passes(u.pos, u.way_on):
			next = u.way_on              # two corners as good as each other, and nobody gets anywhere who asks anew at every step
		else:
			u.way_on = next
			u.way_left = WAY_KEPT
	if path.size() > 1:
		# Through the opening wherever they happen to be, not all through the middle of it
		for w: Dictionary in bp.walls:
			if is_equal_approx(float(w["x"]), next.x):
				next.y = clampf(lerpf(u.pos.y, goal.y, 0.3), float(w["gap_from"]) + 0.7, float(w["gap_to"]) - 0.7)
		next.x += 0.8 * signf(next.x - u.pos.x if absf(next.x - u.pos.x) > 0.01 else goal.x - u.pos.x)
		if absf(u.pos.x - path[0].x) > 1.6:
			next.x = path[0].x
	if not twist.is_empty():
		next = Twists.round_it(self, u, next)
	var step: float = u.speed * pace * dt * float(bp.air.get("pace", 1.0)) * (CHILLED if float(u.special_cd.get("chilled", 0.0)) > 0.0 else 1.0) * Lands.wading(self, u)
	for m: Vector3 in bp.mud:
		if u.pos.distance_to(Vector2(m.x, m.y)) < m.z and not u.boss and not (u.team == 0 and bought.has("basic_riding")):
			step *= 0.62
			break
	var v: Vector2 = next - u.pos
	if v.length() < 0.02:
		return
	step *= Heights.pace(self, u.pos, v)
	_face(u, next)
	var before: Vector2 = u.pos
	u.pos += v.limit_length(step)
	if Twists.shut(self, before, u.pos):
		u.pos = before
		u.set_state("idle")
		return
	var round: bool = u.team == 0 and u.panic <= 0.0 and not bp.hazards.is_empty() and float(u.special_cd.get("through", 0.0)) <= 0.0 and _round_the_fire(u, before, goal, next)
	_keep_inside(u, before)
	if round and u.pos.distance_to(before) < step * 0.25:
		u.special_cd["through"] = THROUGH      # no way round: then once, and quickly, and not a step in and a step out
	u.set_state("walk")
	Mishaps.underfoot(self, u)
	Mishaps.soils(self, u)


func _keep_inside(u: CombatUnit, before: Vector2) -> void:
	u.pos = u.pos.clamp(Vector2(u.radius, u.radius), bp.size - Vector2(u.radius, u.radius))
	if not bp.rooms.is_empty():
		u.pos = bp.land.keep_out(u.pos, before)
	for w: Dictionary in bp.walls:
		var x: float = w["x"]
		var open: bool = u.pos.y > float(w["gap_from"]) + 0.2 and u.pos.y < float(w["gap_to"]) - 0.2
		if not open and absf(u.pos.x - x) < 0.35 + u.radius * 0.5:
			u.pos.x = x + (0.36 + u.radius * 0.5) * (1.0 if before.x > x else -1.0)


## How far somebody lets themselves be pushed. A boss hardly at all, and neither does somebody who has stopped where a friend died.
static func _give_way(u: CombatUnit) -> float:
	return 0.15 if u.boss or float(u.special_cd.get("frozen", 0.0)) > 0.0 else 1.0


func _push_apart() -> void:
	for i: int in units.size():
		var a: CombatUnit = units[i]
		if not a.active() or a.team == 1 and a.hidden:
			continue
		for j: int in range(i + 1, units.size()):
			var b: CombatUnit = units[j]
			if not b.active() or b.team == 1 and b.hidden:
				continue
			var v: Vector2 = b.pos - a.pos
			if absf(v.x) >= a.radius + b.radius:
				continue
			var need: float = (a.radius + b.radius) * (0.85 if a.team == b.team else 1.0)
			if a.team == b.team:
				v.y *= 0.62              # friends keep more room in depth, where sprites cover each other
			var d: float = v.length()
			if d >= need:
				continue
			var push: Vector2 = (v / d if d > 0.001 else Vector2(0, 1)) * (need - d) * 0.35
			var pa: Vector2 = a.pos
			var pb: Vector2 = b.pos
			a.pos -= push * _give_way(a)
			b.pos += push * _give_way(b)
			_keep_inside(a, pa)
			_keep_inside(b, pb)
	_give_room()


## A slower, softer push: people edge apart until each can be seen. Whoever is swinging or staggered stays put.
func _give_room() -> void:
	for i: int in units.size():
		var a: CombatUnit = units[i]
		if not a.active():
			continue
		for j: int in range(i + 1, units.size()):
			var b: CombatUnit = units[j]
			if absf(a.pos.x - b.pos.x) >= ROOM_X or not b.active() or a.boss or b.boss:
				continue
			var c: float = _crowding(a.pos, b.pos)
			if c <= 0.0:
				continue
			var v: Vector2 = b.pos - a.pos
			var push: Vector2 = Vector2(v.x / ROOM_X, v.y / ROOM_Z).normalized() if v.length() > 0.01 else Vector2(0, 1)
			push *= minf(c * 2.0, 1.0) * DT * (InterferenceController.SLOWMO_SCALE if ctl.slowmo else 1.0)
			var pa: Vector2 = a.pos
			var pb: Vector2 = b.pos
			if a.windup < 0.0 and a.stagger <= 0.0:
				a.pos -= push * (EDGE_WALKING if a.state == "walk" else EDGE_SPEED) * _give_way(a)
				_keep_inside(a, pa)
			if b.windup < 0.0 and b.stagger <= 0.0:
				b.pos += push * (EDGE_WALKING if b.state == "walk" else EDGE_SPEED) * _give_way(b)
				_keep_inside(b, pb)


# ------------------------------------------------------------------ endings

func _tick_portal(dt: float) -> void:
	if ctl.portal_left <= 0.0:
		return
	for u: CombatUnit in in_it(0):
		for d: Dictionary in drops:
			if not d["taken"] and u.pos.distance_to(d["at"]) < 2.2:
				_take(u, d)
		if u.pos.distance_to(ctl.portal) < 0.8 and not Vows.lingers(self, u):
			u.gone = true
			Carry.out(self, u)
			events.append({"t": "escape", "uid": u.uid})
	ctl.portal_left -= dt
	if ctl.portal_left <= 0.0 or in_it(0).is_empty():
		ctl.portal_left = 0.0
		_reach_out()
		for u: CombatUnit in in_it(0):
			_kill_hero(u, "the closing portal")
		outcome = "wipe"
		for u: CombatUnit in units:
			if u.gone and not Taken.is_him(self, u):
				outcome = "evacuated"
		if outcome == "evacuated" and WayBack.called_back(self):
			outcome = "clear"
		if not night.is_empty():
			outcome = NightWatch.ending(self)


## The people at the portal lean out for whoever is close enough, the nearest first.
func _reach_out() -> void:
	var near: Array[CombatUnit] = in_it(0).filter(func(u: CombatUnit) -> bool: return _portal_metres(u) <= KEEPER_REACH)
	near.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return _portal_metres(a) < _portal_metres(b))
	for i: int in mini(near.size(), keepers.size()):
		near[i].gone = true
		near[i].saved_by = keepers[i]
		Carry.out(self, near[i])
		events.append({"t": "escape", "uid": near[i].uid})
		timeline.append({"at": time, "kind": "pulled", "hero": near[i].hero.hero_id, "by": keepers[i]})


func _portal_metres(u: CombatUnit) -> float:
	var metres: float = 0.0
	var from: Vector2 = u.pos
	for p: Vector2 in bp.route(u.pos, ctl.portal):
		metres += from.distance_to(p)
		from = p
	return metres if metres > 0.0 else u.pos.distance_to(ctl.portal)


func _check_end(dt: float) -> void:
	if outcome != "":
		return
	if in_it(0).is_empty():
		outcome = "wipe" if night.is_empty() else NightWatch.ending(self)
		return
	if Turn.ends(self):
		return
	if bp.mission_mode == "Survival":    # won by the clock, whoever is still out there
		quiet = quiet + dt if in_it(1).is_empty() else 0.0
		if time >= bp.time_limit_sec and not ctl.evac_called:
			outcome = "clear"
			for d: Dictionary in drops:
				d["taken"] = true
		return
	if not night.is_empty():
		return                           # over when nobody is left up here, however quiet it is
	if in_it(1).is_empty():
		quiet += dt
		if next_wave >= bp.enemy_squad_definitions.size() and (bp.ward.is_empty() or _ward_stands() and ward_home()) and quiet > 1.6 and (quiet > MOURN_WAIT or not _mourning()) and not Surprise.waits(self) and not Trace.waiting(self) and not Twists.holds(self) and not WayBack.holds(self) and not Carry.busy(self):
			outcome = "clear"
			for d: Dictionary in drops:
				d["taken"] = true
	else:
		quiet = 0.0


# ------------------------------------------------------------------ save

func to_dict() -> Dictionary:
	var list: Array[Dictionary] = []
	for u: CombatUnit in units:
		list.append(u.to_dict())
	return {
		"floor": bp.floor_number, "keepers": keepers.duplicate(), "rng": rng.state, "body_seed": body_seed, "gives": gives, "minds": minds.state, "ctl": ctl.to_dict(), "units": list, "shots": shots.duplicate(true),
		"telegraphs": telegraphs.duplicate(true), "drops": drops.duplicate(true), "hunter": hunter.duplicate(), "slighted": slighted.duplicate(), "pools": Lands.pools(self), "front": front.to_dict() if front != null else {}, "grudge": grudge.duplicate(), "keeper": keeper.duplicate(), "mood": mood.duplicate(), "guest": guest.duplicate(true), "time": time, "ticks": ticks, "next_uid": next_uid,
		"next_wave": next_wave, "quiet": quiet, "reinforce_in": reinforce_in, "rush": rush, "shift_rest": shift_rest, "chained": chained.duplicate(), "outcome": outcome, "timeline": timeline.duplicate(true),
		"record": record.duplicate(true), "grief": grief, "patrol": bp.patrol, "mission": bp.mission, "plan": plan.duplicate(true), "mock": mock, "mock_side": mock_side,
		"structures": structures.duplicate(true), "ground_weapons": ground_weapons.duplicate(true), "boss_parts": boss_parts.duplicate(true),
		"turn": turn.duplicate(), "twist": twist.duplicate(true), "boss_way": boss_way.duplicate(true), "mercy": mercy.duplicate(),
		"winter": winter.duplicate(true), "trace": trace.duplicate(true), "tour": tour.duplicate(true), "taken": taken.duplicate(), "bought": bought.duplicate(), "mind": mind.duplicate(true), "night": night.duplicate(true),
		"mock_heroes": units.filter(func(u: CombatUnit) -> bool: return mock and u.hero != null).map(func(u: CombatUnit) -> Dictionary: return u.hero.to_dict()),
	}


static func from_dict(d: Dictionary, blueprint: FloorBlueprint, heroes: Dictionary, bond_manager: SocialBondManager, diff: String) -> CombatSimulator:
	var s: CombatSimulator = CombatSimulator.new()
	s.bp = blueprint
	s.difficulty = diff
	s.bonds = bond_manager
	s.rng = DeterministicStream.new(d["rng"])
	s.minds = DeterministicStream.new(d.get("minds", 0))
	s.body_seed = d.get("body_seed", d["rng"])
	s.gives = d.get("gives", false)
	s.ctl.from_dict(d["ctl"])
	s.keepers.assign(d.get("keepers", []))
	var cast: Dictionary = heroes
	if d.get("mock", false):
		cast = {}                        # copies, or the wargame would wound the real people
		for row: Dictionary in d["mock_heroes"]:
			cast[row["hero_id"]] = HeroData.from_dict(row)
	for row: Dictionary in d["units"]:
		s.units.append(CombatUnit.from_dict(row, cast))
	s.shots.assign((d["shots"] as Array).duplicate(true))
	s.telegraphs.assign((d["telegraphs"] as Array).duplicate(true))
	s.drops.assign((d["drops"] as Array).duplicate(true))
	s.hunter = (d.get("hunter", {}) as Dictionary).duplicate()
	s.bp.hazards.append_array((d.get("pools", []) as Array).duplicate(true))
	s.timeline.assign((d["timeline"] as Array).duplicate(true))
	for k: String in ["time", "ticks", "next_uid", "next_wave", "quiet", "reinforce_in", "outcome", "grief"]:
		s.set(k, d[k])
	# Added after 0.1. An older save simply has none of them.
	for k: String in ["plan", "mock", "mock_side", "rush", "mind", "trace", "tour", "taken", "night", "shift_rest", "chained", "grudge", "keeper", "mood", "guest", "winter"]:
		s.set(k, d.get(k, s.get(k)))
	Explore.restore(s)
	s.twist = (d.get("twist", {}) as Dictionary).duplicate(true)
	s.boss_way = (d.get("boss_way", {}) as Dictionary).duplicate(true)
	Twists.restore(s)
	s.record = (d.get("record", {}) as Dictionary).duplicate(true)
	s._warned = Aftermath.last_warned(s)
	for k: String in ["turn", "mercy"]:
		s.set(k, (d.get(k, {}) as Dictionary).duplicate())
	for k: String in ["structures", "ground_weapons", "boss_parts", "bought", "slighted"]:
		(s.get(k) as Array).assign((d.get(k, []) as Array).duplicate(true))
	s.bp.hazards.append_array((d.get("spills", []) as Array).duplicate(true))
	if not d.has("boss_parts") and s.the_boss() != null and s.the_boss().active():
		s._give_parts(s.the_boss())      # his helm and arm were always there, nobody had counted them
		s.boss_parts[0]["hp"] = s.the_boss().guard
		s.boss_parts[0]["broken"] = s.the_boss().guard <= 0.0
	return s
