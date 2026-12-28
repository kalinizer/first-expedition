class_name ModularSpriteAssembler extends Node3D
## Draws everyone on screen from stacked paper-doll layers: cape, body, armour, head, off hand, main hand.
## All layers of all people go into one MultiMesh, so forty recruits cost one draw call plus one for
## their shadows. Call begin(), then add() for each person, then finish(), every frame.
##
## A second MultiMesh holds the silhouettes of people who asked for opts.xray. It costs one more draw call, and none when nobody asked.

const PIXELS_PER_METER: float = 28.0      # of the first sheets, and what a portrait's zoom counts in. Each sheet's own number is "ppm" in its JSON.
const CAPACITY: int = 640
const PALETTE_ROWS: int = 64
const FPS: Dictionary = {"idle": 5.0, "walk": 11.0, "attack": 12.0, "weapon_swing": 12.0, "block": 9.0, "hit": 9.0, "death": 10.0,
	"shoot": 12.0, "cast": 12.0, "chop": 12.0, "panic": 9.0, "rest": 0.8, "mood": 1.0}
const LOOPS: Array[String] = ["idle", "walk", "panic", "rest"]
## The frames of the state "mood". opts.mood puts that face on somebody who stands still.
const MOODS: Array[String] = ["glad", "worried", "angry", "tired", "shocked"]
## Two of the seven states look different depending on what is in the hand.
const BY_WEAPON: Dictionary = {
	"attack": {"main_bow": "shoot", "main_staff": "cast", "main_crook": "shoot"},
	"weapon_swing": {"main_axe": "chop", "main_pick": "chop", "main_hammer": "chop", "main_club": "chop"},
}
## Front to back, from the camera's side. [facing the camera, facing away]
const ORDER: Dictionary = {"cape": [-2.0, 2.5], "body": [0.0, 0.0], "aura": [3.5, 2.0], "grime": [1.0, 1.0], "gear": [3.0, 3.0], "head": [4.0, 4.0],
	"mark": [5.0, 5.0], "off": [6.0, -3.0], "main": [7.0, 7.0]}
const BLADES: Array[String] = ["main_sword", "main_greatsword", "main_knife", "main_axe", "main_pick", "main_hammer", "main_spear", "main_fork", "main_cleaver"]
## Who is drawn slim: these styles, and the ones whose second version is a woman.
const SLIGHT_HEADS: Array[String] = ["head_long", "head_pony", "head_bun", "head_bun_b", "head_braid", "head_braid_b", "head_bob", "head_bob_b", "head_crop_b", "head_spiky_b",
	"head_curly_b", "head_topknot_b", "head_undercut_b", "head_bandana_b", "head_hood_b", "head_helm_b"]
const BEARDED: Array[String] = ["head_bald", "head_beard", "head_beard_b"]
const MARKS: Array[String] = ["", "", "mark_scar", "", "mark_freckles", "", "mark_paint", "", "mark_patch", "", "mark_burn", "mark_ink"]

## "sprites" for people and goblins, "boss" for the chieftain's larger sheet.
@export var sheet: String = "sprites"

var meta: Dictionary
var _mesh: MultiMesh
var _xray: MultiMesh
var _material: ShaderMaterial
var _xray_material: ShaderMaterial
var _xray_node: MultiMeshInstance3D
var _used: int = 0
var _hidden: int = 0
static var _metas: Dictionary = {}
static var _tables: Dictionary = {}


func _ready() -> void:
	meta = sheet_meta(sheet)
	_material = _dress(preload("res://render/shaders/billboard_palette.gdshader"))
	_material.set_shader_parameter("palette_rows", float(PALETTE_ROWS))
	_material.set_shader_parameter("palette_lut", Palettes.texture())
	_xray_material = _dress(preload("res://render/shaders/sprite_xray.gdshader"))
	_xray_material.render_priority = 1
	_mesh = _crowd(_material).multimesh
	_xray_node = _crowd(_xray_material)
	_xray = _xray_node.multimesh
	_xray_node.visible = false


func _dress(shader: Shader) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("sprite_atlas", load("res://assets/%s.png" % sheet))
	m.set_shader_parameter("frame_table", frame_table(sheet))
	m.set_shader_parameter("cell_foot", Vector2(meta["cell"], meta["foot"]))
	return m


func _crowd(material: ShaderMaterial) -> MultiMeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = CAPACITY
	many.visible_instance_count = 0
	many.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 30, 120))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


static func sheet_meta(sheet_name: String) -> Dictionary:
	if not _metas.has(sheet_name):
		_metas[sheet_name] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s.json" % sheet_name))
	return _metas[sheet_name]


## Where one frame of one part sits: the picture in the atlas, and its top left corner inside the cell.
static func frame_rect(sheet_info: Dictionary, part: String, frame: int) -> Dictionary:
	var i: int = (int(sheet_info["variants"][part]) * int(sheet_info["frames_per_view"]) * 2 + frame) * 6
	var r: Array = sheet_info["rects"]
	return {"region": Rect2i(int(r[i]), int(r[i + 1]), int(r[i + 2]), int(r[i + 3])), "at": Vector2i(int(r[i + 4]), int(r[i + 5]))}


## The same numbers as a small texture, one row per part, so the vertex shader can trim its quad.
## Fourth number: pixels per metre.
static func frame_table(sheet_name: String) -> ImageTexture:
	if not _tables.has(sheet_name):
		var info: Dictionary = sheet_meta(sheet_name)
		var r: Array = info["rects"]
		var wide: int = int(info["frames_per_view"]) * 2
		var data: PackedFloat32Array = PackedFloat32Array()
		data.resize(r.size() / 6 * 4)
		for i: int in r.size() / 6:
			data[i * 4] = float(r[i * 6]) + float(r[i * 6 + 1]) * 2048.0
			data[i * 4 + 1] = float(r[i * 6 + 2]) + float(r[i * 6 + 3]) * 256.0
			data[i * 4 + 2] = float(r[i * 6 + 4]) + float(r[i * 6 + 5]) * 256.0
			data[i * 4 + 3] = float(info.get("ppm", PIXELS_PER_METER))
		_tables[sheet_name] = ImageTexture.create_from_image(
			Image.create_from_data(wide, r.size() / 6 / wide, false, Image.FORMAT_RGBAF, data.to_byte_array()))
	return _tables[sheet_name]


## Matches the sprite proportions to the camera. See the shader for why.
func fit_to_pitch(pitch_deg: float) -> void:
	var stretch: float = lerpf(1.0, 1.0 / cos(deg_to_rad(pitch_deg)), 0.85)
	_material.set_shader_parameter("height_stretch", stretch)
	_xray_material.set_shader_parameter("height_stretch", stretch)


static func frame_of(sheet_info: Dictionary, state: String, t: float) -> int:
	var span: Array = sheet_info["states"][state]
	var n: int = int(t * float(FPS[state]))
	n = n % int(span[1]) if LOOPS.has(state) else mini(n, int(span[1]) - 1)
	return int(span[0]) + n


## A bow is drawn, a staff raised and an axe swung with both hands, though the simulation calls them all "attack" or "weapon_swing".
static func act(state: String, layers: Array[String]) -> String:
	if BY_WEAPON.has(state):
		for l: String in layers:
			if (BY_WEAPON[state] as Dictionary).has(l):
				return BY_WEAPON[state][l]
	return state


static func order_of(layer: String, back: bool) -> float:
	if back and layer == "main_bow":
		return -2.5                  # held in the far hand
	return float(ORDER[layer.get_slice("_", 0)][int(back)])


func begin() -> void:
	_used = 0
	_hidden = 0


## face: direction on the ground; toward +y (the camera) shows the front.
## opts, all optional:
##   mood: String     one of MOODS, for somebody who stands still
##   outline: Color   a one pixel line around the whole figure
##   xray: Color      (or true for cyan) shows as a flat shape through anyone standing in front
##   tint: Color      multiplies the art, for frost, poison or a corpse
##   light: float     1.0 is normal, up to 3.0; scales what glows by itself (eyes, runes, staff heads)
func add(layers: Array[String], palette_row: int, at: Vector3, state: String, t: float, face: Vector2,
		flash: float = 0.0, fade: float = 0.0, glow: float = 0.0, scale_by: float = 1.0, opts: Dictionary = {}) -> void:
	var back: bool = face.y < -0.25
	var mirrored: float = 1.0 if face.x < 0.0 else 0.0
	var frame: int = frame_of(meta, act(state, layers), t) + (int(meta["frames_per_view"]) if back else 0)
	var where: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * scale_by), at)
	var tint: Color = opts.get("tint", Color.WHITE)
	var packed: int = roundi(clampf(tint.r, 0, 1) * 7.0) + roundi(clampf(tint.g, 0, 1) * 7.0) * 8 + roundi(clampf(tint.b, 0, 1) * 7.0) * 64
	var body: Color = Color(flash, mirrored + 2.0 * packed, clampf(fade, 0.0, 0.99) * 7.0 + 8.0 * roundi(clampf(float(opts.get("light", 1.0)), 0.0, 3.0) * 8.0), glow)
	var mood: int = MOODS.find(str(opts.get("mood", "")))
	var face_frame: int = frame
	if mood >= 0 and state == "idle" and frame % int(meta["frames_per_view"]) != 4:      # the fifth idle frame is the blink
		face_frame = int(meta["states"]["mood"][0]) + mood + (int(meta["frames_per_view"]) if back else 0)
	var ring: Variant = opts.get("outline")
	var seen_through: Variant = opts.get("xray")
	for layer: String in layers:
		if not meta["variants"].has(layer) or _used >= CAPACITY - 1 or (back and layer.begins_with("mark_")):
			continue
		var part: float = float(meta["variants"][layer])
		var order: float = order_of(layer, back)
		var shot: int = face_frame if layer.begins_with("head_") or layer.begins_with("mark_") else frame
		_mesh.set_instance_transform(_used, where)
		_mesh.set_instance_color(_used, body)
		_mesh.set_instance_custom_data(_used, Color(part, shot, palette_row, order))
		_used += 1
		if ring is Color and fade < 0.5:
			var c: Color = (ring as Color).srgb_to_linear()
			_mesh.set_instance_transform(_used, where)
			_mesh.set_instance_color(_used, Color(c.r, c.g, c.b, mirrored))
			_mesh.set_instance_custom_data(_used, Color(part, shot, palette_row, 94.0))
			_used += 1
		if seen_through is Color or (seen_through is bool and seen_through):
			var x: Color = (seen_through as Color if seen_through is Color else Color("38bdf8")).srgb_to_linear()
			if _hidden < CAPACITY:
				_xray.set_instance_transform(_hidden, where)
				_xray.set_instance_color(_hidden, Color(x.r, x.g, x.b, mirrored))
				_xray.set_instance_custom_data(_hidden, Color(part, shot, palette_row, 100.0))
				_hidden += 1


func finish() -> void:
	_mesh.visible_instance_count = _used
	_xray.visible_instance_count = _hidden
	_xray_node.visible = _hidden > 0


## Everything one hero wears. Rank changes the outline: a leather shoulder at 2, steel at 3, breastplate and cape at 4, more after that.
static func hero_layers(visual: Dictionary, star: int, awake: bool, broken: bool = false) -> Array[String]:
	var known: Dictionary = sheet_meta("sprites")["variants"]
	var body: String = visual["body"]
	var head: String = head_of(visual)
	if body == "body_dress" and not SLIGHT_HEADS.has(head):
		body = "body_tunic"          # the smock is drawn for a slight build only
	if SLIGHT_HEADS.has(head) and known.has(body + "_slim"):
		body += "_slim"
	var out: Array[String] = []
	if star >= 4:
		out.append("cape_%d" % mini(star, 6))
	out.append(body)
	if star >= 3 or (star == 2 and not body.begins_with("body_leather") and not body.begins_with("body_mail") and not body.begins_with("body_plate")):
		out.append("gear_%d" % mini(star, 6))
	if awake and star >= 2:
		out.append("aura_rune_high" if star >= 5 else "aura_rune")
	out.append(head)
	var mark: String = visual.get("mark", MARKS[Palettes.trait_of(visual, "mark", MARKS.size())])
	if mark != "" and not (BEARDED.has(head) and not mark in ["mark_scar", "mark_patch"]):
		out.append(mark)
	if visual["off"] != "":
		out.append(visual["off"])
	out.append("main_stub" if broken and BLADES.has(visual["main"]) else visual["main"])
	return out


## Every hair style is drawn for two different people. Which one somebody is never changes.
static func head_of(visual: Dictionary) -> String:
	var other: String = str(visual["head"]) + "_b"
	return other if Palettes.trait_of(visual, "face", 2) == 1 and (sheet_meta("sprites")["variants"] as Dictionary).has(other) else str(visual["head"])


## The Chieftain, minus whatever has been broken off him.
static func chief_layers(gate: bool = true, helm: bool = true, cleaver: bool = true) -> Array[String]:
	var out: Array[String] = ["body_chief", "head_chief" if helm else "head_chief_bare"]
	if gate:
		out.append("off_door")
	if cleaver:
		out.append("main_cleaver")
	return out
