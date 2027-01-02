class_name FigureStage extends SubViewport
## A small lit room with one hero in it: the same body, clothes and weapon as in a fight, seen from in front and from close by. Every picture of
## a person in the interface is taken here. Ask with seat(), then take the picture after the next frame has been drawn.

const NEAR: float = 1500.0                       # picture pixels to a metre in a close-up, so that a head with its hair is as tall as FaceSketch drew it
const TALL: float = 2.16                         # how many metres of the world a whole figure's picture holds
const FEET: float = 0.075                        # and how far its feet stand over the lower edge
const TURNED: float = 22.0                       # degrees. Nobody is seen straight from the front
## How each feeling of a portrait shows: the shape of the face, and what the brows do (see LiveFigures.MOODS).
const FEELS: Dictionary = {"neutral": ["", ""], "happy": ["smile", ""], "angry": ["angry", ""], "sad": ["sad~brow_sad", ""], "afraid": ["wide_half~brow_up", ""], "exhausted": ["blink_half~brow_sad", ""],
	"hurt": ["grim~brow_down", ""], "determined": ["brow_down", ""]}

var one: float = NEAR                            # pixels to a metre
var eyes_at: Vector2 = PortraitStudio.EYES       # where they are in a close-up
var cloaked: bool = false                        # a cape over the shoulders, whatever their rank
var sun_way: float = 1.0                         # 1: the light comes from the left of the picture, -1: from the right

var _people: LiveFigures
var _star: StarFigure
var _stars: Dictionary = {}
var _camera: Camera3D
var _sun: DirectionalLight3D


static var off: bool = false                    # true: the faces of before, from PersonStage


## Without the models there is nothing to take a picture of.
static func here() -> bool:
	return not off and ResourceLoader.exists(LiveFigures.MODELS + "man.glb")


func _init() -> void:
	size = PortraitStudio.SIZE
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	scaling_3d_scale = 1.5
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	positional_shadow_atlas_size = 0
	gui_disable_input = true


func _ready() -> void:
	_people = LiveFigures.new()
	_people.fineness = 4.0
	add_child(_people)
	_people.stand_straight()
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 1.0
	_camera.far = 20.0
	var e: Environment = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.92, 0.94, 1.0)
	e.ambient_light_energy = 0.62
	_camera.environment = e
	add_child(_camera)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-46, -38 * sun_way, 0)
	_sun.light_color = Color(1.0, 0.95, 0.88)
	_sun.light_energy = 0.92
	add_child(_sun)


## Lets go of the large pictures it draws into, until somebody is seated again.
func rest() -> void:
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	size = Vector2i(2, 2)


## Which clothes and which face somebody has. whole: with what they carry.
static func dress(visual: Dictionary, star: int, awake: bool, broken: bool, face: String, whole: bool, years: int = 0, grey: int = 0) -> Array:
	var layers: Array[String] = ModularSpriteAssembler.hero_layers(visual, star, awake, broken)
	if not whole:
		layers.assign(layers.filter(func(l: String) -> bool: return not (l.begins_with("main_") or l.begins_with("off_"))))
	var cut: PackedStringArray = LiveFigures.cut_of(visual, star, grey).split(";")
	if cut.size() == 3:
		if years >= 46 and not cut[1].ends_with(".o"):
			cut[1] += ".o"
		var feels: String = FEELS.get(face, ["", ""])[0]
		if feels != "":
			cut[1] += "~" + feels
	return [layers, ";".join(cut)]


## Puts somebody in the room. state: a movement, for a whole figure; "" for a close-up. Wait for it: new clothes are sewn on another thread.
func seat(visual: Dictionary, star: int, face: String, worn: Dictionary = {}, state: String = "", awake: bool = false, broken: bool = false) -> void:
	var grey: int = roundi(float(worn.get("toll", 0.0)) * Toll.STEPS)
	var with: Array = dress(visual, star, awake, broken, face, state != "", int(worn.get("years", 0)), grey)
	var layers: Array[String] = with[0]
	if cloaked and not layers.any(func(l: String) -> bool: return l.begins_with("cape_")):
		layers.push_front("cape_5")
	var kind: String = LiveFigures.kind_of(layers)
	while not LiveFigures.is_ready(kind, layers, with[1]):
		await get_tree().process_frame
	var right: bool = Dna.pick(Dna.of(visual), "side") == "right"
	var yaw: float = deg_to_rad((TURNED if right else -TURNED) if state == "" else 32.0 if right else -4.0)       # whoever is ready for a fight stands half turned already
	var way: Vector2 = Vector2(sin(yaw), cos(yaw))
	var held: Array[String] = []
	if kind.begins_with("star") and StarFigure.here():
		held = in_hand(layers)
	for i: int in 14:                            # cloth has to fall before the picture is taken
		_people.begin()
		_people.add("sitter", layers, Palettes.hero_row(visual, grey), Vector3.ZERO, state if state != "" else "idle", 0.35 + i / 30.0, way, 1.0 / 30.0, 0.0, 0.0, 0.0, 1.0, {"cut": with[1], "awake": true, "left": visual.get("left", false)})
		if not held.is_empty():
			_people.add("held", held, Palettes.hero_row(visual, grey), Vector3.ZERO, state if state != "" else "idle", 0.35 + i / 30.0, way, 1.0 / 30.0, 0.0, 0.0, 0.0, 1.0, {"cut": with[1], "awake": true, "left": visual.get("left", false)})
		_people.finish(0.0)
	_finely(visual, star, kind, face, grey)
	if state != "":
		_camera.size = TALL
		_camera.position = Vector3(0.0, TALL * 0.5 - FEET, 10.0)
	else:
		var eyes: Vector3 = _people.eyes_of("sitter")
		var near: float = one * (0.84 if kind.begins_with("star") else 1.0)          # more hair, and a collar that should be seen
		var off: Vector2 = (Vector2(size) * 0.5 - eyes_at) / near
		_camera.size = size.y / near
		_camera.position = Vector3(eyes.x + off.x, eyes.y - off.y, 10.0)
	render_target_update_mode = SubViewport.UPDATE_ONCE


## What the detailed person cannot hold: only swords are made for them. It is drawn from the copy that fights, posed as they are. Empty: nothing.
static func in_hand(layers: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for l: String in layers:
		var plain: String = l.trim_suffix("_slim")
		if l == "star" or l == "star_her" or plain.begins_with("off_") and plain != "off_" or plain.begins_with("main_") and not StarLook.SWORDS.has(plain):
			out.append(l)
	if out.size() < 2:          # only the name of their kind
		out.clear()
	return out


## Somebody finely made sits for it in person, and not in the copy that fights.
func _finely(visual: Dictionary, star: int, kind: String, face: String, grey: int = 0) -> void:
	var fine: bool = kind.begins_with("star") and StarFigure.here()
	_sun.shadow_enabled = fine
	var b: LiveFigures.Body = _people._bodies["sitter"]
	b.mesh.visible = not fine
	for s: StarFigure in _stars.values():
		s.visible = false
	if not fine:
		return
	_star = _stars.get(kind)                     # one of each body, so that they need not be taken apart between two portraits
	if _star == null:
		_star = StarFigure.new()
		_star.look = StarLook.of(visual, star)
		_stars[kind] = _star
		add_child(_star)
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		_sun.directional_shadow_max_distance = 16.0
		_sun.shadow_bias = 0.03
	_star.visible = true
	_star.armed = StarLook.SWORDS.has(str(visual.get("main", "")))
	_star.wear(StarLook.aged(StarLook.of(visual, star), grey))
	var shapes: Dictionary = {}
	for shape: String in str(FEELS.get(face, ["", ""])[0]).split("~", false):
		shapes[shape.trim_suffix("_half")] = 0.5 if shape.ends_with("_half") else 1.0
	_star.feel_now(shapes)
	_star.follow(b)
