class_name CombatUnit extends RefCounted
## One body on the field. Heroes also point at their HeroData, so skills, stress and loyalty have one home.

var uid: int
var team: int                  # 0 heroes, 1 monsters
var hero: HeroData = null
var kind: String = ""
var label: String = ""
var boss: bool = false
var leader: bool = false

var pos: Vector2
var last_pos: Vector2          # position one tick ago, so the view can smooth between ticks
var facing: Vector2 = Vector2.RIGHT
var radius: float = 0.42

var hp: float
var max_hp: float
var power: float
var armor: float = 0.0
var interval: float = 1.5
var reach: float = 1.5
var speed: float = 2.6
var crit: float = 0.0
var dodge: float = 0.0
var block: float = 0.0
var style: String = "melee"
var swing: String = "attack"
var guard: float = 0.0         # the boss's breakable shield
var guard_max: float = 0.0

var cooldown: float = 0.0
var windup: float = -1.0       # seconds until the current swing lands, below 0 when not swinging
var target: int = -1
var blow: String = ""          # which of the blows they know this one is, see Strings
var tempo: float = 1.0         # how much of a middle blow, in time and in strength
var string: int = 0            # which string of blows they are at, and how far in it
var string_at: int = 0
var blow_at: float = -99.0     # when the last one began
var ran: float = 0.0           # seconds on their feet without a stop, before a blow
var bent: bool = false         # this blow has been turned to somebody else on the way already
var ran_at: float = -99.0      # and when they last were
var stagger: float = 0.0
var flare: float = 0.0         # seconds of Rally Flare left
var panic: float = 0.0         # seconds of panic left
var flees: bool = false
var fear: float = 0.0
var deaths_seen: int = 0
var order_pos: Vector2
var order_left: float = 0.0
var order_was_scary: bool = false
var tag: String = ""
var tag_left: float = 0.0
var state: String = "idle"
var state_time: float = 0.0
static var leavings: int = 0            # counts everybody who ever left a field, so that CombatSimulator.living() knows when to look again
var dead: bool = false:
	set(v):
		dead = v
		leavings += 1
var gone: bool = false:        # left through the portal
	set(v):
		gone = v
		leavings += 1
var lowest: float = 1.0        # lowest health ratio this expedition
var awaken_rolled: bool = false
var enraged: bool = false
var special_cd: Dictionary = {}
var dodge_plan: Vector2
var dodge_left: float = 0.0
var way_on: Vector2             # the corner they are making for on open country, kept until it is reached
var way_left: float = 0.0
var damage_dealt: float = 0.0
var helped: float = 0.0         # health given back, blows kept off others and what others hit harder for them
var slot: int = -1             # which place around its target it is making for, see CombatSimulator.RING
var slot_left: float = 0.0     # seconds until it thinks about that place again
var scavenged: String = ""     # layer name of a weapon picked up from the ground, "" when none
var borrowed: Dictionary = {}   # and what it can do, when it was a fallen friend's and not some goblin's
var scavenged_hits: int = 0     # blows left before it falls apart
var path_i: int = 0            # next point of the path drawn for it before the fight
var waited: float = 0.0        # seconds spent lying in ambush
var block_id: int = -1         # the barricade this monster is hacking at, -1 when none
var hidden: bool = false       # waiting at an ambush point, unseen until it strikes
var ambush: float = 0.0        # seconds of ambush bonus left
var lurker: bool = false       # a monster that came with an ambush
var cornered: bool = false     # fell below a fifth of their health while an ambush was on
var sway: Dictionary = {}      # what they brought in with them, see Bearing. Read, never changed
var saved_by: String = ""      # who got them out of real trouble, the first time
var saw: Dictionary = {}       # id -> given name of everyone they watched die
var worst_by: String = ""      # the kind of monster that brought them lowest
var worst_name: String = ""
var beside: Dictionary = {}    # enemy's id -> seconds fought within reach of them

var wind: float = 100.0        # breath: what every blow and every block costs, see CombatSimulator._breathe
var winded: bool = false       # out of it, until they have got some back
var cold: float = 0.0          # 0 to 100, see Winter
var elite: String = ""         # the trait of somebody the others make room for, see "elites" in the floor table
var bound: float = 0.0         # seconds spent binding their own wound, once in a fight
var bleed: float = 0.0         # health still to be lost to open cuts and burns
var bleed_by: int = -1
var band: int = -1             # the wave a monster came with, see WarBand
var scars: Dictionary = {}     # enemy only: hero id -> harm done to it, see Grudge
var watch: Dictionary = {}     # what a guard is doing and how sure he is, or how somebody creeps past him, see NightWatch

var footing: float = 100.0      # how firmly they stand, see CombatRules
var shield_down: bool = false   # a shield that arrows no longer stick in
var held_by: int = -1           # the fighter it cannot get past
var arrows: int = -1            # left in the quiver, -1 when nobody has counted yet
var aim_part: String = ""       # the part of a boss they were sent at
var chain_by: int = -1          # who left the opening somebody else can use
var parts: Dictionary = {}      # what each part of the body has taken in this fight, as a share of their health, see Anatomy
var gave: Dictionary = {}       # the parts that took too much in this fight, and by whose blow. See Anatomy.gives
var bound_up: Dictionary = {}   # and those a strip of cloth has made good again. They do not give twice
var lived: Dictionary = {}      # what this fight has been like for them so far, see Lived. Written, never read by the fight
var last_part: String = ""     # where the last blow landed, see Anatomy. Written for the page of the dead
var last_with: String = ""     # and with what: a weapon kind, or the harm a monster does
var last_was: float = 1.0      # health ratio before that blow
var alone: float = 0.0         # seconds with no friend near, see Lived.NEAR

const FIELDS: Array[String] = [
	"uid", "team", "kind", "label", "boss", "leader", "pos", "last_pos", "facing", "radius", "hp", "max_hp", "power",
	"armor", "interval", "reach", "speed", "crit", "dodge", "block", "style", "swing", "guard", "guard_max", "cooldown",
	"windup", "target", "stagger", "flare", "panic", "flees", "fear", "deaths_seen", "order_pos", "order_left",
	"order_was_scary", "tag", "tag_left", "state", "state_time", "dead", "gone", "lowest", "awaken_rolled", "enraged",
	"special_cd", "dodge_plan", "dodge_left", "damage_dealt", "helped", "slot", "slot_left", "scavenged", "hidden", "ambush",
	"scavenged_hits", "path_i", "waited", "block_id", "lurker", "cornered", "sway", "saved_by", "saw", "worst_by", "worst_name", "beside", "wind", "winded", "band", "elite", "bound", "bleed",
	"footing", "shield_down", "held_by", "arrows", "aim_part", "chain_by", "bleed_by", "watch", "scars", "cold", "lived", "borrowed", "way_on", "way_left", "parts", "gave", "bound_up",
	"last_part", "last_with", "last_was", "alone", "blow", "tempo", "string", "string_at", "blow_at", "ran", "ran_at", "bent",
]


func active() -> bool:
	return not dead and not gone


func ratio() -> float:
	return hp / max_hp


func set_state(s: String, restart: bool = false) -> void:
	if state != s or restart:
		state = s
		state_time = 0.0


func to_dict() -> Dictionary:
	var d: Dictionary = {"hero": hero.hero_id if hero != null else ""}
	for f: String in FIELDS:
		var v: Variant = get(f)
		d[f] = v.duplicate() if v is Dictionary else v
	return d


static func from_dict(d: Dictionary, heroes: Dictionary) -> CombatUnit:
	var u: CombatUnit = CombatUnit.new()
	for f: String in FIELDS:
		if not d.has(f):
			continue                     # written by an older build: the default stands
		var v: Variant = d[f]
		u.set(f, v.duplicate() if v is Dictionary else v)
	u.hero = heroes.get(d["hero"])
	return u
