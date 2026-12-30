class_name Daylight extends RefCounted
## Sun, sky, haze and grade at any time of day, out of data/daylight.json. ThreeTerraceCitadel.set_hour() asks for a mood and wears it.

const COLORS: Array[String] = ["sun", "above", "below", "zenith", "horizon", "haze"]


static func mood(name: String) -> Dictionary:
	var out: Dictionary = (Tables.table("daylight")["moods"][name] as Dictionary).duplicate()
	for key: String in COLORS:
		out[key] = Color(out[key])
	return out


static func mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out: Dictionary = {}
	for key: String in a:
		if key == "turn":
			out[key] = rad_to_deg(lerp_angle(deg_to_rad(float(a[key])), deg_to_rad(float(b[key])), k))
		elif a[key] is Color:
			out[key] = (a[key] as Color).lerp(b[key], k)
		else:
			out[key] = lerpf(float(a[key]), float(b[key]), k)
	return out


## The mood at an hour from 0 to 24. dull: 0 to 1 towards an overcast sky, lost: 0 to 1 towards that of a ruin.
static func at(hour: float, dull: float = 0.0, lost: float = 0.0) -> Dictionary:
	var rows: Array = Tables.table("daylight")["hours"]
	var out: Dictionary = mood(rows[0][1])
	for i: int in range(1, rows.size()):
		if hour <= float(rows[i][0]):
			out = mix(mood(rows[i - 1][1]), mood(rows[i][1]), smoothstep(float(rows[i - 1][0]), float(rows[i][0]), hour))
			break
	if dull > 0.0:
		var grey: Dictionary = mood("overcast")
		var dark: float = float(out["night"])
		for key: String in ["above", "below", "zenith", "horizon", "haze"]:      # clouds at night are dark ones
			grey[key] = (grey[key] as Color) * lerpf(1.0, 0.34, dark)
		grey["power"] = lerpf(float(grey["power"]), float(out["power"]) * 0.5, dark)
		grey["night"] = maxf(float(grey["night"]), dark)
		out = mix(out, grey, dull)
	return mix(out, mood("ruins"), lost * (1.0 - float(out["night"]))) if lost > 0.0 else out
