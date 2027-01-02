class_name FloorWeather extends RefCounted
## What today's weather (core/tower/Wild.gd) looks like on a floor: light and mist, and rain as one draw call. Decides nothing.


## What the land has become over the weeks, see Trodden: greener where nobody goes, bare and pale where too much was killed.
static func land(l: Dictionary, stage: String) -> Dictionary:
	match stage:
		"grown":
			l["saturation"] = float(l["saturation"]) * 1.14
			l["mist"] = float(l["mist"]) + 0.10
			for k: String in ["ambient", "haze"]:
				l[k] = (l[k] as Color).lerp(Color("5f8a58"), 0.28)
		"emptied":
			l["saturation"] = float(l["saturation"]) * 0.72
			for k: String in ["ambient", "sky", "haze"]:
				l[k] = (l[k] as Color).lerp(Color("9a9388"), 0.3)
		"trusted":
			l["sun_energy"] = float(l["sun_energy"]) * 1.08
			l["sun_color"] = (l["sun_color"] as Color).lerp(Color("ffdca8"), 0.3)
	return l


static func light(l: Dictionary, weather: String) -> Dictionary:
	match weather:
		"rain":
			l["sun_energy"] = float(l["sun_energy"]) * 0.62
			l["mist"] = float(l["mist"]) + 0.12
			l["saturation"] = float(l["saturation"]) * 0.88
			for k: String in ["ambient", "sky", "haze"]:
				l[k] = (l[k] as Color).lerp(Color("76858f"), 0.35)
		"fog":
			l["sun_energy"] = float(l["sun_energy"]) * 0.7
			l["mist"] = float(l["mist"]) + 0.45
			l["saturation"] = float(l["saturation"]) * 0.8
			for k: String in ["ambient", "sky", "haze"]:
				l[k] = (l[k] as Color).lerp(Color("aab2b4"), 0.4)
		"wind":
			l["saturation"] = float(l["saturation"]) * 0.95
		"heat":
			l["sun_energy"] = float(l["sun_energy"]) * 1.12
			l["sun_color"] = (l["sun_color"] as Color).lerp(Color("ffd9a0"), 0.35)
			l["haze"] = (l["haze"] as Color).lerp(Color("e8d3a8"), 0.3)
	return l


static func rain(wide: float, deep: float) -> MultiMeshInstance3D:
	var r: DeterministicStream = DeterministicStream.new(4711)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/rain.gdshader")
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE
	q.material = m
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.custom_aabb = AABB(Vector3(-14, -2, -14), Vector3(wide + 28, 14, deep + 28))
	mm.instance_count = mini(900, roundi((wide + 16.0) * (deep + 14.0) * 0.45))
	for i: int in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(r.range_f(-8.0, wide + 8.0), 0.0, r.range_f(-9.0, deep + 5.0))))
		mm.set_instance_custom_data(i, Color(r.randf01(), r.randf01(), 0.0, 0.0))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.name = "Rain"
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Quality.follow(node, "mist")
	return node


## Fog that drifts over the whole field, or the grey a rainy day puts over everything. Lies above people's heads and lets them through.
static func sheet(wide: float, deep: float, weather: String, l: Dictionary) -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fog: bool = weather == "fog"
	for high: float in [0.8, 2.6] if fog else [2.6]:
		var c: Array[Vector3] = [Vector3(-12, high, -12), Vector3(wide + 12, high, -12), Vector3(wide + 12, high, deep + 10), Vector3(-12, high, deep + 10)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(1, 1, 1, 1))
			st.add_vertex(c[i])
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/mist.gdshader")
	m.set_shader_parameter("noise", load("res://assets/noise.png"))
	m.set_shader_parameter("tint", Color("c3cacb").lerp(l["haze"], 0.25) if fog else Color("3a4652"))
	m.set_shader_parameter("density", 0.38 if fog else 0.5)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = "Sheet"
	node.mesh = st.commit()
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
