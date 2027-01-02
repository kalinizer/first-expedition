class_name ArenaView extends Node3D
## Draws a CombatSimulator. It reads positions and events and never changes the fight.

const LOOKS_FOR: float = 5.0         # seconds the view stays where the player put it
const STEP: float = CombatSimulator.DT
## Heights in the world. Figures are drawn taller than they are, because the camera looks down on them (fit_to_pitch).
const HEAD_TOP: float = 3.40 * MasterCamera.SHORTER             # a hero's hair, and a goblin's cap below
const HEAD_TOP_FOE: float = 2.60 * MasterCamera.SHORTER
const ELITE: Color = Color("d9b46a")     # the line round somebody the others make room for
const CHEST: float = 2.0 * MasterCamera.SHORTER
const CHEST_FOE: float = 1.45 * MasterCamera.SHORTER
const CHEST_BOSS: float = 2.3 * MasterCamera.SHORTER
const TOP_ROOM: float = 46.0             # what the interface keeps at the top, in interface units
const TOP_ROOM_BOSS: float = 76.0        # his bar takes more
const ORDERS_WIDE: float = 215.0         # what the orders on the right take, in interface units, less the usual margin
const TALL: float = 2.65                 # how high a person reaches on screen, name included, in metres across the view
const TALL_BOSS: float = 4.7
const WIDER: float = 1.03                 # how much farther back the camera stands than the closest frame that fits
const NEAREST: float = 14.5              # people are 110 pixels tall here on a 720 line screen
const FARTHEST: float = 27.0
const UPRIGHT_FAR: float = 1.45           # held upright the field is narrow: the camera may stand so much farther back
const PINCH: Vector2 = Vector2(0.55, 1.5)
const WIDE_OWN: float = 1.15             # how far apart two of the squad are drawn, side by side, in metres
const WIDE_FOE: float = 0.95
const WIDE_MIXED: float = 1.10
const DEEP: Vector2 = Vector2(1.3, 2.3)  # one behind the other: below x full room, above y none, both faces show anyway
const STEP_MAX: float = 0.9
const BODY_WIDE: float = 0.29             # from the middle of a body to its side, with what it wears, in metres
const SHIELD_WIDE: float = 0.18          # and as much more with a shield
const APART_MAX: float = 0.55
const PLATE: Vector2 = Vector2(36, 21)   # a hero's plate, name and bar, in interface units
const PLATE_FOE: Vector2 = Vector2(24, 5)
const SWUNG: float = 8.0 / 12.0          # and where that animation ends
const LEAPS: float = 2.6                  # metres a boss gets off the ground
const LANDS: float = 4.0 / 12.0          # the frame of a swing that touches, in seconds of the drawn animation
const SLIDE: float = 0.55                 # metres a body goes on in the direction of the last blow
const KNEEL_POSE: float = 0.40
const COLD: Color = Color("7fd0f5")       # what a wand throws
const BLOWS: Dictionary = {"sword": "cut", "dagger": "stab", "spear": "stab", "axe": "chop", "bow": "pierce", "staff": "scorch", "club": "chop",
	"hammer": "smash", "twin": "cut", "crossbow": "pierce", "wand": "sting", "fists": "punch", "satchel": "clink", "bulwark": "bash", "banner": "stab"}
const VOICE: Dictionary = {"warg": 0.62, "warg_rider": 0.85, "toad": 0.5, "hobgoblin": 0.7, "shaman": 1.12, "cutpurse": 1.15,
	"drowned": 0.55, "drowned_bow": 0.6, "drowned_guard": 0.48, "hatchling": 1.2, "spitter": 0.9, "drake": 0.6}      # how high they cry out
const STEP_IN: float = 1.0                # the furthest anybody steps into a blow, metres
const DASH: float = 0.25                   # a technique has no wind-up: whoever uses one is there this soon after
const BACK_OUT: float = 1.3              # and how soon they are out again, a second
const HIGH: Dictionary = {"head": 0.90, "body": 0.64, "arm_r": 0.68, "arm_l": 0.68, "leg_r": 0.30, "leg_l": 0.30}      # of somebody's height
const SHIELD_OUT: float = 0.45            # how far in front of them a shield meets a heavy blow, in metres
const SHIELD_ASIDE: float = 0.45         # and how far to one side it goes after a blade that does not come down the middle
const SEES: float = 0.10                  # seconds before it lands from which they go by the blade they see
const SHIELD_HIGH: float = 0.80           # and how high at least, of how tall they are
const STOPS: float = 0.013                 # an arm that fast goes on for so long after it has been stopped, in seconds of the drawing
const LETS_GO: float = 0.18            # seconds over which an ordinary wind-up becomes the blow
const LOADED: float = 2.9 / 12.0           # the drawing in which the weapon is as far back as it goes, almost
const LEVEL: Dictionary = {"weapon_swing": true, "low_cut": true, "pole_sweep": true, "back_cut": false}      # blows that go round, and whether from their right
const QUICK: float = 0.17                # and how long it takes from there to the blow
const BESIDE: float = 0.62                # metres between two of whom one has a hand on the other's shoulder
const HOLDS_ON: float = 0.35              # under this share of health they look for something to hold on to
const KEEPS_EYES: float = 3.4            # metres from a foe within which somebody walks sideways and backwards rather than turn round
const LIES: float = 0.42                 # when a falling body meets the ground
const TEAM: Color = Color("5fd0ff")
const LEAD: Color = Color("ffc94d")
const WOOD: Array[Color] = [Color("8a6442"), Color("6c4c30"), Color("a87346"), Color("4b3423")]
const EARTH: Array[Color] = [Color("6b5442"), Color("4f3f31"), Color("8a7258")]
const STEEL: Array[Color] = [Color("b9c4cf"), Color("7d8896"), Color("e6edf3")]

var sim: CombatSimulator
var people: LiveFigures
var _blows: Dictionary = {}           # uid -> which way the last blow went and how hard, until it has been shown
var marks: GroundMarks
var sparks: Sparks
var fx: Fx
var place: ArenaSet
var _black: Silhouettes
var _tones: Dictionary = {}              # uid -> what colour they are in a puddle
var overlay: TacticalSwipeOverlay
var camera: MasterCamera
var follow: bool = true
var pan_offset: Vector3 = Vector3.ZERO
var _looked: float = -100.0         # when the player last moved the view

var _flash: Dictionary = {}         # uid -> seconds of white left
var _struck: Dictionary = {}       # uid -> when it last flashed
var _shown: Dictionary = {}         # uid -> smoothed Vector3
var _since_tick: float = 0.0
var _fade: Dictionary = {}          # uid -> 0..1 for leaving through the portal
var _flares: Array[Dictionary] = []
var _deed: Dictionary = {}          # uid -> how long ago their technique went off, while it still shows
var _heavy: Dictionary = {}         # uid -> [seconds until it lands, how long it was coming, seconds since it landed or -1], for a blow with everything behind it
var _through: Dictionary = {}       # uid -> [act, how far into it], for a swing the rules are done with before the eye is
var _swung: Dictionary = {}         # uid -> true once the arc of the current swing is drawn
var _shove: Dictionary = {}         # uid -> how far a hit has knocked the picture sideways
var _frozen: Dictionary = {}        # uid -> seconds a blow that went in still holds their pose
var scars: Scars
var _lurches: Dictionary = {}        # uid -> seconds of being out of balance
var slid: Dictionary = {}            # uid -> the way their blade last slid off
var last_finish: String = ""         # how the last great one went down, so that the next goes otherwise
var weight: Weight                  # wall marks and arrows that stayed
var _harmed: Dictionary = {}        # uid -> when one of ours was last struck at
var _answers: Dictionary = {}       # uid -> [1 a nod or -1 a shake of the head, seconds into it]
var _ties: Dictionary = {}          # healer uid -> whom they last mended
var snaps: Array[Dictionary] = []   # {a: healer, b: the other, t, ours}: a tie that has just failed
var _bare: Dictionary = {}          # uid -> true: their helmet is gone
var _hats: Dictionary = {}          # uid -> what they wear on their head, as last drawn
var _hops: Array[Dictionary] = []   # {at, t, w}: a heavy blow near by, small things on the ground jump
var _zoom: float = 1.0              # what the player pinched, on top of the automatic framing
var _set_distance: float = 0.0
var _graves: Graves
var _drawn: Dictionary = {}           # uid of each of yours whose last moment has been kept, see LastBlow
var _bears: Dictionary = {}           # uid of each who has somebody in their arms
const IN_ARMS: Vector3 = Vector3(0.34, 1.02, 0.85)      # a body there: ahead, up, and how far its feet are to the side
var _hushed: float = 0.0              # how low the light is while something walks over them, see Above
var beside: Array = []                # [uid of a friend, uid of the one they are losing]: seen from there and nowhere else, see RewatchHUD
var _age: float = 0.0
var _scared: float = -1.0
var _behind: Dictionary = {}        # uid -> true while somebody stands in front of this person
var _alone: Dictionary = {}         # uid -> where they would be drawn if nobody else were there
var _apart: Dictionary = {}         # uid -> how far from that, so that no body is in another, see bodies_apart
var _aside: Dictionary = {}         # uid -> metres the picture steps sideways, see _spread
var _boss_thin: float = 0.0         # how far the boss has dimmed while he hides someone
var _breath: float = 0.0            # paces embers, dust and smoke
var hint_room: float = 0.0          # interface units the hint takes under the top line; the HUD sets it
var foot_room: float = 0.0          # and what a line over the cards takes, see SalinHud
var keys_room: float = 0.0          # upright: the orders stand over the cards and not beside them, see CombatHUD._stand
var head_room: float = 0.0          # and the boss bar under the clock
var side_room: float = 0.0          # and what many words take on the right, beyond the orders
var salin: SalinShadows = null      # only while Salin is on
var orders_given: int = 0           # arrows and flares so far, so the HUD knows when its first hint is no longer needed
var _clouds: Dictionary = {}         # uid -> seconds until their breath is seen again
var _cold: bool = false
var _snows: bool = false
var _full: float = -1.0              # how much colour the place has, and how much of it is gone
var _drained: float = 0.0
var _panting: Dictionary = {}        # uid -> seconds until they are heard breathing again
var feelings: Feelings = Feelings.new()
var _lunge: Dictionary = {}         # uid -> how far somebody has stepped into their blow, metres over the ground
var _meant: Dictionary = {}         # uid -> [tick it lands, part of the body it will land on]
var _begun: Dictionary = {}              # who -> how long ago the blow they are at began
var _stopped: Dictionary = {}       # uid -> true while a blow that met a shield comes back
var _guards: Dictionary = {}        # uid -> [where their shield will meet a blow or has met it, seconds until then, below 0 since]
var _ends: Dictionary = {}          # uid -> where in its drawing a heavy blow ends because a shield is there
var _wind: Dictionary = {}          # uid -> how long the wind-up of the current swing was
var _hang: Dictionary = {}          # uid -> seconds this one body stands still because a blow just landed
var _lag: Dictionary = {}           # uid -> how far its animation is behind because of that
var _blow: Dictionary = {}          # uid -> direction of the last blow taken, for the fall
var _slid: Dictionary = {}          # uid -> how far a body has slid while falling
var _later: Array[Dictionary] = []  # {left, what: Callable}: dust when a body lands, and the like
var _plate_at: Dictionary = {}      # uid -> {pick, off}: where the plate went last time, so it does not jump about
var _bolt_lamp: OmniLight3D
var _gate_lamp: OmniLight3D
var _night: NightView                    # only in an infiltration
var _winter: WinterView                  # only on a cold floor
var _ways: BossView                      # only where a boss waits, or has been, see BossWays
var _twist: TwistView                    # only where something is wrong with the floor
static var land: Country = null      # of the fight in the picture
var _built: Dictionary = {}         # structure id -> node
var _falling: Array[Dictionary] = []


func _ready() -> void:
	marks = GroundMarks.new()
	add_child(marks)
	weight = Weight.new()
	add_child(weight)
	scars = Scars.new()
	add_child(scars)
	people = LiveFigures.new()
	people.patient = true
	people.on_step = _on_step
	add_child(people)
	if OS.get_cmdline_user_args().has("--motion"):
		MotionView.over(people)
	sparks = Sparks.new()
	add_child(sparks)
	fx = Fx.new()
	add_child(fx)
	_bolt_lamp = _lamp(Color("ff8a3d"), 4.5, 2.6)
	_gate_lamp = _lamp(Color("34d399"), 7.0, 2.4)


func _lamp(color: Color, reach: float, energy: float) -> OmniLight3D:
	var l: OmniLight3D = OmniLight3D.new()
	l.light_color = color
	l.omni_range = reach
	l.light_energy = energy
	l.visible = false
	add_child(l)
	return l


func open(simulator: CombatSimulator, cam: MasterCamera, over: TacticalSwipeOverlay) -> void:
	sim = simulator
	_snows = ArenaLooks.air(sim.bp) == "air_snow"
	_cold = Winter.is_cold(sim.bp.floor_number) or ArenaLooks.air(sim.bp) == "air_snow"
	GameState.standing = 0.0               # a hold left over from a fight that was given up
	land = sim.bp.land
	marks.lie_on(land)
	camera = cam
	overlay = over
	place = ArenaSet.build(self, sim.bp, 1.0 if not sim.night.is_empty() or Twists.has(sim, "lamp") or Twists.has(sim, "asleep") else float(GameState.session.clock.hour_of_day()) if GameState.session != null else 12.0,
		TowerWorld.of(GameState.session, sim.bp.floor_number))
	if not sim.night.is_empty():
		_night = NightView.new(sim)
		add_child(_night)
	if not sim.twist.is_empty():
		_twist = TwistView.new(self)
		add_child(_twist)
	if not sim.boss_way.is_empty():
		_ways = BossView.new(self)
		add_child(_ways)
	if not sim.winter.is_empty():
		_winter = WinterView.new(sim, place)
		add_child(_winter)
	if sim.mind.has("salin"):
		salin = SalinShadows.new()
		for part: Node3D in [salin, EmptyPlaceView.new(), ToldShadows.new(), ToldBossView.new()]:
			part.set("arena", self)
			add_child(part)
	people.cast_shadows(place.shadow_lean)
	var old: OldPlaces = OldPlaces.new()
	old.arena = self
	add_child(old)
	for t: Dictionary in sim.telegraphs:     # a fight that was saved while somebody had the weapon up
		if bool(t.get("blow", false)):
			_heavy[int(t["uid"])] = [float(t["left"]), float(t["total"]), -1.0]
	_expect_company()
	camera.min_distance = 13.0
	camera.max_distance = 40.0
	_aim_camera(0.0)
	camera.snap()
	for u: CombatUnit in sim.living(0):
		if sim.time < 0.2:
			fx.play(Fx.BEAM, to3(u.pos, 2.2), Vector2(1.1, 4.4), Color("6fd3ff"), 0.9, 0.0, "up", 0.0, Vector3.ZERO, 0.0, 0.10 * u.uid)
			fx.play(Fx.RING, to3(u.pos, 0.07), Vector2(2.4, 2.4), Color("6fd3ff"), 0.7, 0.0, "flat", 0.0, Vector3.ZERO, 0.0, 0.10 * u.uid)
	GameState.raid_ticked.connect(_on_tick)


## Whoever comes later is dressed now, behind the door. Making four beasts in the middle of a fight stopped a tablet for 80 ms.
func _expect_company() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for d: Dictionary in sim.mind.get("rift", {}).get("people", []):
		var h: HeroData = HeroData.from_dict(d)
		LiveFigures.prepare(ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, h.engraving_awake, false), Carriage.cut(h))
	var uid: int = sim.next_uid
	for i: int in range(sim.next_wave, sim.bp.enemy_squad_definitions.size()):
		for s: Dictionary in sim.bp.enemy_squad_definitions[i]["units"]:
			if RiftRaidManager.is_person(s["kind"]):
				pass                             # dressed above, each as themselves
			elif MonsterFactory.row(s["kind"]).has("layers"):
				LiveFigures.prepare(ModularSpriteAssembler.monster_layers(ModularSpriteAssembler.looks_of(s["kind"], uid + sim.bp.floor_number * 3)))
			else:
				LiveFigures.prepare(ModularSpriteAssembler.chief_layers(true))
			uid += 1


func _exit_tree() -> void:
	if GameState.raid_ticked.is_connected(_on_tick):
		GameState.raid_ticked.disconnect(_on_tick)


## A place on the field, so many metres above the ground there.
static func to3(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y + (land.rise(p) if land != null else 0.0), p.y)


## How high the ground is there, for the feet. The same height the body is placed at.
static func _land_rise(p: Vector2) -> float:
	return land.rise(p) if land != null else 0.0


## A direction.
static func way3(v: Vector2) -> Vector3:
	return Vector3(v.x, 0.0, v.y)


static func chest(u: CombatUnit) -> float:
	return CHEST_BOSS if u.boss else CHEST if u.team == 0 else CHEST_FOE


## Things that belong a little later than the event that caused them.
func _after(seconds: float, what: Callable) -> void:
	_later.append({"left": seconds, "what": what})


## One body stands still for a moment: the weapon is in the wood. Everyone else goes on.
func _bite(uid: int, seconds: float) -> void:
	if not sim.ctl.slowmo:
		_hang[uid] = maxf(float(_hang.get(uid, 0.0)), seconds)


## A blow that went in: both of them stand as they were for a moment, longer the heavier it was.
func _freeze(uid: int, w: float) -> void:
	_bite(uid, Weight.freeze(w))
	if not sim.ctl.slowmo:
		_frozen[uid] = maxf(float(_frozen.get(uid, 0.0)), Weight.freeze(w))


## The camera gives a little in the direction of a blow and comes back by itself.
func _kick(dir: Vector2, metres: float) -> void:
	if MasterCamera.shaking:
		camera.focus += to3(dir * metres)


## The angle on screen of a direction on the ground.
static func screen_angle(d: Vector2) -> float:
	return atan2(-d.y * sin(deg_to_rad(MasterCamera.PITCH)), d.x)


## Whatever is on their head goes, the way the blow went.
func _lose_hat(u: CombatUnit, way: Vector2) -> void:
	if not _hats.has(u.uid) or _bare.has(u.uid):
		return
	_bare[u.uid] = true
	weight.knock_off(shown_position(u.uid) + Vector3(0, people.height(u.uid) * 0.9 if people.height(u.uid) > 0.0 else 1.6, 0), way, _hats[u.uid])


## What is worn on the head is noted, and left off once it is gone.
func _headed(uid: int, layers: Array[String]) -> Array[String]:
	var hat: String = "" if layers.has("star") or layers.has("star_her") else Weight.hat_of(layers)      # the finely made wear none
	if hat != "":
		_hats[uid] = hat
	return Weight.bare(layers) if _bare.has(uid) else layers


## What somebody is drawn in, whoever they are.
func _wears(u: CombatUnit) -> Array[String]:
	var out: Array[String] = []
	if u.team == 0:
		out = _layers(u, _bears.has(u.uid))
	elif MonsterFactory.row(u.kind).has("layers"):
		out = ModularSpriteAssembler.monster_layers(ModularSpriteAssembler.looks_of(u.kind, u.uid + sim.bp.floor_number * 3))
	return Weight.bare(out) if _bare.has(u.uid) else out


## Armour that stops a blow: it rings and throws white sparks, and little comes out of them.
func _on_iron(u: CombatUnit, where: Vector3, went: Vector2) -> void:
	irons += 1
	sparks.burst(where, Color("fff4c8"), Quality.some(14), 6.5, 0.28, 12.0, 0.9)
	sparks.burst(where - way3(went) * 0.15, Color("b8c8e0"), Quality.some(5), 3.5, 0.5, 9.0, 1.3)
	fx.play(Fx.SPARK, where, Vector2.ONE * 1.5, Color("dfeaff"), 0.12)
	fx.light(where, Color("cfe0ff"), 3.0, 1.4, 0.1)
	Sound.play("clink", 1.0, 0.85)


## 100. The blow does not bounce straight back: it runs off sideways, the way it was already going.
func _slides(striker: CombatUnit, holder: CombatUnit, from: Vector2, at: Vector3) -> void:
	var side: float = signf(holder.facing.cross(from))
	var along: Vector2 = Vector2(-from.y, from.x) * (side if side != 0.0 else 1.0)
	var off: Vector2 = (from * 0.5 + along).normalized()
	slid[striker.uid] = off
	_blows[striker.uid] = [Vector3(off.x, off.y, 0.75), "arm_r"]
	_shove[striker.uid] = off * 0.14
	for i: int in 6:
		sparks.burst(at + way3(along) * (0.12 * i), Color("fff1c8"), 1, 1.2 + 0.4 * i, 0.2, 5.0, 1.0)


## 102, 103. What a stopped blow does to a shield, and one that lands to armour.
func _wear_shows(u: CombatUnit, by: CombatUnit, from: Vector2, blocked: bool, part: String) -> void:
	if blocked:
		if scars.notch(people, u.uid, from):
			var at: Vector3 = to3(u.pos + from * 0.35, 1.2)
			sparks.debris(at, WOOD, 16, 4.5, 2.4, 0.5)
			Sound.play("slam", -6.0, 1.4)
		return
	if by == null or not _armoured(u, part):
		return
	var blunt: bool = (CombatRules.rules("footing")["crush_by"] as Array).has(CombatSimulator.hand_kind(by)) and CombatSimulator.hand_kind(by) != "axe" if by.hero != null else Wounds.harm_of(by.kind) == "blunt"
	scars.mark(people, u.uid, "dent" if blunt else "cut", from)


func _armoured(u: CombatUnit, part: String) -> bool:
	if part == "head":
		return false                     # helmets come off instead
	if u.hero != null:
		return not u.hero.armour.is_empty()
	return _wears(u).any(func(l: String) -> bool: return Weight.IRON_ON.has(l))


## 115. How the blow that ends a great one looks: by what it was struck with and from where, and never as the last one did.
func finish(u: CombatUnit, by: CombatUnit) -> String:
	var with: String = "bare" if by == null or by.hero == null else "shot" if by.style != "melee" else "blunt" if (CombatRules.rules("footing")["crush_by"] as Array).has(CombatSimulator.hand_kind(by)) else "blade"
	var to: Vector2 = (by.pos - u.pos).normalized() if by != null else u.facing
	var ahead: float = u.facing.dot(to)
	var side: String = "front" if ahead > 0.5 else "back" if ahead < -0.5 else "side"
	var n: int = (sim.ticks + (by.uid if by != null else 0)) % 3
	var c: ConfigFile = ConfigFile.new()
	c.load(Sound.settings_path)
	var before: String = last_finish if last_finish != "" else str(c.get_value("client", "last_finish", ""))
	if "%s %s %d" % [with, side, n] == before:
		n = (n + 1) % 3
	last_finish = "%s %s %d" % [with, side, n]
	c.set_value("client", "last_finish", last_finish)
	c.save(Sound.settings_path)
	# The side turns the fall and the camera, the weapon gives the colour and what flies, the third thing the pace of it
	var fall: Vector2 = (-to).rotated([0.0, 0.7, -0.7][n])
	_blow[u.uid] = fall
	_kick(fall, 0.45)
	var at: Vector3 = to3(u.pos, 1.4)
	var colour: Color = {"blade": Color("dff2ff"), "blunt": Color("ffb054"), "shot": Color("c9f7a6"), "bare": Color("ffe7b0")}[with]
	fx.light(at, colour, 12.0, 5.0, 0.7 + 0.4 * n)
	if with == "blade":
		for k: int in n + 1:
			fx.play(Fx.ARC, at + Vector3(0, 0.25 * k, 0), Vector2.ONE * (5.0 - k), colour, 0.5 + 0.15 * k, 0.0, "face", screen_angle(to) + (k - 1) * 0.7)
	elif with == "shot":
		for k: int in 3 + n:
			sparks.burst(at + way3(fall) * (0.4 * k), colour, 8, 5.0, 0.6, 2.0, 1.4)
	else:
		sparks.debris(at - Vector3(0, 1.2, 0), [Color("8a7a64"), Color("5a4c40")] as Array[Color], 14 + 8 * n, 6.0, 3.0, 0.7)
		fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * (6.0 + 3.0 * n), colour, 0.8, 0.0, "flat")
	GameState.standing = 0.25 + 0.15 * n if GameState.link == null and GameState.replay == null else 0.0        # the world holds its breath
	return last_finish


## A figure or a word over somebody, when those are wanted.
func _number(uid: int, at: Vector3, text: String, color: Color, scale_by: float, away: Vector2 = Vector2.ZERO) -> void:
	if numbers:
		overlay.number(uid, at, text, color, scale_by, away)


## An order is answered with the head: a nod, or a shake of it.
func answer(uid: int, yes: bool) -> void:
	_answers[uid] = [1 if yes else -1, 0.0]


func _all_answer() -> void:
	for u: CombatUnit in sim.living(0):
		if u.active() and u.panic <= 0.0:
			answer(u.uid, true)


## Whether one of ours has been struck at in the last moments.
func under_attack(u: CombatUnit) -> bool:
	return u.active() and _age - float(_harmed.get(u.uid, -INF)) < UNDER_ATTACK


const UNDER_ATTACK: float = 2.0
const SNAP: float = 1.1
const NEEDY: float = 0.6             # of their health: under this a tie that fails is worth seeing


## How far a healer can be and still help.
func _mend_reach(h: CombatUnit) -> float:
	if h.hero == null:
		return 7.0
	return CombatSimulator.TEND_REACH + h.hero.effect("mend_reach") if h.hero.effect("mend") > 0.0 else CombatSimulator.MEND_REACH


## The tie between healer and healed is not drawn while it holds. It is seen when it fails: out of reach, or the healer in no state.
func _watch_ties() -> void:
	for from: int in _ties.keys():
		var h: CombatUnit = sim.unit(from)
		var p: CombatUnit = sim.unit(int(_ties[from]))
		if h == null or p == null or not p.dead and p.ratio() > 0.85:
			_ties.erase(from)
			continue
		var fails: bool = p.dead or not h.active() or h.panic > 0.0 or h.stagger > 0.0 or h.pos.distance_to(p.pos) > _mend_reach(h) + 0.5
		if not fails:
			continue
		_ties.erase(from)
		if p.dead or p.ratio() < NEEDY:
			snaps.append({"a": from, "b": p.uid, "t": 0.0, "ours": p.team == 0})
			Sound.play("snap", -6.0, 0.7)


## A heavy blow is felt around it: dust, cloth, what lies about. By its weight, and nothing below Weight.HEAVY_BLOW.
func _jolt(at: Vector2, w: float) -> void:
	if w < Weight.HEAVY_BLOW:
		return
	var reach: float = 1.0 + 1.8 * w
	_dust(at, 3 + roundi(5.0 * w), 0.5 + 0.6 * w, 0.4 + 0.5 * w)
	people.blast(to3(at), reach, w)
	sparks.stir(to3(at, 0.05), reach, w)
	weight.kick(to3(at, 0.05), reach, w)
	sparks.debris(to3(at, 0.05), [Color(place.dust()).darkened(0.25)] as Array[Color], Quality.some(roundi(8.0 * w)), 2.0 + 2.0 * w, 0.7, reach * 0.4)
	_hops.append({"at": at, "t": 0.0, "w": w})


## How high something lying there is off the ground just now.
func _hop(at: Vector2) -> float:
	var up: float = 0.0
	for h: Dictionary in _hops:
		var near: float = 1.0 - at.distance_to(h["at"]) / (1.0 + 1.8 * float(h["w"]))
		if near > 0.0:
			up = maxf(up, near * float(h["w"]) * 0.45 * absf(sin(float(h["t"]) * 11.0)) * maxf(0.0, 1.0 - float(h["t"]) / 0.5))
	return up


## Anime punctuation for the few blows that matter: lines rushing in from the edges, toward the place it happened.
func _speed_lines(at: Vector3, color: Color = Color("fff6e4"), life: float = 0.24, strength: float = 0.5) -> void:
	if not UiKit.motion:
		return
	var eye: Vector3 = camera.global_position
	var shape: Vector2 = get_viewport().get_visible_rect().size
	var near: float = 5.0            # close to the lens, or the ground would cut the card in half
	var wide: float = 2.0 * near * tan(deg_to_rad(camera.fov / 2.0)) * shape.x / shape.y
	fx.play(Fx.LINES, eye + (at - eye).normalized() * near, Vector2.ONE * wide * 2.4, Color(color, strength), life)


func _startle() -> void:
	if _scared < 0.0:
		_scared = 0.0


const OUTLINED: float = 1.1
static var numbers: bool = true     # "Numbers in a fight" in Settings: off, it is shown by bodies and sound alone
const KILLER_LINE: Color = Color("ffd23f")
const AFRAID: Color = Color("14080c")
var _killer: int = -1
var wielding: Wielding = Wielding.new(self)
var irons: int = 0                   # blows that armour stopped
var steps_felt: int = 0              # heavy feet that shook the ground in this fight
var _killer_until: float = 0.0


## One picture of each of yours who falls, the moment it happens. Not of a fight that is only looked at, and not of practice.
func _draw_the_dead(s: CombatSimulator) -> void:
	if s.replaying or s.mock:
		return
	for u: CombatUnit in s.units:
		if u.hero != null and u.team == 0 and u.dead and not _drawn.has(u.uid):
			_drawn[u.uid] = true
			if u.state_time < 1.0:
				LastBlow.take(camera, to3(u.pos), GameState.session.root, u.hero.hero_id)


func _on_tick(s: CombatSimulator) -> void:
	if s != sim:
		return
	_since_tick = 0.0
	_draw_the_dead(s)
	weight.watch(s)
	for e: Dictionary in s.events:
		Soundscape.around(s, e)
		_react(e)
		Sound.behind = false
	_watch_ties()


# ------------------------------------------------------------------ feet, breath, voices

## A foot has come down in the picture. Ours are nearer to the ear than theirs, and iron is heard with them.
func _on_step(who: Variant, _at: Vector3) -> void:
	var u: CombatUnit = sim.unit(int(who))
	if u == null or u.dead or u.gone:
		return
	var heavy: bool = u.boss or u.radius > 0.7
	Sound.behind = Soundscape.walled(sim, u.pos)
	Sound.play(ArenaLooks.footing(sim.bp, u.pos), 5.0 if heavy else 0.0 if u.team == 0 else -6.0, 0.62 if heavy else float(Hearing.gait(u.hero)["pitch"]) if u.hero != null else 1.0)
	if heavy and Vector2(camera.focus.x, camera.focus.z).distance_to(u.pos) < 16.0:      # the ground answers the foot that comes down
		var big: float = clampf(u.radius - 0.4, 0.3, 1.0)
		camera.shake = maxf(camera.shake, 0.22 + 0.2 * big)
		_dust(u.pos, 2, 0.4 + 0.5 * big, 0.3 + 0.3 * big)
		sparks.stir(to3(u.pos, 0.05), 1.0 + big, 0.3 * big)
		_hops.append({"at": u.pos, "t": 0.0, "w": 0.35 * big})
		steps_felt += 1
	if u.team == 0 and str(u.hero.visual.get("body", "")) in ["body_mail", "body_plate"]:
		Sound.play("mail")
	Sound.behind = false


static func is_woman(u: CombatUnit) -> bool:
	return u.hero != null and LiveFigures.kind_of(_layers(u)) in ["woman", "star_her"]


## Everybody's own pitch, always the same.
static func voice(u: CombatUnit) -> float:
	return 0.93 + 0.14 * float(absi(hash(u.hero.hero_id)) % 100) / 99.0 if u.hero != null else 1.0


## Whoever has hardly any breath left is heard fetching it.
func _pants(u: CombatUnit, delta: float) -> void:
	_panting[u.uid] = float(_panting.get(u.uid, 0.6)) - delta
	if u.wind < 30.0 and float(_panting[u.uid]) <= 0.0:
		_panting[u.uid] = lerpf(3.5, 6.0, u.wind / 30.0)
		if sim.time - _panted >= 2.5:          # one at a time: five tired people are not a choir
			_panted = sim.time
			Sound.play("breath_w" if is_woman(u) else "breath_m", -2.0, voice(u))


## Who cries out, and when: a hard blow, or the one that brings them low. Not the same person again soon, and not one after the other.
class Cries:
	const HARD: float = 0.05               # of all they have, in one blow
	const LOW: float = 0.3
	const SAME: float = 14.0               # seconds
	const ANYBODY: float = 7.0
	const QUIET: float = 20.0              # so long without a voice, and a light blow will do
	var _last: float = 0.0
	var _by: Dictionary = {}
	var _low: Dictionary = {}

	func out(uid: int, blow: float, left: float, now: float) -> bool:
		var falls_low: bool = left < LOW and not _low.has(uid)
		if left < LOW:
			_low[uid] = true
		elif left > LOW + 0.2:
			_low.erase(uid)
		if not falls_low and (blow < HARD and now - _last < QUIET or now - float(_by.get(uid, -INF)) < SAME or now - _last < ANYBODY):
			return false
		_last = now
		_by[uid] = now
		return true


var _cries: Cries = Cries.new()
var _panted: float = -INF


## Nobody has a voice when one of ours falls. Whoever can see it looks, whoever was close to them has their name on the lips, and the
## nearest draws a breath.
func _sees(u: CombatUnit) -> void:
	var near: CombatUnit = null
	for a: CombatUnit in sim.living(0):
		if a != u and a.active() and (near == null or a.pos.distance_to(u.pos) < near.pos.distance_to(u.pos)):
			near = a
	if near != null:
		var close: Array[String] = sim.bonds.bonded_partners(u.hero.hero_id) if u.hero != null and sim.bonds != null else [] as Array[String]
		var calls: CombatUnit = sim.unit(feelings.lost(u.pos, sim.living(0).filter(func(a: CombatUnit) -> bool: return a != u and a.active()).map(
			func(a: CombatUnit) -> Array: return [a.uid, a.pos, a.hero != null and close.has(a.hero.hero_id)])))
		if calls != null:
			overlay.say(calls.uid, "%s!" % u.label, Color("f3e7cf"), 1)
		Sound.play("breath_w" if is_woman(near) else "breath_m", 9.0 - Sound.STEP_BACK, voice(near))


func _dust(at: Vector2, n: int, size: float, reach: float, color: Color = Color.TRANSPARENT) -> void:
	if color.a == 0.0:                   # what they stand on, and no brighter than the day is
		color = Color(place.dust(), 0.7)
	n = Quality.some(n)
	for i: int in n:
		var a: float = TAU * i / n + randf() * 0.6
		var d: Vector3 = Vector3(cos(a), 0, sin(a))
		fx.play(Fx.SMOKE, to3(at, 0.22) + d * reach * 0.8, Vector2.ONE * size * randf_range(0.6, 1.0), color, randf_range(0.35, 0.6), 1.0, "face", 0.0,
			d * reach * 1.7 + Vector3(0, 0.35, 0), 0.5)


## A few dark drops that fly with the blow and stay on the ground for a second. Never a spray.
func _drops_of_blood(at: Vector3, dir: Vector2, n: int) -> void:
	sparks.drops(at, to3(dir), Color("7d1626"), Quality.some(n))


## A drawn circle under whoever works magic.
func _sigil(at: Vector2, color: Color, size: float, life: float) -> void:
	fx.play(Fx.SIGIL, to3(at, 0.07), Vector2.ONE * size, color, life, 0.0, "flat")


static func screen_dir(d: Vector2) -> Vector2:
	return Vector2(d.x, d.y * sin(deg_to_rad(MasterCamera.PITCH)))


## What a weapon sounds like when it gets there.
static func blow_sound(by: CombatUnit) -> String:
	if by == null or by.hero == null:
		return "cut" if by == null or not by.boss else "chop"
	var held: String = CombatSimulator.hand_kind(by)
	return "hit" if held == "none" else BLOWS.get(held, "cut")


func _react(e: Dictionary) -> void:
	var u: CombatUnit = sim.unit(int(e["uid"])) if e.has("uid") else null
	var at: Vector3 = to3(u.pos, chest(u)) + Vector3(float(_aside.get(u.uid, 0.0)), 0, 0) if u != null else Vector3.ZERO
	if e["t"] == "impact" and _heavy.has(e.get("by", -1)):
		_heavy[e["by"]][2] = 0.0
	match e["t"]:
		"heavy_windup_telegraph":
			if bool(e.get("blow", false)):    # leaps, rain, breath and whatever is thrown have their own
				_heavy[u.uid] = [float(e["remaining_time"]), float(e["remaining_time"]), -1.0]
				_stopped.erase(u.uid)         # a swing that was blocked before this one has nothing to say about it
				if str(e.get("swing", "")) != "":
					people.begin_blow(u.uid, "chop", ModularSpriteAssembler.monster_layers(MonsterFactory.row(u.kind).get("layers", [])), "", str(e["swing"]))
		"hit":
			_thrown_back(sim.unit(int(e["uid"])), sim.unit(int(e["by"])), float(e["amount"]), str(e.get("part", "")))
			var again: bool = _age - float(_struck.get(u.uid, -1.0)) < 0.25      # five people on one goblin must not turn it into light
			if not again:
				_flash[u.uid] = 0.09
				_struck[u.uid] = _age
				feelings.hurt(u.uid)
			var by: CombatUnit = sim.unit(int(e["by"]))
			var from: Vector2 = -(e["from"] as Vector2)
			var crit: bool = e["crit"]
			_blow[u.uid] = from * (1.4 if crit else 1.0)
			_shove[u.uid] = from * (0.06 if u.boss else 0.46 if crit else 0.28)
			var w: float = Weight.of(float(e["amount"]), u.max_hp, crit, false)
			if str(e.get("part", "")) == "head" and w >= 0.6:
				_lose_hat(u, from)
			_freeze(u.uid, w)
			if by != null and by.style == "melee":
				_freeze(by.uid, w)
			_jolt(u.pos, w)
			if w >= Weight.HEAVY_BLOW:
				weight.thrown(sim, u.pos, from, u.radius, w)
			var where: Vector3 = at - way3(from) * u.radius * 0.7 + Vector3(0, 0, 0.2)
			var iron: bool = Weight.on_iron(_wears(u), str(e.get("part", "")), u.armor, float(e["amount"]))
			if iron:
				_on_iron(u, where, from)
			elif crit or not again:
				fx.play(Fx.SPARK, where, Vector2.ONE * (1.9 if crit else 1.05), Color("ffab2e") if crit else Color("ffd98a"), 0.22 if crit else 0.14)
			sparks.burst(where, Color("ffe08a") if crit else Color("e8edf4"), Quality.some(10 if crit else 3), 5.2, 0.35, 9.0, 1.2)
			if not u.boss and not iron:
				_drops_of_blood(where, from, 4 if crit else 2)
			if crit:
				fx.play(Fx.CUT, at + Vector3(0, 0, 0.25), Vector2(5.2, 0.32), Color("ffb23e"), 0.24, 0.0, "face", screen_angle(from) + (0.5 if u.uid % 2 == 0 else -0.5))
				fx.light(where, Color("ffd070"), 4.0, 1.6, 0.16)
				_kick(from, 0.30)
				camera.shake = maxf(camera.shake, 0.24)
			elif by != null and by.style == "melee":
				_kick(from, 0.05)
			_number(u.uid, at, str(e["amount"]), Color("ffd45e") if crit else Color("ffffff"), 1.3 if crit else 1.0, screen_dir(from))
			Sound.play(blow_sound(by), -14.0 if iron else -5.0 if crit else 0.0)
			Soundscape.under(u)
			if crit:
				Sound.play("crit")
		"hurt":
			_harmed[u.uid] = _age
			var hard: float = clampf(float(e["amount"]) / maxf(1.0, u.max_hp) * 5.0, 0.0, 1.0)
			_flash[u.uid] = 0.09
			if not sim.replaying and (bool(e["heavy"]) or float(e["amount"]) >= u.max_hp * Buzz.HEAVY):
				Buzz.feel("blow")
			var went: Vector2 = -(e["from"] as Vector2)
			_blow[u.uid] = went
			_shove[u.uid] = went * lerpf(0.18, 0.5, hard)
			_blows[u.uid] = [Vector3(went.x, went.y, hard), e["part"]]
			var w: float = Weight.of(float(e["amount"]), u.max_hp, false, bool(e["heavy"]))
			_freeze(u.uid, w)
			if str(e["part"]) == "head" and w >= 0.6:
				_lose_hat(u, went)
			if sim.unit(int(e["by"])) != null and sim.unit(int(e["by"])).style == "melee":      # both of them, or the blow goes through air
				_freeze(int(e["by"]), w)
			_jolt(u.pos, w)
			if w >= Weight.HEAVY_BLOW:
				weight.thrown(sim, u.pos, went, u.radius, w)
			if Weight.on_iron(_wears(u), str(e["part"]), u.armor, float(e["amount"])):
				_on_iron(u, at - way3(went) * 0.3 + Vector3(0, 0, 0.2), went)
			else:
				_drops_of_blood(at - way3(went) * 0.2 + Vector3(0, 0, 0.2), went, 3 + roundi(3.0 * hard))
				fx.play(Fx.SPARK, at - way3(went) * 0.3 + Vector3(0, 0, 0.2), Vector2.ONE * lerpf(1.3, 2.0, hard), Color("ff4a62"), 0.16)
			if hard > 0.5:
				_kick(went, 0.16)
			_number(u.uid, at, str(e["amount"]), Color("ff6b81"), 1.0, screen_dir(went))
			Soundscape.under(u)
			if _cries.out(u.uid, float(e["amount"]) / maxf(1.0, u.max_hp), u.hp / maxf(1.0, u.max_hp), sim.time):
				Sound.play("hurt_w" if is_woman(u) else "hurt", 0.0, voice(u))
			elif u.hero != null:                   # the blow is heard all the same, but nobody shouts at every scratch
				Sound.play("thud", -6.0)
		"block":
			_harmed[u.uid] = _age
			var front: Vector3 = at + way3(u.facing) * 0.5
			_shove[u.uid] = -(e["from"] as Vector2) * 0.14
			_bite(u.uid, 0.06)
			_blows[u.uid] = [Vector3(-e["from"].x, -e["from"].y, 0.35), e["part"]]
			if e["part"] == "arm_l":
				_wear_shows(u, null, e["from"], true, "arm_l")
			var stopped: CombatUnit = sim.unit(int(e["by"]))      # steel on wood goes back up the arm that swung it
			if stopped != null and stopped.style == "ranged" and not weight.take(people, u.uid, e["from"]):
				weight.plant(sim, u.pos + (e["from"] as Vector2) * 0.9, -(e["from"] as Vector2), 0.2)
			if stopped != null and stopped.style == "melee" and not stopped.boss:
				_slides(stopped, u, e["from"], front)
				_bite(stopped.uid, 0.05)
				_stopped[stopped.uid] = true
			fx.play(Fx.ARC, front, Vector2.ONE * 2.2, Color("5cb8ff"), 0.18, 0.0, "face", screen_angle(u.facing))
			fx.play(Fx.SPARK, front + Vector3(0, 0, 0.2), Vector2.ONE * 1.6, Color("7cc8ff"), 0.14)
			sparks.burst(front, Color("ffe7b0"), Quality.some(8), 5.4, 0.3, 9.0, 1.2)
			_number(u.uid, at, "block", Color("9fc3dd"), 0.8, screen_dir(-u.facing))
			Sound.play("block")
		"stuck":
			sparks.debris(at + way3(u.facing) * 0.6, WOOD, 7, 2.4, 1.2)
			overlay.say(u.uid, "Stuck!", UiKit.MARK)
			Sound.play("thud", -2.0, 0.8)
		"pushed", "kicked":                  # the view follows the body there; this is only the weight of it
			var away: Vector2 = (u.pos - sim.unit(int(e["by"])).pos).normalized()
			_blows[u.uid] = [Vector3(away.x, away.y, 0.5 + 0.3 * float(e.get("far", 0.6))), "body"]
			_dust(u.pos - away * 0.3, 4, 0.8, 0.9)
			Sound.play("thud", -5.0, 1.15)
		"tripped":
			_lurches[u.uid] = 0.9
			_dust(u.pos, 6, 0.9, 0.9)
			Sound.play("fall", -5.0, 1.2)
		"crossed":
			var between: Vector3 = to3(u.pos + u.facing * 0.5, 1.15)
			fx.play(Fx.SPARK, between, Vector2.ONE * 1.8, Color("ffe7b0"), 0.16)
			sparks.burst(between, Color("ffe7b0"), Quality.some(10), 5.0, 0.3, 9.0, 1.2)
			_bite(u.uid, 0.09)
			_bite(int(e["by"]), 0.09)
			_stopped[int(e["by"])] = true
			Sound.play("block", 1.0, 1.25)
		"draws":
			fx.play(Fx.STREAK, to3(u.pos + u.facing * 0.7, 1.1), Vector2(2.6, 0.22), Color("f6f2e6"), 0.16, 0.0, "face", screen_angle(u.facing))
			Sound.play("block", -4.0, 1.7)
		"feint":
			overlay.say(int(e["on"]), "?", Color("f3e7cf"), 0)
		"salutes":
			_deed[u.uid] = 0.0
			fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * 2.4, Color("f3e7cf"), 0.6, 0.0, "flat")
		"points":
			overlay.say(u.uid, "!", Color("f3e7cf"), 0)
		"same_fear":
			overlay.say(u.uid, "...", Color("c9cdd2"), 0)
			overlay.say(int(e["with"]), "...", Color("c9cdd2"), 0)
		"blade_thrown":                      # end over end, and it stays where it falls
			var flew: Vector3 = to3(e["at"], 1.1) - to3(e["from"], 1.4)
			fx.play(Fx.STREAK, to3(e["from"], 1.4), Vector2(0.9, 0.22), Color("dfe5ea"), 0.16, 1.0, "face", screen_angle((e["at"] as Vector2) - (e["from"] as Vector2)), flew / 0.16)
			Sound.play("whiff", 2.0, 1.25)
			Sound.play("stab", -2.0, 1.1)
		"blade_back":
			Sound.play("draw", 0.0, 1.1)
		"steps_in":                          # the blow was meant for the small one
			overlay.say(u.uid, "!", Color("f3e7cf"), 0)
			_dust(u.pos, 5, 0.8, 1.0)
			Sound.play("thud", -8.0, 1.3)
		"angry":
			fx.play(Fx.RING, to3(u.pos, 0.09), Vector2.ONE * 2.6, Color("f43f5e"), 0.4, 0.0, "flat")
		"sleeps":
			overlay.say(u.uid, "z z z", Color("c9cdd2"), 0)
		"woke":
			overlay.say(u.uid, "!", Color("f3e7cf"), 0)
			Sound.play("draw", -4.0, 1.1)
		"drags":                             # heels through the dirt
			_dust(u.pos, 7, 1.0, 0.8)
			_dust(sim.unit(int(e["whom"])).pos, 7, 1.0, 0.8)
		"waves":
			overlay.say(u.uid, "waves", Color("f3e7cf"), 0)
		"pan":                               # over the heads of the others, end over end
			var far: Vector3 = to3(e["at"], 1.2) - to3(e["from"], 1.5)
			fx.play(Fx.STREAK, to3(e["from"], 1.5), Vector2(0.7, 0.34), Color("c9cdd2"), 0.22, 1.0, "face", screen_angle((e["at"] as Vector2) - (e["from"] as Vector2)), far / 0.22)
			sparks.debris(to3(e["at"], 1.2), [Color("aeb4ba"), Color("6d5a48")] as Array[Color], Quality.some(6), 3.0, 1.4, 0.4)
			Sound.play("block", -1.0, 1.5)
		"turned_blow":                       # shown anew from where the arm is now
			_begun.erase(int(e["uid"]))
			_meant.erase(int(e["uid"]))
		"overreach", "stumble":
			_lurches[u.uid] = 0.7
			if e["t"] == "overreach":
				wielding.missed(u)
			_dust(u.pos + u.facing * 0.4, 4, 0.8, 0.8)
			if e["t"] == "stumble":
				Sound.play("fall", -8.0, 1.5)
		"collide":
			var other: CombatUnit = sim.unit(int(e["with"]))
			var apart: Vector2 = (u.pos - other.pos).normalized()
			_blows[u.uid] = [Vector3(apart.x, apart.y, 0.8), "body"]
			_blows[other.uid] = [Vector3(-apart.x, -apart.y, 0.6), "body"]
			_dust((u.pos + other.pos) * 0.5, 6, 0.9, 1.0)
			Sound.play("thud", 0.0, 0.7)
		"caught":
			scars.toss(to3(e["from"], 0.4), u.uid)
			Sound.play("clink", -2.0, 1.2)
		"knee":
			_dust(u.pos, 5, 0.7, 0.7)
			Sound.play("fall", -4.0, 1.2)
		"above":                                 # four steps, each nearer and then past them, and what they shake loose
			var step: int = int(e["step"])
			var loud: float = [0.0, 0.55, 0.8, 1.0, 0.7][step]
			Sound.play("thud", -14.0 + 14.0 * loud, 0.42)
			camera.shake = maxf(camera.shake, 0.55 * loud)
			_hushed = 1.0
			for i: int in 7:
				var from: Vector3 = to3(u.pos, 3.4) + Vector3(randf_range(-4.5, 4.5), randf_range(0.0, 1.0), randf_range(-3.0, 2.5))
				fx.play(Fx.SMOKE, from, Vector2.ONE * randf_range(0.25, 0.6), Color("8a7d70", 0.75), randf_range(0.8, 1.3), 1.0, "face", 0.0, Vector3(0, -2.4, 0), randf_range(0.0, 0.25))
			if step == 1:
				overlay.say(u.uid, "Nobody move.", Color("f3e7cf"), 2)
			elif step == 4:
				var those: Array[CombatUnit] = sim.living(0)
				overlay.say(those.back().uid, "It went past. Do not ask me what it was.", Color("f3e7cf"), 2)
		"collar":
			var by: CombatUnit = sim.unit(int(e["by"]))
			_lurches[by.uid] = 0.45
			_dust(u.pos, 4, 0.7, 0.6)
			Sound.play("thud", -8.0, 1.4)
		"dodge":
			_dust(u.pos, 3, 0.7, 0.6)
			_shove[u.uid] = -u.facing * 0.4
			var shooter: CombatUnit = sim.unit(int(e["by"])) if e.has("by") else null
			if shooter != null and shooter.style == "ranged":
				weight.plant(sim, u.pos, u.pos - shooter.pos, 1.2)
			Sound.play("whiff")
			_number(u.uid, at, "miss", Color("9fb0c3"), 0.8, screen_dir(-u.facing))
		"gives":
			overlay.say(u.uid, str(e["says"]), Color("ff8a6b") if u.team == 0 else Color("f3e7cf"), 1)
		"guard":
			if u.team == 1:
				_wear_shows(u, null, u.facing, true, "arm_l")
			sparks.debris(at + way3(u.facing) * 0.7, WOOD, 3, 3.0, 1.2)
			Sound.play("thud")
		"guard_break":
			sparks.debris(at + way3(u.facing) * 0.6, WOOD, 34, 7.0, 3.4, 0.8)
			fx.play(Fx.SPARK, at + Vector3(0, 0, 0.4), Vector2.ONE * 4.2, Color("ffb45e"), 0.26)
			_speed_lines(at)
			_dust(u.pos + u.facing, 9, 1.2, 1.8)
			_jolt(u.pos + u.facing, 1.0)
			_bite(u.uid, Weight.LONG)
			if sim.boss_parts.is_empty():         # otherwise the part says so itself, a moment later
				overlay.banner("The gate shield breaks", "good")
			camera.shake = 0.7
			Sound.play("slam")
		"part_break":
			sparks.debris(at + Vector3(0, 0.6, 0), [Color("e4dabd"), Color("8f8468"), Color("7a2f38")] as Array[Color], 20, 6.5, 2.8, 0.5)
			fx.play(Fx.SPARK, at + Vector3(0, 0.5, 0.4), Vector2.ONE * 3.4, Color("ffb93e"), 0.26)
			_speed_lines(at)
			overlay.banner("%s broken" % str(e["name"]), "good")
			_bite(u.uid, Weight.freeze(0.7))
			camera.shake = 0.6
		"topple":
			_dust(u.pos, 6, 0.9, 1.0)
			fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * 2.8, Color("f3e7cf"), 0.35, 0.0, "flat")
			Sound.play("thud", 2.0)
		"intercept":
			var wall: CombatUnit = sim.unit(int(e["by"]))
			if wall != null:
				var between: Vector2 = (u.pos - wall.pos).normalized()
				fx.play(Fx.ARC, to3(wall.pos, chest(wall)) + to3(between) * 0.6, Vector2.ONE * 2.4, Color("f3e7cf"), 0.3, 0.0, "face", screen_angle(between))
				Sound.play("block", -4.0)
		"nemesis":
			overlay.say(u.uid, "%s's %s" % [e["of"], e["weapon"]], Color("ff8a6b"), 2)
			Sound.play("ambush")
		"grudge":
			overlay.say(u.uid, "Looks for %s" % e["by"], Color("ff8a6b"), 2)
			Sound.play("ambush")
		"boss_knows":
			overlay.say(u.uid, "Has not forgotten %s" % e["by"], Color("ff8a6b"), 2)
			Sound.play("ambush")
		"keeper":
			overlay.banner(str({"kill": "%s has seen you", "spare": "%s does not want to fight you"}.get(sim.keeper.get("errand", ""), "%s stands in the way")) % u.label, "bad")
			Sound.play("ambush")
		"rises":
			overlay.say(u.uid, "Gets up again", Color("ff8a6b"))
			_dust(u.pos, 8, 1.0, 0.9)
			Sound.play("ambush")
		"left_one":
			overlay.say(u.uid, "%s, of %s" % [u.label, e["rival"]], Color("c4b5fd"), 2)
		"yield":
			overlay.say(u.uid, "Puts it down", Color("c4b5fd"))
			_dust(u.pos, 4, 0.7, 0.6)
		"chain":
			var hit: CombatUnit = sim.unit(int(e["on"]))
			overlay.say(u.uid, str(e["name"]), Color("ffd45e"), 0)
			if hit != null:
				fx.play(Fx.CUT, to3(hit.pos, chest(hit)) + Vector3(0, 0, 0.3), Vector2(5.6, 0.4), Color("f3e7cf"), 0.3, 0.0, "face", screen_angle((hit.pos - u.pos).normalized()))
				fx.play(Fx.RING, to3(hit.pos, 0.08), Vector2.ONE * 3.6, Color("ffd45e"), 0.4, 0.0, "flat")
			Sound.play("crit")
		"formation":
			_all_answer()
			for a: CombatUnit in sim.living(0):
				fx.play(Fx.RING, to3(a.order_pos if a.order_left > 0.0 else a.pos, 0.08), Vector2.ONE * 1.6, Color("38bdf8"), 0.6, 0.0, "flat")
			Sound.play("snap", 2.0)
		"die":
			if u.boss:
				finish(u, sim.unit(int(e.get("by", -1))))
			var fall: Vector2 = _blow.get(u.uid, -u.facing)
			_lose_hat(u, fall)
			if not u.boss:
				_drops_of_blood(at, fall.normalized(), 5)
				_kick(fall.normalized(), 0.12)
				weight.thrown(sim, u.pos, fall, u.radius + SLIDE * 0.5, 0.8)
				_after(LIES, func() -> void:          # the body meets the ground
					_dust(u.pos + fall * SLIDE, 5, 0.9, 0.8)
					Sound.play("fall", -3.0)
					camera.shake = maxf(camera.shake, 0.13))
			else:
				sparks.burst(to3(u.pos, 0.5), Color("cf7a45"), 60, 3.4, 0.6)
				_dust(u.pos, 14, 1.8, 2.6)
			if u.boss:
				_speed_lines(at, Color("fff6e4"), 0.5, 0.8)
				fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * 11.0, Color("ffb054"), 0.9, 0.0, "flat")
				fx.light(at, Color("ffb060"), 10.0, 4.0, 0.9)
				overlay.banner("%s is down" % u.label, "good")
				camera.shake = 1.0
				_bite(u.uid, Weight.LONG)
				_jolt(u.pos, 1.0)
				_startle()
				Sound.play("roar", 0.0, 0.72)
			else:
				Sound.play("squeal" if u.kind != LeftBehind.KIND and not RiftRaidManager.is_person(u.kind) else "death", 0.0, VOICE.get(u.kind, 1.0))
		"hero_die":
			_killer = int(e.get("by", -1))      # whoever did it stands out for a moment
			_killer_until = _age + OUTLINED
			wielding.beaten(u, sim.unit(_killer))
			if not sim.replaying:              # watching it again is not losing them again
				Buzz.feel("death")
			var fall: Vector2 = _blow.get(u.uid, -u.facing)
			_drops_of_blood(at, fall.normalized(), 6)
			_kick(fall.normalized(), 0.35)
			_lose_hat(u, fall)
			weight.thrown(sim, u.pos, fall, u.radius + SLIDE * 0.5, 1.0)
			_after(LIES, func() -> void:
				_dust(u.pos + fall * SLIDE, 9, 1.1, 1.1, Color("6a5a68"))
				Sound.play("fall", 9.0 - Sound.STEP_BACK))               # the one fall that nothing covers: the music has stopped
			_after(LIES + 0.35, func() -> void: _sees(u))
			_after(LIES + 0.9, func() -> void:         # first the body, then the words
				Sound.play("death")
				overlay.banner("%s is gone" % u.label, "grave")
				fx.play(Fx.BEAM, to3(u.pos + fall * SLIDE, 3.4), Vector2(1.2, 6.8), Color("a9bcff"), 1.4, 0.0, "up"))
			Sound.hold_music(3.2)
			camera.shake = 0.55
			_startle()
		"find":
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * 3.0, Color("fbbf24"), 1.0, 0.0, "flat")
			Sound.play("chime")
		"trace":
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * 3.0, Color("e8dcc0"), 1.0, 0.0, "flat")
			if Trace.last_of_ten(GameState.session, sim):        # what lies here makes the same light as the plaza at home
				fx.play(Fx.RING, to3(e["at"], 0.10), Vector2.ONE * 6.0, Tune.LIGHT, 2.4, 0.5, "flat")
				fx.play(Fx.RING, to3(e["at"], 0.12), Vector2.ONE * 3.4, Tune.LIGHT, 2.4, 0.9, "flat")
				Sound.tune(Tune.light(), 0.0, 0.4)
			else:
				Sound.play("chime")
		"salin_known":
			overlay.say(u.uid, Theft.text("salin_known"), Color("ff8a6b"))
		"salin_fooled":
			overlay.say(u.uid, Theft.text("salin_fooled"), UiKit.GREEN)
		"callout":
			var tone: Color = {"shield": Color("5cb8ff"), "freeze": Color("a78bfa"), "go_back": Color("fbbf24"), "has": Color("fbbf24"), "trace": Color("e8dcc0"), "parry": Color("5cb8ff")}.get(e["kind"], UiKit.MARK)
			overlay.say(u.uid, str(e["text"]), tone)
			if e["kind"] == "parry":
				_parried(u, sim.unit(int(e.get("by", -1))))
				fx.play(Fx.ARC, at + way3(u.facing) * 0.6, Vector2.ONE * 3.0, tone, 0.45, 0.0, "face", screen_angle(u.facing))
				Sound.play("block")
			if e["kind"] == "shield":
				_shove[u.uid] = (e["from"] as Vector2) - u.pos        # seen crossing the gap, not appearing there
				fx.play(Fx.ARC, at + way3(u.facing) * 0.6, Vector2.ONE * 3.2, tone, 0.5, 0.0, "face", screen_angle(u.facing))
				fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * 2.6, tone, 0.7, 0.0, "flat")
				_dust(e["from"], 5, 0.9, 0.9)
				Sound.play("block")
			else:
				fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * 2.8, tone, 0.9, 0.0, "flat")
		"refuse":
			answer(u.uid, false)
			Sound.play("refuse")
		"panic":
			sparks.burst(at + Vector3(0, 0.8, 0), Color("a78bfa"), 6, 2.0, 0.5, 2.0)
			Sound.play("refuse")
		"heal":
			if int(e.get("from", u.uid)) != u.uid:
				_ties[int(e["from"])] = u.uid
			fx.play(Fx.SPARKLE, to3(u.pos, 1.2), Vector2(1.2, 2.4), Color("93e06a"), 0.9, 0.0, "up")
			fx.play(Fx.GLOW, at, Vector2.ONE * 2.4, Color("6fbf4a", 0.6), 0.6)
			_sigil(u.pos, Color("93e06a"), 2.2, 0.9)
			_number(u.uid, at, "+", Color("93e06a"), 1.2)
			Sound.play("heal")
		"burst" when e.get("look", "") == "dust":
			fx.play(Fx.CRACK, to3(e["at"], 0.055), Vector2.ONE * float(e["radius"]) * 1.7, Color("1c1413"), 2.6, 1.0, "flat")
			fx.play(Fx.RING, to3(e["at"], 0.09), Vector2.ONE * float(e["radius"]) * 2.4, Color("d9c7a4"), 0.36, 0.0, "flat")
			_dust(e["at"], 10, 1.2, 1.6)
			camera.shake = maxf(camera.shake, 0.3)
			Sound.play("smash", 2.0)
		"burst" when e.get("look", "") == "frost":
			var cold: float = e["radius"]
			fx.play(Fx.GLOW, to3(e["at"], 0.6), Vector2.ONE * cold * 2.0, Color(COLD, 0.35), 0.24)
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * cold * 2.4, COLD, 0.4, 0.0, "flat")
			fx.play(Fx.SPIKES, to3(e["at"], cold * 0.72), Vector2(cold * 2.0, cold * 1.5), Color("4fb4ea"), 0.8, 0.0, "up")
			sparks.burst(to3(e["at"], 0.4), Color("d9f3ff"), Quality.some(10), 3.4, 0.45, 3.0, 1.0)
			fx.light(to3(e["at"], 1.0), COLD, 3.0, 2.0, 0.25)
			Sound.play("sting", 1.0)
		"burst":
			var r: float = float(e.get("radius", 1.3))
			fx.play(Fx.GLOW, to3(e["at"], 0.8), Vector2.ONE * r * 3.4, Color("ff7a2e", 0.8), 0.28)
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * r * 2.4, Color("ff9a3d"), 0.34, 0.0, "flat")
			fx.play(Fx.BLAST, to3(e["at"], 0.8) + Vector3(0, 0, 0.3), Vector2.ONE * r * 2.1, Color("ff7a24"), 0.55, 1.0, "face", 0.0, Vector3(0, 0.9, 0))
			for i: int in Quality.some(5):
				sparks.ember(to3(e["at"], 0.6) + Vector3(randf_range(-r, r) * 0.6, 0, randf_range(-0.4, 0.4)))
			for i: int in Quality.some(4):
				var out: float = randf_range(-1.0, 1.0)
				fx.play(Fx.SMOKE, to3(e["at"], 0.5) + Vector3(out * 0.8, 0, randf_range(-0.7, -0.1)), Vector2.ONE * randf_range(0.6, 1.0), Color("4a3a44"), randf_range(0.4, 0.7), 1.0,
					"face", 0.0, Vector3(out * 1.6, 1.4, 0), 0.6, 0.24)
			sparks.burst(to3(e["at"], 0.4), Color("ff9a3d"), Quality.some(16), 5.4, 0.5, 4.0, 1.2)
			sparks.burst(to3(e["at"], 0.4), Color("ffe2a0"), 8, 3.4, 0.35, 2.0)
			fx.light(to3(e["at"], 1.2), Color("ff8a3d"), 5.5, 2.4, 0.3)
			camera.shake = maxf(camera.shake, 0.28)
			Sound.play("burst")
		"shoot":
			if e["kind"] == "magic":
				fx.play(Fx.GLOW, at + way3(u.facing) * 0.5, Vector2.ONE * 1.6, COLD if u.hero != null and CombatSimulator.hand_kind(u) == "wand" else Color("ff9a45"), 0.25)
				_sigil(u.pos, COLD if u.hero != null and CombatSimulator.hand_kind(u) == "wand" else Color("ff9a45"), 2.4, 0.5)
			Sound.play("cast" if e["kind"] == "magic" else "shoot")
		"act":
			overlay.say(u.uid, str(e["name"]), Color("f3e7cf"), 0)
			_deed[u.uid] = 0.0
			if e["id"] == "rally":
				Sound.play("snap", 2.0)
			fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * (9.0 if e["id"] == "stand" else 3.0), Color("f3e7cf"), 0.45, 0.0, "flat")
		"impact" when e.get("small", false):
			fx.play(Fx.CRACK, to3(e["at"], 0.055), Vector2.ONE * 2.6, Color("1c1413"), 2.2, 1.0, "flat")
			fx.play(Fx.RING, to3(e["at"], 0.09), Vector2.ONE * 3.6, Color("ffb060"), 0.32, 0.0, "flat")
			_dust(e["at"], 7, 1.0, 1.4)
			camera.shake = 0.3
			Sound.play("thud", 3.0)
		"impact":
			var spot: Vector2 = e["at"]
			fx.play(Fx.CRACK, to3(spot, 0.055), Vector2.ONE * 5.4, Color("1c1413"), 3.2, 1.0, "flat")
			fx.play(Fx.RING, to3(spot, 0.09), Vector2.ONE * 8.0, Color("ffb060"), 0.42, 0.0, "flat")
			fx.play(Fx.SPARK, to3(spot, 0.5), Vector2.ONE * 3.4, Color("ff9b45"), 0.18)
			for i: int in 3:
				var away: Vector2 = Vector2.from_angle(TAU * i / 3.0 + 0.5) * 1.5
				fx.play(Fx.SPIKES, to3(spot + away, 0.72), Vector2(1.9, 1.5), Color("a08468"), 0.75, 1.0, "up", 0.0, Vector3.ZERO, 0.0, 0.03 * i)
			_speed_lines(to3(spot, 0.6))
			_dust(spot, 12, 1.1, 2.6)
			sparks.debris(to3(spot, 0.2), EARTH, Quality.some(22), 7.5, 2.2, 0.9)
			fx.light(to3(spot, 1.2), Color("ffb070"), 6.0, 1.8, 0.2)
			camera.shake = 0.95
			_jolt(spot, 1.0)
			_startle()
			Sound.play("slam")
		"roar", "phase", "horn":
			for i: int in 3:
				fx.play(Fx.RING, to3(u.pos, 0.10), Vector2.ONE * (6.0 + i * 4.0), Color("f43f5e") if e["t"] == "roar" else Color("ff7a35"), 0.55, 0.0, "flat", 0.0, Vector3.ZERO, 0.0, i * 0.13)
			_speed_lines(to3(u.pos, 2.4), Color("ffd9d0"), 0.4, 0.55)
			camera.shake = 0.9
			_startle()
			if e["t"] == "phase":
				fx.play(Fx.GLOW, at, Vector2.ONE * 6.0, Color("ff5a3d", 0.7), 0.6)
				overlay.banner("%s has stopped being careful" % u.label, "bad")
			Sound.play("roar")
		"flare":
			orders_given += 1
			feelings.ordered()
			_all_answer()
			_flares.append({"at": to3(e["at"]), "t": InterferenceController.FLARE_TIME})
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * InterferenceController.FLARE_RADIUS * 2.2, Color("fbbf24"), 0.6, 0.0, "flat")
			fx.play(Fx.SPARK, to3(e["at"], 1.0), Vector2.ONE * 3.6, Color("ffe9a8"), 0.25)
			fx.light(to3(e["at"], 2.0), Color("fbbf24"), 9.0, 4.0, 1.2)
			sparks.burst(to3(e["at"], 0.3), Color("fbbf24"), 40, 6.5, 1.0, 5.0)
			Sound.play("flare")
		"arrow":
			orders_given += 1
			feelings.ordered()
			var way: Vector2 = (e["to"] as Vector2) - e["from"]
			for id: int in e.get("who", []):
				answer(id, true)
			for i: int in 4:
				fx.play(Fx.RING, to3((e["from"] as Vector2) + way * (0.25 + 0.25 * i), 0.08), Vector2.ONE * (0.9 + 0.35 * i), Color("38bdf8"), 0.45, 0.0, "flat", 0.0, Vector3.ZERO, 0.0, i * 0.07)
		"awaken", "fusion":
			fx.play(Fx.BEAM, to3(u.pos, 3.2), Vector2(1.8, 6.4), Color("fbbf24"), 1.3, 0.0, "up")
			fx.play(Fx.SPARKLE, to3(u.pos, 1.9), Vector2(2.4, 3.8), Color("ffe08a"), 1.6, 0.0, "up")
			fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * 6.0, Color("fbbf24"), 0.8, 0.0, "flat")
			_sigil(u.pos, Color("fbbf24"), 4.4, 1.6)
			fx.light(at, Color("fbbf24"), 8.0, 4.5, 1.2)
			_speed_lines(at, Color("fff0c0"), 0.4, 0.7)
			sparks.burst(at, Color("fbbf24"), Quality.some(40), 5.0, 1.1, 1.0)
			overlay.banner("%s: %s" % [u.label, e["name"]], "star")
			_bite(u.uid, Weight.LONG)
			Sound.play("fusion")
		"shatter":
			sparks.debris(at + way3(u.facing) * 0.5, STEEL, 20, 6.0, 1.7)
			fx.play(Fx.SPARK, at + way3(u.facing) * 0.5, Vector2.ONE * 2.2, Color("e6f2ff"), 0.22)
			overlay.banner("%s's weapon shatters" % u.label, "bad")
			_bite(u.uid, Weight.freeze(0.6))
			Sound.play("shatter")
		"spawn":
			if sim.time > 0.5:
				_dust(u.pos, 5, 0.9, 0.8)
		"ambush":
			overlay.banner("Behind them", "bad")
			camera.shake = 0.4
			_startle()
			Sound.play("ambush")
		"ambush_sprung":
			for id: int in e["uids"]:
				var a: CombatUnit = sim.unit(id)
				if a != null:
					fx.play(Fx.RING, to3(a.pos, 0.08), Vector2.ONE * 3.0, Color("38bdf8"), 0.5, 0.0, "flat")
		"rout":
			_dust(u.pos, 6, 0.9, 0.9)
			sparks.burst(at + Vector3(0, 0.8, 0), Color("a78bfa"), 5, 2.0, 0.5, 2.0)
		"ran":
			_fade[u.uid] = 0.0
			_dust(u.pos, 6, 0.9, 0.9)
		"alarm":
			overlay.banner({"body": "They found one of their own", "dawn": "Dawn. They are awake"}.get(e["why"], "They know"), "bad")
			_startle()
		"reserve":
			fx.play(Fx.BEAM, to3(e["at"], 2.2), Vector2(1.1, 4.4), Color("6fd3ff"), 0.9, 0.0, "up")
			fx.play(Fx.RING, to3(e["at"], 0.07), Vector2(2.4, 2.4), Color("6fd3ff"), 0.7, 0.0, "flat")
			Sound.play("portal")
		"turn":
			overlay.banner(str(e["line"]), "bad")
			Sound.play("ambush")
			_startle()
		"boss_throws", "boss_flings", "boss_sheds", "boss_open", "boss_kneels", "boss_hunts", "boss_asks_duel":
			if _ways != null:
				_ways.happens(e)
		"stroke":
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * 9.0, Color("f43f5e"), 0.9, 0.0, "flat")
			fx.play(Fx.RING, to3(e["at"], 1.6), Vector2.ONE * 3.0, Color("ffd45e"), 0.5, 0.0)
			camera.shake = maxf(camera.shake, 0.3)
			Sound.play("bell")
			if _twist != null:
				_twist.strikes()
		"fell_in":
			var down: CombatUnit = sim.unit(e["uid"])
			_dust(down.pos, 10, 1.1, 1.4)
			camera.shake = maxf(camera.shake, 0.4)
			Sound.play("slam")
		"astray":
			fx.play(Fx.SMOKE, to3(e["at"], 0.9), Vector2(1.2, 0.3), Color("e8ecf0", 0.6), 0.4, 0.0, "face", 0.0, Vector3(5, 0.4, 0), 0.4)
			weight.plant(sim, e["at"], e["way"], 1.5)
		"turned":
			Sound.play("chime")
			overlay.banner(str(e["line"]), "good")
		"overrun":
			overlay.banner("Reinforcements. Get them out", "bad")
		"portal":
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * 6.0, Color("34d399"), 0.8, 0.0, "flat")
			_sigil(e["at"], Color("34d399"), 5.4, 1.8)
			fx.light(to3(e["at"], 1.5), Color("34d399"), 9.0, 4.0, 0.8)
			overlay.banner("Four seconds", "portal")
			Sound.play("portal")
		"taken":
			_fade[u.uid] = 0.0
			_dust(u.pos, 12, 1.4, 1.4)
			overlay.banner("%s is dragged off" % u.label, "grave")
			camera.shake = 0.4
			Sound.play("slam")
		"escape":
			_fade[u.uid] = 0.0
			fx.play(Fx.SPARKLE, to3(u.pos, 1.3), Vector2(1.4, 2.6), Color("34d399"), 0.7, 0.0, "up")
			sparks.burst(at, Color("34d399"), 14, 3.0, 0.6, 0.0)
		"scavenge", "pickup":
			fx.play(Fx.SPARKLE, to3(u.pos, 1.0), Vector2(1.2, 2.0), Color("e6edf3"), 0.6, 0.0, "up")
		"shop":
			_drop_crate(e["at"])
		"barricade":
			_dust(e["at"], 8, 1.1, 1.3)
			camera.shake = maxf(camera.shake, 0.3)
		"structure_hit":
			var s: Dictionary = _structure(e["id"])
			if not s.is_empty():
				var wooden: bool = s["kind"] in ["barricade", "gate", "wagon"]
				sparks.debris(to3(s["pos"], 0.8), WOOD if wooden else STEEL, 4, 3.4, 1.4, 0.4)
				Sound.play("thud" if wooden else "block")
		"mend":
			var s: Dictionary = _structure(e["id"])
			if not s.is_empty():
				sparks.debris(to3(s["pos"], 0.8), WOOD, 2, 1.8, 1.0, 0.25)
				Sound.play("plant")
		"structure_down":
			var s: Dictionary = _structure(e["id"])
			if not s.is_empty():
				sparks.debris(to3(s["pos"], 0.6), WOOD, 26, 6.0, 3.0, 0.9)
				_dust(s["pos"], 10, 1.4, 1.8)
				camera.shake = 0.7
				_jolt(s["pos"], 0.9)
				Sound.play("slam")
		"gust":
			if bool(e["on"]):
				camera.shake = maxf(camera.shake, 0.12)
				Sound.play("whiff", 2.0)
		"relight":
			fx.play(Fx.BLAST, to3(e["at"], 0.8), Vector2.ONE * 2.2, Color("ff8a2e"), 0.5, 1.0, "face", 0.0, Vector3(0, 0.8, 0))
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * 5.6, Color("ffb45c"), 0.5, 0.0, "flat")
			fx.light(to3(e["at"], 1.2), Color("ff9a3d"), 6.0, 2.6, 0.5)
			Sound.play("plant")
		"camp":
			fx.play(Fx.BLAST, to3(e["at"], 0.6), Vector2.ONE * 1.6, Color("ff8a2e"), 0.5, 1.0, "face", 0.0, Vector3(0, 0.6, 0))
			Sound.play("plant")
		"ground":
			var wide: float = float(e["radius"])
			if e["kind"] == "grass":
				fx.play(Fx.BLAST, to3(e["at"], 0.8), Vector2.ONE * wide * 1.6, Color("ff8a2e"), 0.6, 1.0, "face", 0.0, Vector3(0, 0.8, 0))
				fx.light(to3(e["at"], 1.2), Color("ff9a3d"), 6.0, 2.6, 0.5)
				Sound.play("plant")
			else:
				var ice: bool = e["kind"] == "ice"
				_dust(e["at"], 18, wide, 2.2, WinterView.SNOW if ice else Color("a89a86"))
				sparks.debris(to3(e["at"], 0.6), ([WinterView.SNOW, Color("9cb4cc")] as Array[Color]) if ice else ([Color("8a7d6c"), Color("6b6055")] as Array[Color]), 26, 5.0, 3.0, 0.7)
				camera.shake = maxf(camera.shake, 0.55)
				Sound.play("slam")
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * wide * 2.2, Color("ffd45e"), 0.6, 0.0, "flat")
		"surprise":
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * 6.0, Color("ffd45e"), 1.2, 0.0, "flat")
			Sound.play("chime")
		"wayback":
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * 6.0, Color("34d399"), 1.2, 0.0, "flat")
			Sound.play("chime")
		"camp_out":
			_dust(e["at"], 7, 1.0, 0.9, Color("7c8490"))
			fx.play(Fx.SMOKE, to3(e["at"], 0.5), Vector2.ONE * 1.2, Color("6c7480", 0.6), 2.4, 0.9, "face", 0.0, Vector3(0.2, 0.9, 0), 1.2)
		"snuff":
			_dust(e["at"], 7, 1.1, 0.9, Color("7c8490"))
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * 5.6, COLD, 0.6, 0.0, "flat")
			Sound.play("sting", -2.0)
		"spark":
			fx.play(Fx.SPARKLE, at, Vector2(1.2, 1.8), Color("ff9a3d"), 0.5, 0.0, "up")
		"burrow", "emerge":
			_dust(e["at"], 11, 1.3, 1.5, WinterView.SNOW)
			sparks.debris(to3(e["at"], 0.4), [WinterView.SNOW, Color("c4d4e4"), Color("9cb4cc")], 14, 5.0, 2.2, 0.5)
			camera.shake = maxf(camera.shake, 0.22)
			Sound.play("smash", -2.0)
		"vanish":
			_dust(e["at"], 12, 1.7, 1.8, WinterView.SNOW)
			Sound.play("whiff")
		"clad", "refreeze":
			fx.play(Fx.SPIKES, to3(u.pos, 1.0), Vector2(2.4, 2.0) * (1.6 if u.boss else 1.0), Color("7cc4ee"), 0.7, 0.0, "up")
			fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * 2.6, COLD, 0.4, 0.0, "flat")
			if e.has("from"):                # whose hands it came from
				fx.play(Fx.SPARKLE, shown_position(int(e["from"])) + Vector3(0, 1.4, 0), Vector2(1.4, 2.0), COLD, 0.6, 0.0, "up")
			Sound.play("block")
		"slide":
			var way: Vector2 = u.pos - (e["from"] as Vector2)
			_dust((e["from"] as Vector2) + way * 0.5, 3, 0.7, 0.6, Color("cfe6f4"))
		"hazard" when str(e["kind"]) == "frost":
			fx.play(Fx.SPARKLE, to3(e["at"], 1.2), Vector2(1.2, 2.0), COLD, 0.6, 0.0, "up")
		"hazard":
			if str(e["kind"]) == "fire":
				fx.play(Fx.GLOW, to3(e["at"], 0.6), Vector2.ONE * 2.6, Color("ff7a35"), 0.5)
			else:
				_dust(e["at"], 5, 1.4, 1.2, Color("8fa07a"))



# ------------------------------------------------------------------ camera

## Fits everyone who matters between the top bar and the squad cards, and no closer than faces need.
## The player moved the view: it stays there for a while and then goes back to the squad.
func pan_by(ground: Vector3) -> void:
	_looked = _age
	pan_offset = (pan_offset + ground).clamp(Vector3(-14.0, 0.0, -9.0), Vector3(14.0, 0.0, 9.0))


## Whether a point of the screen is at one of those who take orders.
## The enemy under a finger, when it is nearer to them than to anybody of the squad, or null.
func foe_at(screen: Vector2, reach: float) -> CombatUnit:
	var foes: int = 0 if sim.mock_side == "monsters" else 1
	var best: CombatUnit = null
	var near: float = reach
	var ours: float = INF
	for u: CombatUnit in sim.units:
		if not u.active() or u.hidden or u.team == foes and not _lit(to3(u.pos)):
			continue
		var feet: Vector2 = camera.unproject_position(to3(u.last_pos.lerp(u.pos, 0.5)))
		var top: Vector2 = camera.unproject_position(to3(u.pos, 1.9))
		var d: float = Geometry2D.get_closest_point_to_segment(screen, feet, top).distance_to(screen)
		if u.team != foes:
			ours = minf(ours, d)
		elif d < near:
			near = d
			best = u
	return best if best != null and near < ours else null


func on_squad(screen: Vector2, reach: float) -> bool:
	for u: CombatUnit in sim.living(1 if sim.mock_side == "monsters" else 0):
		var feet: Vector2 = camera.unproject_position(to3(u.last_pos.lerp(u.pos, 0.5)))
		var head: Vector2 = camera.unproject_position(to3(u.pos, 1.9))
		if Geometry2D.get_closest_point_to_segment(screen, feet, head).distance_to(screen) < reach:
			return true
	return false


const CLOSE: float = 8.5              # metres from two people when one sees the other fall
const LOW: float = 24.0               # and how steep: nearly as they stand themselves


## Low and close, both of them in the picture, the one who falls nearer the middle.
func _aim_beside() -> void:
	var friend: CombatUnit = sim.unit(beside[0])
	var lost: CombatUnit = sim.unit(beside[1])
	var at: Vector2 = lost.pos.lerp(friend.pos, 0.35)
	camera.min_distance = 5.0
	camera.goal_focus = to3(at, 1.0)
	camera.goal_distance = clampf(CLOSE + absf(friend.pos.x - lost.pos.x) * 0.9, CLOSE, 16.0)
	if camera.pitch != LOW:
		camera.pitch = LOW
		people.fit_to_pitch(LOW)


func leave_beside() -> void:
	beside = []
	camera.min_distance = 13.0
	camera.pitch = MasterCamera.PITCH
	people.fit_to_pitch(MasterCamera.PITCH)


func _aim_camera(delta: float) -> void:
	if not beside.is_empty():
		_aim_beside()
		return
	var squad: Array[CombatUnit] = sim.living(0)
	if squad.is_empty():
		return
	if delta > 0.0 and _look_over(delta):
		return
	if delta > 0.0 and _ways != null and _ways.entering():       # it is looked at first
		var it: CombatUnit = _ways.him()
		camera.limits = roam(sim.bp.size, ENTERS, tan(deg_to_rad(camera.fov / 2.0)), 1.6)
		camera.goal_focus = camera.goal_focus.lerp(to3(it.pos, 1.2), 1.0 - exp(-delta * 3.0))
		camera.goal_distance = lerpf(camera.goal_distance, ENTERS, 1.0 - exp(-delta * 2.6))
		_set_distance = camera.goal_distance
		return
	if _age - _looked > LOOKS_FOR:
		pan_offset *= exp(-delta * 1.2)
	if _set_distance > 0.0 and absf(camera.goal_distance - _set_distance) > 0.01:
		_zoom = clampf(_zoom * camera.goal_distance / _set_distance, PINCH.x, PINCH.y)       # the player pinched
	# Everything is measured across the view: x as it is, y downward as the tilted camera sees it, so that
	# somebody's head counts as much as their feet and the boss's horns stay out from under his own health bar.
	var tilt: float = sin(deg_to_rad(MasterCamera.PITCH))
	var boss: bool = sim.the_boss() != null
	var box: Rect2 = _on_view(squad[0], tilt)
	for u: CombatUnit in squad:
		box = box.merge(_on_view(u, tilt))
	var own: Rect2 = box
	for m: CombatUnit in sim.living(1):
		var away: float = INF
		for u: CombatUnit in squad:
			away = minf(away, m.pos.distance_to(u.pos))
		if away < 6.0 or m.boss:
			box = box.merge(_on_view(m, tilt))
		elif away < 12.0:
			box = box.expand(own.get_center() + (Vector2(m.pos.x, m.pos.y * tilt) - own.get_center()).normalized() * 5.0)
	if sim.living(1).is_empty():
		var ahead: Vector2 = Vector2(5.0, 0.0)
		if Explore.on(sim):              # towards where they are going
			var to: Vector2 = Explore.heading(sim)
			ahead = Vector2(to.x, to.y * tilt).limit_length(5.0)
		box = box.expand(own.get_center() + ahead)
	for t: Dictionary in sim.telegraphs:
		box = box.expand(Vector2((t["at"] as Vector2).x, (t["at"] as Vector2).y * tilt))
	var shape: Vector2 = get_viewport().get_visible_rect().size
	var half: float = tan(deg_to_rad(camera.fov / 2.0))
	if salin != null:                    # a shadow has to be seen before its body moves, so not under the orders on the right
		var orders: float = (ORDERS_WIDE + side_room) / shape.y * 2.0 * half * clampf(camera.goal_distance, NEAREST, FARTHEST)
		var seen: Array = SalinShadows.places(sim).map(func(s: Dictionary) -> Vector2: return s["shown"])
		var mark: CombatUnit = sim.unit(int((SalinFight.state(sim).get("now", {}) as Dictionary).get("target", -1)))
		if mark != null and mark.active():       # and what they do it to
			seen.append(mark.pos)
		for p: Vector2 in seen:
			var stands: Vector2 = Vector2(p.x, p.y * tilt)
			box = box.merge(Rect2(stands - Vector2(0.6, TALL), Vector2(1.2 + orders, TALL)))
	# Top and bottom of the free part of the screen, as shares of its height
	var top: float = ((TOP_ROOM_BOSS if boss else TOP_ROOM) + hint_room + head_room) / shape.y
	var bottom: float = 1.0 - (SquadCard.TALL + 24.0 + foot_room + keys_room) / shape.y
	var wide: float = (box.size.x / 2.0 + 1.3) / (half * shape.x / shape.y * 0.90)
	var deep: float = (box.size.y / 2.0 + 0.35) / (half * (bottom - top))
	var distance: float = clampf(maxf(wide, deep) * WIDER, NEAREST + (1.6 if boss else 0.0), (FARTHEST + (4.0 if boss else 0.0)) * (UPRIGHT_FAR if shape.y > shape.x else 1.0)) * _zoom
	distance = clampf(distance, camera.min_distance, camera.max_distance)
	var middle: float = (0.5 - (top + bottom) / 2.0) * 2.0 * half * distance
	camera.limits = roam(sim.bp.size, distance, half, shape.x / shape.y)
	var p: Vector3 = Vector3(box.get_center().x, 0.0, (box.get_center().y + middle) / tilt) + pan_offset
	p.x = clampf(p.x, camera.limits.position.x, camera.limits.end.x)
	p.z = clampf(p.z, camera.limits.position.y, camera.limits.end.y)
	p.y = to3(own.get_center() / Vector2(1.0, tilt)).y * 0.8
	# Slow to change its mind: the frame should breathe with the fight, not chase it
	var k: float = 1.0 if delta <= 0.0 else 1.0 - exp(-delta * 1.6)
	camera.goal_focus = camera.goal_focus.lerp(p, 1.0 if delta <= 0.0 else 1.0 - exp(-delta * 3.2))
	camera.goal_distance = clampf(lerpf(camera.goal_distance, distance, k), camera.min_distance, camera.max_distance)
	_set_distance = camera.goal_distance


# ------------------------------------------------------------------ before they move

const ENTERS: float = 15.0            # metres from a boss while it is looked at
const PLAN_FOR: float = 1.1           # seconds the fight stands while the plan is read over the leader
const LOOK_FOR: float = 2.8           # and while the field is looked over, the first time on a kind of floor
const PLANS: Dictionary = {"loose": "Loose", "line": "Line", "wedge": "Wedge", "column": "Column"}
var plan_word: String = ""
var looking: float = 0.0              # seconds left of the look
var _look_from: Vector3


## Called once when a fight is opened that has not begun. look: whether the field may be looked over first.
func before_the_start(look: bool) -> void:
	if sim.ticks > 0 or sim.mock:
		return
	plan_word = str(PLANS.get(str(sim.plan.get("formation", "loose")), ""))
	GameState.standing = PLAN_FOR
	if look and first_of_kind(sim.bp.biome_type):
		looking = LOOK_FOR
		GameState.standing = LOOK_FOR + PLAN_FOR
		var far: Vector2 = Vector2.ZERO
		for m: CombatUnit in sim.living(1):
			far = m.pos if m.pos.distance_to(sim.living(0)[0].pos) > far.distance_to(sim.living(0)[0].pos) or far == Vector2.ZERO else far
		if far == Vector2.ZERO or far.distance_to(sim.living(0)[0].pos) < 10.0:
			far = Vector2(sim.bp.size.x - 6.0, sim.bp.size.y * 0.5)
		_look_from = to3(far)


## Whether this kind of floor has not been looked over on this device. Asking marks it as seen.
static func first_of_kind(kind: String) -> bool:
	var c: ConfigFile = ConfigFile.new()
	c.load(Sound.settings_path)
	var seen: PackedStringArray = c.get_value("client", "seen_floors", PackedStringArray())
	if seen.has(kind):
		return false
	seen.append(kind)
	c.set_value("client", "seen_floors", seen)
	c.save(Sound.settings_path)
	return true


func stop_looking() -> void:
	if looking > 0.0:
		looking = 0.0
		GameState.standing = minf(GameState.standing, PLAN_FOR)


## The camera goes from the far end of the field back to the squad, high up. True while it does.
func _look_over(delta: float) -> bool:
	if looking <= 0.0:
		return false
	looking = maxf(0.0, looking - delta)
	var home: Vector3 = to3(sim.living(0)[0].pos)
	var how: float = smoothstep(0.15, 0.9, 1.0 - looking / LOOK_FOR)
	camera.limits = roam(sim.bp.size, LOOK_HIGH, tan(deg_to_rad(camera.fov / 2.0)), get_viewport().get_visible_rect().size.aspect())
	var at: Vector3 = _look_from.lerp(home, how)
	at.x = clampf(at.x, camera.limits.position.x, camera.limits.end.x)
	at.z = clampf(at.z, camera.limits.position.y, camera.limits.end.y)
	camera.goal_focus = at
	camera.goal_distance = clampf(LOOK_HIGH, camera.min_distance, camera.max_distance)
	return true


const LOOK_HIGH: float = 34.0


## Where the camera may look so that every corner of the picture still shows ground that was built. The farther away it
## stands, the closer to the middle of the field it stays.
static func roam(field: Vector2, distance: float, half: float, aspect: float) -> Rect2:
	var pitch: float = deg_to_rad(MasterCamera.PITCH)
	var lens: float = atan(half)
	var high: float = distance * sin(pitch)
	var back: float = distance * cos(pitch)
	var up: float = high / tan(pitch - lens) - back               # ground seen beyond the middle, and before it
	var down: float = back - high / tan(pitch + lens)
	var across: float = high / sin(pitch - lens) * cos(lens) * half * aspect
	var m: Vector4 = ArenaSet.MARGIN
	var x: Vector2 = _between(maxf(4.0, across - m.x), minf(field.x - 4.0, field.x + m.z - across))
	var z: Vector2 = _between(maxf(minf(field.y * 0.5 - 4.6, 6.0), up - m.y), minf(field.y + 2.6, field.y + m.w - down))
	return Rect2(x.x, z.x, x.y - x.x, z.y - z.x)


static func _between(low: float, high: float) -> Vector2:
	return Vector2(low, high) if low <= high else Vector2.ONE * (low + high) * 0.5


## The place somebody takes up in the picture, from the feet to the name over the head.
static func _on_view(u: CombatUnit, tilt: float) -> Rect2:
	var side: float = 1.7 if u.boss else 0.5
	var tall: float = TALL_BOSS if u.boss else TALL
	return Rect2(u.pos.x - side, u.pos.y * tilt - tall, side * 2.0, tall)


## How much of somebody is hidden behind the enemies in front, 0 to 1. Friends are nudged apart instead (_spread).
func _hidden_part(u: CombatUnit) -> float:
	var worst: float = 0.0
	for v: CombatUnit in sim.units:
		if v.team == u.team or not v.active() or v.pos.y <= u.pos.y + 0.01:
			continue
		var tall: float = 4.4 if v.boss else 1.65
		var side: float = 1.35 if v.boss else 0.40
		var up: float = clampf((tall - (v.pos.y - u.pos.y) * 0.77) / 2.1, 0.0, 1.0)
		var across: float = clampf((side + 0.40 - absf(shown_position(v.uid).x - shown_position(u.uid).x)) / 0.80, 0.0, 1.0)
		worst = maxf(worst, up * across)
	return worst


## 1 while the boss stands in front of one of the squad. He goes dim then, so that whoever is behind him stands out.
func _boss_hides() -> float:
	var b: CombatUnit = sim.the_boss()
	if b == null or not b.active():
		return 0.0
	for u: CombatUnit in sim.living(0):
		if b.pos.y > u.pos.y and b.pos.y - u.pos.y < 3.6 and absf(b.pos.x - u.pos.x) < 1.5:
			return 1.0
	return 0.0


## Bodies are a metre wide with their coats and elbows, and the rules only keep 40 centimetres between them. So the
## picture, and only the picture, steps people sideways until nobody covers a whole other person. {uid: metres}
## was: the steps drawn now. They decide who goes left and who goes right, so two people never swap back and forth.
static func side_steps(units: Array[CombatUnit], was: Dictionary = {}) -> Dictionary:
	var all: Array[CombatUnit] = []
	var x: PackedFloat32Array = []
	for u: CombatUnit in units:
		if u.active() and not u.boss and not u.hidden:
			all.append(u)
			x.append(u.pos.x)
	for round_no: int in 10:
		for i: int in all.size():
			for j: int in range(i + 1, all.size()):
				var a: CombatUnit = all[i]
				var b: CombatUnit = all[j]
				var deep: float = absf(a.pos.y - b.pos.y)
				if deep >= DEEP.y:
					continue
				var room: float = (WIDE_OWN if a.team == 0 else WIDE_FOE) if a.team == b.team else WIDE_MIXED
				room *= 1.0 - smoothstep(DEEP.x, DEEP.y, deep)
				var order: float = a.pos.x + float(was.get(a.uid, 0.0)) * 0.5 - b.pos.x - float(was.get(b.uid, 0.0)) * 0.5
				var side: float = signf(order) if absf(order) > 0.04 else (1.0 if a.uid < b.uid else -1.0)
				var short: float = room - side * (x[i] - x[j])
				if short <= 0.0:
					continue
				# Of two enemies in contact the goblin gives way: the squad is what people watch
				var share: float = 0.5 if a.team == b.team else 0.3 if a.team == 0 else 0.7
				x[i] = clampf(x[i] + side * short * share * 0.6, a.pos.x - STEP_MAX, a.pos.x + STEP_MAX)
				x[j] = clampf(x[j] - side * short * (1.0 - share) * 0.6, b.pos.x - STEP_MAX, b.pos.x + STEP_MAX)
	var out: Dictionary = {}
	for i: int in all.size():
		out[all[i].uid] = x[i] - all[i].pos.x
	return out


func _spread(delta: float) -> void:
	var want: Dictionary = side_steps(sim.units, _aside)
	for id: int in want:
		var now: float = float(_aside.get(id, 0.0))
		_aside[id] = lerpf(now, float(want[id]), 1.0 - exp(-delta * 5.0)) if _aside.has(id) else float(want[id])
	var clear: Dictionary = bodies_apart(sim.units, _alone)
	for id: int in clear:
		_apart[id] = (_apart.get(id, Vector2.ZERO) as Vector2).lerp(clear[id], 1.0 - exp(-delta * 12.0))
	_alone.clear()


## Nobody stands in anybody else, also not in the middle of a step into a blow, which the rules know nothing of. Whoever strikes goes where
## they strike; the one beside them makes room. {uid: metres over the ground}
static func bodies_apart(units: Array[CombatUnit], meant: Dictionary) -> Dictionary:
	var all: Array[CombatUnit] = []
	var at: PackedVector2Array = []
	var wide: PackedFloat32Array = []
	var busy: PackedFloat32Array = []
	for u: CombatUnit in units:
		if u.active() and not u.hidden and meant.has(u.uid):
			all.append(u)
			at.append(Vector2(meant[u.uid].x, meant[u.uid].z))
			wide.append(maxf(BODY_WIDE, u.radius * 0.8) + (SHIELD_WIDE if u.hero != null and str(u.hero.visual.get("off", "")).begins_with("off_") else 0.0))
			busy.append(4.0 if u.boss else 3.0 if u.state in ["attack", "weapon_swing"] else 1.0)
	var start: PackedVector2Array = at.duplicate()
	for round_no: int in 6:
		for i: int in all.size():
			for j: int in range(i + 1, all.size()):
				var off: Vector2 = at[i] - at[j]
				var short: float = wide[i] + wide[j] - off.length()
				if short <= 0.0:
					continue
				var way: Vector2 = off.normalized() if off.length() > 0.02 else Vector2(0, 1 if all[i].uid < all[j].uid else -1)
				var share: float = busy[j] / (busy[i] + busy[j])
				at[i] = start[i] + (at[i] + way * short * share - start[i]).limit_length(APART_MAX)
				at[j] = start[j] + (at[j] - way * short * (1.0 - share) - start[j]).limit_length(APART_MAX)
	var out: Dictionary = {}
	for i: int in all.size():
		out[all[i].uid] = at[i] - start[i]
	return out


func shown_position(uid: int) -> Vector3:
	return _shown.get(uid, Vector3.ZERO)


## Interface units one metre across the view takes at this point.
func metre(at: Vector3) -> float:
	var deep: float = maxf(1.0, (at - camera.global_position).dot(-camera.global_basis.z))
	return get_viewport().get_visible_rect().size.y / (2.0 * tan(deg_to_rad(camera.fov / 2.0)) * deep)


## Above the hair, in interface units.
func head(u: CombatUnit) -> Vector2:
	return camera.unproject_position(shown_position(u.uid) + Vector3(0, HEAD_TOP if u.team == 0 else float(MonsterFactory.row(u.kind)["tall"]) * MasterCamera.SHORTER if MonsterFactory.row(u.kind).has("tall") else HEAD_TOP_FOE, 0))


## The part of the screen a face takes. Nothing is written there.
func face(u: CombatUnit) -> Rect2:
	var m: float = metre(shown_position(u.uid))
	return Rect2(head(u) + Vector2(-0.20, 0.03) * m, Vector2(0.40, 0.42) * m)


## Where the interface may draw each unit's plate (health bar, for the squad with the name above it), so that no plate
## covers another, a face, or anything in blocked. names: how wide each hero's name is, {uid: width}.
## {uid: {"rect": Rect2, "at": middle of the bar, "anchor": above the head, "moved": bool, "named": bool}}
## Those nearest the camera choose first and keep the place over their own head. A name with no room is left out, and an
## enemy's bar too; the squad cards still have the numbers.
func plates(names: Dictionary = {}, blocked: Array[Rect2] = []) -> Dictionary:
	var out: Dictionary = {}
	var taken: Array[Rect2] = blocked.duplicate()
	var faces: Dictionary = {}
	var order: Array[CombatUnit] = []
	for u: CombatUnit in sim.units:
		if u.active() and not u.boss and not u.hidden:
			if u.team == 0:
				faces[u.uid] = face(u)
			if u.team == 0 or u.hp < u.max_hp:
				order.append(u)
	order.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return a.team < b.team or (a.team == b.team and a.pos.y > b.pos.y))
	for u: CombatUnit in order:
		var top: Vector2 = head(u)
		var named: bool = u.team == 0
		var s: Vector2 = Vector2(maxf(PLATE.x, float(names.get(u.uid, 0.0))), PLATE.y) if named else PLATE_FOE
		var pick: int = _place_plate(u.uid, top, s, taken, faces)
		if pick < 0 and named:
			named = false
			s = Vector2(PLATE.x, 7)
			pick = _place_plate(u.uid, top, s, taken, faces)
		if pick < 0:
			_plate_at.erase(u.uid)
			if u.team == 1:
				continue
			pick = 0
		var off: Vector2 = _plate_spot(pick, s)
		var was: Dictionary = _plate_at.get(u.uid, {})
		if not was.is_empty() and int(was["for"]) == Engine.get_process_frames():
			off = was["off"]
		elif not was.is_empty():
			off = (was["off"] as Vector2).lerp(off, 1.0 - exp(-get_process_delta_time() * 14.0))
		_plate_at[u.uid] = {"pick": pick, "off": off, "for": Engine.get_process_frames()}
		var r: Rect2 = Rect2(top + off - Vector2(s.x / 2.0, s.y), s)
		taken.append(Rect2(top + _plate_spot(pick, s) - Vector2(s.x / 2.0, s.y), s).grow(1.0))
		out[u.uid] = {"rect": r, "at": Vector2(r.get_center().x, r.end.y - 3.5), "anchor": top, "moved": off.length() > 9.0, "named": named}
	return out


## The places a plate tries, nearest first, as its lower middle seen from the top of the head.
static func _plate_spot(i: int, s: Vector2) -> Vector2:
	var side: float = s.x * 0.5 + 5.0
	return [Vector2(0, -2), Vector2(-side * 0.6, -2), Vector2(side * 0.6, -2), Vector2(0, -2 - s.y), Vector2(-side, -2 - s.y * 0.5), Vector2(side, -2 - s.y * 0.5),
		Vector2(-side * 0.7, -4 - s.y), Vector2(side * 0.7, -4 - s.y), Vector2(0, -6 - s.y * 2.0)][i]


func _place_plate(uid: int, top: Vector2, s: Vector2, taken: Array[Rect2], faces: Dictionary) -> int:
	var last: int = int((_plate_at.get(uid, {"pick": 0}) as Dictionary)["pick"])
	var tries: Array[int] = [0, last, 1, 2, 3, 4, 5, 6, 7, 8]
	for n: int in tries.size():
		var i: int = tries[n]
		var r: Rect2 = Rect2(top + _plate_spot(i, s) - Vector2(s.x / 2.0, s.y), s)
		if n == 0 and last != 0:
			r = r.grow(5.0)              # it only goes home once there is clearly room again
		var free: bool = true
		for o: Rect2 in taken:
			free = free and not o.intersects(r)
		for id: int in faces:
			free = free and (id == uid or not (faces[id] as Rect2).intersects(r))
		if free:
			return i
	return -1


# ------------------------------------------------------------------ every frame

## The fire they sit around, and its light on the ground.
## The place where they sat last time, with everything that has been brought there since. Cold until they light it, see Trodden.
func _old_camp(c: Dictionary) -> void:
	if _built.has("old_camp"):
		return
	var at: Vector3 = to3(c["at"])
	var things: Array = [["campfire", 0.7, Vector3.ZERO, 0.0]]
	for what: String in c["has"]:
		match what:
			"fence":
				things.append(["fence", 3.6, Vector3.ZERO, 0.0])
			"beds":
				things.append_array([["bed", 1.0, Vector3(-2.5, 0, -0.9), 0.35], ["bed", 1.0, Vector3(2.5, 0, -1.0), -0.3]])
			"kettle":
				things.append(["kettle", 1.0, Vector3.ZERO, 0.0])
			"bell":
				things.append(["tins", 1.5, Vector3(0, 0, 3.3), 0.06])
	for t: Array in things:
		var kit: ArenaKit = ArenaKit.new()
		ArenaThings.build(kit, t[0], t[1])
		var n: MeshInstance3D = kit.node()
		n.material_override = place.prop_material()
		n.position = at + t[2]
		n.rotation.y = t[3]
		add_child(n)
		_built["old_camp" if t[0] == "campfire" else "old_camp%d" % _built.size()] = n


func _campfire(c: Dictionary) -> void:
	var at: Vector3 = to3(c["at"])
	var beat: float = 1.0 + 0.08 * sin(sim.time * 11.0)
	if not _built.has("campfire") and not (_built.has("old_camp") and c.has("has")):
		var kit: ArenaKit = ArenaKit.new()
		ArenaThings.build(kit, "campfire", 0.7)
		var n: MeshInstance3D = kit.node()
		n.material_override = place.prop_material()
		n.position = at
		add_child(n)
		_built["campfire"] = n
	marks.disc(at, 2.2, Color(WinterView.WARM, 0.5), 5)
	fx.hold(Fx.GLOW, at + Vector3(0, 0.10, 0), Vector2.ONE * 5.2, Color("ff7a28", 0.14 * beat), 0.0, 0.0, "flat")
	fx.hold(Fx.GLOW, at + Vector3(0, 0.6, 0.05), Vector2.ONE * 3.6 * beat, Color("ff7a28", 0.3), 0.0)
	for i: int in 3:
		fx.hold(Fx.FLAME, at + Vector3((i - 1) * 0.3, 0.95 - 0.2 * absf(i - 1), 0.1), Vector2(1.2, (2.1 - 0.5 * absf(i - 1)) * beat), Color("ff7416"), 0.0, 1.0, "up", 0.0, fmod(0.3 + i * 0.37, 1.0))


func _process(delta: float) -> void:
	if sim == null:
		return
	land = sim.bp.land
	_age += delta
	if follow and sim.outcome == "":
		_aim_camera(delta)
	elif sim.outcome != "":
		_stay_with(delta)
	var pace: float = _pace()
	_since_tick += delta * GameState.fight_rate()
	# The haze starts behind the field at any zoom
	place.env.fog_depth_begin = camera.distance + 5.0
	place.env.fog_depth_end = camera.distance + 25.0
	_hushed = move_toward(_hushed, 1.0 if Above.on(sim) else 0.0, delta * 1.6)
	place.set_flicker((1.0 - 0.62 * _hushed) * (1.0 + 0.07 * sin(_age * 9.0) + 0.05 * sin(_age * 23.0)))
	if _scared >= 0.0 and _scared < 9.0:
		_scared += delta
		place.move_crows(_scared)
	place.set_focus(camera.focus, camera.distance)
	fx.begin(delta * pace)
	for l: Dictionary in _later.duplicate():
		l["left"] = float(l["left"]) - delta * pace
		if float(l["left"]) <= 0.0:
			_later.erase(l)
			(l["what"] as Callable).call()
	_ambient(delta * pace)
	_drains(delta)
	for s: Dictionary in snaps.duplicate():
		s["t"] = float(s["t"]) + delta * pace
		if float(s["t"]) > SNAP:
			snaps.erase(s)
	for h: Dictionary in _hops.duplicate():
		h["t"] = float(h["t"]) + delta * pace
		if float(h["t"]) > 0.5:
			_hops.erase(h)
	_draw_field(delta, pace)
	_mirror()
	if _black == null:
		_black = Silhouettes.new(sim, float(place.light["sun_energy"]))
	_black.draw(self, delta * pace)
	weight.draw(people, delta * pace)
	scars.draw(people, delta * pace)
	for uid: int in _lurches.keys():
		_lurches[uid] = float(_lurches[uid]) - delta * pace
		if _lurches[uid] <= 0.0:
			_lurches.erase(uid)
	var shots: Array[Dictionary] = _draw_shots()
	sparks.draw(delta * pace, shots)
	_draw_drops(delta)
	fx.finish(delta * pace)


## Whoever is left standing, when it is one and there were more: the picture stays with them a breath longer. null otherwise.
func last_one() -> CombatUnit:
	var ours: Array = sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 0 and u.hero != null)
	var up: Array = ours.filter(func(u: CombatUnit) -> bool: return u.active())
	return up[0] if up.size() == 1 and ours.size() > 1 else null


func _stay_with(delta: float) -> void:
	var u: CombatUnit = last_one()
	if u == null or not UiKit.motion:
		return
	var far: float = 1.0 - exp(-1.6 * delta)
	camera.goal_focus = camera.goal_focus.lerp(_shown.get(u.uid, to3(u.pos)), far)
	camera.goal_distance = lerpf(camera.goal_distance, maxf(camera.min_distance, camera.goal_distance * 0.72), far * 0.5)


## The colour goes out of the picture while somebody of ours is a blow away from the end, and comes back with them.
func _drains(delta: float) -> void:
	if _full < 0.0:
		_full = place.env.adjustment_saturation
	var worst: float = 1.0
	if sim.outcome == "":
		for u: CombatUnit in sim.units:
			if u.team == 0 and u.hero != null and u.active():
				worst = minf(worst, u.hp / maxf(1.0, u.max_hp))
	_drained = move_toward(_drained, smoothstep(0.22, 0.04, worst), delta * 0.9)
	place.env.adjustment_saturation = _full * (1.0 - 0.55 * _drained)


## Breath in the cold, a small cloud for each of them in their own time; quicker when they have run.
func _smokes(u: CombatUnit, at: Vector3, delta: float) -> void:
	var left: float = float(_clouds.get(u.uid, randf() * 2.5)) - delta
	if left <= 0.0:
		left = lerpf(1.1, 3.0, clampf(u.wind / 100.0, 0.0, 1.0)) * randf_range(0.85, 1.15)
		var way: Vector3 = way3(u.facing.normalized())
		var big: float = 1.0 if not u.boss else 2.2
		fx.play(Fx.SMOKE, at + people.chin(LiveFigures.kind_of(_layers(u))) * grown(u) + way * 0.22 * big, Vector2.ONE * 0.16 * big, Color("dfe8ee", 0.5), 1.1, 0.35, "face", 0.0, way * 0.55 + Vector3(0, 0.22, 0), 2.2)
	_clouds[u.uid] = left


## Who shows none: whoever is not warm, and beasts, whose mouths are somewhere else on them.
static func _unbreathing(u: CombatUnit) -> bool:
	return u.hero == null and (u.kind.begins_with("drowned") or not (MonsterFactory.row(u.kind).get("layers", []) as Array).any(func(l: String) -> bool: return l.begins_with("head_")))


func _ambient(delta: float) -> void:
	for i: int in place.fires.size():
		var f: Dictionary = place.fires[i]
		var at: Vector3 = f["at"]
		if absf(at.x - camera.focus.x) > 19.0 or not _lit(at):
			continue
		var s: float = f["size"]
		var beat: float = 1.0 + 0.08 * sin(_age * 11.0 + i * 2.0)
		fx.hold(Fx.GLOW, at + Vector3(0, s * 0.5, 0.05), Vector2.ONE * s * 4.4 * beat, Color("ff8a3a", 0.42), 0.0)
		fx.hold(Fx.FLAME, at + Vector3(0, s * 0.72, 0.1), Vector2(s * 1.05, s * 1.75 * beat), Color("ff8126"), 0.0, 0.75, "up", 0.0, fmod(i * 0.37, 1.0))
	_breath += delta
	if _breath < 0.16:
		return
	_breath = 0.0
	if not place.fires.is_empty():
		var f: Dictionary = place.fires[randi() % place.fires.size()]
		if absf((f["at"] as Vector3).x - camera.focus.x) < 18.0 and _lit(f["at"]):
			sparks.ember((f["at"] as Vector3) + Vector3(0, 0.4, 0))
	if randf() < 0.35 and not place.smoke_from.is_empty():
		var from: Vector3 = place.smoke_from[randi() % place.smoke_from.size()]
		fx.play(Fx.SMOKE, from, Vector2.ONE * randf_range(0.8, 1.3), Color("5b5660", 0.55), 2.6, 0.9, "face", 0.0, Vector3(0.35, 1.0, -0.1), 1.6)
	for u: CombatUnit in sim.units:
		if u.active() and u.state == "walk" and randf() < 0.30:
			fx.play(Fx.SMOKE, to3(u.pos, 0.14), Vector2.ONE * (0.45 if not u.boss else 1.0), Color("9a8468", 0.55), 0.45, 0.8, "face", 0.0, Vector3(-u.facing.x * 0.4, 0.3, 0), 0.6)


## Whether a fire can be seen: not where nobody has looked.
func _lit(at: Vector3) -> bool:
	return place.unseen == null or place.unseen.at(Vector2(at.x, at.z)) > 0.4


## The gate everybody has to reach, or the ground they hold until the bell.
func _new_goal() -> void:
	var gate: bool = Turn.on(sim, "gate")
	var at: Vector3 = to3(Turn.ground(sim))
	var tone: Color = Color("fbbf24")
	marks.disc(at, float(Turn.row(sim).get("near", 3.0)), Color(tone, 0.8), 4)
	fx.hold(Fx.GLOW, at + Vector3(0, 1.0, 0), Vector2.ONE * 6.0, Color(tone, 0.3), 0.0)
	if gate:
		fx.hold(Fx.DOOR, at + Vector3(0, 1.95, 0), Vector2(2.6, 3.9), tone, 1.0, 0.35, "up")
		_gate_lamp.visible = true
		_gate_lamp.position = at + Vector3(0, 1.6, 0.6)


## Those who stand near a puddle are in it.
func _mirror() -> void:
	var who: Array = []
	for u: CombatUnit in sim.units:
		if not u.dead and not u.gone and _shown.has(u.uid):
			if not _tones.has(u.uid):
				_tones[u.uid] = HouseholdView.cloth_of(u.hero.visual)[0] if u.hero != null else Color("54483c")
			who.append([_shown[u.uid], 1.78 * grown(u) * (1.0 if u.hero != null or not u.boss else 1.6), _tones[u.uid]])
	place.mirror(who, camera.focus)


func _draw_field(delta: float, pace: float) -> void:
	var blend: float = clampf(_since_tick / STEP, 0.0, 1.0)
	marks.begin()
	people.begin()
	_spread(delta)
	feelings.pass_time(delta, sim.outcome == "clear")
	_boss_thin = move_toward(_boss_thin, _boss_hides(), delta * 3.0)
	for f: Dictionary in _flares.duplicate():
		f["t"] = float(f["t"]) - delta * pace
		var left: float = f["t"]
		if left <= 0.0:
			_flares.erase(f)
			continue
		var fade: float = minf(1.0, left)
		marks.disc(f["at"], InterferenceController.FLARE_RADIUS, Color("fbbf24", fade), 3)
		fx.hold(Fx.BEAM, (f["at"] as Vector3) + Vector3(0, 4.0, 0), Vector2(1.5, 8.0), Color("fbbf24", 0.75 * fade), 0.15, 0.0, "up")
		fx.hold(Fx.SPARKLE, (f["at"] as Vector3) + Vector3(0, 1.6, 0.2), Vector2(4.6, 3.2), Color("ffe08a", 0.8 * fade), fmod(_age * 0.35, 1.0), 0.0, "up", 0.0, 0.3)
		fx.hold(Fx.GLOW, (f["at"] as Vector3) + Vector3(0, 0.5, 0), Vector2.ONE * 5.0, Color("fbbf24", 0.35 * fade), 0.0)
	_gate_lamp.visible = sim.ctl.portal_left > 0.0
	if sim.ctl.portal_left > 0.0:
		var g: Vector3 = to3(sim.ctl.portal)
		_gate_lamp.position = g + Vector3(0, 1.6, 0.6)
		marks.disc(g, 1.35, Color("34d399"), 4)
		var open_for: float = InterferenceController.PORTAL_TIME - sim.ctl.portal_left
		fx.hold(Fx.DOOR, g + Vector3(0, 1.95, 0), Vector2(2.6, 3.9), Color("34d399"), clampf(open_for, 0.0, 1.0), 0.35, "up")
		fx.hold(Fx.GLOW, g + Vector3(0, 1.5, 0), Vector2.ONE * 7.0, Color("34d399", 0.45), 0.0)
		fx.hold(Fx.SPARKLE, g + Vector3(0, 2.0, 0.2), Vector2(3.4, 4.0), Color("a7f3d0"), fmod(_age * 0.6, 1.0), 0.0, "up", 0.0, 0.7)
	if Turn.ground(sim) != Vector2.INF and sim.outcome == "":
		_new_goal()
	for z: Dictionary in sim.bp.hazards:
		_burning_ground(z)
	for t: Dictionary in sim.telegraphs:
		var fill: float = 1.0 - float(t["left"]) / float(t["total"])
		if t["shape"] == "circle":
			marks.disc(to3(t["at"]), t["radius"], Color("f43f5e"), 1, fill)
		else:
			marks.bar(to3(t["at"]), t["dir"], t["length"], t["width"], Color("f43f5e"), fill)
		var owner: CombatUnit = sim.unit(t["uid"])
		var last: float = float(CombatRules.rules("telegraph")["ink"])
		if float(t["left"]) < last and owner != null:      # the last moment to be somewhere else
			var line: bool = t["shape"] != "circle"
			var hits: Vector2 = (t["at"] as Vector2) + (t["dir"] as Vector2) * float(t["length"]) if line else t["at"]
			var way: float = (t["dir"] as Vector2).angle() if line else owner.pos.angle_to_point(hits) if owner.pos.distance_to(hits) > 0.3 else owner.facing.angle()
			marks.ink(to3(hits), (float(t["width"]) * 1.1 if line else float(t["radius"]) * 1.22), way, Color("8a0f22"), 0.25 + 0.75 * (1.0 - float(t["left"]) / last))
		if owner != null:
			fx.hold(Fx.GLOW, (_shown.get(owner.uid, to3(owner.pos)) as Vector3) + Vector3(0, 2.4, 0), Vector2.ONE * (2.0 + 2.6 * fill), Color("ff3d4f", 0.25 + 0.5 * fill), 0.0)
	for d: Dictionary in sim.drops:
		if not d["taken"]:
			_weapon_on_ground(to3(d["at"], _hop(d["at"])), _look_of(d["hero"]), Color("fbbf24"))
	if "ground_weapons" in sim:
		for w: Dictionary in sim.get("ground_weapons"):
			if not _lit(to3(w["pos"])):
				continue
			if w["kind"] == Grab.FLASK:
				_flask_on_ground(to3(w["pos"], _hop(w["pos"])))
			else:
				_weapon_on_ground(to3(w["pos"], _hop(w["pos"])), str(w["look"]), Color("c8d4e0"))
	if "structures" in sim:
		_draw_structures()
	if "trace" in sim:
		_draw_trace()
	if Explore.on(sim):
		_draw_tour()
		_draw_ground()
		_draw_surprise()
		_draw_way_back()
	if _night != null:
		_night.draw(marks, people, delta)
	if _twist != null:
		_twist.draw(delta)
	if _ways != null:
		_ways.draw(delta)
	if _winter != null:
		_winter.draw(marks, fx, delta)
	if sim.bp.trodden.has("fell") and land != null:
		if _graves == null:
			_graves = Graves.make(self, sim.bp, place.prop_material())
		_graves.look(sim, overlay)
	if sim.bp.trodden.has("camp") and land != null:
		_old_camp(sim.bp.trodden["camp"])
	if Camp.on(sim):
		_campfire(sim.tour["camp"])
	for key: String in (sim.mind.get("blades", {}) as Dictionary):      # a second blade that was sent ahead
		var b: Array = sim.mind["blades"][key]
		var whose: CombatUnit = sim.unit(int(key))
		if whose != null and whose.hero != null:
			_weapon_on_ground(to3(Vector2(b[0], b[1]), _hop(Vector2(b[0], b[1]))), str(whose.hero.visual["main"]), Color("c8d4e0"))
	_raise_shields(delta)
	for u: CombatUnit in sim.units:
		_draw_unit(u, blend, delta)
	if salin != null:
		salin.draw(people, delta)
	marks.finish()
	people.finish(delta)


func _look_of(hero_id: String) -> String:
	for u: CombatUnit in sim.units:
		if u.hero != null and u.hero.hero_id == hero_id:
			return u.hero.visual["main"]
	return "main_sword"


## A patch that hurts: its edge on the ground, and for fire some flames that stay inside it.
func _burning_ground(z: Dictionary) -> void:
	var tint: Color = {"magma": Color("ff6a24"), "acid": Color("8fbf4a"), "poison": Color("a071d8"), "frost": Color("7cc4ff")}.get(z["kind"], Color("ff6a24"))
	var r: float = z["radius"]
	for ring: Array in [[1.0, tint.darkened(0.45)], [0.86, tint.darkened(0.15)], [0.62, tint]]:      # embers, darker to the edge: no outline, that means a blow
		marks.disc(to3(z["pos"], 0.004), r * float(ring[0]), ring[1], 0)
	if z["kind"] not in ["magma", "fire"]:
		return
	for i: int in 5:
		var off: Vector2 = Vector2.from_angle(i * 2.4) * r * (0.25 + 0.13 * i)
		fx.hold(Fx.FLAME, to3((z["pos"] as Vector2) + off, 0.55), Vector2(0.8, 1.2), Color(tint, 0.9), fmod(_age * 0.9 + i * 0.37, 1.0), 0.0, "up")


func _flask_on_ground(at: Vector3) -> void:
	marks.disc(at, 0.34, Color("6fbf4a", 0.5), 5)
	fx.hold(Fx.GLOW, at + Vector3(0, 0.25, 0), Vector2.ONE * (0.75 + 0.08 * sin(_age * 3.0 + at.x)), Color("93e06a", 0.75), 0.0)
	fx.hold(Fx.SPARK, at + Vector3(0, 0.3, 0.05), Vector2.ONE * 0.34, Color("e9ffd8"), 0.35)


func _weapon_on_ground(at: Vector3, layer: String, color: Color) -> void:
	marks.disc(at, 0.42, Color(color, 0.5), 5)
	var wink: float = fmod(_age * 0.55 + at.x * 0.37, 1.0)
	if wink < 0.22:                  # a glint now and then says "take me" without shouting
		fx.hold(Fx.SPARK, at + Vector3(0.12, 0.62, 0.1), Vector2.ONE * 0.6, color, wink / 0.22)
	var parts: Array[String] = [layer if layer.begins_with("main_") else "main_" + layer]
	people.add(["dropped", at], parts, Palettes.row_for("goblin"), at, "idle", 0.0, Vector2.RIGHT.rotated(at.x * 7.0 + at.z * 3.0), 0.0, 0.0, 0.0, 0.25, 1.0, {"lies": true})


func _draw_shots() -> Array[Dictionary]:
	var shots: Array[Dictionary] = []
	var blend: float = clampf(_since_tick / STEP, 0.0, 1.0)
	_bolt_lamp.visible = false
	for s: Dictionary in sim.shots:
		var target: CombatUnit = sim.unit(s["to"])
		if target == null:
			continue
		var v: Vector2 = (target.pos - (s["at"] as Vector2)).normalized()
		var at: Vector3 = to3((s["at"] as Vector2) + v * float(s["speed"]) * STEP * blend, CHEST + 0.1)
		if s["kind"] == "thrown":            # end over end
			people.add(["thrown", s["from"]], [str(s["look"])] as Array[String], Palettes.row_for("goblin"), at + Vector3(0, -0.5 + 0.25 * sin(_age * 18.0), 0), "idle", 0.0, v, 0.0, 0.0, 0.0, 0.25)
			fx.hold(Fx.STREAK, at - way3(v) * 0.6, Vector2(1.3, 0.3), Color("e6edf3", 0.8), 0.0, 0.0, "face", screen_angle(v))
			continue
		var bolt: bool = s["kind"] == "bolt"
		var from: CombatUnit = sim.unit(s["from"])
		var cold: bool = bolt and from != null and from.hero != null and CombatSimulator.hand_kind(from) == "wand"
		shots.append({"at": at, "dir": way3(v), "bolt": bolt})
		var turn: float = screen_angle(v)
		var long: float = minf(1.9 if bolt else 1.6, (s["start"] as Vector2).distance_to(s["at"]))
		var behind: Vector3 = at - way3(v) * long * 0.5
		fx.hold(Fx.STREAK, behind, Vector2(long, 0.32 if cold else 0.75 if bolt else 0.14), COLD if cold else Color("ff7a2e") if bolt else Color("f3ead0", 0.75), 0.0, 0.0, "face", turn)
		if from != null and from.hero != null and CombatSimulator.hand_kind(from) == "satchel":
			fx.hold(Fx.GLOW, at, Vector2.ONE * 0.6, Color(COLD, 0.9), 0.0)
		if bolt:
			fx.hold(Fx.GLOW, at, Vector2.ONE * (1.1 if cold else 1.9), Color(COLD if cold else Color("ff9a45"), 0.85), 0.0)
			_bolt_lamp.visible = not cold            # the lamp is firelight
			_bolt_lamp.position = at + Vector3(0, 0.4, 0.3)
	return shots


## Somebody with something in their hands that is not their own.
static func _layers(u: CombatUnit, full: bool = false) -> Array[String]:
	var out: Array[String] = ModularSpriteAssembler.hero_layers(u.hero.visual, u.hero.star_rank, u.hero.engraving_awake, u.hero.weapon_broken())
	if u.special_cd.has("bare") and u.scavenged == "" or full:       # everything lies in a crate up ahead, see Twists. Or both arms are full, see Carry
		out.assign(out.filter(func(l: String) -> bool: return not l.begins_with("main_") and not l.begins_with("off_")))
	if u.special_cd.has("one_blade"):
		out.assign(out.filter(func(l: String) -> bool: return not l.begins_with("off_")))
	if u.scavenged != "":
		for i: int in out.size():
			if out[i].begins_with("main_"):
				out[i] = u.scavenged
	return out


func _draw_unit(u: CombatUnit, blend: float, delta: float) -> void:
	var kneels: bool = u.gone and u.kind == LeftBehind.KIND      # they stay where they put the weapon down
	if u.gone and not kneels:
		_fade[u.uid] = float(_fade.get(u.uid, 1.0)) + delta * 2.5
		if float(_fade[u.uid]) >= 1.0:
			return
	if u.dead and u.team == 1 and not u.boss and u.state_time > 2.2:
		return
	if u.team == 1 and not _lit(to3(u.pos)):
		return
	if u.team == 1 and u.hidden and u.active():      # under the snow, or lost in it: WinterView shows what there is to see
		_shown[u.uid] = to3(u.pos)
		return
	var p: Vector3 = to3(u.last_pos.lerp(u.pos, blend) if u.active() else u.pos) + Vector3(float(_aside.get(u.uid, 0.0)), 0, 0)
	_shown[u.uid] = p
	_flash[u.uid] = maxf(0.0, float(_flash.get(u.uid, 0.0)) - delta)
	var held: bool = float(_hang.get(u.uid, 0.0)) > 0.0
	_hang[u.uid] = maxf(0.0, float(_hang.get(u.uid, 0.0)) - delta)
	if not held:                     # out at once, held while the blow bites, then back on the heels
		_shove[u.uid] = (_shove.get(u.uid, Vector2.ZERO) as Vector2) * exp(-delta * 7.0)
	p += way3(_shove.get(u.uid, Vector2.ZERO))        # held before ever being hit: nothing to add
	var goes_for: CombatUnit = _goes_for(u)
	var high: float = _step_in(u, goes_for, p, delta)
	p += way3(_lunge.get(u.uid, Vector2.ZERO))
	_alone[u.uid] = p
	p += way3(_apart.get(u.uid, Vector2.ZERO))
	if u.dead and not u.boss:
		var gone: float = clampf(u.state_time / LIES, 0.0, 1.0)
		p += to3((_blow.get(u.uid, -u.facing) as Vector2) * SLIDE * (1.0 - (1.0 - gone) * (1.0 - gone)))
	if u.boss:
		p = _in_the_air(u, p)
	p = people.place_of(u.uid, p, delta)
	var bearer: CombatUnit = Carry.arms(sim, u) if u.dead and u.team == 0 and u.hero != null else null
	if bearer != null:                   # across both arms of whoever brings them home
		_bears[bearer.uid] = true
		_bears[u.uid] = true             # and nothing in their own hands any more
		var ahead: Vector3 = way3(bearer.facing.normalized())
		p = (_shown.get(bearer.uid, to3(bearer.pos)) as Vector3) + ahead * IN_ARMS.x + Vector3(0, IN_ARMS.y, 0) + way3(Vector2(-bearer.facing.y, bearer.facing.x).normalized()) * IN_ARMS.z
	_shown[u.uid] = p
	var white: float = (0.12 if u.boss else 0.24) if float(_flash[u.uid]) > 0.0 else 0.0
	var fade: float = 0.0 if kneels else float(_fade.get(u.uid, 0.0)) if u.gone else clampf(u.state_time - wielding.late(u.uid) - 1.2, 0.0, 1.0) if u.dead and u.team == 1 and not u.boss else 0.0
	if not u.dead:
		marks.shadow(p, 0.52 if u.team == 0 else 0.46 if not u.boss else 0.95)
		if u.team == 0:
			marks.disc(p, 0.66, Color("fbbf24", 0.75) if u.leader else Color("7dd3fc", 0.55), 5, FOOT_LEADER if u.leader else FOOT_OURS)
		elif u.kind == LeftBehind.KIND:
			marks.disc(p, 0.6, Color("c4b5fd", 0.6), 5, FOOT_LEFT)
		elif not u.boss:
			marks.disc(p, 0.54, Color("ff5d73", 0.6), 5, FOOT_FOE)
	var glow: float = 0.0
	if u.flare > 0.0:
		glow = 0.35
	if u.panic > 0.0:
		p.x += sin(Time.get_ticks_msec() * 0.06) * 0.04
	_swing_arc(u, p)
	var opts: Dictionary = {}
	var act: String = u.state
	var look: Vector2 = u.facing
	var hurt: CombatUnit = _comforts(u) if Motion.on else null
	if hurt != null:
		look = _towards(p, hurt, look).rotated(0.6)      # the free hand is the left one
	if act == "idle" and u.active() and sim.outcome == "" and not u.boss and not NightWatch.quiet(sim):
		act = "ready"                    # between blows people stay on guard, turned to whoever is closest
		var foe: CombatUnit = _closest_foe(u)
		if foe != null:
			look = _towards(p, foe, look)
	elif act == "walk" and Motion.on and u.active() and not u.boss and u.panic <= 0.0 and not sim.ctl.evac_called:
		var foe: CombatUnit = _closest_foe(u)      # nobody turns their back on a blade to go two steps aside
		if foe != null and not foe.hidden and foe.pos.distance_to(u.pos) < KEEPS_EYES and u.ran < 1.4:
			look = _towards(p, foe, look)
	elif goes_for != null:               # in the picture people stand a little beside where the rules have them, and a blow goes to where it is seen to go
		look = _towards(p, goes_for, look)
		var lands: Vector3 = people.reach(u.uid, u.state, _layers(u) if u.team == 0 else ModularSpriteAssembler.monster_layers(MonsterFactory.row(u.kind).get("layers", [])))
		if lands.z > 0.3:                # it is the blade that has to point at them, not the nose
			look = look.rotated(clampf(atan2(lands.x, lands.z), -0.5, 0.5))
	if is_finite(high):
		opts["high"] = high
	if u.team == 0 and u.active():
		# In a crowd the squad stays readable: whoever is covered shows through, in the colour of the ring underfoot
		var part: float = _hidden_part(u)
		opts["edge"] = LEAD if u.leader else TEAM
		if part > (0.28 if _behind.has(u.uid) else 0.45):
			_behind[u.uid] = true
			opts["xray"] = LEAD if u.leader else TEAM
		else:
			_behind.erase(u.uid)
		if u.panic > 0.0:
			opts["outline"] = Color("b49bff")
		elif u.fear > 45.0:
			opts["outline"] = AFRAID               # the pen is pressed harder
		elif u.hp < u.max_hp * 0.25:
			opts["outline"] = Color("ff5d73").lerp(Color("7a1f30"), 0.5 + 0.5 * sin(_age * 8.0))
	if u.team == 0 and u.active() and sim.outcome == "":
		_pants(u, delta)
	if _cold and u.active() and not _unbreathing(u):
		_smokes(u, p, delta)
	if u.team == 0:
		opts["worn"] = u.hero.equipped_weapon_durability < ModularSpriteAssembler.WORN
	if act == "walk" and not u.boss:
		var ours: bool = u.team == 0
		act = ModularSpriteAssembler.gait(u.ratio(), ours and ModularSpriteAssembler.bad_leg(u.hero) or u.gave.has("leg_r") or u.gave.has("leg_l"),
			100.0 if u.panic > 0.0 else u.fear if ours else 0.0, u.hero.stress if ours else 0.0)
	var t: float = _anim_time(u, act, held, delta)
	var falls: float = _heavy_time(u, held, delta)
	if falls >= 0.0:
		t = falls
		act = "chop" if u.style == "melee" and people.reach(u.uid, "chop", ModularSpriteAssembler.monster_layers(MonsterFactory.row(u.kind).get("layers", []))) != Vector3.ZERO or u.boss and not MonsterFactory.row(u.kind).has("layers") else "weapon_swing"
		_through.erase(u.uid)
	elif u.boss:
		pass
	elif _deed_of(u, act, held, delta) >= 0.0:
		act = u.swing                    # the technique, shown to its end unless something else begins
		t = ModularSpriteAssembler.technique_time(float(_deed[u.uid]), act)
	elif u.state in ["weapon_swing", "attack"] and u.windup < 0.0:
		_through[u.uid] = [u.state, t]
	elif act == "ready" and _through.has(u.uid) and float(_through[u.uid][1]) < SWUNG and not (_stopped.has(u.uid) and float(_through[u.uid][1]) <= 0.1):
		_through[u.uid][1] = float(_through[u.uid][1]) + (0.0 if held else delta) if not _stopped.has(u.uid) else maxf(0.1, float(_through[u.uid][1]) - delta * 0.8)
		act = _through[u.uid][0]
		t = _through[u.uid][1]
	else:
		_through.erase(u.uid)
	if u.team == 0 and u.active() and float(u.special_cd.get("frozen", 0.0)) > 0.0:
		# Stopped dead: no breathing, the colour gone out of them, only a shake
		act = "idle"
		t = 0.0
		p.x += sin(Time.get_ticks_msec() * 0.045) * 0.035
		opts["tint"] = Color(0.45, 0.5, 0.75)
		opts["mood"] = "shocked"
		opts["outline"] = Color("a78bfa")
	elif u.team == 0 and u.active() and float(u.special_cd.get("kneel", 0.0)) > 0.0:
		act = "chop"                     # the end of a chop, held, is somebody bent over what lies there
		t = KNEEL_POSE
		opts["mood"] = "worried"
	if _ways != null and u.boss and (BossWays.kneels(sim, u) or _ways.dying(u) or BossWays.tends(sim)):
		if not u.dead or u.state_time < BossView.DROPS:          # on one knee, for breath or for the last time
			act = "chop"
			t = KNEEL_POSE
		else:
			t = (u.state_time - BossView.DROPS) * BossView.FALLS
	if u.active() and float(u.special_cd.get("down", 0.0)) > 0.0:
		act = "chop"                     # up off one knee: the end of a chop, held
		t = KNEEL_POSE
		opts["mood"] = "worried"
	elif u.active() and float(u.special_cd.get("stuck", 0.0)) > 0.0:
		act = u.swing                    # the arm is where the blow stopped, and they haul at it
		t = 0.3
		opts["wrench"] = 0.6 + 0.4 * sin(_age * 22.0)
	if u.active() and (_lurches.has(u.uid) or float(u.special_cd.get("open", 0.0)) > 0.3):
		opts["lurch"] = 1.0
	if _snows and u.hero != null:
		opts["snow"] = minf(0.8, _age / 70.0)
	if u.hero != null and u.hero.boots != "":
		opts["boots"] = Carriage.soil(u.hero.boots)
	if u.active() and not u.boss:
		opts["state"] = Vector2(smoothstep(0.55, 0.05, u.wind / 100.0), smoothstep(0.6, 0.1, u.ratio()))
	if bearer != null:
		look = Vector2(-bearer.facing.y, bearer.facing.x)
		t = 9.0
	elif u.dead and _blow.has(u.uid) and not u.boss:
		opts["falls"] = _blow[u.uid]
	elif u.active() and act == "walk":     # they run where they have to and keep an eye on whoever is closest
		var danger: CombatUnit = _closest_foe(u)
		if danger != null and danger.pos.distance_to(u.pos) < 8.0:
			var there: Vector2 = danger.pos - u.pos
			opts["eyes"] = atan2(there.x, there.y)
	if u.team == 0 and u.active() and u.hero != null and not opts.has("mood"):
		feelings.face(u.uid, act, u.pos, u.ratio(), u.wind / 100.0, u.panic > 0.0, sim.outcome == "clear", sim.units.any(func(a: CombatUnit) -> bool: return a.team == 0 and a.dead), opts)
		if u.active() and float(u.special_cd.get("hush", 0.0)) > 0.0:
			opts["mood"] = "shocked"
			opts["eyes"] = 0.0
			opts["up"] = 0.8
	if _blows.has(u.uid):
		opts["blow"] = _blows[u.uid][0]
		opts["part"] = _blows[u.uid][1]
		_blows.erase(u.uid)
	if _guards.has(u.uid):
		opts["guard"] = [_guards[u.uid][0], Guard.raised(_guards[u.uid][1]), float(_guards[u.uid][1]) < 0.0]
	if land != null and not land.high.is_empty() and bearer == null:
		opts["ground"] = _land_rise
	if _bears.has(u.uid) and u.active():
		opts["touches"] = p + way3(u.facing.normalized()) * 0.45 + Vector3(0, 1.0, 0)
		opts["mood"] = "sad"
	if u.uid == _killer and _age < _killer_until:
		opts["outline"] = KILLER_LINE
	if float(_frozen.get(u.uid, 0.0)) > 0.0:
		_frozen[u.uid] = float(_frozen[u.uid]) - delta
		opts["held"] = true
	if _answers.has(u.uid):
		var a: Array = _answers[u.uid]
		a[1] = float(a[1]) + delta
		if float(a[1]) > Motion.ANSWER or not u.active():
			_answers.erase(u.uid)
		else:
			opts["answer"] = Vector2(a[0], a[1])
	if _black != null and _black.amount > 0.0:
		opts["tint"] = _black.blackens(opts.get("tint", Color.WHITE))
	if u.team == 0:
		opts.merge(Carriage.opts(u.hero))
		_sore(u, opts)
		opts["tired"] = maxf(smoothstep(0.5, 0.1, u.wind / 100.0), smoothstep(55.0, 90.0, u.hero.fatigue)) if u.active() else 0.0
		opts["shakes"] = _shakes(u)
		if u.style != "melee" and u.state == u.swing and u.state_time < float(_begun.get(u.uid, INF)) and u.blow != "":      # which of their ways of letting go this is
			people.begin_blow(u.uid, u.state, _layers(u), "", "call_down" if _deed.has(u.uid) and u.style == "magic" and people.can_do(u.uid, "call_down") and CombatSimulator.hand_kind(u) == "staff" else u.blow)
		if u.style != "melee":
			_begun[u.uid] = u.state_time
		_lays_hand(u, p, opts)
		var shown: Array = wielding.show(u, _layers(u, _bears.has(u.uid)), act, t, opts, delta)
		act = shown[0]
		t = shown[1]
		people.add(u.uid, _headed(u.uid, _layers(u, _bears.has(u.uid))),
			Carriage.row(u.hero), p, act, t, look, delta, white, fade, glow, 1.0, opts)
	elif u.kind == LeftBehind.KIND or RiftRaidManager.person(sim, u.uid) != null:
		var h: HeroData = LeftBehind.person(sim) if u.kind == LeftBehind.KIND else RiftRaidManager.person(sim, u.uid)
		if kneels:
			act = "chop"
			t = KNEEL_POSE
		opts.merge(Carriage.opts(h))
		opts["mood"] = "worried"
		people.add(u.uid, _headed(u.uid, ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, h.engraving_awake, false)), Carriage.row(h), p, act, t, look, delta, white, fade, 0.0, 1.0, opts)
	elif u.boss and not MonsterFactory.row(u.kind).has("layers"):
		var layers: Array[String] = ModularSpriteAssembler.chief_layers(u.guard > 0.0)
		var chief: Dictionary = {"tint": Color.WHITE.lerp(Color(0.52, 0.52, 0.74), _boss_thin)} if _boss_thin > 0.0 else {}
		if land != null and not land.high.is_empty():
			chief["ground"] = _land_rise
		if opts.get("outline") == KILLER_LINE:
			chief["outline"] = KILLER_LINE
		_wounded(u, chief)
		_winds_up(u, chief)
		_looks_at(u, chief)
		people.add(u.uid, layers, Palettes.row_for("chief"), p, act, t, u.facing, delta, white, fade, 0.3 if u.enraged else 0.0, 1.0, chief)
	else:
		var row: Dictionary = MonsterFactory.row(u.kind)
		var who: int = u.uid + sim.bp.floor_number * 3
		var parts: Array[String] = ModularSpriteAssembler.monster_layers(ModularSpriteAssembler.looks_of(u.kind, who))
		if u.guard_max > 0.0 and u.guard <= 0.0:
			parts = parts.filter(func(l: String) -> bool: return not l.begins_with("off_"))
		if u.boss and BossWays.has(sim, "bare"):
			parts = parts.filter(func(l: String) -> bool: return not l.begins_with("main_"))
		if u.elite != "" and not opts.has("outline"):
			opts["outline"] = ELITE
		_sore(u, opts)
		if u.boss and _boss_thin > 0.0:
			opts["tint"] = Color.WHITE.lerp(Color(0.52, 0.52, 0.74), _boss_thin)
		_wounded(u, opts)
		_bled(u, opts)
		_winds_up(u, opts)
		_looks_at(u, opts)
		if falls < 0.0:
			var shown: Array = wielding.show(u, parts, act, t, opts, delta)
			act = shown[0]
			t = shown[1]
		people.add(u.uid, _headed(u.uid, parts), Palettes.foe_row(u.kind, who), p, act, t, look, delta, white, fade, 0.3 if u.enraged else 0.0, float(row.get("size", 1.0)) * grown(u) * (1.12 if u.elite != "" else 1.0) * BossWays.size(sim, u), opts)


## The blow that ends it between two, see Wielding.
func ends(u: CombatUnit) -> void:
	sparks.burst(chest_at(u), Color("8f1a24"), Quality.some(7), 3.0, 0.3, 9.0, 1.1)
	Sound.play("hit", -4.0, 0.85)


func chest_at(u: CombatUnit) -> Vector3:
	return (_shown.get(u.uid, to3(u.pos)) as Vector3) + Vector3(0, chest(u) * 0.6, 0)


## Whom somebody is about to strike by hand, or null.
func _goes_for(u: CombatUnit) -> CombatUnit:
	if u.style != "melee" or not u.active() or not u.state in ["weapon_swing", "attack"] or u.windup < 0.0 and u.state_time > DASH:
		return null
	var t: CombatUnit = sim.unit(u.target)
	return t if t != null and t.active() and not t.hidden else null


## Whom this one goes to when it is over: the nearest who is badly hurt, if they themselves are better off. Fighters stand further apart than an arm is long.
func _comforts(u: CombatUnit) -> CombatUnit:
	if u.team != 0 or not u.active() or u.state != "idle" or not sim.in_it(1).is_empty():
		return null
	var out: CombatUnit = null
	for o: CombatUnit in sim.in_it(0):
		if o != u and o.active() and o.state == "idle" and o.ratio() < HOLDS_ON and o.ratio() < u.ratio() and o.pos.distance_to(u.pos) < 1.8 and (out == null or o.pos.distance_to(u.pos) < out.pos.distance_to(u.pos)):
			out = o
	return out


## Somebody badly hurt holds on to the wall they stand by, and when it is over to whoever is next to them, or is held.
func _lays_hand(u: CombatUnit, p: Vector3, opts: Dictionary) -> void:
	if not Motion.on or not u.active() or not u.state in ["idle", "walk"] or u.windup >= 0.0:
		return
	var over: bool = sim.in_it(1).is_empty()
	var sore: bool = u.ratio() < HOLDS_ON
	if over:
		for o: CombatUnit in sim.in_it(0):
			if o != u and (sore or o.ratio() < HOLDS_ON) and o.active() and o.state == "idle" and u.state == "idle":
				var is_at: Variant = people.chest_of(o.uid)
				if is_at != null and ((is_at as Transform3D).origin - p).length() < 1.9:
					var to: Vector3 = (is_at as Transform3D).origin
					opts["touches"] = to + (p - to).slide(Vector3.UP).normalized() * 0.16 + Vector3.UP * 0.14
					return
	if not sore or sim.bp.land == null:
		return
	var yaw: float = atan2(u.facing.x, u.facing.y)
	for turned: float in [1.2, 0.7, 1.7, 0.2]:                # on their left first, where the free hand is
		var way: Vector2 = Vector2.from_angle(PI / 2.0 - yaw - turned)
		for far: float in [0.35, 0.5, 0.65]:
			if sim.bp.land.at(u.pos + way * far) == Country.WALL:
				opts["touches"] = p + people.fitted(p) * (way3(way) * (far - 0.05) + Vector3.UP * people.height(u.uid) * 0.68)      # a body is drawn leaning to the eye, a wall is not
				return


func _towards(p: Vector3, t: CombatUnit, otherwise: Vector2) -> Vector2:
	var to: Vector3 = (_shown.get(t.uid, to3(t.pos)) as Vector3) - p
	return Vector2(to.x, to.z).normalized() if Vector2(to.x, to.z).length() > 0.2 else otherwise


## The rules let somebody strike from further away than an arm is long. So they step in while they wind up, as far as this weapon needs to touch,
## and out again in their own time. Answers how high the weapon should land: on the part of the body the blow will really hit.
func _step_in(u: CombatUnit, t: CombatUnit, p: Vector3, delta: float) -> float:
	var now: Vector2 = _lunge.get(u.uid, Vector2.ZERO)
	var hurt: CombatUnit = _comforts(u) if t == null and Motion.on else null
	if hurt != null:
		var way: Vector3 = (_shown.get(hurt.uid, to3(hurt.pos)) as Vector3) - p
		var gap: Vector2 = Vector2(way.x, way.z)
		_lunge[u.uid] = now.lerp(gap.normalized() * maxf(0.0, gap.length() - BESIDE), 1.0 - exp(-delta * 3.0))
		return NAN
	if t == null or not Motion.on:
		if now != Vector2.ZERO:
			now *= exp(-delta * (BACK_OUT if u.active() and u.state != "walk" else 5.0))
			_lunge[u.uid] = now if now.length() > 0.01 else Vector2.ZERO
		return NAN
	var layers: Array[String] = _layers(u) if u.team == 0 else ModularSpriteAssembler.monster_layers(MonsterFactory.row(u.kind).get("layers", []))
	var tick: int = sim.ticks + maxi(1, ceili(u.windup / CombatSimulator.DT))
	if not _meant.has(u.uid) or absi(int(_meant[u.uid][0]) - tick) > 1:
		_meant[u.uid] = [tick, Anatomy.struck(sim, u, t, tick)]
	if u.state_time < float(_begun.get(u.uid, INF)):
		if not people.begin_blow(u.uid, u.state, layers, _meant[u.uid][1], wielding.drawn(u, layers)):
			return NAN                   # not in the picture yet: the next one asks again
	_begun[u.uid] = u.state_time
	var arm: Vector3 = people.reach(u.uid, u.state, layers)
	if arm == Vector3.ZERO:
		return NAN
	var to: Vector3 = (_shown.get(t.uid, to3(t.pos)) as Vector3) - p
	var flat: Vector2 = Vector2(to.x, to.z)
	var short: float = clampf(flat.length() - Vector2(arm.x, arm.z).length() * 1.0 - t.radius * 0.35, -0.3, STEP_IN if not u.boss else 0.4)
	var left: float = maxf(0.0, u.windup - _ahead() - 0.05) if u.windup >= 0.0 else 0.03       # the body takes a moment to get there, see Motion.glide
	_lunge[u.uid] = now.lerp(flat.normalized() * short, minf(1.0, delta / (left + delta)))
	return people.height(t.uid) * float(HIGH[_meant[u.uid][1]]) if people.height(t.uid) > 0.0 else NAN


## Where an enemy looks is whom they go for next: the head is there before the feet are.
func _looks_at(u: CombatUnit, opts: Dictionary) -> void:
	var t: CombatUnit = sim.unit(u.target)
	if not u.active() or t == null or not t.active() or t.team == u.team:
		return
	var there: Vector3 = (_shown.get(t.uid, to3(t.pos)) as Vector3) - (_shown.get(u.uid, to3(u.pos)) as Vector3)
	opts["eyes"] = atan2(there.x, there.z)


## Each kind of enemy winds up with its own outline, see data/windups.json.
func _winds_up(u: CombatUnit, opts: Dictionary) -> void:
	var far: float = wound_up(u)
	if far <= 0.0:
		return
	# A heavy blow is shown while it is gathered, and let go before it comes down: a shield has to meet the blade where the drawing has it.
	# Any other one is let go of as the weapon comes round, or it would land with the arm still up
	var much: float = smoothstep(0.0, 0.3, far) * (1.0 - smoothstep(0.42, 0.55, far)) if _heavy.has(u.uid) else smoothstep(0.0, 0.65, far) * smoothstep(0.05, 0.05 + LETS_GO, u.windup - _ahead())
	opts["tell"] = [windup_of(u.kind), much]


static func windup_of(kind: String) -> Dictionary:
	var table: Dictionary = Tables.table("windups")
	return table["shapes"].get(table["kinds"].get(kind, "overhead"), {})


## How far into a wind-up somebody is, 0 when they are not.
func wound_up(u: CombatUnit) -> float:
	if not u.active() or u.stagger > 0.0:
		return 0.0
	if _heavy.has(u.uid) and float(_heavy[u.uid][2]) < 0.0:
		return clampf(1.0 - float(_heavy[u.uid][0]) / maxf(0.01, float(_heavy[u.uid][1])), 0.01, 1.0)
	if u.windup < 0.0 or not u.state in ["weapon_swing", "attack"]:
		return 0.0
	return clampf(u.state_time / maxf(0.01, u.state_time + u.windup), 0.01, 1.0)


## A wounded enemy moves like one, in three steps, so that the bar is hardly needed: under half they favour a leg and bend, under a
## quarter they are doubled over, their weapon hangs and they sway. A boss shows less of it.
func _wounded(u: CombatUnit, opts: Dictionary) -> void:
	if not u.active():
		return
	var low: float = u.ratio()
	var share: float = 0.5 if u.boss else 1.0
	opts["tired"] = maxf(smoothstep(0.5, 0.1, u.wind / 100.0), smoothstep(0.5, 0.2, low) * share)
	if low >= HALF:
		return
	var harm: Dictionary = (opts.get("harm", {}) as Dictionary).duplicate()
	harm["leg_r" if u.uid % 2 == 0 else "leg_l"] = share
	if low < QUARTER:
		harm["head"] = share
		harm["arm_l" if u.uid % 2 == 0 else "arm_r"] = share
	opts["harm"] = harm
	opts["hunch"] = share * (1.0 if low < QUARTER else 0.45)


## What they have lost is on them: the lower they get, the more of it. Stone, ice and eggs do not bleed.
func _bled(u: CombatUnit, opts: Dictionary) -> void:
	var much: float = snappedf(smoothstep(0.85, 0.15, u.ratio()), 0.25)
	if much > 0.0 and not u.kind in DRY:
		opts["boots"] = Color(BLED, 10.0 + much)      # over ten: see live_figure.gdshader


## No two of a kind are as big as each other: 0.95 to 1.12. Only a look; the rules know one size for each kind.
static func grown(u: CombatUnit) -> float:
	return 1.0 if u.boss else 0.95 + 0.17 * fposmod(float(u.uid * 7 % 11) / 11.0 + u.max_hp * 0.013, 1.0)


const DRY: Array[String] = ["egg", "hallstatue", "castellan"]
const BLED: Color = Color(0.33, 0.006, 0.01)
const HALF: float = 0.5
const QUARTER: float = 0.25


## Their hands, once it is over or nobody is near any more, if it went badly: they were far down, or somebody did not come through.
func _shakes(u: CombatUnit) -> float:
	if not u.active() or u.lowest >= HARD_ON and not sim.units.any(func(a: CombatUnit) -> bool: return a.team == 0 and a.dead):
		return 0.0
	var foe: CombatUnit = _closest_foe(u)
	if sim.outcome == "" and foe != null and foe.pos.distance_to(u.pos) < NOBODY_NEAR:
		return 0.0
	return 1.0


const FOOT_OURS: float = 0.0        # the ring underfoot says whose it is by its pattern too, see ground_mark.gdshader
const FOOT_LEADER: float = 1.0
const FOOT_FOE: float = 2.0
const FOOT_LEFT: float = 3.0
const HARD_ON: float = 0.4           # of their health: whoever was lower than this has had a hard fight
const NOBODY_NEAR: float = 12.0


## Which parts of somebody hurt: what this fight did to them, and what they came with.
func _sore(u: CombatUnit, opts: Dictionary) -> void:
	if u.parts.is_empty():
		return
	var harm: Dictionary = (opts.get("harm", {}) as Dictionary).duplicate()
	for part: String in u.parts:
		harm[part] = maxf(float(harm.get(part, 0.0)), smoothstep(0.1, 0.45, float(u.parts[part])))
	opts["harm"] = harm


## Where in its animation somebody is. The rules know only how long a wind-up lasts, so a swing is stretched or squeezed
## until the frame that touches comes up exactly when the blow lands; after that it runs at its own speed.
## A body that was just struck, or that just struck, stands still for a moment and catches up afterwards.
static func swing_time(since: float, left: float) -> float:
	if left < 0.0:
		return since
	var total: float = since + left
	var quick: float = minf(QUICK, total * 0.4)
	if left <= quick:                                    # the blow itself is as fast for a hammer as for a knife
		return lerpf(LANDS * 0.999, LOADED, left / maxf(0.01, quick))
	var u: float = since / maxf(0.01, total - quick)       # what is heavy takes longer to lift, and hangs there for a moment
	return LOADED * (1.0 - (1.0 - u) * (1.0 - u))


## Where in its animation a heavy blow is, or -1. The rules warn of it for a second and a half and are done with the swing long before that:
## the weapon goes up, hangs there, and comes down when it hurts.
## A boss who leaps, see BossMoves: for the last part of the telegraph he is on his way through the air.
func _in_the_air(u: CombatUnit, p: Vector3) -> Vector3:
	for t: Dictionary in sim.telegraphs:
		if t["uid"] == u.uid and t.has("leap"):
			var left: float = maxf(0.0, float(t["left"]) - _ahead())
			if left < float(t["leap"]):
				var k: float = 1.0 - left / float(t["leap"])
				return p.lerp(to3(t["at"]), k) + Vector3(0, sin(PI * k) * LEAPS, 0)
	return p


func _heavy_time(u: CombatUnit, held: bool, delta: float) -> float:
	if not _heavy.has(u.uid):
		return -1.0
	var h: Array = _heavy[u.uid]
	if h[2] < 0.0:
		for t: Dictionary in sim.telegraphs:
			if t["uid"] == u.uid and bool(t.get("blow", false)):
				h[0] = maxf(0.0, float(t["left"]) - _ahead())
				var at: float = swing_time(float(h[1]) - float(h[0]), h[0])
				return lerpf(LOADED, _ends[u.uid], (at - LOADED) / (LANDS - LOADED)) if at > LOADED and _ends.has(u.uid) else at
		_heavy.erase(u.uid)                   # knocked out of it, or called off: had it landed, _react would have said so
		return -1.0
	var shows: float = LANDS + float(h[2])
	if _stopped.has(u.uid):                   # a shield threw it back the way it came
		shows = float(_ends.get(u.uid, LANDS)) - float(h[2]) * 0.8
		if shows <= 0.1:
			_ends.erase(u.uid)
			_stopped.erase(u.uid)
			_heavy.erase(u.uid)
			return -1.0
	elif u.state in ["hit", "walk"]:
		shows = SWUNG
	if not u.active() or shows >= SWUNG:
		_heavy.erase(u.uid)
		return -1.0
	if not held and _since_tick <= STEP * 2.0:
		h[2] += delta * _pace()
	return shows


## Before a heavy blow lands, whoever will parry it, see CombatSimulator._tick_telegraphs, brings the shield to where it comes down.
func _raise_shields(delta: float) -> void:
	for uid: int in _guards.keys():
		if float(_guards[uid][1]) < 0.0 and _since_tick <= STEP * 2.0:
			_guards[uid][1] = float(_guards[uid][1]) - delta * _pace()
		if float(_guards[uid][1]) >= 0.0 or float(_guards[uid][1]) < -Guard.THROWS - Guard.LEAVES:
			_guards.erase(uid)                # what is still to come is asked for anew below, as it may have been called off
	for uid: int in _ends.keys():
		if not (_stopped.has(uid) and _heavy.has(uid)):
			_ends.erase(uid)
	for t: Dictionary in sim.telegraphs:
		var left: float = float(t["left"]) - _ahead()
		if not bool(t.get("blow", false)) or left > Guard.READY:
			continue
		var from: CombatUnit = sim.unit(int(t["uid"]))
		if from == null or from.boss or not from.active() or from.stagger > 0.0:
			continue
		for h: CombatUnit in sim.in_it(0):
			if sim._inside(t, h.pos) and sim._meets(h, from):
				var at: Vector3 = _meets_at(from, h)       # always asked, as this blade has to stop as well
				var now: float = float(_guards[h.uid][1]) if _guards.has(h.uid) else INF
				if now > left or now < -Guard.THROWS * 0.6:      # the nearest blow first, and none while the one before is still thrown back
					_guards[h.uid] = [at, maxf(0.0, left), from.uid]
				break
	for uid: int in _guards:
		var left: float = float(_guards[uid][1])
		if left >= 0.0 and left < SEES and sim.unit(uid).stagger <= 0.0:
			_guards[uid][0] = _by_the_blade(_guards[uid][0], int(_guards[uid][2]), sim.unit(uid))


## At the very last they go by the blade itself: whoever swings also leans into it, and that is in no drawing.
func _by_the_blade(at: Vector3, foe: int, h: CombatUnit) -> Vector3:
	var steel: PackedVector3Array = people.steel(foe)
	if steel.is_empty():
		return at
	var it: Vector3 = Geometry3D.get_closest_point_to_segment(at, steel[0], steel[1]) - at
	var ahead: Vector3 = way3(h.facing.normalized())
	it -= ahead * minf(0.0, it.dot(ahead))          # never back into themselves
	return at + it.limit_length(0.38) if it.length() < 0.8 else at


## Where in front of them a shield meets a heavy blow that comes down. The blade stops in the last drawing in which it is not yet lower than the shield
## can be held: what lies beyond it would be in them already.
func _meets_at(from: CombatUnit, h: CombatUnit) -> Vector3:
	var at: Vector3 = _shown.get(from.uid, to3(from.pos))
	var on: Vector3 = _shown.get(h.uid, to3(h.pos))
	var way: Vector2 = _towards(at, h, from.facing)
	var front: Vector3 = on - way3(way) * SHIELD_OUT
	var tall: float = people.height(from.uid)
	var high: float = minf(people.height(h.uid) * SHIELD_HIGH, tall * 0.95)      # somebody small does not strike from above
	var layers: Array[String] = ModularSpriteAssembler.monster_layers(MonsterFactory.row(from.kind).get("layers", []))
	var turn: Basis = Basis(Vector3.UP, atan2(way.x, way.y))
	for i: int in 9:
		var when: float = lerpf(LANDS, LOADED, i / 9.0)
		var grip: Vector3 = at + turn * people.reach(from.uid, "chop", layers, when, 0.0)
		var tip: Vector3 = at + turn * people.reach(from.uid, "chop", layers, when, 1.0)
		var along: Vector2 = Vector2((grip - at).dot(way3(way)), (tip - at).dot(way3(way)))
		var there: float = (front - at).dot(way3(way))
		if along.y - along.x < 0.05:          # it points straight up, or no weapon is known
			break
		var p: Vector3 = grip.lerp(tip, clampf((there - along.x) / (along.y - along.x), 0.0, 1.0))
		if p.y - on.y >= high:
			_ends[from.uid] = maxf(LOADED + 0.01, when - STOPS)
			return Vector3(front.x, p.y, front.z) + (Vector3(p.x, 0.0, p.z) - Vector3(front.x, 0.0, front.z)).limit_length(SHIELD_ASIDE)
	return front + Vector3(0, minf(high, tall * 0.7), 0)            # tusks and heads come lower than blades


## Both of them go into it, and it is the weapon that gives.
func _parried(h: CombatUnit, from: CombatUnit) -> void:
	if h == null or from == null:
		return
	var way: Vector2 = (from.pos - h.pos).normalized()
	_guards[h.uid] = [_guards[h.uid][0] if _guards.has(h.uid) else _meets_at(from, h), -0.001, from.uid]
	_blows[h.uid] = [Vector3(way.x, way.y, 0.3), ""]
	_shove[h.uid] = way * 0.10
	_blows[from.uid] = [Vector3(way.x, way.y, 0.9), "arm_r"]
	_shove[from.uid] = way * 0.25
	_bite(h.uid, 0.05)
	_bite(from.uid, 0.05)
	_stopped[from.uid] = true
	if _heavy.has(from.uid):
		_heavy[from.uid][2] = 0.0


func _pace() -> float:
	return InterferenceController.SLOWMO_SCALE if sim.ctl.slowmo else 1.0


## Seconds of the fight since the rules last moved it on: fewer than on the clock when time is slowed, and while the fight is paused it waits.
func _ahead() -> float:
	return (minf(_since_tick, STEP) if sim.outcome == "" else _since_tick) * _pace()


## How far into the picture of their technique somebody is, or -1. Only blows have one: a raised guard or a spell has its own movement.
func _deed_of(u: CombatUnit, act: String, held: bool, delta: float) -> float:
	if not _deed.has(u.uid):
		return -1.0
	var since: float = float(_deed[u.uid]) + (0.0 if held else delta)
	var swinging: bool = u.state == u.swing and u.windup < 0.0
	if not u.active() or not (swinging or act == "ready" and since > delta) or ModularSpriteAssembler.technique_time(since, u.swing) < 0.0:
		_deed.erase(u.uid)
		return -1.0
	_deed[u.uid] = since
	return since


func _anim_time(u: CombatUnit, act: String, held: bool, delta: float) -> float:
	var t: float = u.state_time + (_ahead() if not u.dead else 0.0)
	if act != u.state:
		return t + float(u.uid % 7) * 0.21        # a squad that breathes in step looks like a machine
	if u.state in ["weapon_swing", "attack"] and not u.boss:
		var total: float = float(_wind.get(u.uid, 0.0))
		if u.windup >= 0.0:
			total = u.state_time + u.windup
			_wind[u.uid] = total
			_stopped.erase(u.uid)
			t = swing_time(minf(t, total), maxf(0.0, total - t))
		else:
			t = LANDS + maxf(0.0, t - total)
			if _stopped.has(u.uid):                # it did not go through: back the way it came
				t = maxf(0.1, LANDS - (t - LANDS) * 0.8)
	if held:
		_lag[u.uid] = float(_lag.get(u.uid, 0.0)) + delta
	else:
		_lag[u.uid] = maxf(0.0, float(_lag.get(u.uid, 0.0)) - delta * 0.8)
	if u.state in ["hit", "weapon_swing", "attack", "block"]:
		t = maxf(0.0, t - float(_lag[u.uid]))
	return t


func _closest_foe(u: CombatUnit) -> CombatUnit:
	var best: CombatUnit = null
	for o: CombatUnit in sim.living(1 - u.team):
		if best == null or o.pos.distance_squared_to(u.pos) < best.pos.distance_squared_to(u.pos):
			best = o
	return best


## The arc belongs to the last tenth of the wind-up, so steel and light arrive together.
func _swing_arc(u: CombatUnit, p: Vector3) -> void:
	if u.windup < 0.0 or not u.active():
		_swung.erase(u.uid)
		return
	if u.style != "melee" or u.windup > 0.06 or _swung.has(u.uid):
		return
	_swung[u.uid] = true
	var turn: float = screen_angle(u.facing)
	var color: Color = Color("4fb4ff") if u.team == 0 else Color("ff7a3a")
	if u.hero != null and not u.hero.fused_skills.is_empty():
		color = Color("ffc02e")
	elif u.enraged:
		color = Color("ff3d2e")
	var up: float = chest(u)
	var blow: String = people.blow_of(u.uid)
	if LEVEL.has(blow):                  # the light goes the way the blade does: level, and as high as it is meant to land
		var at: float = people.height(u.uid) * float(HIGH[_meant[u.uid][1]]) if _meant.has(u.uid) else up
		fx.play(Fx.ARC, p + Vector3(0, at, 0) + way3(u.facing) * 0.2, Vector2.ONE * (u.reach + 0.45) * 2.0, color, 0.20, 0.0, "flat", atan2(-u.facing.y, u.facing.x))
		if LEVEL[blow]:
			fx.flip_last()
	elif u.swing == "attack":
		fx.play(Fx.STREAK, p + Vector3(0, up, 0.1) + way3(u.facing) * (u.reach * 0.62), Vector2(u.reach * 1.3, 0.5), color, 0.16, 0.0, "face", turn)
	else:
		fx.play(Fx.ARC, p + Vector3(0, up, 0.1) + way3(u.facing) * 0.25, Vector2.ONE * (u.reach + 0.45) * (2.0 if u.team == 0 else 1.7 if not u.boss else 2.0), color, 0.20 if not u.boss else 0.28, 0.0, "face", turn)
		if u.facing.x < 0.0:
			fx.flip_last()


# ------------------------------------------------------------------ things that are built, dropped and broken

func _structure(id: Variant) -> Dictionary:
	if "structures" in sim:
		for s: Dictionary in sim.get("structures"):
			if str(s["id"]) == str(id):
				return s
	return {}


func _draw_structures() -> void:
	for s: Dictionary in sim.get("structures"):
		var id: String = str(s["id"])
		var alive: bool = float(s["hp"]) > 0.0
		if not _built.has(id):
			var kit: ArenaKit = ArenaKit.new()
			ArenaThings.build(kit, s["kind"], float(s["radius"]))
			var n: MeshInstance3D = kit.node()
			n.material_override = place.prop_material()
			add_child(n)
			_built[id] = n
		var node: MeshInstance3D = _built[id]
		node.visible = alive
		var worn: float = 1.0 - clampf(float(s["hp"]) / maxf(1.0, float(s["max_hp"])), 0.0, 1.0)
		node.position = to3(s["pos"])
		node.rotation.z = worn * 0.10 * sin(float(id.hash() % 7))
		if not alive:
			continue
		marks.shadow(node.position, float(s["radius"]) * 0.9)
		if s["kind"] == "crystal":
			fx.hold(Fx.GLOW, node.position + Vector3(0, 1.5, 0), Vector2.ONE * 4.0, Color("6fd3ff", 0.5), 0.0)
		if s["kind"] in ["crystal", "gate", "wagon", "altar", "bell"]:
			# How it is doing, as a ring that shortens
			marks.disc(node.position, float(s["radius"]) + 0.35, Color("34d399").lerp(Color("f43f5e"), worn), 3)
		if worn > 0.6 and randf() < 0.05:
			fx.play(Fx.SMOKE, node.position + Vector3(0, 1.0, 0), Vector2.ONE, Color("4a4444", 0.7), 1.4, 0.9, "face", 0.0, Vector3(0.2, 1.0, 0), 1.0)


## What nobody was told about, from the moment it can be seen: smoke and fire, or dust.
func _draw_surprise() -> void:
	var q: Dictionary = Surprise.of(sim)
	if q.is_empty() or q["state"] == "done" and q["kind"] != "house" and not Surprise.row(sim).has("shows") or place.unseen.at(q["at"]) < 0.4:
		return
	var at: Vector3 = to3(q["at"])
	match q["kind"]:
		"house":
			at.z -= 1.9                  # they stand at its door
			if not _built.has("surprise"):
				var kit: ArenaKit = ArenaKit.new()
				ArenaThings.build(kit, "house", 1.4)
				var n: MeshInstance3D = kit.node()
				n.material_override = place.prop_material()
				n.position = at
				add_child(n)
				_built["surprise"] = n
			for i: int in 4:
				fx.hold(Fx.FLAME, at + Vector3(-1.1 + i * 0.75, 1.3 + 0.5 * (i % 2), 0.5 * (i % 2)), Vector2(1.4, 2.4), Color("ff7416"), fmod(_age * 0.9 + i * 0.3, 1.0), 0.0, "up")
			fx.hold(Fx.GLOW, at + Vector3(0, 1.0, 0), Vector2.ONE * 6.0, Color("ff7a28", 0.3), 0.0)
			if fmod(_age, 0.5) < get_process_delta_time():
				fx.play(Fx.SMOKE, at + Vector3(0, 3.0, 0), Vector2.ONE * 2.0, Color("4a4444", 0.6), 2.6, 0.9, "face", 0.0, Vector3(0.3, 1.2, 0), 1.2)
		"deserter":
			marks.disc(at, 0.7, Color("c4b5fd", 0.5), 5)
			fx.hold(Fx.SPARK, at + Vector3(0, 1.4, 0), Vector2.ONE * 0.8, Color("c4b5fd"), fmod(_age * 0.6, 1.0))
		_ when Surprise.row(sim).has("shows"):
			if not _built.has("surprise"):
				var kit: ArenaKit = ArenaKit.new()
				for p: Array in Surprise.row(sim)["shows"]:
					kit.piece(p[0], Vector3(p[1], 0, p[2]), p[3], Vector3.ONE * float(p[4]))
				var n: MeshInstance3D = kit.node()
				n.material_override = place.prop_material()
				n.position = at
				add_child(n)
				_built["surprise"] = n
			if q["state"] != "done":
				marks.disc(at, 1.6, Color("f2c27a", 0.35 + 0.1 * sin(_age * 2.5)), 5)
		_:
			if fmod(_age, 0.35) < get_process_delta_time():
				_dust((q["at"] as Vector2) + Vector2.from_angle(_age * 7.0) * 1.4, 5, 1.2, 1.0)
				sparks.burst(at + Vector3(0, 0.9, 0), Color("ffd45e"), 6, 2.4, 0.4, 0.0)


## The way home: the portal where they came in, and the weather on the way if that is what it is.
func _draw_way_back() -> void:
	if not WayBack.on(sim):
		return
	var door: Vector3 = to3(sim.bp.spawn_point())
	marks.disc(door, 1.3 + 0.1 * sin(_age * 3.0), Color("34d399", 0.6), 3)
	fx.hold(Fx.GLOW, door + Vector3(0, 1.2, 0), Vector2.ONE * 4.0, Color("34d399", 0.35), 0.0)
	if WayBack.of(sim)["kind"] == "weather" and fmod(_age, 0.22) < get_process_delta_time():
		_dust(Explore.middle(sim) + Vector2.from_angle(_age * 5.0) * 5.0, 4, 1.6, 2.4)


## Places that are good for more than standing on. Quiet marks: brighter when somebody stands where it would hurt.
func _draw_ground() -> void:
	for p: Dictionary in Ground.places(sim):
		if p["done"] or place.unseen.at(p["at"]) < 0.4:
			continue
		var tone: Color = {"wall": Color("c9b79c"), "grass": Color("d9b04a"), "ice": Color("9fd4f0")}[p["kind"]]
		var now: bool = Ground.worth(sim, p) >= 2
		marks.disc(to3(p["at"]), float(p["radius"]), Color(tone, 0.5 + 0.2 * sin(_age * 6.0) if now else 0.22), 5 if p["kind"] != "wall" else 3)
		if fmod(_age * 0.4 + p["at"].x, 1.0) < 0.2:
			fx.hold(Fx.SPARK, to3(p["at"], 0.6), Vector2.ONE * 0.7, tone, fmod(_age * 0.4 + p["at"].x, 1.0) / 0.2)


## What nobody has seen is dark, see Unseen. What there is to find lies where it lies.
func _draw_tour() -> void:
	place.unseen.follow(sim, get_process_delta_time())
	for i: int in (sim.tour["finds"] as Array).size():
		var f: Dictionary = sim.tour["finds"][i]
		var at: Vector3 = to3(f["at"])
		var id: String = "find%d" % i
		if not _built.has(id):
			var kit: ArenaKit = ArenaKit.new()
			ArenaThings.build(kit, {"chest": "box", "camp": "bed", "page": "post", "captive": "post", "supplies": "box", "warning": "post", "robbed": "box", "shortway": "trapdoor"}[f["kind"]], 0.8)
			var n: MeshInstance3D = kit.node()
			n.material_override = place.prop_material()
			n.position = at
			add_child(n)
			_built[id] = n
		if f["by"] != "" or place.unseen.at(f["at"]) < 0.4:
			continue
		marks.shadow(at, 0.85)
		var wink: float = fmod(_age * 0.5 + i * 0.37, 1.0)
		if wink < 0.25:
			fx.hold(Fx.SPARK, at + Vector3(0.1, 1.0, 0.4), Vector2.ONE * 0.8, Color("fbbf24"), wink / 0.25)
		var part: float = 1.0 - float(f["left"]) / float(Explore.row(f["kind"])["takes"])
		if part > 0.0:
			marks.disc(at, 0.3 + 0.9 * part, Color("fbbf24", 0.75), 3)


## The thing no goal mentions. It is simply there. The only hint is a glint, the same one a dropped weapon has.
func _draw_trace() -> void:
	var t: Dictionary = sim.get("trace")
	if t.is_empty():
		return
	var r: Dictionary = Trace.row(int(t["floor"]))
	for i: int in sim.bp.trace.size():
		var id: String = "trace%d" % i
		var at: Vector3 = to3(sim.bp.trace[i])
		if not _built.has(id):
			var kit: ArenaKit = ArenaKit.new()
			ArenaThings.build(kit, str(r["thing"]), 0.8)
			var n: MeshInstance3D = kit.node()
			n.material_override = place.prop_material()
			n.position = at
			n.rotation.y = 0.35 if i % 2 == 0 else -0.4
			if str(r["thing"]) == "cart":
				n.scale = Vector3.ONE * 1.2
			add_child(n)
			_built[id] = n
		marks.shadow(at, 1.15 if str(r["thing"]) == "cart" else 0.85)
		if t["places"][i]:
			continue
		var wink: float = fmod(_age * 0.4 + i * 0.37, 1.0)
		if wink < 0.2:
			fx.hold(Fx.SPARK, at + Vector3(0.1, 1.0, 0.4), Vector2.ONE * 0.7, Color("e8dcc0"), wink / 0.2)
		var part: float = 1.0 - float(t["left"]) / maxf(0.1, float(r["seconds"]))
		if part > 0.0 and Trace._next(sim, sim.bp.trace[i]) == i and sim.living(0).any(func(u: CombatUnit) -> bool: return u.pos.distance_to(sim.bp.trace[i]) < 3.0):
			marks.disc(at, 0.3 + 0.9 * part, Color("e8dcc0", 0.75), 3)


## A crate from the combat shop comes down on a column of light.
func _drop_crate(at: Vector2) -> void:
	var kit: ArenaKit = ArenaKit.new()
	ArenaThings.build(kit, "crate", 0.45)
	var n: MeshInstance3D = kit.node()
	n.material_override = place.prop_material()
	n.position = to3(at, 9.0)
	add_child(n)
	_falling.append({"node": n, "at": at, "t": 0.0})
	fx.play(Fx.BEAM, to3(at, 4.5), Vector2(1.8, 9.0), Color("fbbf24"), 1.4, 0.0, "up")
	fx.play(Fx.RING, to3(at, 0.08), Vector2.ONE * 3.4, Color("fbbf24"), 0.6, 0.0, "flat")


func _draw_drops(delta: float) -> void:
	for f: Dictionary in _falling.duplicate():
		var before: float = f["t"]
		f["t"] = before + delta
		var t: float = f["t"]
		var n: MeshInstance3D = f["node"]
		n.position.y = maxf(0.0, 9.0 * (1.0 - pow(t / 0.45, 2.0)))
		if before < 0.45 and t >= 0.45:
			_dust(f["at"], 7, 0.9, 1.0)
			camera.shake = maxf(camera.shake, 0.35)
			Sound.play("thud", -4.0)
		if t > 1.1:
			sparks.debris(to3(f["at"], 0.4), WOOD, 14, 4.5, 2.0, 0.3)
			fx.play(Fx.SPARKLE, to3(f["at"], 1.0), Vector2(1.8, 2.4), Color("ffe08a"), 0.9, 0.0, "up")
			n.queue_free()
			_falling.erase(f)


## The body gives way to a blow the way it came, and the harder the more of its health it cost.
func _thrown_back(t: CombatUnit, by: CombatUnit, amount: float, part: String = "") -> void:
	if t == null or by == null or t.dead:
		return
	var way: Vector2 = (t.pos - by.pos).normalized()
	_blows[t.uid] = [Vector3(way.x, way.y, clampf(amount / maxf(1.0, t.max_hp) * 4.0, 0.05, 1.0) * (0.35 if t.boss else 1.0)), part]
