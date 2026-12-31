class_name ToldWall extends Node3D
## At home, in the evening: a cloth hangs on a line behind the fire, and the one or two people nearest to it throw their shadow on it. The
## body is the truth, the shadow is as large as what people say (core/salin/ToldSize.gd). Lives under CitadelCrowd and only reads.
## A shadow is the figure itself, drawn once more: the same mesh on the same bones, flattened onto the cloth. No light casts anything.

## Where a cloth may hang, in the first settlement: the open fire in the lower ward, and where people stand and talk.
const PLACES: Array[Vector3] = [Vector3(-5.6, ThreeTerraceCitadel.LOW, 12.0), Vector3(-0.8, ThreeTerraceCitadel.LOW, 10.45), Vector3(27.6, ThreeTerraceCitadel.MID, -17.75)]
const LOOK_AGAIN: float = 0.25           # seconds between two looks at who stands near

var _sheets: Array[HungCloth] = []
var _hung: String = ""                   # for which layout of the base
var _wait: float = 0.0


func crowd() -> CitadelCrowd:
	return get_parent() as CitadelCrowd


## Whether anything is to be drawn at all. night: 0 to 1.
func wanted(s: GameSession, night: float) -> bool:
	return s != null and Salin.on(s, "shadows") and night > 0.0


func _process(delta: float) -> void:
	var s: GameSession = GameState.session
	var home: ThreeTerraceCitadel = crowd().citadel
	if home == null or not is_instance_valid(home) or not wanted(s, 1.0):
		take_down()
		return
	var laid: String = "%s %s" % [home._laid, ThreeTerraceCitadel.WARDS]
	if laid != _hung:
		take_down()
		_hung = laid
		_hang()
	var t: Dictionary = ToldSize.table()["cloth"]
	var dark: float = smoothstep(float(t["from_night"]), float(t["to_night"]), home.night)
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_AGAIN
		_choose(s, dark)
	for sheet: HungCloth in _sheets:
		sheet.shine(home.sun_tint * lerpf(1.0, 0.62, home.night), dark)
		sheet.spread()
		for c: Thrown in sheet.casts:
			if c.who != "":
				var a: Dictionary = crowd().actors.get(c.who, {})
				c.follow(crowd().figures._bodies.get(c.who), a.get("pos", Vector3.ZERO), delta)


func take_down() -> void:
	for sheet: HungCloth in _sheets:
		sheet.queue_free()
	_sheets.clear()
	_hung = ""


func _hang() -> void:
	var t: Dictionary = ToldSize.table()["cloth"]
	for at: Vector3 in PLACES:
		var fire: Vector3 = ThreeTerraceCitadel.moved(at)
		if fire.y < -10.0:                    # its ground stands nowhere here
			continue
		for back: float in t["behind"]:
			var foot: Vector3 = fire - Vector3(0, 0, back)
			if _free(foot, float(t["wide"]) * 0.5 + 0.2) and not _sheets.any(func(o: HungCloth) -> bool: return o.position.distance_to(foot) < 9.0):
				var sheet: HungCloth = HungCloth.new(foot, fire, crowd().figures._lean, t)
				_sheets.append(sheet)
				add_child(sheet)
				break
		if _sheets.size() * int(t["each"]) >= int(t["at_once"]):
			return


## Level open ground, from one pole to the other.
static func _free(at: Vector3, half: float) -> bool:
	var ward: int = ThreeTerraceCitadel.terrace_of(at)
	for i: int in range(-3, 4):
		var p: Vector3 = at + Vector3(half * i / 3.0, 0, 0)
		if not ThreeTerraceCitadel.on_ward(p, ward) or ThreeTerraceCitadel._room_of(p) >= 0 or absf(ThreeTerraceCitadel.height_at(p.x, p.z) - at.y) > 0.05 \
				or ThreeTerraceCitadel.ROUND.any(func(o: Dictionary) -> bool: return Vector2(p.x - o["at"].x, p.z - o["at"].z).length() < float(o["r"])):
			return false
	return true


func _choose(s: GameSession, dark: float) -> void:
	var used: Dictionary = {}
	for sheet: HungCloth in _sheets:
		sheet.let_through(crowd().actors.values().any(func(a: Dictionary) -> bool: return sheet.hides(a["pos"])))
		var near: Array[Array] = []
		if dark > 0.0:
			for id: String in crowd().actors:
				var a: Dictionary = crowd().actors[id]
				if used.has(id) or id == crowd().lifted or (a["path"] as Array).is_empty() and a["do"] in ["sleep", "cot", "sleep_rough"]:
					continue
				near.append([id, a["pos"], ToldSize.of(s, id) if sheet.reaches(a["pos"]) else 1.0])
		for id: String in sheet.choose(near):
			used[id] = true


# ------------------------------------------------------------------ one cloth and what falls on it

class HungCloth extends Node3D:
	const CLOTH: String = "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 day = vec3(1.0);
uniform float fire = 0.0;                // how much of the light comes from the fire in front of it
uniform float bright = 1.0;
uniform float thin = 0.0;                // holes in it, while somebody stands behind it
uniform float wide = 5.6;
uniform float tall = 3.9;
varying vec3 at;
void vertex() {
	at = VERTEX;
	float loose = COLOR.a * (1.0 - at.y / tall);
	VERTEX.z += loose * 0.10 * sin(TIME * 1.1 + at.x * 1.3);
}
void fragment() {
	if (thin > 0.5 && mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0) < 0.5) {
		discard;
	}
	float fold = 0.94 + 0.06 * sin(at.x * 5.2 + sin(at.y * 1.4) * 0.7);
	float hem = 1.0 - 0.18 * COLOR.a * step(at.y, 0.42);
	vec2 off = vec2(at.x / (wide * 0.62), (at.y - tall * 0.30) / (tall * 0.95));
	float glow = fire * exp(-dot(off, off) * 0.9) * (0.96 + 0.04 * sin(TIME * 9.0) * sin(TIME * 5.3));
	ALBEDO = COLOR.rgb * mix(1.0, fold * hem, COLOR.a) * (day * mix(1.0, 0.55, fire) + vec3(1.35, 0.78, 0.34) * glow) * bright;
}
"
	static var _shader: Shader
	var casts: Array[Thrown] = []
	var fire: Vector3
	var rule: Dictionary                 # "cloth" or "fight" in data/salin_shadows.json
	var _look: ShaderMaterial = ShaderMaterial.new()

	func _init(foot: Vector3, light: Vector3, lean: Basis, t: Dictionary) -> void:
		rule = t
		fire = light
		position = foot
		if _shader == null:
			_shader = Shader.new()
			_shader.code = CLOTH
		_look.shader = _shader
		_look.set_shader_parameter("wide", float(t["wide"]))
		_look.set_shader_parameter("tall", float(t["tall"]))
		_look.set_shader_parameter("bright", float(t.get("bright", 1.0)))
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = _sew(float(t["wide"]), float(t["tall"]))
		node.material_override = _look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.basis = Basis(lean.x, lean.y, Vector3.BACK)      # as upright as the people are, see LiveFigures
		add_child(node)
		for i: int in int(t["each"]):
			var c: Thrown = Thrown.new(self, lean)
			casts.append(c)
			add_child(c)

	func reaches(p: Vector3) -> bool:
		return absf(p.y - fire.y) < 1.0 and p.z > position.z + 0.3 and Vector2(p.x - fire.x, p.z - fire.z).length() < float(rule["reach"])

	## The strip of ground it hides from the camera.
	func hides(p: Vector3) -> bool:
		return absf(p.x - position.x) < float(rule["wide"]) * 0.5 + 0.3 and p.z < position.z and p.z > position.z - float(rule["tall"]) * 1.3

	func let_through(yes: bool) -> void:
		_look.set_shader_parameter("thin", float(yes))

	func shine(day: Color, dark: float) -> void:
		_look.set_shader_parameter("day", Vector3(day.r, day.g, day.b))
		_look.set_shader_parameter("fire", dark)
		for c: Thrown in casts:
			c.dark = dark

	## near: [who, where, size]. The nearest ones get the places, and of those round the same fire rather somebody whose shadow is not their
	## own size. Whoever has a place keeps it unless somebody is clearly better.
	func choose(near: Array[Array]) -> Array:
		var had: Array = casts.map(func(c: Thrown) -> Variant: return c.who)
		var able: Array[Array] = []
		for n: Array in near:
			if reaches(n[1]):
				able.append([(n[1] as Vector3).distance_to(position) - (0.7 if had.has(n[0]) else 0.0) - 4.0 * absf(float(n[2]) - 1.0), n[0], n[2]])
		able.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		able.resize(mini(able.size(), casts.size()))
		var now: Array = able.map(func(a: Array) -> Variant: return a[1])
		for c: Thrown in casts:
			if not now.has(c.who):
				c.leave()
		for a: Array in able:
			var c: Thrown = null
			for o: Thrown in casts:
				if typeof(o.who) == typeof(a[1]) and o.who == a[1]:
					c = o
			if c == null:
				for o: Thrown in casts:
					if c == null and typeof(o.who) == TYPE_STRING and o.who == "":
						c = o
				if c == null:                # the last one is still fading: at the next look
					continue
				c.come(a[1], a[2])
			c._leaves = false
			c.goal = a[2]
		return now

	## Two shadows that would fall on each other stand apart, each still on the side of its own body.
	func spread() -> void:
		var up: Array = casts.filter(func(c: Thrown) -> bool: return c.visible and not c._leaves)
		for c: Thrown in casts:
			c.push = 0.0
		if up.size() == 2:
			var a: Thrown = up[0] if (up[0] as Thrown).at_x <= (up[1] as Thrown).at_x else up[1]
			var b: Thrown = up[1] if a == up[0] else up[0]
			var short: float = 0.62 * (a.grown + b.grown) + 0.2 - (b.at_x - a.at_x)
			if short > 0.0:
				a.push = -short * 0.5
				b.push = short * 0.5

	## Two poles, a line and the cloth over it, as one thing to draw. Colour alpha 1 is cloth.
	static func _sew(wide: float, tall: float) -> ArrayMesh:
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var linen: Color = Color(0.70, 0.55, 0.38, 1.0)
		var wood: Color = Color(0.30, 0.20, 0.14, 0.0)
		var n: int = 14
		var half: float = wide * 0.5 - 0.22
		var top: Callable = func(k: float) -> float: return tall - 0.16 * (1.0 - pow(2.0 * k - 1.0, 2.0))
		for i: int in n:
			for j: int in 4:
				var c: Array[Vector3] = []
				for o: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					var k: float = (i + o.x) / n
					c.append(Vector3(lerpf(-half, half, k), lerpf(0.26, top.call(k), (j + o.y) / 4.0), 0.0))
				for m: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(linen)
					st.add_vertex(c[m])
		for x: float in [-wide * 0.5, wide * 0.5]:
			_bar(st, Vector3(x, 0, 0), Vector3(x, tall + 0.18, 0), 0.075, wood)
		_bar(st, Vector3(-wide * 0.5, tall + 0.02, 0.02), Vector3(wide * 0.5, tall + 0.02, 0.02), 0.03, wood)
		return st.commit()

	static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, r: float, color: Color) -> void:
		var side: Vector3 = (b - a).normalized().cross(Vector3.BACK) * r
		for q: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
			st.set_color(color)
			st.add_vertex(q + Vector3(0, 0, 0.04))


# ------------------------------------------------------------------ one shadow

class Thrown extends Node3D:
	const SHADE: String = "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
stencil_mode read, write, compare_not_equal, 7;
// The body, flattened onto the cloth. The stencil lets each spot darken once.
uniform mat3 unleaned;
uniform vec3 foot;
uniform vec3 up;
uniform float grown = 1.0;
uniform float half_wide = 2.6;
uniform float strength = 0.0;
uniform float middle = 0.0;
uniform float tall = 3.8;
varying float side;
varying float high;
void vertex() {
	vec3 p = unleaned * (mat3(MODEL_MATRIX) * (floor(COLOR.b * 16.0 + 0.5) == 7.0 ? vec3(0.0, 1.0, 0.0) : VERTEX));
	p.y = max(p.y, 0.0) * grown;
	p.x = p.x * grown + 0.03 * p.y * sin(TIME * 5.3);
	high = p.y;
	side = foot.x + p.x - middle;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(foot + vec3(p.x, 0.0, 0.14) + up * p.y, 1.0));
}
void fragment() {
	if (abs(side) > half_wide || high < 0.24 || high > tall) {
		discard;
	}
	ALBEDO = vec3(0.045, 0.025, 0.05);
	ALPHA = strength;
}
"
	const STRIP: String = "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 from;
uniform vec3 to;
uniform float grown = 1.0;
uniform float strength = 0.0;
void vertex() {
	vec3 at = mix(from, to, UV.y) + vec3((UV.x - 0.5) * mix(0.42, 0.50 * grown, UV.y), 0.05, 0.0);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}
void fragment() {
	ALBEDO = vec3(0.045, 0.025, 0.05);
	ALPHA = strength * 0.75 * smoothstep(0.0, 0.18, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x));
}
"
	static var _shade: Shader
	static var _strip: Shader
	var who: Variant = ""                # hero id at home, uid in a fight, "" for nobody
	var goal: float = 1.0
	var dark: float = 0.0
	var sheet: HungCloth
	var grown: float = 1.0               # what is drawn: the size, as far as the cloth is high enough
	var at_x: float = 0.0                # where it would stand, and how far it steps aside for another
	var push: float = 0.0
	var _size: float = 1.0
	var _there: float = 0.0              # 0 to 1, how far it has come up
	var _leaves: bool = false
	var _upright: Basis
	var _foot_x: float = INF
	var _body: MeshInstance3D = MeshInstance3D.new()
	var _floor: MeshInstance3D = MeshInstance3D.new()
	var _looks: Array[ShaderMaterial] = [ShaderMaterial.new(), ShaderMaterial.new()]

	func _init(on: HungCloth, lean: Basis) -> void:
		sheet = on
		_upright = lean.inverse()
		if _shade == null:
			_shade = Shader.new()
			_shade.code = SHADE
			_strip = Shader.new()
			_strip.code = STRIP
		_looks[0].shader = _shade
		_looks[1].shader = _strip
		_looks[0].set_shader_parameter("unleaned", _upright)
		_looks[0].set_shader_parameter("tall", float(on.rule["tall"]) - 0.1)
		_looks[0].set_shader_parameter("up", lean.y)
		_looks[0].set_shader_parameter("half_wide", float(on.rule["wide"]) * 0.5 - 0.22)
		_floor.mesh = QuadMesh.new()
		for i: int in 2:
			var m: MeshInstance3D = [_body, _floor][i]
			m.material_override = _looks[i]
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.extra_cull_margin = 8.0
			m.top_level = true
			add_child(m)
		visible = false

	func come(id: Variant, size: float) -> void:
		who = id
		_size = size
		_there = 0.0
		_leaves = false
		_foot_x = INF

	func leave() -> void:
		_leaves = true

	## b: the LiveFigures.Body it belongs to, or null when there is none any more.
	func follow(b: LiveFigures.Body, at: Vector3, delta: float) -> void:
		_there = move_toward(_there, 0.0 if _leaves or b == null else 1.0, delta * 2.5)
		visible = b != null and _there * dark > 0.01
		if not visible:
			if _leaves or b == null:
				who = ""
				_body.mesh = null
			return
		_size = lerpf(_size, goal, 1.0 - exp(-delta * 2.0))
		if _body.mesh != b.mesh.mesh or _body.skeleton != _body.get_path_to(b.bones):
			_body.mesh = b.mesh.mesh
			_body.skin = b.mesh.skin
			_body.skeleton = _body.get_path_to(b.bones)
		_body.global_transform = b.mesh.global_transform
		var t: Dictionary = sheet.rule
		var head: int = b.bones.find_bone("head")
		var crown: float = (_upright * (b.mesh.global_basis * b.bones.get_bone_global_pose(head).origin)).y + 0.34 * b.node.basis.x.length() if head >= 0 else 2.2
		var high: float = maxf(0.6, crown)     # as they stand, sit or bend now
		grown = minf(_size, (float(t["tall"]) - 0.12) / high)
		# Away from the fire, as a shadow goes, and never past the end of the cloth
		var off: float = at.x - sheet.fire.x
		var edge: float = float(t["wide"]) * 0.5 - 0.5 - 0.3 * grown
		at_x = off * 1.35 + 0.35 * signf(off)
		var x: float = sheet.position.x + clampf(at_x + push, -edge, edge)
		_foot_x = x if _foot_x == INF else lerpf(_foot_x, x, 1.0 - exp(-delta * 10.0))
		var foot: Vector3 = Vector3(_foot_x, sheet.position.y, sheet.position.z)
		_floor.global_position = at
		_looks[0].set_shader_parameter("foot", foot)
		_looks[0].set_shader_parameter("middle", sheet.position.x)
		_looks[0].set_shader_parameter("grown", grown)
		_looks[0].set_shader_parameter("strength", 0.94 * _there * dark)
		_looks[1].set_shader_parameter("from", at)
		_looks[1].set_shader_parameter("to", foot + Vector3(0, 0, 0.1))
		_looks[1].set_shader_parameter("grown", grown)
		_looks[1].set_shader_parameter("strength", 0.7 * _there * dark)
