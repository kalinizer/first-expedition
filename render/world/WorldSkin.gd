class_name WorldSkin extends RefCounted
## Everything made of the world's materials hears the same news: which lamps burn, how late it is, whether it rains.

static var _all: Array[WeakRef] = []
static var _said: Dictionary = {}


static func follow(m: ShaderMaterial) -> void:
	_all.append(weakref(m))
	for key: String in _said:
		m.set_shader_parameter(key, _said[key])


static func tell(key: String, value: Variant) -> void:
	_said[key] = value
	Surfaces.material().set_shader_parameter(key, value)
	Surfaces.solid().set_shader_parameter(key, value)
	var left: Array[WeakRef] = []
	for r: WeakRef in _all:
		var m: ShaderMaterial = r.get_ref()
		if m != null:
			left.append(r)
			m.set_shader_parameter(key, value)
	_all = left
