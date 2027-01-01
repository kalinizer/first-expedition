class_name TitleCast extends Control
## The three people on the title screen: the same models as in a fight, or without those the ones of the old portraits, in a travelling cloak,
## with the light coming from where the sky is bright. They are drawn once, one after another, and then they are only pictures.

## Where the eyes are, in shares of the screen, how tall one drawing unit is, and how much of the dusk lies on them.
const PLACES: Array[Dictionary] = [
	{"at": Vector2(0.532, 0.330), "unit": 0.164, "dusk": 0.0},
	{"at": Vector2(0.366, 0.462), "unit": 0.124, "dusk": 0.60},
	{"at": Vector2(0.656, 0.450), "unit": 0.126, "dusk": 0.50},
]
const WIDE_OLD: float = 6.4                      # how much of them a picture holds, in drawing units
const WIDE_NEW: float = 9.0                      # with their capes and shoulder plates
const ABOVE: float = 1.75                        # over the eyes
const MOST: float = 190.0                        # pixels to a unit. More costs memory and shows nothing
const CLOAK: Array[Color] = [Color("323a55"), Color("171c2e"), Color("59607a")]

var people: Array[Dictionary] = []               # {visual, star}, the one in front first
var _shown: Array[TextureRect] = []
var _wide: float = WIDE_NEW if FigureStage.here() else WIDE_OLD
var _aside: bool = false                         # the form needs the right half


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	resized.connect(_place)
	for i: int in PLACES.size():
		var r: TextureRect = TextureRect.new()
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.modulate.a = 0.0
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = preload("res://render/shaders/title_person.gdshader")
		m.set_shader_parameter("dusk", PLACES[i]["dusk"])
		r.material = m
		_shown.append(r)
	for i: int in [1, 2, 0]:                       # the first one stands in front
		add_child(_shown[i])
	if DisplayServer.get_name() == "headless":
		return
	if FigureStage.here():
		_take_them()
	elif PersonParts.get_one() != null:
		_draw_them()


## Pictures of the models themselves. They wear the cape of their rank, or one all the same.
func _take_them() -> void:
	var pixels: float = size.y * get_tree().root.content_scale_factor
	for i: int in [0, 1, 2]:
		if i >= people.size():
			return
		var one: float = minf(MOST, pixels * PLACES[i]["unit"])
		var stage: FigureStage = FigureStage.new()
		stage.one = one * 8.3                      # to a metre
		stage.size = Vector2i(int(_wide * one), int(one * (ABOVE + (1.0 - PLACES[i]["at"].y) / PLACES[i]["unit"] + 0.2)))
		stage.eyes_at = Vector2(_wide * 0.5, ABOVE) * one
		var who: Dictionary = people[i]
		# Everybody looks out over the city, to the right. Whoever was born looking the other way is shown as in a mirror.
		var turned: bool = Dna.pick(Dna.of(who["visual"]), "side") != "right"
		stage.sun_way = -1.0 if not turned else 1.0
		stage.cloaked = true
		add_child(stage)
		await stage.seat(who["visual"], int(who["star"]) if StarLook.has(who["visual"]) else maxi(4, int(who["star"])), "determined" if i == 0 else "neutral")
		for n: int in 3:                           # the first drawing of a cold start came out speckled on an Adreno 825 now and then
			if not is_inside_tree():
				return
			stage.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var image: Image = stage.get_texture().get_image()
		stage.queue_free()
		image.generate_mipmaps()
		_shown[i].texture = ImageTexture.create_from_image(image)
		_shown[i].flip_h = turned
		(_shown[i].material as ShaderMaterial).set_shader_parameter("sun", Vector2(-0.030 if turned else 0.030, -0.020) / Vector2(image.get_size()) * one)
		_place()
		_shown[i].create_tween().tween_property(_shown[i], "modulate:a", 1.0, 0.35 if UiKit.motion else 0.01)


func _draw_them() -> void:
	var pixels: float = size.y * get_tree().root.content_scale_factor
	for i: int in [0, 1, 2]:
		if i >= people.size():
			return
		var one: float = minf(MOST, pixels * PLACES[i]["unit"])
		var stage: PersonStage = PersonStage.new()
		stage.one = one
		stage.frame = Vector2i(int(_wide * one), int(one * (ABOVE + (1.0 - PLACES[i]["at"].y) / PLACES[i]["unit"] + 0.2)))
		stage.eyes_at = Vector2(_wide * 0.5, ABOVE) * one
		var hand: Array = [null, null]
		var who: Dictionary = people[i]
		var task: int = WorkerThreadPool.add_task(func() -> void:
			hand[0] = PersonLook.of(who["visual"], who["star"], "determined" if i == 0 else "neutral")
			hand[1] = (hand[0] as PersonLook).made())
		while not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(task)
		if not is_inside_tree():
			stage.free()
			return
		var look: PersonLook = hand[0]
		# Everybody looks out over the city, to the right. Whoever was born looking the other way is shown as in a mirror.
		var turned: bool = look.head_turn > 0.0
		stage.sun_way = -1.0 if not turned else 1.0
		look.colors["cloak"] = CLOAK
		look.colors["clasp"] = [UiKit.GILT, UiKit.GILT.darkened(0.55), UiKit.IVORY]
		(hand[1]["pieces"] as Array).append_array(cloak(hand[1]["pieces"]))
		add_child(stage)
		stage.seat(look, hand[1])
		await RenderingServer.frame_post_draw
		for n: int in 3:                           # the first drawing of a cold start came out speckled on an Adreno 825 now and then
			await get_tree().process_frame
		if not is_inside_tree():
			return
		stage.spin(0.0)
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var image: Image = stage.get_texture().get_image()
		stage.queue_free()
		image.generate_mipmaps()
		_shown[i].texture = ImageTexture.create_from_image(image)
		_shown[i].flip_h = turned
		(_shown[i].material as ShaderMaterial).set_shader_parameter("sun", Vector2(-0.030 if turned else 0.030, -0.020) / Vector2(image.get_size()) * one)
		_place()
		_shown[i].create_tween().tween_property(_shown[i], "modulate:a", 1.0, 0.35 if UiKit.motion else 0.01)


## They all step to the left a little, so that the form stands beside a face and not on it.
func make_room(on: bool) -> void:
	_aside = on
	_place()


func _place() -> void:
	for i: int in _shown.size():
		if _shown[i].texture == null:
			continue
		var p: Dictionary = PLACES[i]
		var unit: float = size.y * p["unit"]
		var t: Vector2 = _shown[i].texture.get_size()
		_shown[i].size = Vector2(_wide * unit, _wide * unit * t.y / t.x)
		# Side by side they keep the distance they have on a 16:9 screen, however wide this one is.
		var x: float = size.x * PLACES[0]["at"].x + (p["at"].x - PLACES[0]["at"].x) * size.y * 16.0 / 9.0
		_shown[i].position = Vector2(x - (size.x * 0.055 if _aside else 0.0) - _wide * 0.5 * unit, size.y * p["at"].y - ABOVE * unit)


## A cloak that lies on whatever they are wearing: as wide everywhere as the clothes under it, and hanging straight from there.
## Pinned at one shoulder and open on that side, with a band down both edges. Under it their own cloth goes on, because a bust ends at the chest.
static func cloak(pieces: Array) -> Array[Dictionary]:
	const AROUND: int = 72
	const TOP: float = 5.95
	const STEP: float = 0.12
	const ROWS: int = 52
	var far: PackedFloat32Array = []             # how far out the clothes reach, by height and by side
	far.resize(AROUND * ROWS)
	for p: Dictionary in pieces:
		if p["slot"] in ["skin", "hair", "brow", "ink", "crease", "stubble"]:
			continue
		for v: Vector3 in p["arrays"][Mesh.ARRAY_VERTEX]:
			var row: int = int((TOP - v.y) / STEP + 0.5)
			if row < 0 or row > 10:
				continue
			var k: int = posmod(int(atan2(v.x, v.z - 0.1) / TAU * AROUND + 0.5), AROUND)
			far[row * AROUND + k] = maxf(far[row * AROUND + k], Vector2(v.x, v.z - 0.1).length())
	for row: int in ROWS:
		for k: int in AROUND:
			var a: float = TAU * k / AROUND
			var arm: float = 1.0 / sqrt(pow(sin(a) / (1.80 + 0.016 * row), 2.0) + pow(cos(a) / (0.92 + 0.014 * row), 2.0))      # a person seen from above
			var least: float = 0.0 if row == 0 else far[(row - 1) * AROUND + k]
			var i: int = row * AROUND + k
			far[i] = maxf(far[i], least)
			if row > 8:
				far[i] = maxf(far[i], arm)
	for _n: int in 7:
		var was: PackedFloat32Array = far.duplicate()
		for row: int in ROWS:
			for k: int in AROUND:
				var up: float = was[maxi(row - 1, 0) * AROUND + k]
				var down: float = was[mini(row + 1, ROWS - 1) * AROUND + k]
				var i: int = row * AROUND + k
				far[i] = maxf(was[i] * 0.96, was[i] * 0.4 + (was[row * AROUND + (k + 1) % AROUND] + was[row * AROUND + posmod(k - 1, AROUND)] + up + down) * 0.15)
	var out: Array[Dictionary] = []
	# the front under the cloak, closed all round
	out.append(_cloth("cloth", AROUND + 1, ROWS - 8, func(k: int, row: int) -> Vector3:
		var a: float = TAU * k / AROUND
		var r: float = far[(row + 8) * AROUND + k % AROUND] * 0.90 - 0.05
		return Vector3(sin(a) * r, TOP - (row + 8) * STEP, cos(a) * r + 0.1), 0.18))
	# the cloak. The edge moves outward as it falls
	const SIDE: int = 88
	var first: Callable = func(row: int) -> float: return deg_to_rad(lerpf(30.0, 74.0, smoothstep(0.0, 30.0, float(row))))          # where the opening ends on one side, and on the other
	var last: Callable = func(row: int) -> float: return deg_to_rad(360.0 + lerpf(16.0, -16.0, smoothstep(0.0, 34.0, float(row))))
	var at: Callable = func(k: int, row: int) -> Vector3:
		var a: float = lerpf(first.call(row), last.call(row), k / float(SIDE))
		var f: float = fposmod(a / TAU, 1.0) * AROUND
		var r: float = lerpf(far[row * AROUND + int(f) % AROUND], far[row * AROUND + (int(f) + 1) % AROUND], f - floorf(f))
		var falls: float = smoothstep(1.0, 16.0, float(row))
		r += 0.15 + falls * (0.20 * pow(absf(sin(a * 7.0 + 0.9 * sin(a * 3.0) + 0.02 * row)), 0.7) + 0.04 * sin(a * 31.0 + 1.0) - 0.10)
		return Vector3(sin(a) * r, TOP + 0.10 * (0.5 - 0.5 * cos(a)) - row * STEP, cos(a) * r + 0.1)
	out.append(_cloth("cloak", SIDE + 1, ROWS, at, 0.5))
	# a hood lying on the back and round the neck, which is also where the cloak begins
	out.append(_cloth("cloak", SIDE + 1, 13, func(k: int, j: int) -> Vector3:
		var p: Vector3 = at.call(k, 1)
		var a: float = atan2(p.x, p.z - 0.1)
		var b: float = -TAU * j / 12.0
		var back: float = 0.5 - 0.5 * cos(a)
		var thick: float = (0.11 + 0.17 * back) * (1.0 + 0.30 * sin(a * 5.0 + 1.3 * j) + 0.14 * sin(a * 11.0 - 0.9 * j))          # it lies in uneven turns
		var ends: float = smoothstep(0.0, 9.0, float(mini(k, SIDE - k)))
		return p + (Vector3(sin(a), 0.0, cos(a)) * (cos(b) * 0.95 - 0.35) + Vector3(0.0, sin(b) * 0.75 + 0.10, 0.0)) * thick * (0.35 + 0.65 * ends), 0.60))
	for side: int in [0, SIDE]:                  # the band along both edges
		out.append(_cloth("clasp", 2, ROWS - 1, func(k: int, row: int) -> Vector3:
			var p: Vector3 = at.call(side + (k * 1 if side == 0 else -k), row + 1)
			return p + Vector3(sin(0.4), 0.0, 1.0) * 0.03, 0.45))
	var pin: Vector3 = (at.call(0, 1) + at.call(SIDE, 1)) * 0.5 + Vector3(0.03, -0.02, 0.10)          # the brooch that holds it
	out.append(_cloth("clasp", 13, 5, func(k: int, j: int) -> Vector3:
		var b: float = TAU * k / 12.0
		return pin + Vector3(cos(b) * sin(j * PI / 8.0), sin(b) * sin(j * PI / 8.0), cos(j * PI / 8.0) * 0.45) * 0.15, 0.7))
	return out


## A sheet of cloth from a rule that says where each of its points is.
static func _cloth(slot: String, across: int, down: int, point: Callable, shade: float) -> Dictionary:
	var v: PackedVector3Array = []
	var n: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var index: PackedInt32Array = []
	v.resize(across * down)
	n.resize(across * down)
	uv.resize(across * down)
	uv.fill(Vector2(0.0, shade))
	for row: int in down:
		for k: int in across:
			v[row * across + k] = point.call(k, row)
	for row: int in down - 1:
		for k: int in across - 1:
			var i: int = row * across + k
			index.append_array([i, i + 1, i + across, i + 1, i + across + 1, i + across])
			var m: Vector3 = (v[i + across] - v[i]).cross(v[i + 1] - v[i])
			for j: int in [i, i + 1, i + across, i + across + 1]:
				n[j] += m
	for i: int in n.size():
		n[i] = n[i].normalized()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var two: PackedVector2Array = []
	two.resize(v.size())
	arrays[Mesh.ARRAY_TEX_UV2] = two
	arrays[Mesh.ARRAY_INDEX] = index
	return {"slot": slot, "line": 1.0, "arrays": arrays}
