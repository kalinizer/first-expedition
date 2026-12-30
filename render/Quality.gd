class_name Quality extends RefCounted
## How much the picture may cost: "low", "medium" or "high". The settings screen calls set_level(); everything
## that draws asks here. Kept in user://settings.cfg beside the volumes. It never changes a fight, only its looks.
##   Quality.level                     what is in use
##   Quality.set_level("low")          changes, saves and applies at once, also in the middle of a fight
##   Quality.apply()                   applies the current level again

const SETTINGS: String = "user://settings.cfg"
const LEVELS: Array[String] = ["low", "medium", "high"]
## scale: resolution of the 3D picture; the interface is always sharp. sun_shadow: size of the shadow map, 0 for none.
## lamps: real lights near the fighters. particles: how many sparks, embers and puffs. mist and rim: see where they are used. ink: pen lines, see Ink.gd.
const TABLE: Dictionary = {
	"low": {"scale": 0.75, "msaa": 0, "glow": false, "sun_shadow": 0, "lamps": 1, "particles": 0.45, "nature": 0.35, "mist": false, "rim": false, "ink": false},
	"medium": {"scale": 0.9, "msaa": 1, "glow": false, "sun_shadow": 1024, "lamps": 3, "particles": 0.75, "nature": 0.65, "mist": true, "rim": true, "ink": false},
	"high": {"scale": 1.0, "msaa": 2, "glow": true, "sun_shadow": 2048, "lamps": 5, "particles": 1.0, "nature": 1.0, "mist": true, "rim": true, "ink": false},
}
const LABELS: Dictionary = {
	"low": "Low. Softer picture, no cast shadows or pen lines. For older phones or a hot day.",
	"medium": "Medium. Shadows without glow.",
	"high": "High. Everything on.",
}

static var level: String = ""
static var _known: Array[WeakRef] = []      # {what, node}: suns, skies, lamps and mist that follow the level


static func get_value(what: String) -> Variant:
	_ensure()
	return TABLE[level][what]


static func _ensure() -> void:
	if level != "":
		return
	var c: ConfigFile = ConfigFile.new()
	var kept: String = ""
	if c.load(SETTINGS) == OK:
		kept = str(c.get_value("video", "quality", ""))
	level = kept if LEVELS.has(kept) else default_level()


## Phones and tablets start in the middle until somebody has measured them.
static func default_level() -> String:
	return "medium" if OS.has_feature("mobile") else "high"


static func set_level(to: String) -> void:
	if not LEVELS.has(to):
		return
	level = to
	var c: ConfigFile = ConfigFile.new()
	c.load(SETTINGS)                    # keeps the volumes
	c.set_value("video", "quality", level)
	c.save(SETTINGS)
	apply()


static func apply() -> void:
	_ensure()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.positional_shadow_atlas_size = 0      # no torch casts shadows, and the map for it is 8 to 32 MB
		tree.root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		tree.root.scaling_3d_scale = get_value("scale")
		tree.root.msaa_3d = int(get_value("msaa")) as Viewport.MSAA
	var size: int = get_value("sun_shadow")
	if size > 0:
		RenderingServer.directional_shadow_atlas_set_size(size, true)
	var left: Array[WeakRef] = []
	for r: WeakRef in _known:
		var n: Object = r.get_ref()
		if n != null:
			left.append(r)
			_dress(n)
	_known = left


## For whoever builds a scene: hands over a node that should follow the level from now on.
## kind: "sun", "sky" (a WorldEnvironment), "lamp" (rank: 0 is the most important), "mist", "rim" or "ink".
static func follow(node: Node, kind: String, rank: int = 0) -> void:
	node.set_meta("quality_kind", kind)
	node.set_meta("quality_rank", rank)
	_known.append(weakref(node))
	_dress(node)


static func _dress(n: Object) -> void:
	match str(n.get_meta("quality_kind")):
		"sun":
			(n as DirectionalLight3D).shadow_enabled = int(get_value("sun_shadow")) > 0
		"sky":
			(n as WorldEnvironment).environment.glow_enabled = bool(get_value("glow")) and bool(n.get_meta("glows", true))
		"lamp":
			(n as Node3D).visible = int(n.get_meta("quality_rank")) < int(get_value("lamps"))
		"nature":
			var many: MultiMesh = (n as MultiMeshInstance3D).multimesh
			many.visible_instance_count = roundi(many.instance_count * float(get_value("nature")))
		"mist", "rim", "ink":
			(n as Node3D).visible = bool(get_value(str(n.get_meta("quality_kind"))))


## Scales a number of sparks or puffs, never to nothing.
static func some(n: int) -> int:
	return maxi(1, roundi(n * float(get_value("particles"))))
