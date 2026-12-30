extends TestCase
## Everything that measures the game has to run too. No other case opens these.


func title() -> String:
	return "The trials and reports still compile"


func run() -> void:
	var n: int = 0
	for f: String in DirAccess.get_files_at("res://tests"):
		if f.ends_with(".gd"):
			n += 1
			var made: GDScript = load("res://tests/" + f)
			check(made != null and made.can_instantiate(), f)
	check(n > 10, "there are some", str(n))
	finished = true
