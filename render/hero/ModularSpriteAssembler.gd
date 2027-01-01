class_name ModularSpriteAssembler extends Node3D
## Draws everyone on screen from stacked paper-doll layers: cape, body, armour, head, off hand, main hand.
## All layers of all people go into one MultiMesh, so forty recruits cost one draw call plus one for
## their shadows. Call begin(), then add() for each person, then finish(), every frame.
##
## A second MultiMesh holds the silhouettes of people who asked for opts.xray. It costs one more draw call, and none when nobody asked.

const PIXELS_PER_METER: float = 56.0
const CAPACITY: int = 640
const PALETTE_ROWS: int = 176
const WORN: float = 50.0             # below this much durability, steel shows it
const WORN_ROW: int = 256            # added to the palette row; the shader takes it off again
## Two of the states look different depending on what is in the hand.
const BY_WEAPON: Dictionary = {
	"attack": {"main_bow": "shoot", "main_staff": "cast", "main_wand": "cast", "main_flask": "weapon_swing", "main_crossbow": "shoot", "main_crook": "shoot"},
	"weapon_swing": {"main_axe": "chop", "main_pick": "chop", "main_hammer": "chop", "main_club": "chop"},
}
## Front to back, from the camera's side. [facing the camera, facing away]
const ORDER: Dictionary = {"cape": [-2.0, 2.5], "body": [0.0, 0.0], "aura": [3.5, 2.0], "grime": [1.0, 1.0], "gear": [3.0, 3.0], "head": [4.0, 4.0],
	"mark": [5.0, 5.0], "off": [6.0, -3.0], "main": [7.0, 7.0],
	"hair": [-1.0, -1.0]}
## What sets the enemies apart who have a body like ours. Only the live figures have these pieces (tools/figures/folk.py).
const OF: Dictionary = {"drowned": ["of_drowned", "of_weed"], "drowned_bow": ["of_drowned"], "drowned_guard": ["of_wreck"], "ringer": ["of_bell", "of_weed"],
	"harbourmaster": ["of_wreck", "of_captain"], "warden": ["of_warden", "of_horns"], "shellspear": ["of_shell", "of_shellcap"],
	"whitebow": ["of_fur"], "windcaller": ["of_fur", "of_plumes"], "lamplighter": ["of_lamphat", "of_lantern"], "rimeguard": ["of_rime"]}
const BLADES: Array[String] = ["main_sword", "main_greatsword", "main_knife", "main_axe", "main_pick", "main_hammer", "main_spear", "main_fork", "main_cleaver", "main_sabre"]
const SLIGHT_HEADS: Array[String] = ["head_long", "head_pony", "head_bun", "head_braid", "head_bob"]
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
	m.set_shader_parameter("pixels_per_meter", float(meta.get("ppm", 28.0)))
	m.set_shader_parameter("one_byte", meta.has("ppm"))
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
	many.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 40, 160))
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
static func frame_table(sheet_name: String) -> ImageTexture:
	if not _tables.has(sheet_name):
		var info: Dictionary = sheet_meta(sheet_name)
		var r: Array = info["rects"]
		var wide: int = int(info["frames_per_view"]) * 2
		var data: PackedFloat32Array = PackedFloat32Array()
		data.resize(r.size() / 6 * 4)
		for i: int in r.size() / 6:
			data[i * 4] = float(r[i * 6])
			data[i * 4 + 3] = float(r[i * 6 + 1])
			data[i * 4 + 1] = float(r[i * 6 + 2]) + float(r[i * 6 + 3]) * 1024.0
			data[i * 4 + 2] = float(r[i * 6 + 4]) + float(r[i * 6 + 5]) * 1024.0
		_tables[sheet_name] = ImageTexture.create_from_image(
			Image.create_from_data(wide, r.size() / 6 / wide, false, Image.FORMAT_RGBAF, data.to_byte_array()))
	return _tables[sheet_name]


## Lights people with the same lamps as the stone they stand on.
func light_with(lamps: Dictionary) -> void:
	for key: String in lamps:
		_material.set_shader_parameter(key, lamps[key])


## Matches the sprite proportions to the camera. See the shader for why.
func fit_to_pitch(pitch_deg: float) -> void:
	var stretch: float = lerpf(1.0, 1.0 / cos(deg_to_rad(pitch_deg)), 0.85)
	_material.set_shader_parameter("height_stretch", stretch)
	_xray_material.set_shader_parameter("height_stretch", stretch)


## Speeds and drawings are in data/sprite_frames.json. A sheet without a movement plays the one named by "as".
static func frame_of(sheet_info: Dictionary, state: String, t: float) -> int:
	var row: Dictionary = Tables.table("sprite_frames")["states"][state]
	if not (sheet_info["states"] as Dictionary).has(state):
		return frame_of(sheet_info, row["as"], t)
	var span: Array = sheet_info["states"][state]
	var n: int = int(t * float(row["fps"]) + 0.0001)
	n = n % int(span[1]) if row.get("loop", false) else mini(n, int(span[1]) - 1)
	return int(span[0]) + n


## How long a movement takes to play once.
static func length_of(state: String) -> float:
	var row: Dictionary = Tables.table("sprite_frames")["states"][state]
	return (row["drawings"] as Array).size() / float(row["fps"])


## A technique uses the drawings of the weapon's own swing in an order of its own. Returns the moment of that swing to show, or -1 when it is over.
static func technique_time(t: float, swing: String) -> float:
	var row: Dictionary = Tables.table("sprite_frames")["technique"]
	var i: int = int(t * float(row["fps"]) + 0.0001)
	if i >= (row["play"] as Array).size():
		return -1.0
	return (float(row["play"][i]) + 0.5) / float(Tables.table("sprite_frames")["states"][swing]["fps"])


## How somebody walks: terror before pain, pain before habit. health is 0 to 1.
static func gait(health: float, bad_leg: bool = false, fear: float = 0.0, stress: float = 0.0) -> String:
	var table: Dictionary = Tables.table("sprite_frames")
	if fear >= float(table["panic"]["fear"]) or stress >= float(table["panic"]["stress"]):
		return "panicked"
	return "limp_walk" if bad_leg or health < float(table["limp_below"]) else "walk"


static func bad_leg(h: HeroData) -> bool:
	return h.persistent_injuries.any(func(id: String) -> bool: return Wounds.row(id)["part"] == "leg")


## The four ways a figure can look: down right, down left, up right, up left. Two are drawn, the other two are those in a mirror,
## the whole figure at once, so whatever is in a hand stays in that hand.
static func quadrant(face: Vector2) -> String:
	return ("N" if face.y < -0.25 else "S") + ("W" if face.x < 0.0 else "E")


## Where a hand is in this drawing, in cell pixels from the left and the top, as it stands on the screen for this facing.
static func hand_at(sheet_info: Dictionary, build: String, state: String, t: float, face: Vector2, off: bool = false) -> Vector2:
	var way: String = quadrant(face)
	var i: int = (frame_of(sheet_info, state, t) + (int(sheet_info["frames_per_view"]) if way[0] == "N" else 0)) * 4 + (2 if off else 0)
	var all: Array = sheet_info["hands"][build]
	return Vector2(float(sheet_info["cell"]) - float(all[i]) if way[1] == "W" else float(all[i]), float(all[i + 1]))


## A bow is drawn, a staff raised and an axe swung with both hands, though the simulation calls them all "attack" or "weapon_swing".
static func act(state: String, layers: Array[String]) -> String:
	if BY_WEAPON.has(state):
		for l: String in layers:
			var plain: String = l.trim_suffix("_slim").trim_suffix("_gob").trim_suffix("_hob")
			if (BY_WEAPON[state] as Dictionary).has(plain):
				return BY_WEAPON[state][plain]
	return state


static func order_of(layer: String, back: bool) -> float:
	if back and layer.begins_with("main_bow"):
		return -2.5                  # held in the far hand
	return float(ORDER[layer.get_slice("_", 0)][int(back)])


## What the shader is told about a figure: the drawing, whether it is mirrored, and the palette row.
static func seen_as(sheet_info: Dictionary, layers: Array[String], palette_row: int, state: String, t: float, face: Vector2, worn: bool = false) -> Vector3i:
	var way: String = quadrant(face)
	return Vector3i(frame_of(sheet_info, act(state, layers), t) + (int(sheet_info["frames_per_view"]) if way[0] == "N" else 0),
		int(way[1] == "W"), palette_row + (WORN_ROW if worn else 0))


func begin() -> void:
	_used = 0
	_hidden = 0


## face: direction on the ground; toward +y (the camera) shows the front.
## opts, all optional:
##   outline: Color   a one pixel line around the whole figure
##   xray: Color      (or true for cyan) shows as a flat shape through anyone standing in front
##   tint: Color      multiplies the art, for frost, poison or a corpse
##   worn: bool       the steel is dull and nicked
##   light: float     1.0 is normal, up to 3.0; scales what glows by itself (eyes, runes, staff heads)
func add(layers: Array[String], palette_row: int, at: Vector3, state: String, t: float, face: Vector2,
		flash: float = 0.0, fade: float = 0.0, glow: float = 0.0, scale_by: float = 1.0, opts: Dictionary = {}) -> void:
	var back: bool = quadrant(face)[0] == "N"
	var seen: Vector3i = seen_as(meta, layers, palette_row, state, t, face, opts.get("worn", false))
	var frame: int = seen.x
	var mirrored: float = float(seen.y)
	var dressed: int = seen.z
	var where: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * scale_by), at)
	var tint: Color = opts.get("tint", Color.WHITE)
	var packed: int = roundi(clampf(tint.r, 0, 1) * 7.0) + roundi(clampf(tint.g, 0, 1) * 7.0) * 8 + roundi(clampf(tint.b, 0, 1) * 7.0) * 64
	var body: Color = Color(flash, mirrored + 2.0 * packed, clampf(fade, 0.0, 0.99) * 7.0 + 8.0 * roundi(clampf(float(opts.get("light", 1.0)), 0.0, 3.0) * 8.0), glow)
	var ring: Variant = opts.get("outline")
	var seen_through: Variant = opts.get("xray")
	for layer: String in layers:
		if not meta["variants"].has(layer) or _used >= CAPACITY - 1:
			continue
		var part: float = float(meta["variants"][layer])
		var order: float = order_of(layer, back)
		_mesh.set_instance_transform(_used, where)
		_mesh.set_instance_color(_used, body)
		_mesh.set_instance_custom_data(_used, Color(part, frame, dressed, order))
		_used += 1
		if ring is Color and fade < 0.5:
			var c: Color = (ring as Color).srgb_to_linear()
			_mesh.set_instance_transform(_used, where)
			_mesh.set_instance_color(_used, Color(c.r, c.g, c.b, mirrored))
			_mesh.set_instance_custom_data(_used, Color(part, frame, palette_row, 94.0))
			_used += 1
		if seen_through is Color or (seen_through is bool and seen_through):
			var x: Color = (seen_through as Color if seen_through is Color else Color("38bdf8")).srgb_to_linear()
			if _hidden < CAPACITY:
				_xray.set_instance_transform(_hidden, where)
				_xray.set_instance_color(_hidden, Color(x.r, x.g, x.b, mirrored))
				_xray.set_instance_custom_data(_hidden, Color(part, frame, palette_row, 100.0))
				_hidden += 1


func finish() -> void:
	_mesh.visible_instance_count = _used
	_xray.visible_instance_count = _hidden
	_xray_node.visible = _hidden > 0


## The mark on somebody's face, from the rest of their looks.
static func mark_of(visual: Dictionary) -> String:
	return MARKS[posmod(hash("%s%s%s%s%s" % [visual["head"], visual["skin"], visual["hair"], visual["cloth"], visual["main"]]), MARKS.size())]


## Everything one hero wears. Rank changes the outline: a leather shoulder at 2, steel at 3, breastplate and cape at 4, more after that.
static func hero_layers(visual: Dictionary, star: int, awake: bool, broken: bool = false) -> Array[String]:
	var known: Dictionary = sheet_meta("sprites")["variants"]
	var body: String = visual["body"]
	if body == "body_dress" and not SLIGHT_HEADS.has(visual["head"]):
		body = "body_tunic"          # the smock is drawn for a slight build only
	var out: Array[String] = []
	if star >= 4:
		out.append("cape_%d" % mini(star, 6))
	out.append(body)
	if star >= 3 or (star == 2 and not body.begins_with("body_leather") and not body.begins_with("body_mail") and not body.begins_with("body_plate")):
		out.append("gear_%d" % mini(star, 6))
	if awake and star >= 2:
		out.append("aura_rune_high" if star >= 5 else "aura_rune")
	out.append(visual["head"])
	var mark: String = str(visual.get("mark", mark_of(visual)))
	if mark != "" and visual["head"] != "head_helm":
		out.append(mark)
	if visual["off"] != "":
		out.append(visual["off"])
	out.append("main_stub" if broken and BLADES.has(visual["main"]) else visual["main"])
	if known.has("hair_" + str(visual["head"]).trim_prefix("head_")):
		out.append("hair_" + str(visual["head"]).trim_prefix("head_"))
	if SLIGHT_HEADS.has(visual["head"]):
		for i: int in out.size():
			if known.has(out[i] + "_slim"):
				out[i] += "_slim"
	if StarLook.has(visual):           # finely made: LiveFigures knows what to do with it, the sprites leave it out
		out.append(StarLook.layer_of(visual))
	return out


## What this one of its kind looks like. "alt" in the floor table holds other heads and clothes for the same trade, and
## which is seen depends only on who it is, so nobody changes clothes in the middle of a fight.
static func looks_of(kind: String, who: int) -> Array:
	var row: Dictionary = MonsterFactory.row(kind)
	var all: Array = [row["layers"]] + row.get("alt", [])
	return all[posmod(who * 7 + who / 3, all.size())] + OF.get(kind, [])


## The same weapon in a goblin's claw.
static func monster_layers(layers: Array) -> Array[String]:
	var known: Dictionary = sheet_meta("sprites")["variants"]
	var out: Array[String] = []
	for l: String in layers:
		out.append(l + "_gob" if known.has(l + "_gob") else l)
	return out


## The Chieftain, minus whatever has been broken off him.
static func chief_layers(gate: bool = true, helm: bool = true, cleaver: bool = true) -> Array[String]:
	var out: Array[String] = ["body_chief", "head_chief" if helm else "head_chief_bare"]
	if gate:
		out.append("off_door")
	if cleaver:
		out.append("main_cleaver")
	return out
