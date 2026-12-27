class_name ModularSpriteAssembler extends Node3D
## Draws everyone on screen from stacked paper-doll layers: body, head, off hand, main hand, rune.
## All layers of all people go into one MultiMesh, so forty recruits cost one draw call plus one for
## their shadows. Call begin(), then add() for each person, then finish(), every frame.

const PIXELS_PER_METER: float = 25.0
const CAPACITY: int = 320
const PALETTE_ROWS: int = 64
const FPS: Dictionary = {"idle": 2.5, "walk": 8.0, "attack": 9.0, "weapon_swing": 10.0, "block": 5.0, "hit": 6.0, "death": 7.0}
const LOOPS: Array[String] = ["idle", "walk"]

## "sprites" for people and goblins, "boss" for the chieftain's larger sheet.
@export var sheet: String = "sprites"

var meta: Dictionary
var _mesh: MultiMesh
var _material: ShaderMaterial
var _used: int = 0


func _ready() -> void:
	meta = sheet_meta(sheet)
	var side: float = float(meta["cell"]) / PIXELS_PER_METER
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(side, side)
	quad.center_offset = Vector3(0, side / 2.0 - 3.0 * (float(meta["cell"]) / 48.0) / PIXELS_PER_METER, 0)
	_material = ShaderMaterial.new()
	_material.shader = preload("res://render/shaders/billboard_palette.gdshader")
	_material.set_shader_parameter("sprite_atlas", load("res://assets/%s.png" % sheet))
	_material.set_shader_parameter("atlas_cells", Vector2(meta["cols"], meta["rows"]))
	_material.set_shader_parameter("frames_per_part", float(meta["frames_per_view"]) * 2.0)
	_material.set_shader_parameter("palette_rows", float(PALETTE_ROWS))
	_material.set_shader_parameter("palette_lut", Palettes.texture())
	quad.material = _material
	_mesh = MultiMesh.new()
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mesh.use_colors = true
	_mesh.use_custom_data = true
	_mesh.mesh = quad
	_mesh.instance_count = CAPACITY
	_mesh.visible_instance_count = 0
	_mesh.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 30, 120))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


static func sheet_meta(sheet_name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s.json" % sheet_name))


## Matches the sprite proportions to the camera. See the shader for why.
func fit_to_pitch(pitch_deg: float) -> void:
	_material.set_shader_parameter("height_stretch", lerpf(1.0, 1.0 / cos(deg_to_rad(pitch_deg)), 0.85))


static func frame_of(sheet_info: Dictionary, state: String, t: float) -> int:
	var span: Array = sheet_info["states"][state]
	var n: int = int(t * float(FPS[state]))
	n = n % int(span[1]) if LOOPS.has(state) else mini(n, int(span[1]) - 1)
	return int(span[0]) + n


func begin() -> void:
	_used = 0


## layers: atlas part names, back to front for someone facing the camera.
## face: direction on the ground; toward +y (the camera) shows the front.
func add(layers: Array[String], palette_row: int, at: Vector3, state: String, t: float, face: Vector2,
		flash: float = 0.0, fade: float = 0.0, glow: float = 0.0, scale_by: float = 1.0) -> void:
	var back: bool = face.y < -0.25
	var frame: int = frame_of(meta, state, t) + (int(meta["frames_per_view"]) if back else 0)
	var basis_scaled: Basis = Basis.from_scale(Vector3.ONE * scale_by)
	for i: int in layers.size():
		if _used >= CAPACITY or not meta["variants"].has(layers[i]):
			continue
		# From behind, whatever is held is hidden by the body instead of covering it
		var order: float = float(i)
		if back and (layers[i].begins_with("main_") or layers[i].begins_with("off_")):
			order = -float(i)
		_mesh.set_instance_transform(_used, Transform3D(basis_scaled, at))
		_mesh.set_instance_color(_used, Color(flash, 1.0 if face.x < 0.0 else 0.0, fade, glow))
		_mesh.set_instance_custom_data(_used, Color(float(meta["variants"][layers[i]]), float(frame), float(palette_row), order))
		_used += 1


func finish() -> void:
	_mesh.visible_instance_count = _used


static func hero_layers(visual: Dictionary, star: int, awake: bool, broken: bool = false) -> Array[String]:
	var out: Array[String] = [visual["body"], visual["head"]]
	if awake and star >= 2:
		out.append("aura_rune")
	if visual["off"] != "":
		out.append(visual["off"])
	out.append("main_stub" if broken and visual["main"] in ["main_sword", "main_greatsword", "main_axe", "main_spear", "main_fork"] else visual["main"])
	return out
