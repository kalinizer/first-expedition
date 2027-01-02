class_name LiveFigures extends Node3D
## People and monsters with real bodies: they turn through every angle, one movement flows into the next, and cloth and hair swing after
## them. Takes the same layers as the drawn figures did (ModularSpriteAssembler.hero_layers and so on): begin(), add() for each, finish().
##
## assets/live/<kind>.glb holds one skeleton, one long clip with every movement, and every piece that kind can wear as a mesh of its own
## (built by tools/figures). The pieces somebody wears are joined into one mesh, kept for everybody dressed alike.
##
## The camera looks down steeply, but the figures are meant to be seen almost level. So every body is leaned onto an upright plane (see
## lean()): the picture has the proportions of a standing person, the depth stays honest enough to walk behind a post.

const WHIRLS: float = 2.6                # who goes all the way round is thrown by the whole body, not by one joint after the other
const MODELS: String = "res://assets/figures/"        # the models in use. Whatever is not there yet comes from the old ones
const OLD_MODELS: String = "res://assets/live/"
const SEEN_FROM: float = 14.0        # degrees above level
const BLEND: Dictionary = {"hit": 0.05, "death": 0.10, "weapon_swing": 0.09, "attack": 0.09, "stab": 0.09, "chop": 0.09, "back_cut": 0.09, "low_cut": 0.09, "pole_sweep": 0.09, "pole_high": 0.09, "block": 0.07}
const UPRIGHT: float = 0.9           # how much of the tipping towards the sides of the picture is taken back
const SEAM: float = 0.07              # seconds on either side of the join of a looping clip that are bridged
const BLEND_ELSE: float = 0.18
static var STRIKES: Dictionary = Stances.with(["weapon_swing", "attack", "stab", "chop", "back_cut", "low_cut", "pole_sweep", "pole_high", "shoot", "cast", "block", "shoot_cross"], "strikes")
const CROWD: int = 14
const AHEAD: float = 0.0
const HEFT: Dictionary = {"great": 1.35, "hammer": 1.35, "maul": 1.45, "axe": 1.2, "mace": 1.2, "club": 1.2, "dagger": 0.85, "knife": 0.85, "wand": 0.85}
const TURNS: float = 95.0            # how fast a body can begin or end a turn, radians a second a second
const TURNS_CALM: float = 26.0         # the same at home
const ROUND: float = 5.0               # and never faster than this, radians a second
const TURN: float = 11.0             # how briskly somebody turns
static var STILL: Dictionary = Stances.with(["idle", "ready", "idle_pole", "ready_pole", "ready_bow", "ready_open"], "still")
const KNEELS: float = 0.55             # seconds of getting up that are spent on a knee
const LAIN: float = 0.52               # seconds into a fall: from here on they only lie
const GATHERS: float = 0.9             # and before it, out of how they lie
const LATE: Dictionary = {"spine_01": 0.03, "spine_02": 0.05, "spine_03": 0.07, "waist": 0.03, "chest": 0.07, "clavicle": 0.08, "upperarm": 0.08, "lowerarm": 0.12, "hand": 0.15, "neck": 0.09, "head": 0.12}
const FIRST: float = 1.0 / 30.0
const LANDS: float = 4.0 / 12.0        # the same as ArenaView.LANDS: when the drawing touches
const COILED: float = 2.9 / 12.0        # the same as ArenaView.LOADED: when it is furthest back
static var REACHES: Dictionary = Stances.with(["weapon_swing", "attack", "stab", "chop", "back_cut", "low_cut", "pole_sweep", "pole_high"], "reaches")
static var HOLDS: Dictionary = Stances.with(["attack", "chop", "ready_pole", "stab", "pole_sweep", "pole_high"], "holds")
static var CUTS: Dictionary = Stances.with(["weapon_swing", "chop", "back_cut", "low_cut", "pole_sweep"], "cuts")
static var SWEEPS: Dictionary = Stances.sweeps({"weapon_swing": 1.0, "low_cut": 1.0, "pole_sweep": 1.0, "back_cut": -1.0, "attack": 0.4, "stab": 0.4, "pole_high": 0.4, "chop": 0.1})      # which way a blow takes the shoulders, more or less: 1 to their left
const POLES: Array[String] = ["spear", "fork", "staff", "crook", "standard", "banner"]
const WIELDS: String = "~:"
const LEGS: Array[String] = ["thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky", "thumb"]
const TRUNK: Array = [["pelvis", Vector3.ZERO, 0.15], ["spine_02", Vector3.ZERO, 0.14], ["spine_03", Vector3(0, 0.1, 0), 0.15], ["head", Vector3(0, 0.1, 0), 0.12]]          # bone, from it, how thick: what a shield goes round
const HEEL: float = 0.5                # of the way from ankle to ball, so far back again
const FOOT_WIDE: float = 0.20          # the strings of a skirt are this far apart, and none of them may leave a heel between
const FOOT_THICK: float = 0.09
const LOOSE: Array[String] = ["skirt", "cape", "scarf", "hair_", "sleeve"]
const LIMBS: Array = [["thigh_l", "calf_l", 0.105], ["thigh_r", "calf_r", 0.105], ["calf_l", "foot_l", 0.085], ["calf_r", "foot_r", 0.085]]
## How the head of the drawn figures is put together here.
const HEADS: Dictionary = {"bald": [], "beard": ["hair_receding", "beard_full"], "topknot": ["hair_topknot", "beard_goatee"],
	"bandana": ["hair_under", "hat_bandana"], "hood": ["hair_under", "hat_hood"], "helm": ["hat_helm"]}
const PIECES: Dictionary = {"main_wraps": ["wraps_r"], "off_wraps": ["wraps_l"], "off_satchel": ["satchel"], "main_bow": ["main_bow", "arrow", "quiver"]}
## Clothes that get a collar, and which colour of the person it has
const COLLARS: Dictionary = {"body_leather": 6, "body_vest": 6, "body_tunic": 3, "body_apron": 3, "body_rags": 3, "body_mail": 3, "body_coat": 3}
## What the shader has to know a piece by: eyes can shut, an arrow leaves the string, brows show the mood.
const MOVING: Dictionary = {"eyes": 5.0, "shut": 6.0, "arrow": 7.0, "brows": 8.0}
const MOODS: Dictionary = {"worried": 1.0, "shocked": 2.0, "angry": 3.0, "tired": 4.0}

## The same for the finely made, whose whole face moves: how much angry, sad, wide, smile and grim, and how far the lids come down.
const FACES: Dictionary = {"worried": [0.0, 0.75, 0.0, 0.0, 0.0, 0.0], "shocked": [0.0, 0.25, 0.75, 0.0, 0.0, 0.0], "angry": [0.9, 0.0, 0.0, 0.0, 0.3, 0.0],
	"tired": [0.0, 0.35, 0.0, 0.0, 0.0, 0.42], "glad": [0.0, 0.0, 0.0, 0.95, 0.0, 0.12], "sad": [0.0, 1.0, 0.0, 0.0, 0.0, 0.25], "hurt": [0.35, 0.45, 0.0, 0.0, 0.8, 0.6],
	"grim": [0.22, 0.0, 0.0, 0.0, 0.85, 0.10], "warm": [0.0, 0.0, 0.0, 0.45, 0.0, 0.05]}
const FACE_SHAPES: Array[String] = ["angry", "sad", "wide", "smile", "grim"]
const EYES_GO: Vector2 = Vector2(0.0055, 0.0032)        # how far an iris can move in its eye, in metres
const MOVES: int = (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)

var _looks: Array[ShaderMaterial] = []      # four ways of showing the others (see _ready), then the same four for the finely made
var _stars: Dictionary = {}                 # a look of StarLook and which of those four ways -> its material
var _shaders: Array[ShaderMaterial] = []    # every pass, for what all of them have to know
var _lean: Basis
var _bodies: Dictionary = {}                # who -> Body
var _seen: Dictionary = {}
var _lamps: Dictionary = {}
var _trails: ImmediateMesh
static var _kinds: Dictionary = {}


class Kind:
	var scene: PackedScene
	var clip: Animation
	var spans: Dictionary
	var lesson: Stances.Body         # what it can learn beside that, null for none
	var start: float
	var tall: float
	var woman: bool = false
	var neck: Vector2i = Vector2i.ZERO   # the bones of neck and chest, as the skin counts them
	var pieces: Dictionary = {}      # name -> mesh arrays
	var shapes: Dictionary = {}      # name -> {shape of the face: how far each corner moves}
	var feels: ImageTexture          # the same for FACE_SHAPES, for the shader, see star_feel
	var feel_rows: int = 0
	var skin: Skin
	var reaches: Dictionary = {}     # movement and weapon -> where it lands, see reach_of
	var shaft: Array = []            # a shaft in the right fist: [a point on it, its direction], in the space of that hand
	var fist: Vector3                # where it goes through the left one
	var palms: Dictionary = {}       # "l" and "r" -> Hands.Palm
	var moved: Dictionary = {}       # a piece -> how it was brought into the fist, in the space of the hand
	var shield: Basis                # see Hands.shield_of
	var worn: Dictionary = {}        # which pieces -> [mesh, {bone name: true}, tip of the weapon]


class Body:
	var kind: String
	var key: String
	var node: Node3D
	var root: Node3D                 # carries the falling over and the steps of a movement
	var bones: Skeleton3D
	var mesh: MeshInstance3D
	var turn_of: Array = []          # [track, bone]
	var turn_fingers: Array = []
	var move_of: Array = []
	var root_turn: int = -1
	var root_move: int = -1
	var legs: Dictionary = {}
	var limbs: Array = []
	var hand: int = -1
	var tip: Vector3
	var act: String = ""
	var time: float = 0.0
	var yaw: float = 0.0
	var spin: float = 0.0
	var steps: float = 0.0
	var mix: float = 1.0
	var mix_for: float = 0.1
	var was: Array[Quaternion] = []
	var was_at: Dictionary = {}
	var was_root: Transform3D
	var chains: Array = []           # of loose cloth: {bones, hold, rest, long, off_legs, at, old}
	var trail: Array = []            # [tip, further in, age]
	var unmoved: float = 0.0         # seconds since it was last posed
	var turns: int = 0
	var motion: Motion.State
	var placed: bool = false
	var stood: Array = []                 # which feet were on the ground in the last picture
	var lands: bool = false               # one has just come down
	var ahead: bool = false               # was moved over the ground since its joints were last looked at
	var hop: float = 0.0                  # how high they are off the ground, running
	var up: float = 0.0
	var arms: Dictionary = {}
	var falls: float = NAN               # which way they turn as they go down
	var down: String = "death"           # and with which drawing
	var blow: Array = ["", ""]           # what their weapon does by itself, and the drawing chosen for it, see Blows
	var guard: String = "ready"          # how they last stood
	var size: float = 1.0
	var high: float = NAN                # where the weapon is meant to land, metres above the ground of a body of this kind
	var late: Dictionary = {}            # bone -> how much later than the knees it falls, seconds
	var both: bool = false               # holds a shaft in both hands
	var other: int = -1                  # the left hand
	var shield: Guard.Hold               # the shield arm, while it is at a blow
	var carries: int = -1                # the bone of the shield they have
	var plate: AABB                      # how large that is, see Hands.shield
	var trunk: Array = []
	var eased: Dictionary = {}           # see Hands.softly
	var beside: float = 0.0              # 1: the shield hangs at their side
	var held: bool = false               # a blow is still in them and they do not move
	var tired: float = 0.0               # how low the arms hang from weariness, and what that is easing towards
	var droop: float = 0.0
	var shakes: float = 0.0              # how much their hands tremble
	var lurch: float = 0.0               # thrown forward out of balance, and what that is easing towards
	var lurching: float = 0.0
	var wrench: float = 0.0              # hauling at something that will not come
	var hunch: float = 0.0               # doubled over a wound, and what that is easing towards
	var bent: float = 0.0
	var answer: Vector2 = Vector2.ZERO   # (1 nods, -1 shakes the head; seconds into it)
	var tell: Dictionary = {}            # the outline of a wind-up, and how far they are into it
	var told_by: float = 0.0
	var telling: float = 0.0
	var grips: Array = ["", ""]          # what the right hand and the left are closed on: "hold", "fist" or nothing
	var closes: Array = []               # fingers on their way: [bone, from, to]
	var closed: float = 1.0
	var slopes: Slopes.Hold              # how the feet sit when the ground beside them is not level
	var asked: String = ""               # the layers and cut that the four below were worked out for
	var acts: Dictionary = {}            # state -> which movement that is
	var heft: float = 1.0
	var two_handed: bool = false
	var stance: String = ""             # how they stand with what they carry, see Stances
	var flies: bool = false              # has a flag, which is carried upright however they go
	var flag_arm: Dictionary = {}
	var near_by: bool = true             # close enough for fingers to be seen
	var work: Footwork.State             # steps, weight, breath and the free hand
	var touches: Vector3 = Vector3.INF   # what that hand is on, in the world
	var behind: float = 0.0              # how much of their guard they keep up while they run
	var code: String = ""                # of the finely made, see StarLook
	var told: Dictionary = {}            # what the shader was last told about them
	var feels: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]          # how much of each of FACE_SHAPES there is now, and the lids
	var head: int = -1
	var head_rest: Quaternion


func _ready() -> void:
	for which: int in 8:                 # 1: shows through whoever stands in front, 2: a pale line outside the ink, 4: finely made
		var skin: ShaderMaterial = _pass(preload("res://render/shaders/live_figure.gdshader"))
		skin.set_shader_parameter("palette_lut", Palettes.texture())
		skin.set_shader_parameter("face_art", preload("res://assets/figures/skin/face.png"))
		skin.set_shader_parameter("detail_art", preload("res://assets/figures/skin/detail.png"))
		var last: ShaderMaterial = _pass(preload("res://render/shaders/live_ink.gdshader"))
		last.set_shader_parameter("palette_lut", Palettes.texture())
		skin.next_pass = last
		if which & 2:
			last.next_pass = _pass(preload("res://render/star/star_edge.gdshader") if which & 4 else preload("res://render/shaders/live_edge.gdshader"))
			last = last.next_pass
			last.set_shader_parameter("wide", 2.7)
			last.set_shader_parameter("behind", 0.14)
		if which & 1:
			last.next_pass = _pass(preload("res://render/shaders/live_xray.gdshader"))
			last = last.next_pass
			last.render_priority = 1
		_looks.append(skin)
	_trails = ImmediateMesh.new()
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = _trails
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plain: StandardMaterial3D = StandardMaterial3D.new()
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plain.vertex_color_use_as_albedo = true
	plain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = plain
	add_child(node)
	fit_to_pitch(MasterCamera.PITCH)


func _pass(shader: Shader) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = shader
	_shaders.append(m)
	return m


## The materials of somebody finely made. Every look has its own, because its dyes are too many for one figure to carry along.
func _star_look(code: String, which: int) -> ShaderMaterial:
	var base: ShaderMaterial = _looks[4 + which]
	var key: String = code + str(which)
	if not _stars.has(key):
		var skin: ShaderMaterial = _pass(preload("res://render/star/star_fight.gdshader"))
		var ink: ShaderMaterial = _pass(preload("res://render/star/star_ink.gdshader"))
		for m: Array in [[skin, base], [ink, base.next_pass]]:
			for u: Dictionary in (m[0] as ShaderMaterial).shader.get_shader_uniform_list():
				var set_to: Variant = (m[1] as ShaderMaterial).get_shader_parameter(u["name"])
				if set_to != null and u["name"] != "face_art" and u["name"] != "edge":
					(m[0] as ShaderMaterial).set_shader_parameter(u["name"], set_to)
		StarLook.paint(skin, ink, code)
		var k: Kind = _kind("star_her" if StarLook.home(StarLook._look(code)).ends_with("her/") else "star")
		for m: ShaderMaterial in [skin, ink]:
			m.set_shader_parameter("feels", k.feels)
			m.set_shader_parameter("feel_rows", k.feel_rows)
		skin.next_pass = ink
		_stars[key] = skin
	var made: ShaderMaterial = _stars[key]
	if made.next_pass.next_pass != base.next_pass.next_pass:          # the shadow on the ground, and the one who is seen through others
		made.next_pass.next_pass = base.next_pass.next_pass
	return made


## Lays everybody on the ground along the sunlight, for one more draw call each. lean: where the tip of a one metre tall thing falls.
func cast_shadows(lean: Vector2) -> void:
	for skin: ShaderMaterial in _looks:
		var m: ShaderMaterial = _pass(preload("res://render/shaders/live_shadow.gdshader"))
		m.set_shader_parameter("lean", lean)
		m.render_priority = -1
		m.next_pass = skin.next_pass.next_pass
		skin.next_pass.next_pass = m
	fit_to_pitch(MasterCamera.PITCH)


## Where the chin of somebody standing is, from their feet.
func chin(kind: String) -> Vector3:
	return _lean * Vector3(0, _kind(kind).tall * 0.865, 0)


## For a hand that is to be seen on something which is not fitted to the picture, like a wall: how a body standing there is.
func fitted(at: Vector3) -> Basis:
	return _stands(at)


## The lean brings a head nearer to the camera than the feet, so near the sides of the picture people would tip outwards like nine-pins.
## This turns most of that back, for the place they stand on.
func _stands(at: Vector3) -> Basis:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null or eye.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return _lean
	var from: Transform3D = eye.global_transform
	var there: Vector3 = at - from.origin
	var deep: float = maxf(2.0, -there.dot(from.basis.z))
	var over: float = there.dot(from.basis.x) * _lean.y.dot(from.basis.z) / deep
	return Basis(_lean.x, _lean.y - from.basis.x * over * UPRIGHT, _lean.z)


## Matches the lean of the bodies to the camera.
func fit_to_pitch(pitch: float) -> void:
	var stretch: float = lerpf(1.0, 1.0 / cos(deg_to_rad(pitch)), 0.85)
	var a: float = deg_to_rad(SEEN_FROM)
	var toward: Vector3 = Vector3(0, sin(deg_to_rad(pitch)), cos(deg_to_rad(pitch))) * 0.5
	_lean = Basis(Vector3.RIGHT, Vector3.UP * stretch * cos(a) + toward * sin(a), Vector3.DOWN * stretch * sin(a) + toward * cos(a))
	for m: ShaderMaterial in _shaders:
		m.set_shader_parameter("upright", Basis(Vector3.RIGHT, a) * _lean.inverse())
		m.set_shader_parameter("leaned", _lean)
		m.set_shader_parameter("unleaned", _lean.inverse())


## For a picture taken from in front: nobody is leaned back to meet a camera above them.
func stand_straight() -> void:
	_lean = Basis.IDENTITY
	for m: ShaderMaterial in _shaders:
		for part: String in ["upright", "leaned", "unleaned"]:
			m.set_shader_parameter(part, Basis.IDENTITY)


## Where the point between somebody's eyes is, in the world.
func eyes_of(who: Variant) -> Vector3:
	var b: Body = _bodies[who]
	var k: Kind = _kind(b.kind)
	if not k.has_meta("eyes"):
		var sum: Vector3 = Vector3.ZERO
		var all: PackedVector3Array = k.pieces["iris" if k.pieces.has("iris") else "eyes"][Mesh.ARRAY_VERTEX]
		for v: Vector3 in all:
			sum += v / all.size()
		k.set_meta("eyes", sum)
	var head: int = b.bones.find_bone("head")
	return b.node.transform * _between(b) * b.bones.get_bone_global_pose(head) * b.bones.get_bone_global_rest(head).affine_inverse() * (k.get_meta("eyes") as Vector3)


## Whether the clothes for these layers are sewn. If not, that has begun: ask again in the next frame.
static func is_ready(kind: String, layers: Array[String], cut: String = "") -> bool:
	return _is_ready(kind, _kind(kind), pieces_of(kind, layers, cut))


## Lights people with the same lamps as the stone they stand on.
func light_with(lamps: Dictionary) -> void:
	_lamps = lamps


## Makes the clothes of somebody who will come later, so that the game does not stop when they do.
static func prepare(layers: Array[String], cut: String = "") -> void:
	var kind: String = kind_of(layers)
	_dress(_kind(kind), pieces_of(kind, layers, cut))


var thrifty: bool = OS.has_feature("mobile")   # in a crowd, whoever only stands about moves on in every second picture
var out_of_sight: bool = false       # leave people alone who are not in the picture
var on_step: Callable                  # (who, where), called when a foot comes down in walking
var patient: bool = false            # new clothes may come a few frames late, so that nothing stops for them
var fineness: float = 0.0            # how early somebody gets the coarser copies of their mesh when they are small. 0: by the quality level; more is finer
var every: int = 1                   # pose everybody only each so many frames, for when they are small. They still walk in every one
var _edges: Array[Plane] = []


func begin() -> void:
	_seen.clear()
	_edges.clear()
	var eye: Camera3D = get_viewport().get_camera_3d() if out_of_sight else null
	if eye != null:
		_edges = eye.get_frustum()


## Whether somebody can stay in the pose they have for this frame.
func _in_picture(at: Vector3) -> bool:
	return _edges.all(func(p: Plane) -> bool: return p.distance_to(at + Vector3.UP) <= 2.5)


## Whoever lies on a slope lies along it. much: how far down they are, 0 to 1.
static func _lies(ground: Callable, at: Vector3, much: float) -> Basis:
	var p: Vector2 = Vector2(at.x, at.z)
	var x: float = float(ground.call(p + Vector2(0.5, 0))) - float(ground.call(p - Vector2(0.5, 0)))
	var z: float = float(ground.call(p + Vector2(0, 0.5))) - float(ground.call(p - Vector2(0, 0.5)))
	var up: Vector3 = Vector3(-x, 1.0, -z).normalized()
	return Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, up), much)) if up.y < 0.9999 else Basis.IDENTITY


func _rests(b: Body, at: Vector3) -> bool:
	if not _in_picture(at):
		return true
	b.turns += 1
	if thrifty and every == 1 and _bodies.size() > CROWD and STILL.has(b.act):      # nobody sees thirty breaths' pictures a second from sixty
		return b.turns % 2 != 0
	return every > 1 and b.turns % every != 0


func finish(delta: float = 0.0) -> void:
	for who: Variant in _bodies.keys():
		if not _seen.has(who):
			(_bodies[who] as Body).node.queue_free()
			_bodies.erase(who)
	_draw_trails(delta)


# ------------------------------------------------------------------ what somebody is made of

static func kind_of(layers: Array[String]) -> String:
	if layers.has("star"):               # somebody finely made, see StarLook
		return "star"
	if layers.has("star_her"):
		return "star_her"
	var slight: bool = false
	for l: String in layers:
		if l == "body_chief": return "chief"
		if l in ["body_toad", "body_drake", "body_dragon", "body_egg", "body_wolf", "body_stag", "body_hart", "body_tusker", "body_moth", "body_worm", "body_statue", "body_castellan"]: return l.trim_prefix("body_")
		if l.begins_with("body_warg"): return "warg"
		if l.begins_with("body_goblin"): return "goblin"
		if l.begins_with("body_hob"): return "hob"
		slight = slight or l.ends_with("_slim") or ModularSpriteAssembler.SLIGHT_HEADS.has(l)
	if layers.size() == 1 and layers[0].begins_with("main_"):          # lying about: whoever has one like it
		for kind: String in ["man", "goblin", "hob"]:
			if not pieces_of(kind, layers).is_empty():
				return kind
	return "woman" if slight else "man"


static var _cuts: Dictionary = {}         # worked out once for each set of looks

## The haircut and the face of somebody's portrait, as "crop;lean.o;2~word": the cut, the kind of face (see FACES in tools/figures/vhead.py) with
## .o for a face that has seen a lot, the colour of the eyes, and the face as LiveFace writes it down. "" when their looks do not say.
static func cut_of(visual: Dictionary, star: int = 1, grey: int = 0) -> String:
	if visual.is_empty():
		return ""
	var key: int = [visual.hash(), star, grey].hash()
	if not _cuts.has(key):
		if _cuts.size() > 400:
			_cuts.clear()
		var d: PackedByteArray = Dna.of(visual)
		_cuts[key] = "%s;%s;%d%s%s" % [Dna.pick(d, "hair"), face_of(d), d[Dna.place("iris")] % PersonLook.IRIS.size(), LiveFace.FIRST, LiveFace.word_of(d)]
		if StarLook.has(visual):
			_cuts[key] += "!" + StarLook.text(StarLook.aged(StarLook.of(visual, star), grey))
	return _cuts[key]


## Which kind of face comes nearest to these genes.
static func face_of(d: PackedByteArray) -> String:
	var age: float = Dna.much(d, "age")
	var heavy: float = Dna.slide(d, "heavy") + Dna.slide(d, "wide") + Dna.slide(d, "jaw") * 0.7
	var slim: float = Dna.slide(d, "long") + Dna.slide(d, "cheek") * 0.5 - Dna.slide(d, "cheek_full") * 0.7 - Dna.slide(d, "heavy") * 0.6
	var fine: float = Dna.much(d, "grace") * 1.4 - 0.7 - Dna.slide(d, "jaw") * 0.4
	var kind: String = "base"
	if age > 0.62: kind = "worn"
	elif maxf(heavy, maxf(slim, fine)) > 0.25: kind = "broad" if heavy >= maxf(slim, fine) else "lean" if slim >= fine else "fine"
	return kind + (".o" if age > 0.5 else "")


## The pieces for a set of layers. cut: the exact haircut, when it is known; the layers only say roughly.
static func pieces_of(kind: String, layers: Array[String], cut: String = "") -> Array[String]:
	if kind.begins_with("star"):
		var feel: String = cut.get_slice(LiveFace.FIRST, 0).get_slice(";", 1).get_slice("~", 1) if cut.contains("~") else ""
		return StarLook.to_sew(layers, StarLook.code_of(cut), str(StarLook.FEELS.get(feel, "")), _kind("woman" if kind == "star_her" else "man"), StarLook.marks_of(cut))
	cut = cut.get_slice("!", 0)
	var out: Array[String] = []
	var known: Dictionary = _kind(kind).pieces
	var word: String = cut.get_slice(LiveFace.FIRST, 1) if cut.contains(LiveFace.FIRST) else ""
	var left: String = cut.get_slice(LiveFace.FIRST, 2) if cut.get_slice_count(LiveFace.FIRST) > 2 else ""       # what a life has left on them
	cut = cut.get_slice(LiveFace.FIRST, 0)
	var face: String = cut.get_slice(";", 1) if cut.contains(";") else ""
	cut = cut.get_slice(";", 0)
	var people: bool = kind == "man" or kind == "woman"
	var whole: bool = layers.any(func(l: String) -> bool: return l.begins_with("body_") or l.begins_with("head_"))
	for l: String in ["face", "eyes", "shut", "brows"]:
		if known.has(l) and whole:       # a weapon can also lie about by itself
			out.append(l)
	for l: String in known:
		if l.begins_with("own_"):            # whoever has only one dress, like the statues of the keep
			out.append(l)
	for l: String in layers:
		var plain: String = l.trim_suffix("_slim")
		if plain.begins_with("main_") or plain.begins_with("off_"):
			plain = plain.trim_suffix("_gob").trim_suffix("_hob")
		if plain == "body_warg_rider":
			plain = "body_warg"
		var add_these: Array = PIECES.get(plain, [plain])
		if plain.begins_with("head_") and (kind == "man" or kind == "woman"):
			var head: String = plain.trim_prefix("head_")
			add_these = HEADS.get(head, ["hair_" + head])
			if known.has("hair_" + cut) and not head in ["bandana", "hood", "helm", "bald"]:
				add_these = ["hair_" + cut] + add_these.filter(func(p: String) -> bool: return p.begins_with("beard"))
		elif plain.begins_with("hair_"):
			continue                     # the back of a head of hair, which here is one piece with the front
		for p: String in add_these:
			if known.has(p) and not out.has(p):
				out.append(p)
	if people and whole:
		var beard: Variant = LiveFace.beard_of(word)
		if beard != null and kind == "man" and not layers.any(func(l: String) -> bool: return l in ["head_hood", "head_helm"]):
			out.assign(out.filter(func(p: String) -> bool: return not p.begins_with("beard_")))
			if beard != "":
				out.append(beard)
	if out.has("of_shellcap") or out.has("of_captain") or out.has("of_lamphat"):      # one hat at a time, and no knot of hair through it
		out = out.filter(func(p: String) -> bool: return p != "hat_helm" and p != "hat_hood" and p != "hat_bandana")
		for i: int in out.size():
			if out[i] == "hair_topknot" or out[i] == "hair_bun":
				out[i] = "hair_under"
	if face != "" and _kind(kind).shapes.has("face"):
		for i: int in out.size():
			if out[i] in ["face", "eyes", "brows"]:
				out[i] += "#" + face
	if people and whole and word != "":
		out[0] += LiveFace.FIRST + word
		for m: String in left.split(",", false):
			out.append("mark_" + m)
	return out


## The corners of a piece. "face#lean.o" is the face with that shape, and marked by the years.
static func _piece(k: Kind, p: String) -> Array:
	var plain: String = p.get_slice("#", 0)
	var a: Array = k.pieces[plain]
	if plain == p:
		return a
	a = a.duplicate()
	var how: String = p.get_slice("#", 1)
	var by: Dictionary = k.shapes.get(plain, {})
	for shape: String in ["f_" + how.get_slice("~", 0).get_slice(".", 0)] + Array(how.split("~")).slice(1):
		var half: bool = shape.ends_with("_half")
		shape = shape.trim_suffix("_half")
		if by.has(shape):
			var to: PackedVector3Array = by[shape]
			var at: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
			for i: int in at.size():
				at[i] += to[i] * (0.45 if half else 1.0)
			a[Mesh.ARRAY_VERTEX] = at
	if how.contains(".o"):
		var uv: PackedVector2Array = (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array).duplicate()
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i: int in uv.size():
			if roundi(c[i].b * 16.0) == 9:
				uv[i].y += 2.0 / 3.0
		a[Mesh.ARRAY_TEX_UV] = uv
	return a


static func file_of(called: String) -> String:
	if called.begins_with("star"):
		return StarLook.AT + ("her/" if called == "star_her" else "") + "star.glb"
	return (MODELS if ResourceLoader.exists(MODELS + called + ".glb") else OLD_MODELS) + called + ".glb"


static func _kind(called: String) -> Kind:
	if _kinds.has(called):
		return _kinds[called]
	var k: Kind = Kind.new()
	var fine: bool = called.begins_with("star")
	var file: String = "star" if fine else called
	var from: String = StarLook.AT + ("her/" if called == "star_her" else "") if fine else MODELS if ResourceLoader.exists(MODELS + called + ".glb") else OLD_MODELS
	k.scene = load(from + file + ".glb")
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + file + ".json"))
	k.spans = told["spans"]
	k.tall = told["tall"]
	k.woman = called in ["woman", "star_her"]
	var one: Node = k.scene.instantiate()
	var player: AnimationPlayer = one.find_children("*", "AnimationPlayer", true, false)[0]
	k.clip = player.get_animation(player.get_animation_list()[0])
	k.start = INF
	for i: int in k.clip.get_track_count():
		k.start = minf(k.start, k.clip.track_get_key_time(i, 0))
	if k.start == 0.0:                   # Blender counts from picture 1, the importer fills up from 0: without this every drawing is shown one picture early
		k.start = FIRST
	var meshes: Array[Node] = one.find_children("*", "MeshInstance3D", true, false)
	var guest: Node = null               # what is worn where they come from has a file of its own, on the same bones
	if fine and ResourceLoader.exists(StarLook.folk_file(k.woman, true)):
		guest = (load(StarLook.folk_file(k.woman, true)) as PackedScene).instantiate()
		meshes.append_array(guest.find_children("*", "MeshInstance3D", true, false))
	for m: MeshInstance3D in meshes:
		var a: Array = m.mesh.surface_get_arrays(0)
		if guest != null and guest.is_ancestor_of(m):
			a[Mesh.ARRAY_BONES] = _same_bones(a[Mesh.ARRAY_BONES], m.skin, k.skin)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var flat: PackedVector2Array = PackedVector2Array()
		var deep: PackedVector2Array = PackedVector2Array()
		for v: Vector3 in at:            # where a corner is at rest, for what is painted on: nicks, dirt
			flat.append(Vector2(v.x, v.y))
			deep.append(Vector2(v.z, 0.0))
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var pictured: bool = fine or c[c.size() - 1].b > 8.5 / 16.0       # a face or hair, which reads its colours from a picture
		if MOVING.has(String(m.name)) and not pictured:
			for i: int in c.size():
				c[i].b = float(MOVING[String(m.name)]) / 16.0
			a[Mesh.ARRAY_COLOR] = c
		var keep: Array = []
		keep.resize(Mesh.ARRAY_MAX)
		for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]:
			keep[what] = a[what]
		if pictured:
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			for i: int in c.size():
				if fine or c[i].b > 8.5 / 16.0:
					flat[i] = uv[i]
			k.shapes[String(m.name)] = _shapes_of(m.mesh, at)
			if k.shapes[String(m.name)].has("blink"):
				var shut: PackedFloat32Array = PackedFloat32Array()
				for v: Vector3 in k.shapes[String(m.name)]["blink"]:
					shut.append_array([v.x, v.y, v.z])
				keep[Mesh.ARRAY_CUSTOM0] = shut
		keep[Mesh.ARRAY_TEX_UV] = flat
		keep[Mesh.ARRAY_TEX_UV2] = deep
		k.pieces[String(m.name)] = keep
		if guest == null or not guest.is_ancestor_of(m):
			k.skin = m.skin
	if guest != null:
		guest.free()
	for i: int in k.skin.get_bind_count():
		if k.skin.get_bind_name(i) == &"neck_01": k.neck.x = i
		if k.skin.get_bind_name(i) == &"spine_03": k.neck.y = i
	if fine:
		_feel_map(k)
	_fists(k, one)
	k.lesson = Stances.teach(k.clip, k.spans, k.start, one.find_children("*", "Skeleton3D", true, false)[0], k.palms, k.tall)
	if k.lesson != null:
		k.clip = k.lesson.clip
	# From here on only the bones and the movements of that scene are needed. Without its meshes the card does not have to hold every
	# piece of clothing there is, only what somebody wears
	var all: Array[Node] = one.find_children("*", "MeshInstance3D", true, false)
	(all[0] as MeshInstance3D).mesh = null
	for i: int in range(1, all.size()):
		all[i].free()
	var bare: PackedScene = PackedScene.new()
	if bare.pack(one) == OK:
		k.scene = bare
	one.free()
	_kinds[called] = k
	return k


## The same bones by the numbers another skin gives them.
static func _same_bones(bones: PackedInt32Array, from: Skin, to: Skin) -> PackedInt32Array:
	var there: Dictionary = {}
	for j: int in to.get_bind_count():
		there[to.get_bind_name(j)] = j
	var out: PackedInt32Array = bones.duplicate()
	for i: int in out.size():
		out[i] = there[from.get_bind_name(bones[i])]
	return out


## Every corner of a face gets a column of its own in one small picture, which says how far it goes for each of FACE_SHAPES.
static func _feel_map(k: Kind) -> void:
	var first: Dictionary = {}
	var n: int = 0
	for p: String in k.shapes:
		if FACE_SHAPES.any(func(f: String) -> bool: return (k.shapes[p] as Dictionary).has(f)):
			first[p] = n
			n += (k.pieces[p][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if n == 0:
		return
	k.feel_rows = ceili(n / 1024.0)
	var map: Image = Image.create_empty(1024, k.feel_rows * FACE_SHAPES.size(), false, Image.FORMAT_RGBAH)
	for p: String in first:
		var which: PackedFloat32Array = PackedFloat32Array()
		for i: int in (k.pieces[p][Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			which.append(float(first[p] + i + 1) * (-1.0 if p == "mouth" else 1.0))
		k.pieces[p][Mesh.ARRAY_CUSTOM1] = which
		for f: int in FACE_SHAPES.size():
			var to: PackedVector3Array = (k.shapes[p] as Dictionary).get(FACE_SHAPES[f], PackedVector3Array())
			for i: int in to.size():
				var at: int = first[p] + i
				map.set_pixel(at % 1024, at / 1024 + f * k.feel_rows, Color(to[i].x, to[i].y, to[i].z))
	k.feels = ImageTexture.create_from_image(map)


## How things lie in the hands of this kind, see Hands. Whatever it was born with is moved into the fist here; what it borrows, by StarLook.
static func _fists(k: Kind, scene: Node) -> void:
	var bones: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	for side: String in ["r", "l"]:
		var h: Hands.Palm = Hands.palm(bones, side)
		if h == null:
			return
		k.palms[side] = h
		var rest: Transform3D = bones.get_bone_global_rest(bones.find_bone("hand_" + side))
		for p: String in k.pieces:
			if p.begins_with("main_") and p != "main_bow" and side == "r" or p.begins_with("wear_sword_") and side == "r" or p in ["main_bow", "off_sabre"] and side == "l":
				k.moved[p] = Hands.into_fist(h, _forged(k, p, h, rest), h.along)
				k.pieces[p] = _carried(k, k.pieces[p], "hand_" + side, rest * (k.moved[p] as Transform3D) * rest.affine_inverse())
	for p: String in k.pieces:
		if p in ["wraps_l", "wraps_r"]:                    # was a ball round the hand: a closed fist needs none, only linen round the palm
			var side: String = p.right(1)
			k.pieces[p] = _sewn_on(k, _cut_off(k, k.pieces[p], "hand_" + side), Hands.linen(k.palms[side]), bones, "hand_" + side, (k.pieces[p][Mesh.ARRAY_COLOR] as PackedColorArray)[0])
		elif p.begins_with("off_") and p != "off_sabre" and p != "off_wraps" and k.pieces.has("main_club"):
			k.pieces[p] = _sewn_on(k, k.pieces[p], Hands.bar(k.palms["l"]), bones, "hand_l", (k.pieces["main_club"][Mesh.ARRAY_COLOR] as PackedColorArray)[0])
	k.shaft = [(k.palms["r"] as Hands.Palm).at, (k.palms["r"] as Hands.Palm).along]
	k.fist = (k.palms["l"] as Hands.Palm).at
	var bone: int = bones.find_bone("shield")
	if bone < 0 or not k.spans.has("block"):
		return
	var t: float = k.start + float(k.spans["block"][0]) + float(k.spans["block"][1]) * 0.5
	var root: Node3D = bones
	for i: int in k.clip.get_track_count():
		var path: NodePath = k.clip.track_get_path(i)
		if k.clip.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		if path.get_subname_count() > 0:
			bones.set_bone_pose_rotation(bones.find_bone(path.get_subname(0)), k.clip.rotation_track_interpolate(i, t))
	var has: Basis = Basis.IDENTITY                     # by hand: a skeleton that is not in the picture yet does not do it
	var up: int = bone
	while up >= 0:
		has = Basis(bones.get_bone_pose_rotation(up)) * has
		up = bones.get_bone_parent(up)
	while root != null and root != scene:
		has = root.transform.basis * has
		root = root.get_parent() as Node3D
	k.shield = Hands.shield_of(has)
	bones.reset_bone_poses()


## Where the middle of the shaft of a piece is as it was made, in the space of the hand.
static func _forged(k: Kind, p: String, h: Hands.Palm, rest: Transform3D) -> Vector3:
	var made: Vector3 = Hands.forged(h)
	if not p.begins_with("wear_sword_"):
		return made
	var middle: Vector3 = Vector3.ZERO                  # hers lay four centimetres beside the fist
	var n: int = 0
	for v: Vector3 in k.pieces[p][Mesh.ARRAY_VERTEX]:
		var off: Vector3 = rest.affine_inverse() * v - made
		if absf(off.dot(h.along)) < 0.05:
			middle += off - h.along * h.along.dot(off)
			n += 1
	return made + middle / maxi(n, 1)


## Without what hangs on one bone.
static func _cut_off(k: Kind, a: Array, bone: String) -> Array:
	a = a.duplicate()
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var each: int = bones.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var keep: PackedInt32Array = PackedInt32Array()
	var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i: int in range(0, tris.size(), 3):
		if k.skin.get_bind_name(bones[tris[i] * each]) != StringName(bone):
			keep.append_array([tris[i], tris[i + 1], tris[i + 2]])
	a[Mesh.ARRAY_INDEX] = keep
	return a


## And with something more on a bone: [corners in its space, normals, triangles].
static func _sewn_on(k: Kind, a: Array, more: Array, skeleton: Skeleton3D, bone: String, color: Color) -> Array:
	a = a.duplicate()
	var rest: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	var at: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var normal: PackedVector3Array = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var c: PackedColorArray = (a[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	var bones: PackedInt32Array = (a[Mesh.ARRAY_BONES] as PackedInt32Array).duplicate()
	var weights: PackedFloat32Array = (a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).duplicate()
	var flat: PackedVector2Array = (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array).duplicate()
	var deep: PackedVector2Array = (a[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).duplicate()
	var tris: PackedInt32Array = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	var n: int = at.size()
	var each: int = bones.size() / n
	var bind: int = LiveMarks._bone(k, bone)
	for i: int in (more[0] as PackedVector3Array).size():
		var v: Vector3 = rest * (more[0][i] as Vector3)
		at.append(v)
		normal.append((rest.basis * (more[1][i] as Vector3)).normalized())
		c.append(color)
		flat.append(Vector2(v.x, v.y))
		deep.append(Vector2(v.z, 0.0))
		for j: int in each:
			bones.append(bind if j == 0 else 0)
			weights.append(1.0 if j == 0 else 0.0)
	for j: int in more[2]:
		tris.append(j + n)
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_NORMAL] = normal
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_TEX_UV] = flat
	a[Mesh.ARRAY_TEX_UV2] = deep
	a[Mesh.ARRAY_INDEX] = tris
	return a


## The corners that hang on one bone, moved.
static func _carried(k: Kind, a: Array, bone: String, by: Transform3D) -> Array:
	a = a.duplicate()
	var at: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var normal: PackedVector3Array = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var each: int = bones.size() / at.size()
	for i: int in at.size():
		if k.skin.get_bind_name(bones[i * each]) == StringName(bone):
			at[i] = by * at[i]
			normal[i] = by.basis * normal[i]
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_NORMAL] = normal
	return a


static func _shapes_of(mesh: ArrayMesh, at: PackedVector3Array) -> Dictionary:
	var out: Dictionary = {}
	var all: Array = mesh.surface_get_blend_shape_arrays(0)
	for i: int in all.size():
		var to: PackedVector3Array = all[i][Mesh.ARRAY_VERTEX]
		for j: int in to.size():
			to[j] -= at[j]
		out[String(mesh.get_blend_shape_name(i))] = to
	return out


## All pieces as one mesh, so that a figure is one thing to draw however much it wears.
static func _dress(k: Kind, pieces: Array[String]) -> Array:
	var key: String = "|".join(pieces)
	if not k.worn.has(key):
		k.worn[key] = _sew(k, _cut_out(k, pieces))
	return k.worn[key]


static var _sewing: Dictionary = {}       # kind and pieces -> [task, what it made]
static var _sewn_in: int = -1             # the frame in which something was last finished


## Whether the clothes are ready. If not they are being made beside the game: it takes 10 ms, on a tablet 30, and when the hour
## strikes everybody changes at once.
static func _is_ready(called: String, k: Kind, pieces: Array[String]) -> bool:
	var key: String = "|".join(pieces)
	if k.worn.has(key):
		return true
	var job: String = called + "|" + key
	if not _sewing.has(job):
		Worn.ready()                     # here and not in there
		var made: Array = []
		_sewing[job] = [WorkerThreadPool.add_task(func() -> void: made.append(_cut_out(k, pieces))), made]
		return false
	if _sewn_in == Engine.get_process_frames() or not WorkerThreadPool.is_task_completed(_sewing[job][0]):
		return false
	WorkerThreadPool.wait_for_task_completion(_sewing[job][0])
	k.worn[key] = _sew(k, _sewing[job][1][0])
	_sewing.erase(job)
	_sewn_in = Engine.get_process_frames()
	return true


## Nothing may still be at work when the game closes: it would wait for it for ever.
func _exit_tree() -> void:
	for job: String in _sewing:
		WorkerThreadPool.wait_for_task_completion(_sewing[job][0])
	_sewing.clear()


## The part that can be done on any thread: [mesh arrays, their coarser copies, which bones, tip of the weapon].
static func _cut_out(k: Kind, pieces: Array[String]) -> Array:
	var all: Array = []
	all.resize(Mesh.ARRAY_MAX)
	var tip: Vector3 = Vector3.INF
	var used: Dictionary = {}
	var how: String = ""                     # the weapon held or hung in another way, see Stances
	if not pieces.is_empty() and pieces[-1].begins_with("~"):
		how = pieces[-1].trim_prefix("~")
		pieces = pieces.slice(0, -1)
	var own: Dictionary = {}                 # a person's own face
	if k.pieces.has("skin_neck"):
		own = StarLook.own(k, _kind("woman" if k.woman else "man"), pieces)
	elif not pieces.is_empty() and pieces[0].contains(LiveFace.FIRST):
		var pictured: bool = k.shapes.has("face")      # these have faces and collars of their own
		if not pictured:
			own = LiveFace.draw(k.pieces, pieces[0].get_slice(LiveFace.FIRST, 1), k.woman)
		var build: Vector2 = LiveFace.build_of(pieces[0].get_slice(LiveFace.FIRST, 1))
		for p: String in pieces:
			if p.begins_with("body_") or p.begins_with("gear_"):
				var made: Array = k.pieces[p]
				if COLLARS.has(p) and not pictured:
					made = LiveFace.joined(made, LiveFace.collar(k.pieces, COLLARS[p], k.neck, k.woman))
				if p.begins_with("body_") and not pictured:
					var hems: Array = LiveBuild.hems(k.pieces[p], k.skin)
					if not hems.is_empty():
						made = LiveFace.joined(made, hems)
				own[p] = LiveBuild.shaped(made, k.skin, build.x, build.y, p.begins_with("gear_"))
	var weapon: String = ""
	for p: String in pieces:
		if p.begins_with("main_"):
			weapon = p.trim_prefix("main_")
	var teeth: Array = []
	for p: String in pieces:
		var plain: String = p.get_slice(LiveFace.FIRST, 0)
		if p.begins_with("mark_"):             # they come last, so the weapon is known
			var on: Array = pieces.filter(func(o: String) -> bool: return o.begins_with("body_") or o.begins_with("gear_") or o.begins_with("wear_")).map(func(o: String) -> Array: return own[o] if own.has(o) else k.pieces[o])
			var head: Array = [own[pieces[0]], own["iris"]] if k.pieces.has("skin_neck") else []          # their own face, as its sliders left it
			own[p] = LiveMarks.piece(k, p.trim_prefix("mark_"), weapon, tip, on, head)
			if (own[p] as Array).is_empty():
				continue
		var a: Array = own[plain] if own.has(plain) else _piece(k, plain)
		if how == "teeth" and p.ends_with("arrow"):
			teeth = Stances.between_teeth(k, a)
			if not teeth.is_empty():
				a = teeth
		elif how != "" and (p.begins_with("main_") or p.ends_with("off_sabre")):
			a = Stances.turned_over(k, a) if how == "back" else Stances.stowed(k, a, p) if how == "stow" else a
		var n: int = 0 if all[Mesh.ARRAY_VERTEX] == null else (all[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var index: PackedInt32Array = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
		for i: int in index.size():
			index[i] += n
		for what: int in Mesh.ARRAY_MAX:
			var more: Variant = index if what == Mesh.ARRAY_INDEX else a[what]
			if what == Mesh.ARRAY_CUSTOM0 and (more == null and all[what] != null or more != null and all[what] == null and n > 0):
				var none: PackedFloat32Array = PackedFloat32Array()       # pieces that do not blink, before or after one that does
				if more == null:
					none.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 3)
					more = none
				else:
					none.resize(n * 3)
					all[what] = none
			if what == Mesh.ARRAY_CUSTOM1 and (more == null) != (all[what] == null) and (more == null or n > 0):
				var still: PackedFloat32Array = PackedFloat32Array()      # and pieces that are no part of a face
				still.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if more == null else n)
				if more == null:
					more = still
				else:
					all[what] = still
			if more == null:
				continue
			if all[what] == null:
				all[what] = more.duplicate()
			else:
				all[what].append_array(more)
		if p.begins_with("main_") or p == "own_weapon":
			tip = _far_end(a[Mesh.ARRAY_VERTEX], _hand_of(k)) if how != "stow" else Vector3.INF
		for b: int in a[Mesh.ARRAY_BONES]:
			used[b] = true
	return [all, _coarser(all), used, tip]


## For many who appear at once, as when the base is first shown: their clothes are all made now, on every core, which takes a quarter of
## the time of one after the other. wanted: [layers, cut] for each.
static func sew_together(wanted: Array) -> void:
	var jobs: Dictionary = {}            # kind and pieces -> [kind, key, pieces, what was made]
	for w: Array in wanted:
		var called: String = kind_of(w[0])
		var k: Kind = _kind(called)
		var pieces: Array[String] = pieces_of(called, w[0], w[1])          # on this thread: it may have to load a kind
		var key: String = "|".join(pieces)
		if not k.worn.has(key) and not _sewing.has(called + "|" + key):
			jobs[called + "|" + key] = [k, key, pieces, []]
	if jobs.is_empty():
		return
	var all: Array = jobs.values()
	Worn.ready()
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(
		func(i: int) -> void: (all[i][3] as Array).append(_cut_out(all[i][0], all[i][2])), all.size(), -1, true))
	for j: Array in all:
		(j[0] as Kind).worn[j[1]] = _sew(j[0], j[3][0])


## Whether a body dressed like this knows a movement.
static func can(act: String, layers: Array[String]) -> bool:
	return not layers.is_empty() and _kind(kind_of(layers)).spans.has(act)


func can_do(who: Variant, act: String) -> bool:
	return _bodies.has(who) and _kinds[(_bodies[who] as Body).kind].spans.has(act)


## Whether somebody is in the picture already.
func knows(who: Variant) -> bool:
	return _bodies.has(who)


static func _sew(k: Kind, cut: Array) -> Array:
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cut[0], [], cut[1], MOVES)
	mesh.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	var bones: Dictionary = {}
	for b: int in cut[2]:
		bones[k.skin.get_bind_name(b)] = true
	return [mesh, bones, cut[3]]


## The same body with fewer corners, for when it is small in the picture: {how far off the shape is, in metres: index}.
static func _coarser(all: Array) -> Dictionary:
	var im: ImporterMesh = ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, all, [], {}, null, "", MOVES)
	im.generate_lods(60.0, 0.0, [])
	var out: Dictionary = {}
	for i: int in im.get_surface_lod_count(0):
		out[im.get_surface_lod_size(0, i)] = im.get_surface_lod_indices(0, i)
	return out


## Where the right hand is at rest.
static func _hand_of(k: Kind) -> Vector3:
	for i: int in k.skin.get_bind_count():
		if k.skin.get_bind_name(i) == &"hand_r":
			return k.skin.get_bind_pose(i).affine_inverse().origin
	return Vector3.INF


## The corner of a weapon farthest from the hand that holds it: the point. Without a hand, farthest from its own middle.
static func _far_end(at: PackedVector3Array, grip: Vector3 = Vector3.INF) -> Vector3:
	var middle: Vector3 = Vector3.ZERO
	for v: Vector3 in at:
		middle += v / at.size()
	if grip.is_finite():                 # an axe is all head: what is farthest from its middle is the end of the handle
		middle = grip
	var best: Vector3 = at[0]
	for v: Vector3 in at:
		if v.distance_squared_to(middle) > best.distance_squared_to(middle):
			best = v
	return best


func _make(kind: String, yaw: float) -> Body:
	var k: Kind = _kind(kind)
	var b: Body = Body.new()
	b.kind = kind
	b.yaw = yaw
	b.turns = _bodies.size()            # where only some are posed in each picture, not all of them in the same one
	b.node = Node3D.new()
	add_child(b.node)
	var scene: Node = k.scene.instantiate()
	b.node.add_child(scene)
	b.bones = scene.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	b.root = b.bones
	for i: int in k.clip.get_track_count():
		var path: NodePath = k.clip.track_get_path(i)
		var turns: bool = k.clip.track_get_type(i) == Animation.TYPE_ROTATION_3D
		var moves: bool = k.clip.track_get_type(i) == Animation.TYPE_POSITION_3D
		if path.get_subname_count() == 0:
			b.root = player.get_node(player.root_node).get_node(path)
			if turns: b.root_turn = i
			elif moves: b.root_move = i
			continue
		var called: String = path.get_subname(0)
		var bone: int = b.bones.find_bone(called)
		if LOOSE.any(func(l: String) -> bool: return called.begins_with(l)):
			continue
		if turns and FINGERS.any(func(f: String) -> bool: return called.begins_with(f)): b.turn_fingers.append([i, bone])
		elif turns: b.turn_of.append([i, bone])
		elif moves: b.move_of.append([i, bone])
		else: b.bones.set_bone_pose_scale(bone, k.clip.scale_track_interpolate(i, k.start))
	if k.pieces.has("brows") and b.bones.find_bone("head") >= 0:      # a drawn grown-up is seven heads and a half tall, and hair makes every head bigger
		b.bones.set_bone_pose_scale(b.bones.find_bone("head"), Vector3.ONE * 0.94)
		for l: String in ["upperarm_l", "upperarm_r"]:
			b.bones.set_bone_pose_position(b.bones.find_bone(l), b.bones.get_bone_rest(b.bones.find_bone(l)).origin * LiveBuild.shoulders(0.0, LiveBuild.AVERAGE, k.woman))
	player.queue_free()
	for l: String in LEGS:
		if b.bones.find_bone(l) >= 0:
			b.legs[b.bones.find_bone(l)] = true
	if b.bones.find_bone("thigh_l") >= 0:
		for l: Array in LIMBS:
			b.limbs.append([b.bones.find_bone(l[0]), b.bones.find_bone(l[1]), l[2]])
	b.hand = b.bones.find_bone("hand_r")
	b.head = b.bones.find_bone("head")
	if b.head >= 0:
		b.head_rest = b.bones.get_bone_global_rest(b.head).basis.get_rotation_quaternion().inverse()
	b.other = b.bones.find_bone("hand_l") if k.shaft.size() == 2 else -1
	for a: String in ["upperarm_l", "lowerarm_l", "lowerarm_r"]:
		if b.bones.find_bone(a) >= 0:
			b.arms[b.bones.find_bone(a)] = true
	for a: String in ["clavicle_r", "upperarm_r", "hand_r", "hand_l"]:
		if b.bones.find_bone(a) >= 0:
			b.flag_arm[b.bones.find_bone(a)] = true
	for i: int in b.bones.get_bone_count():
		var called: String = b.bones.get_bone_name(i)
		for l: String in LATE:
			if called.begins_with(l):
				b.late[i] = LATE[l]
	b.motion = Motion.begin(b.bones)
	b.work = Footwork.begin(b.bones, b.motion, b.turn_of)
	var many: Array = scene.find_children("*", "MeshInstance3D", true, false)
	b.mesh = many[0]
	for i: int in range(1, many.size()):
		many[i].free()
	b.mesh.skin = k.skin
	b.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.mesh.lod_bias = fineness if fineness > 0.0 else 0.45 if Quality.level in ["low", "medium"] else 1.0
	return b


func _wear(b: Body, pieces: Array[String], key: String) -> void:
	var made: Array = _dress(_kind(b.kind), pieces)
	b.key = key
	var eye: Color = (PersonLook.IRIS[int(key.get_slice(";", 2).get_slice(LiveFace.FIRST, 0)) % PersonLook.IRIS.size()] as Color).srgb_to_linear() if key.contains(";") else Color(0.20, 0.09, 0.03)
	b.mesh.set_instance_shader_parameter("iris", Vector3(eye.r, eye.g, eye.b))
	b.mesh.mesh = made[0]
	if not pieces.is_empty() and pieces[0].contains(LiveFace.FIRST):
		var build: Vector2 = LiveFace.build_of(pieces[0].get_slice(LiveFace.FIRST, 1))
		for l: String in ["upperarm_l", "upperarm_r"]:
			b.bones.set_bone_pose_position(b.bones.find_bone(l), b.bones.get_bone_rest(b.bones.find_bone(l)).origin * LiveBuild.shoulders(build.x, build.y, _kind(b.kind).woman))
	b.tip = b.bones.get_bone_global_rest(b.hand).affine_inverse() * (made[2] as Vector3) if b.hand >= 0 and (made[2] as Vector3).is_finite() else Vector3.INF
	_holds(b, pieces)
	b.chains.clear()
	if b.bones.find_bone("skirt_0_0") < 0:
		return
	for c: int in 8:
		_chain(b, "skirt_%d_" % c, 3, made[1])
	for c: int in 3:
		_chain(b, "cape_%d_" % c, 4, made[1])
	_chain(b, "scarf_", 4, made[1])
	_chain(b, "sleeve_l_", 2, made[1])
	_chain(b, "sleeve_r_", 2, made[1])
	_chain(b, "hair_", 3, made[1])


## Which of their hands are closed, and whether a shield sits on one.
func _holds(b: Body, pieces: Array[String]) -> void:
	b.grips = ["", ""]
	b.carries = -1
	if _kind(b.kind).palms.is_empty():
		return
	for p: String in pieces:
		if pieces.has("~stow") and (p.begins_with("main_") and not p.contains("bow") or p.ends_with("off_sabre")):
			continue
		var plain: String = p.trim_prefix("main_other:").trim_prefix("other:")
		if plain == "main_bow" or plain == "off_sabre":
			b.grips[1] = "hold"
		elif plain == "wraps_r":
			b.grips[0] = "fist"
		elif plain == "wraps_l":
			b.grips[1] = "fist"
		elif plain.begins_with("off_"):
			b.grips[1] = "hold"
			b.carries = b.bones.find_bone("shield")
			b.plate = _plate(b.kind, plain)
			if b.trunk.is_empty():
				for t: Array in TRUNK:
					if b.bones.find_bone(t[0]) >= 0:
						b.trunk.append([b.bones.find_bone(t[0]), t[1], t[2] * (0.87 if _kind(b.kind).woman else 1.0)])
		elif plain.begins_with("main_"):
			b.grips[0] = "hold"
	b.act = ""                           # the fingers close on it with the next movement


static var _plates: Dictionary = {}


## How large a shield is: x across, y to the enemy, z up, from the fist that holds it.
static func _plate(kind: String, p: String) -> AABB:
	var of: Kind = _kind(kind)
	if not of.pieces.has(p):
		of = _kind("man")
	if not _plates.has([kind, p]) and of.pieces.has(p):
		var bind: int = LiveMarks._bone(of, "shield")
		var to: Transform3D = Transform3D(of.shield.inverse(), Vector3.ZERO) * of.skin.get_bind_pose(bind)
		var at: PackedVector3Array = of.pieces[p][Mesh.ARRAY_VERTEX]
		var on: PackedInt32Array = of.pieces[p][Mesh.ARRAY_BONES]
		var big: AABB = AABB(to * at[0], Vector3.ZERO)
		for i: int in at.size():
			if on[i * (on.size() / at.size())] == bind:
				big = big.expand(to * at[i])
		_plates[[kind, p]] = big
	return _plates.get([kind, p], AABB())


## Fingers get where they are wanted bit by bit: as the clip has them, or round what they hold.
func _close(b: Body, k: Kind, time: float, changed: bool, second: bool, delta: float) -> void:
	if changed:
		b.closes.clear()
		for r: Array in b.turn_fingers:
			b.closes.append([r[1], b.bones.get_bone_pose_rotation(r[1]), k.clip.rotation_track_interpolate(r[0], time)])
		for side: int in 2:
			var how: String = b.grips[side] if b.grips[side] != "" or side == 0 or not second else "hold"
			if how == "":
				continue
			var palm: Hands.Palm = k.palms["r" if side == 0 else "l"]
			for f: Array in palm.hold if how == "hold" else palm.fist:
				for c: Array in b.closes:
					if c[0] == f[0]:
						c[2] = f[1]
		b.closed = 0.0
	if b.closed < 1.0:
		b.closed = minf(1.0, b.closed + delta * Hands.CLOSES)
		for c: Array in b.closes:
			b.bones.set_bone_pose_rotation(c[0], (c[1] as Quaternion).slerp(c[2], b.closed))
	elif b.grips[1] == "" and not second and b.near_by:      # a hand with nothing in it is never quite still
		var i: int = 0
		for f: Array in k.palms["l"].fist if k.palms.has("l") else []:
			for c: Array in b.closes:
				if c[0] == f[0]:
					b.bones.set_bone_pose_rotation(c[0], (c[2] as Quaternion).slerp(f[1], 0.09 + 0.09 * sin(b.steps * 0.9 + float(b.work.count) + i * 0.35)))
			i += 1


## What each thing that hangs is made of: [how firmly it keeps its cut where it is sewn on, and at its end; how much of its speed it keeps
## from one sixtieth of a second to the next; how heavy; how much the wind has of it]. Firm above and loose below is what makes cloth of a string.
const CLOTH: Dictionary = {"skirt": [0.15, 0.06, 0.88, 9.0, 0.5], "cape": [0.10, 0.025, 0.89, 8.0, 1.3], "scarf": [0.10, 0.02, 0.87, 6.0, 2.0], "hair": [0.20, 0.05, 0.84, 6.5, 0.9],
	"sleeve": [0.09, 0.03, 0.86, 8.0, 0.8]}


func _chain(b: Body, called: String, n: int, used: Dictionary) -> void:
	while n > 0 and not used.has(StringName(called + str(n - 1))):
		n -= 1
	if n == 0:
		return
	var ids: Array[int] = []
	var rest: Array[Transform3D] = []
	var hold: int = b.bones.get_bone_parent(b.bones.find_bone(called + "0"))
	var into: Transform3D = b.bones.get_bone_global_rest(hold).affine_inverse()
	for j: int in n:
		ids.append(b.bones.find_bone(called + str(j)))
		rest.append(into * b.bones.get_bone_global_rest(ids[j]))
	var next: int = b.bones.find_bone(called + "1")
	b.chains.append({"bones": ids, "hold": hold, "rest": rest, "long": (b.bones.get_bone_global_rest(ids[0]).origin).distance_to(b.bones.get_bone_global_rest(next).origin),
		"cloth": CLOTH[called.get_slice("_", 0)],
		"off_legs": called.begins_with("skirt") or called.begins_with("cape"), "at": PackedVector3Array(), "old": PackedVector3Array()})


# ------------------------------------------------------------------ every frame

## Which movement a state is with this in the hands.
static func act_of(kind: String, state: String, layers: Array[String]) -> String:
	var act: String = ModularSpriteAssembler.act(state, layers)
	var has: Dictionary = _kind(kind).spans
	var main: String = ""
	var both: bool = true
	for l: String in layers:
		if l.begins_with("main_"):
			main = l.trim_prefix("main_").trim_suffix("_slim").trim_suffix("_gob").trim_suffix("_hob")
		elif l.begins_with("off_") and not l.begins_with("off_satchel"):
			both = false
	var pole: bool = POLES.has(main)
	var better: String = act
	if has.has(state) and state.begins_with("ride"):
		return state
	match act:
		"ready": better = "ready_bow" if main == "bow" else "ready_pole" if pole and both else "ready_open" if both and main in ["", "wand", "flask"] else act
		"idle": better = "idle_pole" if pole else act
		"attack": better = act if pole and both else "stab"
		"shoot": better = "shoot_cross" if main == "crossbow" else "cast" if main == "crook" else act
	return better if has.has(better) else act if has.has(act) else state if has.has(state) else "idle"


## Where the body of somebody is when the fight has them at a place: nobody starts, stops or turns round at once. Whatever belongs to them
## on the ground has to be drawn there too, so ask before drawing it.
func place_of(who: Variant, at: Vector3, delta: float) -> Vector3:
	var b: Body = _bodies.get(who)
	if b == null or not Motion.on:
		return at
	b.placed = true
	return _glided(b, at, delta)


func _glided(b: Body, at: Vector3, delta: float) -> Vector3:
	if (b.unmoved > 0.12 and not b.ahead) or b.motion.stands.distance_to(at) > 2.0:        # was not in the picture, or was put somewhere else
		b.motion.over = []
	b.motion.stands = at
	return Motion.glide(b.motion.over, at, false, Motion.STROLL if b.motion.calm else Motion.PLACE, delta)


## who: anything that stays the same for this one from frame to frame.
## face: direction on the ground; toward +y is toward the camera.
## opts, all optional:
##   outline: Color   a line of that colour around the whole figure
##   edge: Color      a pale line outside the ink, with a little of this in it
##   xray: Color      (or true for cyan) shows as a flat shape through anyone standing in front
##   tint: Color      multiplies the colours, for frost, poison or a corpse
##   worn: bool       the steel is dull and nicked
##   light: float     1.0 is normal; scales what glows by itself
##   mood: String     one of FACES. Those who are not finely made only know the four of MOODS
##   cut: String      the exact haircut, face and marks, see Carriage.cut
##   stand: Dictionary  how they carry themselves, see Carriage.STANDS
##   tall: float      how tall, 1 for most
##   keep: Color      of whoever had their weapon before
##   calm: bool       walks however fast, and never runs
##   state: Vector2   how much out of breath (x) and how badly hurt (y), 0 to 1
##   eyes: float      where they look, as an angle over the ground, when it is not where they turn to
##   up: float        how far they look up, as an angle; below 0 down
##   falls: Vector2   killed: the way they are thrown, over the ground
##   blow: Vector3    just struck: the way it went over the ground (x, y) and how hard, 0 to 1 (z)
##   part: String     and where on the body, see Anatomy
##   harm: Dictionary which parts of the body hurt, 0 to 1 each
##   high: float      while they strike: how high above the ground the weapon should be when it lands, in metres
##   guard: Array     a blow the shield goes to: [where it comes down in the world, how far the shield is up 0 to 1, whether it has landed]
##   ground: Callable world xz -> how high the ground is there; without it the body stays as it is on level ground
##   awake: bool      never blinks, for a picture
##   held: bool       the blow is still in them: the pose stays as it is
##   tired: float     0 to 1: the arms, and what is in them, hang lower
##   shakes: float    0 to 1: the hands tremble
##   lurch: float     0 to 1: thrown forward out of balance, arms out
##   wrench: float    -1 to 1: hauling back on a weapon that is caught
##   snow: float      what lies on head and shoulders, 0 to 1
##   boots: Color     what is on their boots, its strength in the alpha
##   hunch: float     0 to 1: bent over what hurts, and swaying on it
##   answer: Vector2  1 a nod, -1 a shake of the head, and seconds into it
##   stance: String   how they stand between two blows, one of data/stances.json
##   touches: Vector3 what the free hand is laid on, in the world: a wall, a door post, a shoulder
##   flies: bool      with behind: the arm that holds the flag stays up as well
##   behind: bool     they run with their guard up: behind the shield, or with the bow half ready
##   wields: String   back: with the blade out of the other side of the fist. stow: it hangs where it is carried. teeth: an arrow between them
##   tell: Array      [shape, 0 to 1]: the outline of a wind-up, see data/windups.json
func add(who: Variant, layers: Array[String], row: int, at: Vector3, state: String, t: float, face: Vector2, delta: float,
		flash: float = 0.0, fade: float = 0.0, glow: float = 0.0, size: float = 1.0, opts: Dictionary = {}) -> void:
	var goal: float = atan2(face.x, face.y)
	var key: String = "|".join(layers) + str(opts.get("cut", ""))
	var wields: String = opts.get("wields", "")
	if wields != "":
		key = wields + WIELDS + key
	if not bool(opts.get("asleep", false)):           # a bed is made for one length
		size *= float(opts.get("tall", 1.0))
	var b: Body = _bodies.get(who)
	if b == null or b.key != key:
		var kind: String = kind_of(layers)
		var pieces: Array[String] = pieces_of(kind, layers, opts.get("cut", ""))
		if wields != "":
			pieces.append("~" + wields)
		if b != null and b.kind != kind:
			b.node.queue_free()
			b = null
		if b == null:
			b = _make(kind, goal)
			Footwork.own(b.work, hash(who))
			_bodies[who] = b
			_wear(b, pieces, key)
		elif not patient or _is_ready(kind, _kind(kind), pieces):          # until then they keep on what they have
			_wear(b, pieces, key)
	if b.asked != key:
		b.asked = key
		b.acts.clear()
		b.heft = _heft(layers)
		b.two_handed = _both(layers)
		b.code = StarLook.code_of(key.get_slice(WIELDS, 1) if wields != "" else key) if b.kind.begins_with("star") else ""
	_seen[who] = true
	b.unmoved += delta
	if Motion.on and opts.has("blow"):                # also when this one is not drawn anew in this picture, or the blow would be lost
		var blow: Vector3 = opts["blow"]
		Motion.struck(b.motion, Vector2(blow.x, blow.y), blow.z, b.yaw, str(opts.get("part", "")))
	b.held = bool(opts.get("held", false)) and b.act != ""
	if b.held:
		b.ahead = true                     # or the ground they slid over meanwhile would count as a leap
		b.placed = false
		return
	if (out_of_sight or every > 1 or thrifty) and b.act != "" and _rests(b, at):
		if not Motion.on or not _in_picture(at) or b.placed or b.motion.over.is_empty() or opts.has("sits_on"):
			b.node.position = at
		else:                                           # the joints wait for the next picture, the body does not: it goes on along the same line, or it would shiver
			var was: Vector3 = b.motion.over[0]
			b.node.position += _glided(b, at, minf(delta, 0.05)) - was
			b.ahead = true
		return
	if Motion.on:
		b.motion.calm = opts.get("calm", false)
		b.motion.own = opts.get("stand", {})
		b.motion.up = float(opts.get("up", 0.0))
		if not b.placed:
			at = _glided(b, at, minf(delta if b.ahead else b.unmoved, 0.05))
		b.ahead = false
		b.placed = false
		Motion.travel(b.motion, at / size, b.unmoved)
		var how: Vector2 = opts.get("state", Vector2.ZERO)
		b.motion.spent = lerpf(b.motion.spent, how.x, minf(1.0, b.unmoved * 3.0))
		b.motion.hurt = lerpf(b.motion.hurt, how.y, minf(1.0, b.unmoved * 3.0))
		var harm: Dictionary = opts.get("harm", {})
		for part: String in harm:
			b.motion.harm[part] = lerpf(float(b.motion.harm.get(part, 0.0)), float(harm[part]), minf(1.0, b.unmoved * 3.0))
		b.high = float(opts.get("high", NAN)) / size
		b.tired = float(opts.get("tired", 0.0))
		b.shakes = float(opts.get("shakes", 0.0))
		b.lurching = float(opts.get("lurch", 0.0))
		b.wrench = float(opts.get("wrench", 0.0))
		b.hunch = float(opts.get("hunch", 0.0))
		b.answer = opts.get("answer", Vector2.ZERO)
		var winds: Array = opts.get("tell", [])
		b.telling = float(winds[1]) if not winds.is_empty() else 0.0
		if not winds.is_empty():
			b.tell = winds[0]
		b.both = b.two_handed
		b.flies = bool(opts.get("flies", false))
		b.touches = opts.get("touches", Vector3.INF)
		if b.touches.is_finite():                       # from where it is seen to where that is for a body before it is fitted to the picture
			b.touches = at + _stands(at).inverse() * (b.touches - at)
		b.stance = opts.get("stance", "")
		if b.guard == "ready" and _kinds[b.kind].spans.has(b.stance):      # whoever has not stood on guard yet knows how they would
			b.guard = b.stance
			Stances.learn(_kinds[b.kind].lesson, b.stance)
		b.behind = move_toward(b.behind, float(bool(opts.get("behind", false))), b.unmoved * 4.0)
	delta = minf(b.unmoved, 0.05)
	b.unmoved = 0.0
	b.size = size
	if not b.acts.has(state):
		b.acts[state] = act_of(b.kind, state, layers)
	var act: String = _shown_as(b, b.acts[state])
	if b.stance != "" and (act.begins_with("ready") or act.begins_with("idle") and b.stance.begins_with("rest_")) and _kinds[b.kind].spans.has(b.stance):
		act = b.stance
	if act != "death":
		b.falls = NAN
		if b.act != "death":                           # whoever gets up does it from how they lie
			b.down = "death"
	elif is_nan(b.falls) and opts.has("falls"):         # the fall that goes most nearly the way they were thrown, and a falling body can turn the rest
		var way: Vector2 = opts["falls"]
		var fall: Array = Blows.fall(_kinds[b.kind].spans, angle_difference(b.yaw, atan2(way.x, way.y)), hash(who) % 2 == 0)
		b.down = fall[0]
		b.falls = b.yaw + clampf(angle_difference(b.yaw, atan2(way.x, way.y) - float(fall[1])), -1.5, 1.5)
	_turn(b, goal, act, delta)
	if Motion.on:
		_live(b, act, t, delta, goal, float(opts.get("eyes", goal)), b.heft, Transform3D(Basis(Vector3.UP, b.yaw), at / size), opts.has("sits_on"), opts.get("ground", Callable()) as Callable, opts.get("guard", []) as Array)
	else:
		_pose(b, act, t, delta)
	var lies: Basis = _lies(opts["ground"], at, smoothstep(0.2, 0.9, t)) if act == "death" and opts.has("ground") else Basis.IDENTITY
	b.node.transform = Transform3D(_stands(at) * lies * Basis(Vector3.UP, b.yaw).scaled(Vector3.ONE * size), at + _lean * Vector3(0, b.hop * size, 0))
	if opts.get("left", false):           # the same figure in a mirror, so what is held in the right hand is held in the left
		b.node.transform.basis = b.node.transform.basis * Basis.from_scale(Vector3(-1, 1, 1))
	if layers.has("body_warg_rider"):
		_rider(who, b, row, at, state, t, face, delta, flash, fade, glow, size, opts)
	elif opts.has("lies"):
		b.node.transform = Transform3D(Basis(Vector3.UP, b.yaw), at) * _lying(b, layers[0]) * (_between(b) * b.bones.get_bone_global_pose(b.other if layers[0] == "main_bow" else b.hand)).affine_inverse()
	elif opts.has("sits_on"):            # the seat is where the hips have to be
		b.node.position += (opts["sits_on"] as Vector3) - b.node.transform * _between(b) * b.bones.get_bone_global_pose(b.bones.find_bone("pelvis")).origin
	if b.lands:
		b.lands = false
		if on_step.is_valid():
			on_step.call(who, at)
	_cloth(b, Transform3D(Basis(Vector3.UP, b.yaw), at / size), delta)
	_trail(b, delta)
	var through: Variant = opts.get("xray")
	var hidden: bool = through is Color or (through is bool and through)
	var ring: Variant = opts.get("outline")
	var tint: Color = opts.get("tint", Color.WHITE)
	var c: Color = (ring as Color).srgb_to_linear() if ring is Color else Color(0.0044, 0.0033, 0.0070)
	var shut: bool = state in ["hit", "death"] and (state == "hit" or t > 0.45) or bool(opts.get("asleep", false)) or state == "idle" and not opts.has("awake") and fposmod(t + float(hash(who) % 40) * 0.1, 4.1) < 0.14
	var aimed: bool = (act == "shoot" or Stances.OVER_BOW.has(act)) and b.time < 5.0 / 12.0
	var m: MeshInstance3D = b.mesh
	var which: int = int(hidden) + 2 * int(opts.has("edge"))
	var wears: Material = _star_look(b.code, which) if b.kind.begins_with("star") else _looks[which]
	if m.material_override != wears:
		m.material_override = wears
	_tell(b, &"row", float(row))
	_tell(b, &"mods", Vector4(flash, fade, glow, float(opts.get("light", 1.0))))
	_tell(b, &"tint", Vector3(tint.r, tint.g, tint.b))
	_tell(b, &"ring", Vector4(c.r, c.g, c.b, 1.0 if ring is Color else 0.0))
	var lids: float = float(shut)
	if b.code != "" or b.kind.begins_with("star"):
		lids = maxf(lids, _face(b, str(opts.get("mood", "")) if state != "death" or t < 0.3 else "", delta))
	_tell(b, &"look", Vector4(lids, float(aimed), float(MOODS.get(opts.get("mood", ""), 0.0)), float(opts.get("worn", false))))
	_tell(b, &"boots", opts.get("boots", Color(0, 0, 0, 0)))
	if b.kind.begins_with("star"):
		_tell(b, &"snow", snappedf(float(opts.get("snow", 0.0)), 0.02))
	if opts.has("keep"):
		var kept: Color = (opts["keep"] as Color).srgb_to_linear()
		_tell(b, &"kept", Vector3(kept.r, kept.g, kept.b))
	if hidden or opts.has("edge"):
		var x: Color = (through as Color if through is Color else opts.get("edge", Color("38bdf8"))).srgb_to_linear()
		_tell(b, &"through", Vector3(x.r, x.g, x.b))
	if not _lamps.is_empty():
		_lamplight(b, at)


const RIDER: Array[String] = ["body_goblin_leather", "head_goblin", "main_spear"]

## A goblin in the saddle, until the beast falls.
func _rider(who: Variant, beast: Body, row: int, at: Vector3, state: String, t: float, face: Vector2, delta: float, flash: float, fade: float, glow: float, size: float, opts: Dictionary) -> void:
	var more: Dictionary = opts.duplicate()
	var does: String = state
	if state != "death" or t < 0.3:
		var s: Skeleton3D = beast.bones
		more["sits_on"] = beast.node.transform * _between(beast) * (s.get_bone_global_pose(s.find_bone("waist")) * Vector3(0, -0.02, 0)) + _lean * Vector3(0, 0.24, 0) * size
		does = "ride_stab" if state in ["attack", "weapon_swing"] else "ride"
	add([who, "rider"], RIDER, row, at + (Vector3(face.y, 0, -face.x).normalized() * 0.85 if does == "death" else Vector3.ZERO), does, t, face, delta, flash, fade, glow, size, more)


## Moves the muscles of a face towards a mood, and the eyes to where the head has yet to turn. Answers how far the lids are down.
func _face(b: Body, mood: String, delta: float) -> float:
	var goal: Array = FACES.get(mood, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var quick: float = delta * (9.0 if mood in ["shocked", "hurt", "angry"] else 3.0)          # fright is there at once, sorrow comes
	for i: int in 6:
		b.feels[i] = move_toward(b.feels[i], goal[i], quick)
	_tell(b, &"feel", Vector4(b.feels[0], b.feels[1], b.feels[2], b.feels[3]))
	_tell(b, &"glance", Vector4(b.feels[4], snappedf(b.motion.glance.x, 0.05) * EYES_GO.x, snappedf(b.motion.glance.y, 0.05) * EYES_GO.y, 0.0))
	if b.head >= 0:
		var q: Quaternion = b.bones.get_bone_global_pose(b.head).basis.get_rotation_quaternion() * b.head_rest
		_tell(b, &"headed", Vector4(q.x, q.y, q.z, q.w))
	return b.feels[5]


## Tells the shader something about one body, and only when it is news: most of it is the same from one picture to the next.
func _tell(b: Body, what: StringName, value: Variant) -> void:
	if b.told.get(what) != value:
		b.told[what] = value
		b.mesh.set_instance_shader_parameter(what, value)


## What the lamps of the base throw on somebody: how much of which colour, and from which side of the picture.
func _lamplight(b: Body, at: Vector3) -> void:
	var sum: Vector3 = Vector3.ZERO
	var side: Vector2 = Vector2.ZERO
	var chest: Vector3 = at + Vector3(0, 1.2, 0)
	var where: Array = _lamps["lamp_at"]
	var colour: Array = _lamps["lamp_color"]
	for i: int in int(_lamps["lamp_count"]):
		var l: Vector4 = where[i]
		var d: Vector3 = Vector3(l.x, l.y, l.z) - chest
		var q: float = d.length_squared() / (l.w * l.w)
		if q < 1.0:
			var near: float = (1.0 - q) * (1.0 - q)
			var c: Vector4 = colour[i]
			sum += Vector3(c.x, c.y, c.z) * near
			side += Vector2(d.x, d.y) / maxf(d.length(), 0.1) * near
	_tell(b, &"lamp", (sum * 0.75).min(Vector3.ONE * 1.3))
	_tell(b, &"lampside", side)


## Where the weapon of somebody is when this movement lands, in metres of their own body: x to their left, y up, z forward. Most of the way out
## to the point, not the point itself. Zero when they have none. Read off the clip once for each weapon.
func reach_of(b: Body, act: String, when: float = LANDS, along: float = 0.85) -> Vector3:
	if b.hand < 0 or not b.tip.is_finite() or not REACHES.has(act):
		return Vector3.ZERO
	var k: Kind = _kinds[b.kind]
	var key: String = "%s|%.2v|%.2f|%.2f" % [act, b.tip, when, along]
	if not k.reaches.has(key):
		var was: Array = [b.root.transform]
		for i: int in b.bones.get_bone_count():
			was.append(b.bones.get_bone_pose(i))
		_clip_pose(b, k, _clip_time(k, act, when))
		var p: Vector3 = _between(b) * b.bones.get_bone_global_pose(b.hand) * (b.tip * along)
		b.root.transform = was[0]
		for i: int in b.bones.get_bone_count():
			b.bones.set_bone_pose(i, was[i + 1])
		k.reaches[key] = p
	return k.reaches[key]


## Something heavy came down there: what hangs loose on anybody near is thrown away from it.
func blast(at: Vector3, reach: float, hard: float) -> int:
	var moved: int = 0
	for b: Body in _bodies.values():
		var from: Vector3 = b.node.position - at
		var near: float = 1.0 - Vector2(from.x, from.z).length() / reach
		if near <= 0.0:
			continue
		var push: Vector3 = (Vector3(from.x, 0.0, from.z).normalized() + Vector3(0, 0.6, 0)) * near * hard * 0.11
		for c: Dictionary in b.chains:
			var old: PackedVector3Array = c["old"]
			for j: int in range(1, old.size()):
				old[j] -= push          # where it was a moment ago: the string takes it for its own speed
			c["old"] = old
			moved += 1
	return moved


## The shield's own frame, the one its size is measured in: y goes out through its face.
func face_of_shield(who: Variant) -> Variant:
	var at: Variant = shield_at(who)
	return null if at == null else (at as Transform3D) * Transform3D(_kinds[(_bodies[who] as Body).kind].shield, Vector3.ZERO)


## How large the shield somebody carries is, in its own space.
func plate_of(who: Variant) -> AABB:
	var b: Body = _bodies.get(who)
	return b.plate if b != null and b.plate.size != Vector3.ZERO else AABB(Vector3(-0.3, -0.35, -0.04), Vector3(0.6, 0.7, 0.08))


## Where somebody's breastbone is, or null.
func chest_of(who: Variant) -> Variant:
	var b: Body = _bodies.get(who)
	if b == null:
		return null
	var bone: int = b.bones.find_bone("spine_03")
	bone = b.bones.find_bone("chest") if bone < 0 else bone
	if bone < 0:
		return null
	var t: Transform3D = b.node.transform * _between(b) * b.bones.get_bone_global_pose(bone)
	return Transform3D(t.basis.orthonormalized(), t.origin)


## Half way down the left upper arm, along it, or null.
func sleeve_of(who: Variant) -> Variant:
	var b: Body = _bodies.get(who)
	if b == null:
		return null
	var up: int = b.bones.find_bone("upperarm_l")
	var low: int = b.bones.find_bone("lowerarm_l")
	if up < 0 or low < 0:
		return null
	var to: Transform3D = b.node.transform * _between(b)
	var from: Vector3 = to * b.bones.get_bone_global_pose(up).origin
	var down: Vector3 = to * b.bones.get_bone_global_pose(low).origin - from
	if down.length() < 0.01:
		return null
	return Transform3D(Basis(Quaternion(Vector3.UP, down.normalized())), from + down * 0.5)


## Where the shield somebody carries is, or null.
func shield_at(who: Variant) -> Variant:
	var b: Body = _bodies.get(who)
	if b == null or b.carries < 0:
		return null
	return b.node.transform * _between(b) * b.bones.get_bone_global_pose(b.carries)


## The same for somebody in the picture with what they wear now, as tall as they are. Zero for whoever does not strike with a hand.
func reach(who: Variant, state: String, layers: Array[String], when: float = LANDS, along: float = 0.85) -> Vector3:
	var b: Body = _bodies.get(who)
	return reach_of(b, _shown_as(b, act_of(b.kind, state, layers)), when, along) * b.size if b != null and Motion.on else Vector3.ZERO


## Where the weapon of somebody in the picture is, [grip, tip], before the picture leans to the camera, or [].
func steel(who: Variant) -> PackedVector3Array:
	var b: Body = _bodies.get(who)
	if b == null or b.hand < 0 or not b.tip.is_finite() or not Motion.on:
		return []
	var hop: Vector3 = Vector3(0, b.hop * b.size, 0)
	var is_so: Transform3D = Transform3D(Basis(Vector3.UP, b.yaw).scaled(Vector3.ONE * b.size), b.node.position - _lean * hop + hop) * _between(b) * b.bones.get_bone_global_pose(b.hand)
	return [is_so.origin, is_so * b.tip]


## Where the palm of somebody in the picture is, in the world, or INF.
func palm(who: Variant, left: bool) -> Vector3:
	var b: Body = _bodies.get(who)
	if b == null or not is_instance_valid(b.bones):
		return Vector3.INF
	var bone: int = b.bones.find_bone("hand_l" if left else "hand_r")
	var h: Hands.Palm = _kinds[b.kind].palms.get("l" if left else "r")
	return b.bones.global_transform * (b.bones.get_bone_global_pose(bone) * h.at) if bone >= 0 and h != null else Vector3.INF


## How tall somebody in the picture is, in metres.
func height(who: Variant) -> float:
	var b: Body = _bodies.get(who)
	return _kinds[b.kind].tall * b.size if b != null else 0.0


## Whether what somebody carries takes both hands.
static func _both(layers: Array[String]) -> bool:
	var pole: bool = false
	for l: String in layers:
		if l.begins_with("off_") and not l.begins_with("off_satchel"):
			return false
		pole = pole or l.begins_with("main_") and (l.begins_with("main_greatsword") or POLES.has(l.trim_prefix("main_").trim_suffix("_slim").trim_suffix("_gob").trim_suffix("_hob")))
	return pole


static var _flat: Dictionary = {}


## From the hand that would hold a weapon to the ground it lies on: along x, its broad side down.
func _lying(b: Body, p: String) -> Transform3D:
	if not _flat.has([b.kind, p]):
		var k: Kind = _kinds[b.kind]
		var bind: int = LiveMarks._bone(k, "hand_l" if p == "main_bow" else "hand_r")
		var from: Array = k.pieces.get(p, [])
		if from.is_empty() or k.palms.is_empty() or bind < 0:
			return Transform3D.IDENTITY
		var h: Hands.Palm = k.palms["l" if p == "main_bow" else "r"]
		var on: PackedInt32Array = from[Mesh.ARRAY_BONES]
		var each: int = on.size() / (from[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var at: PackedVector3Array = PackedVector3Array()
		var wide: Vector3 = Vector3.ZERO
		for i: int in (from[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			if on[i * each] == bind:
				at.append(k.skin.get_bind_pose(bind) * (from[Mesh.ARRAY_VERTEX][i] as Vector3) - h.at)
				var off: Vector3 = at[at.size() - 1] - h.along * h.along.dot(at[at.size() - 1])
				if off.length_squared() > wide.length_squared():
					wide = off
		wide = wide.normalized()
		var turn: Basis = Basis(h.along, wide.cross(h.along), wide).transposed()
		var box: AABB = AABB(turn * at[0], Vector3.ZERO)
		for v: Vector3 in at:
			box = box.expand(turn * v)
		_flat[[b.kind, p]] = Transform3D(turn, Vector3(-box.get_center().x, 0.01 - box.position.y, -box.get_center().z)) * Transform3D(Basis(), -h.at)
	return _flat[[b.kind, p]]


## Gathers speed and loses it again, never past the goal, and always the short way round.
func _turn(b: Body, goal: float, act: String, delta: float) -> void:
	if Motion.on:
		if act == "death":
			goal = b.falls if is_finite(b.falls) else b.yaw
		var e: Vector2 = Motion.ease_to(0.0, b.spin, angle_difference(b.yaw, goal), TURNS_CALM if b.motion.calm else TURNS, delta)
		if b.motion.calm and absf(e.y) > ROUND:          # nobody at supper spins round like in a fight
			e = Vector2(signf(e.y) * ROUND * delta, signf(e.y) * ROUND)
		b.spin = e.y
		b.yaw = wrapf(b.yaw + e.x, -PI, PI)
		return
	if act == "death":
		return
	b.spin += (angle_difference(b.yaw, goal) * TURN * TURN - b.spin * 2.0 * TURN) * delta
	b.yaw = wrapf(b.yaw + b.spin * delta, -PI, PI)


## How heavy what somebody swings is, 1 for a sword.
static func _heft(layers: Array[String]) -> float:
	for l: String in layers:
		if l.begins_with("main_"):
			for w: String in HEFT:
				if l.contains(w):
					return HEFT[w]
	return 1.0


## Where in the clip a moment of a movement lies.
func _clip_time(k: Kind, act: String, t: float) -> float:
	Stances.learn(k.lesson, act)
	var s: Array = k.spans[act]
	return k.start + float(s[0]) + (fposmod(t, float(s[1])) if s[2] else clampf(t, 0.0, float(s[1])))


## Somebody begins a blow at this part of a body: which drawing of it is shown, until the next one begins.
## named: when the rules know which it is, see Strings.
func begin_blow(who: Variant, state: String, layers: Array[String], part: String, named: String = "") -> bool:
	var b: Body = _bodies.get(who)
	if b == null:
		return false
	if not Motion.on:
		return true
	var act: String = act_of(b.kind, state, layers)
	if named != "" and _kinds[b.kind].spans.has(named):
		b.blow = [act, named]
		return true
	if b.hand < 0:
		b.blow = [act, Blows.beast(act, _kinds[b.kind].spans, b.blow[1], hash(who))]
		return true
	if not b.tip.is_finite():
		return true
	var now: Vector3 = _between(b) * b.bones.get_bone_global_pose(b.hand) * (b.tip * 0.85)
	b.blow = [act, Blows.choose(act, _kinds[b.kind].spans, part, now, b.blow[1], func(clip: String) -> Vector3: return Stances.coil(clip, b.tip.length() * 0.85) * b.size if Stances.knows(clip) else reach_of(b, clip, COILED), Blows.held(layers))]
	return true


## The drawing of the blow somebody is at, or "".
func blow_of(who: Variant) -> String:
	var b: Body = _bodies.get(who)
	return b.blow[1] if b != null and Motion.on else ""


static func _shown_as(b: Body, act: String) -> String:
	return b.blow[1] if act == b.blow[0] and act != "" and Motion.on else act


## Puts the skeleton where the clip has it at a time, and nothing else. For reading a clip.
func _clip_pose(b: Body, k: Kind, time: float) -> void:
	for r: Array in b.turn_of:
		b.bones.set_bone_pose_rotation(r[1], k.clip.rotation_track_interpolate(r[0], time))
	for r: Array in b.move_of:
		b.bones.set_bone_pose_position(r[1], k.clip.position_track_interpolate(r[0], time))
	if b.root_turn >= 0:
		b.root.transform = Transform3D(Basis(k.clip.rotation_track_interpolate(b.root_turn, time)),
			k.clip.position_track_interpolate(b.root_move, time) if b.root_move >= 0 else b.root.position)


## The same as _pose, with a body in it: see render/motion/Motion.gd.
func _live(b: Body, act: String, t: float, delta: float, goal: float, eyes: float, heft: float, stand: Transform3D, sits: bool, ground: Callable = Callable(), guard: Array = []) -> void:
	var s: Skeleton3D = b.bones
	var k: Kind = _kinds[b.kind]
	var m: Motion.State = b.motion
	if b.act == "death" and act != "death" and m.rise <= 0.0 and k.spans.has("kneel"):
		b.time = minf(b.time, LAIN)
		m.rise = KNEELS + GATHERS                       # nobody stands up without gathering themselves and getting to their knees first
	if m.rise > 0.0 and act != "death":
		m.rise -= delta
		if m.rise > KNEELS:
			t = lerpf(0.27, LAIN, smoothstep(0.0, 1.0, (m.rise - KNEELS) / GATHERS))
		else:
			t = KNEELS - m.rise
		act = "death" if m.rise > KNEELS else "kneel"
	if STILL.has(act):
		b.guard = act
	elif act == "hit" and k.spans.has(b.guard):         # struck, they go on with what they did; the blow itself is a push, see Motion.trunk
		act = b.guard
		t = b.time + delta
	if STRIKES.has(act):                                # the one thing somebody puts everything into, and begins a little early to be there in time
		t += AHEAD
		heft /= 1.5
	var clip: String = b.down if act == "death" else act
	Stances.learn(k.lesson, clip)
	var span: Array = k.spans[clip]
	var long: float = float(span[1])
	var about: Dictionary = Motion.steps_of(b.kind, clip, long, s, m, _between(b), func(at: float) -> void: _clip_pose(b, k, k.start + float(span[0]) + at)) if not m.foot.is_empty() else {}
	var changed: bool = act != b.act
	if changed:
		if Motion.GAITS.has(act) and not Motion.GAITS.has(b.act):
			t = Motion.first_step(m, b.legs, b.turn_of, long, func(track: int, at: float) -> Quaternion: return k.clip.rotation_track_interpolate(track, k.start + float(span[0]) + at))
			m.phase = t
		b.act = act
		b.time = t
	elif bool(span[2]) or absf(t - b.time) < delta * 2.5:
		b.time = t
	else:
		b.time = move_toward(b.time, t, delta * 2.5)      # a technique jumps between drawings; a body has to get there
	m.way = Footwork.way(b.work, m, b.yaw, Motion.GAITS.has(act) and m.foot.size() == 2 and not sits, delta)
	if not sits:
		b.time = Motion.stride(m, act, b.time, about, delta)
	var time: float = _clip_time(k, clip, Motion.lingers(m.own, b.time, LANDS + AHEAD, long) if STRIKES.has(act) else b.time)
	# The first drawing of the looping clips does not fit their last one, so whatever is near the seam goes straight across it
	var over: float = -1.0
	var ends: float = k.start + float(span[0]) + long - SEAM
	var starts: float = k.start + float(span[0]) + SEAM
	if bool(span[2]) and (time > ends or time < starts):
		over = (time - ends if time > ends else time - starts + 2.0 * SEAM) / (2.0 * SEAM)
	b.steps += delta * 1.3                              # the wind in what they wear goes by this
	var want: Array[Quaternion] = []
	var base: Dictionary = about.get("base", {})
	var on_guard: float = k.start + float((k.spans[b.guard] if k.spans.has(b.guard) else span)[0]) + 0.3
	var drawing: int = int(fposmod(b.time / long, 1.0) * Motion.SAMPLES) % Motion.SAMPLES
	var knees: Array = m.foot.map(func(f: Array) -> int: return f[1])
	var runs: bool = m.big > 1.01 and Motion.GAITS.has(act)
	var strolls: bool = m.big < 0.99 and Motion.GAITS.has(act)          # the clip walks into a fight, with long low steps; nobody goes to supper like that
	var falls: bool = act == "death"
	var home: float = Motion.home(m.own, b.time, LANDS + AHEAD, long) if STRIKES.has(act) else 0.0
	for r: Array in b.turn_of:
		if falls:                                          # nobody goes down like a board: first the knees, then the hips, and head and arms come last
			want.append(k.clip.rotation_track_interpolate(r[0], _clip_time(k, clip, maxf(0.0, b.time - float(b.late.get(r[1], 0.0))))))
			continue
		var q: Quaternion = k.clip.rotation_track_interpolate(r[0], time) if over < 0.0 else k.clip.rotation_track_interpolate(r[0], ends).slerp(k.clip.rotation_track_interpolate(r[0], starts), over)
		if runs and base.has(r[1]):
			q = Motion.bigger(q, base[r[1]], m.big, about["hinge"].get(r[1], Vector3.ZERO),
				(m.big - 1.0) * (float(knees.has(r[1])) if m.foot.size() > 2 else Motion.SPRINGY + Motion.FOLDS * float(about["swings"][r[1]][drawing]) if knees.has(r[1]) else Motion.AHEAD + Motion.LIFTS * float(about["swings"][r[1]][drawing])))
		elif strolls and base.has(r[1]):
			q = Motion.bigger(q, base[r[1]], m.big, Vector3.ZERO, 0.0)
		elif runs and b.arms.has(r[1]):                 # nobody runs with hanging arms: they come up halfway to the guard
			q = q.slerp(k.clip.rotation_track_interpolate(r[0], on_guard), maxf(b.behind * 0.92, minf(0.75, (m.big - 1.0) * 1.5)))
		elif b.behind > 0.0 and (b.arms.has(r[1]) or b.flies and b.flag_arm.has(r[1])) and Motion.GAITS.has(act):
			q = q.slerp(k.clip.rotation_track_interpolate(r[0], on_guard), b.behind * 0.92)
		if home > 0.0 and not b.legs.has(r[1]):           # the feet stay where the blow took them
			q = q.slerp(k.clip.rotation_track_interpolate(r[0], on_guard), home)
		want.append(q)
	if b.root_turn >= 0:
		want.append(k.clip.rotation_track_interpolate(b.root_turn, time))
	Motion.stream(m, s, b.turn_of + [[-1, -1]] if b.root_turn >= 0 else b.turn_of, want, changed, heft, delta, WHIRLS if Stances.goes_round(clip) else 1.0)
	for i: int in b.turn_of.size():
		s.set_bone_pose_rotation(b.turn_of[i][1], m.shown[i])
	Footwork.reset(b.work, s)
	while m.place.size() < b.move_of.size() + 1:
		m.place.append([])
	for i: int in b.move_of.size():
		s.set_bone_pose_position(b.move_of[i][1], Motion.glide(m.place[i], k.clip.position_track_interpolate(b.move_of[i][0], time), changed, Motion.PLACE * 0.3, delta))
	if b.root_turn >= 0:
		var where: Vector3 = k.clip.position_track_interpolate(b.root_move, time) if b.root_move >= 0 else b.root.position
		b.root.transform = Transform3D(Basis(m.shown[m.shown.size() - 1]), Motion.glide(m.place[b.move_of.size()], where, changed, Motion.PLACE * (2.0 if act == "death" else 0.3), delta))   # the ground stops a fall at once, or they would bounce
	var hop: float = 0.0
	if runs:                                             # off the ground twice in every pair of steps
		hop = (m.big - 1.0) * 0.13 * (0.5 - 0.5 * cos(b.time / long * 2.0 * TAU))
	b.up = lerpf(b.up, hop, minf(1.0, delta * 20.0))
	b.told_by = move_toward(b.told_by, 0.0 if falls else b.telling, delta * (3.5 if b.telling > b.told_by else 7.0))      # let go faster than taken up: that is the blow
	b.hop = b.up - m.buckle - (Motion.settle(m, s, _between(b), float(about["level"]), delta) if not sits and about.has("level") else 0.0)
	_close(b, k, _clip_time(k, clip, t), changed, b.both and act in HOLDS, delta)
	m.holds = move_toward(m.holds, 0.6 if act in ["idle", "idle_pole"] or act.begins_with("rest_") else 1.0 if STILL.has(act) else 0.35 if Motion.GAITS.has(act) else 0.0, delta * 4.0)
	if not m.own.is_empty() and not sits:                # bent knees, and never while the legs are at work
		b.hop -= float(m.own["low"]) * maxf(0.0, m.holds - 0.35) / 0.65
	b.hop -= float(b.tell.get("low", 0.0)) * b.told_by
	stand.origin.y += b.hop
	if sits:
		return
	var between: Transform3D = _between(b)
	m.lowers = move_toward(m.lowers, m.holds if STILL.has(act) and not act in ["ready_pole", "ready_bow", "ready_open"] and not (act.begins_with("st_") and HOLDS.has(act)) else 0.0, delta * 7.0)      # let go of bit by bit, or a blow would begin with a jerk
	if not m.own.is_empty() and m.lowers > 0.0 and b.hand >= 0:
		Motion.lower_arm(m, s, between, b.hand)
	if m.foot.size() == 2:
		Footwork.turn(b.work, m, s, between)
		if act != "death":
			var eased: float = 0.0 if not STILL.has(act) or m.going.length() > 0.25 or m.knock.length() > 0.05 else 1.0 if act.begins_with("idle") or act.begins_with("rest_") else 0.45
			Footwork.stand(b.work, m, s, between, eased, b.move_of.any(func(r: Array) -> bool: return r[1] == b.work.hip), delta)
			Footwork.breathe(b.work, m, s, between, b.carries >= 0, STILL.has(act) or Motion.GAITS.has(act), delta)
	Motion.carries(m, float(SWEEPS.get(act, 0.0)), b.time, LANDS + AHEAD, long, delta)
	Motion.trunk(m, s, between, b.yaw, b.spin, goal, eyes, not act in ["kneel", "do_wash", "death"], delta)
	var lower: float = 0.0
	if REACHES.has(act) and is_finite(b.high) and b.tip.is_finite():
		var lands: Vector3 = reach_of(b, act)
		lower = clampf(atan2(lands.y - b.high, maxf(0.5, Vector2(lands.x, lands.z).length())), -0.7, 0.7)
		lower *= smoothstep(0.05, LANDS * 0.9, b.time) * (1.0 - smoothstep(LANDS + 0.06, long, b.time))
	Motion.aim(m, s, between, b.hand, lower, delta)
	Motion.arms(m, s, between, STILL.has(act) or Motion.GAITS.has(act), delta)
	if b.answer.x != 0.0 and not falls:
		Motion.answered(m, s, between, b.answer.x > 0.0, b.answer.y)
	if b.told_by > 0.01:
		Motion.tell(m, s, between, b.hand, b.other, b.tell, b.told_by)
	b.lurch = move_toward(b.lurch, 0.0 if falls or sits else b.lurching, delta * 6.0)
	if b.lurch > 0.01:
		Motion.lurched(m, s, between, b.hand, b.other, b.lurch)
	if b.wrench != 0.0 and not falls:
		Motion.wrenched(m, s, between, b.hand, b.wrench)
	b.bent = move_toward(b.bent, 0.0 if falls or sits else b.hunch, delta * 1.5)
	if b.bent > 0.01:
		Motion.hunched(m, s, between, b.bent * (0.4 if STRIKES.has(act) else 1.0), b.steps / 1.3)
	b.droop = move_toward(b.droop, 0.0 if STRIKES.has(act) or falls or sits else b.tired, delta * (6.0 if STRIKES.has(act) else 1.5))      # a blow is still struck with all they have
	if b.hand >= 0 and (b.droop > 0.01 or b.shakes > 0.01 and not falls):
		Motion.worn_out(s, between, b.hand, b.other, b.droop, b.shakes if not falls else 0.0, b.steps / 1.3 + float(b.late.size()))
	if not guard.is_empty() or b.shield != null:
		_guard(b, guard, stand * between, act == "death", delta)
	if b.both and b.other >= 0:
		Motion.grip(m, s, b.hand, b.other, k.shaft, k.fist, act in HOLDS, delta)
	Motion.soften_arms(m, s, b.hand, b.other if b.both else -1, delta)
	if b.carries >= 0 and b.other >= 0:
		b.beside = move_toward(b.beside, 1.0 if (act in ["idle", "idle_pole", "walk", "limp_walk"] or act.begins_with("rest_")) and b.behind < 0.5 else 0.0, delta * 3.5)
		Hands.shield(s, b.other, b.carries, k.shield, k.palms["l"], b.plate, b.trunk, Hands.fallen(s, b.carries, k.shield) if act in ["death", "panicked", "sit"] and m.rise <= 0.0 else between.basis.orthonormalized().inverse() * Hands.facing(smoothstep(0.0, 1.0, b.beside)), b.eased, delta,
			Transform3D(_lean) * stand * between, (between.basis.orthonormalized().inverse() * Vector3.DOWN), -1 if act in ["death", "panicked", "sit"] or STRIKES.has(act) and act != "block" else b.bones.find_bone("head"))
		if b.hand >= 0 and b.tip.is_finite():
			Hands.behind(s, b.hand, b.tip, b.carries, k.shield, b.plate, b.eased, delta)
	if m.foot.size() == 2 and not b.both and b.carries < 0:
		Footwork.touch(b.work, s, stand * between, b.other, b.touches / b.size if b.touches.is_finite() and not STRIKES.has(act) and act != "death" else Vector3.INF, delta)
	if m.foot.size() >= 2 and not about.is_empty():
		var i: int = int(fposmod(b.time / long, 1.0) * Motion.SAMPLES) if bool(span[2]) else mini(int(b.time / long * Motion.SAMPLES), Motion.SAMPLES - 1)
		var down: Array = (about["down"] as Array).map(func(d: Array) -> bool: return d[i] and act != "death")
		if Motion.GAITS.has(act):
			b.lands = b.stood.size() == down.size() and range(down.size()).any(func(f: int) -> bool: return down[f] and not b.stood[f])
		b.stood = down
		m.rests = m.rests + delta if STILL.has(act) and absf(b.spin) < 0.3 and m.going.length() < 0.15 else 0.0
		var slope_on: bool = ground.is_valid()
		Motion.feet(m, s, between, stand, down, delta, Motion.GAITS.has(act) or act == "death", STRIKES.has(act), b.spin, stand.origin.y - b.hop + float(about.get("level", -INF)), not slope_on)
		if slope_on:
			if b.slopes == null:
				b.slopes = Slopes.Hold.new()
			b.hop -= Slopes.fit(b.slopes, m, s, between, stand, b.size, b.hop, ground, delta, act != "death" and act != "kneel")
			Motion.soften_legs(m, s, delta)


func _guard(b: Body, guard: Array, out: Transform3D, falls: bool, delta: float) -> void:
	var hand: int = b.bones.find_bone("hand_l")
	if hand < 0:
		return
	if b.shield == null:
		b.shield = Guard.Hold.new()
	if not guard.is_empty():
		b.shield.at = (guard[0] as Vector3) / b.size
	if not Guard.arm(b.shield, b.bones, out, hand, float(guard[1]) if not guard.is_empty() and not falls else 0.0, not guard.is_empty() and bool(guard[2]), delta):
		b.shield = null


func _pose(b: Body, act: String, t: float, delta: float) -> void:
	var s: Skeleton3D = b.bones
	var k: Kind = _kinds[b.kind]
	var changed: bool = act != b.act
	if changed:
		if b.act != "":
			b.was.clear()
			for r: Array in b.turn_of:
				b.was.append(s.get_bone_pose_rotation(r[1]))
			for r: Array in b.move_of:
				b.was_at[r[1]] = s.get_bone_pose_position(r[1])
			b.was_root = b.root.transform
			b.mix = 0.0
			b.mix_for = float(BLEND.get(act, BLEND_ELSE))
		b.act = act
		b.time = t
	elif bool(k.spans[act][2]) or absf(t - b.time) < delta * 2.5:
		b.time = t
	else:
		b.time = move_toward(b.time, t, delta * 2.5)      # a technique jumps between drawings; a body has to get there
	b.mix = minf(1.0, b.mix + delta / b.mix_for)
	var mix: float = smoothstep(0.0, 1.0, b.mix)
	var time: float = _clip_time(k, act, b.time)
	# Whoever turns on the spot takes small steps for it
	var stepping: float = clampf(absf(b.spin) * 0.16 - 0.12, 0.0, 0.6) if STILL.has(act) and not b.legs.is_empty() else 0.0
	b.steps += delta * 1.3
	var step_time: float = _clip_time(k, "walk", b.steps)
	for i: int in b.turn_of.size():
		var bone: int = b.turn_of[i][1]
		var q: Quaternion = k.clip.rotation_track_interpolate(b.turn_of[i][0], time)
		if stepping > 0.0 and b.legs.has(bone):
			q = q.slerp(k.clip.rotation_track_interpolate(b.turn_of[i][0], step_time), stepping)
		s.set_bone_pose_rotation(bone, b.was[i].slerp(q, mix) if mix < 1.0 else q)
	_close(b, k, time, changed, b.both and act in HOLDS, delta)
	for r: Array in b.move_of:
		var p: Vector3 = k.clip.position_track_interpolate(r[0], time)
		s.set_bone_pose_position(r[1], (b.was_at[r[1]] as Vector3).lerp(p, mix) if mix < 1.0 else p)
	if b.root_turn >= 0:
		var whole: Transform3D = Transform3D(Basis(k.clip.rotation_track_interpolate(b.root_turn, time)),
			k.clip.position_track_interpolate(b.root_move, time) if b.root_move >= 0 else b.root.position)
		b.root.transform = b.was_root.interpolate_with(whole, mix) if mix < 1.0 else whole


## Cloth hangs from the body and comes after it: points on strings, held a little to the shape they were cut in, kept off the legs.
func _cloth(b: Body, stand: Transform3D, delta: float) -> void:
	if b.chains.is_empty() or delta <= 0.0:
		return
	var s: Skeleton3D = b.bones
	var out: Transform3D = stand * _between(b)           # from the skeleton to the ground it stands on, without the lean
	var back: Transform3D = out.affine_inverse()
	var from: Array[Vector3] = []
	var to: Array[Vector3] = []
	for l: Array in b.limbs:
		from.append(out * s.get_bone_global_pose(l[0]).origin)
		to.append(out * s.get_bone_global_pose(l[1]).origin)
	var feet: Array[PackedVector3Array] = []          # from behind the heel to the ball of each foot
	for side: String in ["l", "r"]:
		var ankle: int = s.find_bone("foot_" + side)
		var ball: int = s.find_bone("ball_" + side)
		if ankle >= 0 and ball >= 0:
			var a: Vector3 = out * s.get_bone_global_pose(ankle).origin
			var z: Vector3 = out * s.get_bone_global_pose(ball).origin
			feet.append(PackedVector3Array([a - (z - a) * HEEL, z]))
	var gust: float = 0.5 + 0.5 * sin(b.steps * 0.9 + stand.origin.x * 0.35) * sin(b.steps * 0.37 + stand.origin.z * 0.2)
	for c: Dictionary in b.chains:
		var ids: Array[int] = c["bones"]
		var n: int = ids.size()
		var held: Transform3D = s.get_bone_global_pose(c["hold"])
		var hold: Transform3D = out * held
		var at: PackedVector3Array = c["at"]
		var old: PackedVector3Array = c["old"]
		var long: float = c["long"]
		var want: PackedVector3Array = PackedVector3Array()
		for j: int in n:
			want.append(hold * (c["rest"][j] as Transform3D).origin)
		want.append(want[n - 1] + (hold.basis * (c["rest"][n - 1] as Transform3D).basis.y).normalized() * long)
		if at.is_empty() or at[0].distance_to(want[0]) > 1.5:
			at = want.duplicate()
			old = want.duplicate()
		at[0] = want[0]
		var away: Vector3 = want[n] - hold.origin              # from the middle of the body to where this string hangs
		away = Vector3(away.x, 0.0, away.z).normalized()
		var of: Array = c["cloth"]
		var drag: float = pow(of[2], delta * 60.0)
		var pull: Vector3 = Vector3(0.0, -float(of[3]), 0.0) + Vector3(0.9, 0.0, 0.35) * float(of[4]) * gust
		for j: int in range(1, n + 1):
			var here: Vector3 = at[j]
			var down_it: float = float(j - 1) / maxf(1.0, n - 1)
			var stiff: float = minf(1.0, lerpf(of[0], of[1], down_it) * delta * 60.0)
			var p: Vector3 = here + (here - old[j]) * drag + pull * (0.6 + 0.4 * down_it) * delta * delta
			old[j] = here
			p = p.lerp(at[j - 1] + (want[j] - want[j - 1]), stiff)
			if c["off_legs"]:
				for i: int in from.size():
					var wide: float = b.limbs[i][2]
					var on: Vector3 = Geometry3D.get_closest_point_to_segment(p, from[i], to[i])
					# Cloth is always outside of a leg, however far the leg has gone forward: what it is not beside, it lies over
					var out_by: float = (p - on).dot(away)
					var beside: Vector3 = p - on - away * out_by
					var room: float = wide * wide - beside.length_squared()
					if room > 0.0 and out_by < sqrt(room):
						p = on + beside + away * sqrt(room)
			p.y = maxf(p.y, stand.origin.y + 0.03)
			if c["off_legs"]:
				p.y += maxf(_over_foot(p, feet), _over_foot((at[j - 1] + p) * 0.5, feet) * 2.0)
			at[j] = at[j - 1] + (p - at[j - 1]).normalized() * long
		c["at"] = at
		c["old"] = old
		for j: int in n:
			var cut: Transform3D = held * (c["rest"][j] as Transform3D)
			var was: Vector3 = (back.basis * (want[j + 1] - want[j])).normalized()
			var now: Vector3 = (back.basis * (at[j + 1] - at[j])).normalized()
			s.set_bone_global_pose(ids[j], Transform3D(Basis(Quaternion(was, now)) * cut.basis, back * at[j]))


## A knee on the ground puts a heel up behind, where a long coat lies. Cloth goes over a foot, not under it: how far this point of it
## has to come up.
static func _over_foot(p: Vector3, feet: Array[PackedVector3Array]) -> float:
	var up: float = 0.0
	for f: PackedVector3Array in feet:
		var on: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(f[0].x, f[0].z), Vector2(f[1].x, f[1].z))
		var off: float = on.distance_to(Vector2(p.x, p.z))
		if off < FOOT_WIDE:
			var along: float = clampf(on.distance_to(Vector2(f[0].x, f[0].z)) / maxf(0.001, Vector2(f[0].x, f[0].z).distance_to(Vector2(f[1].x, f[1].z))), 0.0, 1.0)
			up = maxf(up, lerpf(f[0].y, f[1].y, along) + FOOT_THICK * (1.0 - off / FOOT_WIDE * 0.4) - p.y)
	return up


## From the skeleton up to the node that is placed on the ground.
func _between(b: Body) -> Transform3D:
	var out: Transform3D = Transform3D.IDENTITY
	var n: Node3D = b.bones
	while n != b.node:
		out = n.transform * out
		n = n.get_parent()
	return out


## A cut leaves its path in the air for a moment.
func _trail(b: Body, delta: float) -> void:
	for p: Array in b.trail:
		p[2] += delta
	b.trail = b.trail.filter(func(p: Array) -> bool: return p[2] < 0.10)
	if CUTS.has(b.act) and b.tip.is_finite() and b.time > 0.17 and b.time < 0.42 and delta > 0.0:
		var hand: Transform3D = b.node.transform * _between(b) * b.bones.get_bone_global_pose(b.hand)
		b.trail.append([hand * b.tip, hand * (b.tip * 0.62), 0.0])


func _draw_trails(_delta: float) -> void:
	_trails.clear_surfaces()
	for who: Variant in _bodies:
		var path: Array = (_bodies[who] as Body).trail
		if path.size() < 2:
			continue
		_trails.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for p: Array in path:
			var left: float = 1.0 - float(p[2]) / 0.10
			_trails.surface_set_color(Color(0.93, 0.95, 1.0, 0.75 * left))
			_trails.surface_add_vertex(p[0])
			_trails.surface_set_color(Color(0.93, 0.95, 1.0, 0.0))
			_trails.surface_add_vertex((p[0] as Vector3).lerp(p[1], left))
		_trails.surface_end()
