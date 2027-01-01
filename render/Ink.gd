class_name Ink extends RefCounted
## What makes the world look inked: pen lines round things (a pass over the picture, from medium quality up) and
## one grade for every place (a colour table in the step the engine runs anyway, so it is on at every quality).

const STEPS: int = 17
const SHADE: Color = Color("241c44")      # what shadows lean to: a blue violet, so that lamplight and blood stay the only warm things
const LIGHT: Color = Color("ffe6c0")

static var _table: ImageTexture3D


## Hands the pen lines to a camera. They follow it into every place it looks at.
static func lines(camera: Camera3D) -> void:
	var quad: MeshInstance3D = MeshInstance3D.new()
	var m: QuadMesh = QuadMesh.new()
	var s: ShaderMaterial = ShaderMaterial.new()
	s.shader = preload("res://render/shaders/ink.gdshader")
	s.render_priority = Material.RENDER_PRIORITY_MIN      # under mist, sparks and marks on the ground
	m.material = s
	quad.mesh = m
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(quad)
	quad.position.z = -5.0
	Quality.follow(quad, "ink")


static func dress(env: Environment) -> void:
	env.adjustment_enabled = true
	env.adjustment_color_correction = table()


static func table() -> ImageTexture3D:
	if _table == null:
		var slices: Array[Image] = []
		var top: float = STEPS - 1.0
		for b: int in STEPS:
			var slice: Image = Image.create_empty(STEPS, STEPS, false, Image.FORMAT_RGB8)
			for g: int in STEPS:
				for r: int in STEPS:
					slice.set_pixel(r, g, grade(Color(r / top, g / top, b / top)))
			slices.append(slice)
		_table = ImageTexture3D.new()
		_table.create(Image.FORMAT_RGB8, STEPS, STEPS, STEPS, false, slices)
	return _table


## One colour of the picture as it comes out. Shadows lean violet and stay shadows, but a dark coat keeps its colour: everything under
## a third of full light used to lose half of what it had, and that is where nearly all clothes, leather and fur are.
static func grade(c: Color) -> Color:
	var l: float = c.r * 0.3 + c.g * 0.55 + c.b * 0.15
	var keep: float = lerpf(0.98, 1.12, smoothstep(0.10, 0.45, l))
	var out: Color = Color(l + (c.r - l) * keep, l + (c.g - l) * keep, l + (c.b - l) * keep)
	var hold: float = lerpf(0.74, 1.06, smoothstep(0.0, 0.34, l))
	var tint: Color = SHADE.lerp(LIGHT, smoothstep(0.0, 0.75, l)) * l * 1.2
	out = out.lerp(tint, lerpf(0.26, 0.10, smoothstep(0.05, 0.5, l))) * hold
	return Color(clampf(out.r, 0.0, 1.0), clampf(out.g, 0.0, 1.0), clampf(out.b, 0.0, 1.0))
