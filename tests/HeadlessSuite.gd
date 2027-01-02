extends SceneTree
## The acceptance suite for Prototype 0.1. No window, no display, no simulated clicks by pixel.
##   godot --headless --path . --import
##   godot --headless --path . --script res://tests/HeadlessSuite.gd
## Exit code 0 means every check passed and the engine reported no error or warning while they ran.
## Add  -- node6  (any part of a case name) to run only some cases.
##
## This file must not name any project class: it is compiled before the autoloads exist. The cases are
## loaded once the tree is running.

const CASES: Array[String] = [
	"node0_seeds", "x_salin_fight", "node1_atlas", "node2_heroes", "node3_citadel", "node4_lobby", "node5_tower", "node6_combat", "node7_save_time",
	"node8_9_client", "node10_gates", "x_wounds", "x_anatomy", "x_footwork", "x_open_ends", "x_what_stays", "x_above", "x_testers", "x_light", "x_onward", "x_trodden", "x_trip", "x_stances", "x_peoples", "x_scenes", "x_blows", "x_parry", "review", "s1_systems", "s1_combat", "s1_fight_screens", "s1_base_screens",
	"x_systems", "x_lobby", "x_home", "x_loss", "x_selves", "x_hearth", "x_household", "x_regard", "x_week", "x_twists", "x_boss_ways", "x_boss_moves", "x_upright", "x_again", "x_screens", "x_depth", "x_portraits", "x_dna", "x_wardrobe", "x_folk", "x_worn", "x_people", "x_craft", "x_portal", "x_witness", "x_fight_bonds", "x_areas", "x_dimensions",
	"x_side_doors", "x_salin_moments", "x_guidance", "x_buzz", "x_first_hours", "x_chronicle", "x_missions", "x_ways", "x_acts", "x_warband", "x_frontier", "x_squad", "x_fixes", "x_base", "x_doors", "x_sound", "x_field_sound", "x_traits", "x_roads", "x_support", "x_traces", "x_why", "x_engravings", "x_masters", "x_one_world", "x_tower_world", "x_framing", "x_mesh", "x_arcs", "x_today", "x_origins", "x_wild", "x_market", "x_mastery", "x_bosses", "x_wants", "x_rifts", "x_ending", "x_course", "x_plans_a", "x_plans_b", "x_plans_c", "x_plans_d", "x_plans_e", "x_wards", "x_combat_depth", "x_sprites", "x_house", "x_remember", "x_high_stars", "x_other_stair", "x_lands", "x_infiltration", "x_mornings", "x_newcomer", "x_before", "x_enough", "x_officers", "x_revolt", "x_live_cast", "x_motion", "x_layout", "x_outland", "x_feelings", "x_copies", "x_hands", "x_slopes", "x_life_at_home", "x_living_base", "x_world_looks", "x_gear", "x_reputation", "x_server", "x_village", "x_guarded", "x_several", "x_strike", "x_turn", "x_mercy", "x_rewatch", "x_reserve", "x_proposals", "x_saga", "x_keepers", "x_annals", "x_lore", "x_moves", "x_reading", "x_accounts", "x_early", "x_frozen", "x_seasons", "x_board", "x_touch", "x_evolve", "x_schools", "x_rumour", "x_hunch", "x_stolen", "x_explore", "x_places", "x_grab", "x_depths", "x_standstill", "x_camp", "x_taken", "x_star_road", "x_ground", "x_surprise", "x_parley", "x_wish", "x_pot", "x_vow", "x_wayback", "x_echo", "x_wits", "x_holdings", "x_heights", "x_testroom", "x_rivals", "x_tools",
	"end_to_end", "x_salin_empty", "x_salin_fate", "x_salin_oath", "x_salin_shadows", "x_salin_table", "x_salin_boss", "x_salin_theft", "x_salin_core", "x_salin_hud", "x_farewell",
	"x_licenses", "x_captions", "x_aftermath", "x_weight", "x_readable", "x_mishaps", "x_styles", "x_theirs", "x_finds", "x_oddities", "x_needs", "x_ears", "x_since", "x_at_hand", "x_customs", "x_wanderer", "x_comfort", "x_hearing"
]

const NOT_VERIFIED: Array[String] = [
	"Frame rate, frame time, heat and memory on a real phone or tablet. See docs for the profiling steps.",
	"The limit of 30 draw calls with 40 recruits: headless has no GPU, so nothing is drawn here.",
	"How anything looks, sounds or feels. Pictures come from tests/Drive.gd; sounds need ears.",
	"Real multi-touch hardware. Gestures are tested with synthetic touch events in tests/Drive.gd.",
	"A power cut between the write and the disk. tests/kill_test.sh covers a killed process, not a dead battery.",
]


## Collects everything the engine complains about, from any thread.
class Ears extends Logger:
	var lines: Array[String] = []
	var _lock: Mutex = Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		_lock.lock()
		lines.append("%s %s (%s:%d %s)" % [["error", "warning", "script error", "shader error"][type], rationale if rationale != "" else code, file, line, function])
		_lock.unlock()


var _passed: int = 0
var _failed: Array[String] = []
var _ears: Ears = Ears.new()


func _initialize() -> void:
	OS.add_logger(_ears)
	_run.call_deferred()


func _run() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	var began: int = Time.get_ticks_msec()
	for id: String in CASES:
		if only.size() > 0 and not id.contains(only[0]):
			continue
		var script: GDScript = load("res://tests/cases/%s.gd" % id)
		if script == null or not script.can_instantiate():
			_failed.append(id + " does not compile")
			continue
		Sound.forget()                 # no case starts half way through the sounds of the one before
		var case: Object = script.new()
		case.suite = self
		print("\n", case.title())
		var heard: int = _ears.lines.size()
		var t0: int = Time.get_ticks_msec()
		await case.run()
		# A script error stops the function it happens in, so a case must say that it reached its end
		report(case.finished, "case ran to its end (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
		report(_ears.lines.size() == heard, "no engine errors or warnings", "\n       ".join(_ears.lines.slice(heard, heard + 8)))
	print("\nNot verified by this suite:")
	for line: String in NOT_VERIFIED:
		print("  - ", line)
	print("\n%d passed, %d failed, %.1f s" % [_passed, _failed.size(), (Time.get_ticks_msec() - began) / 1000.0])
	for f: String in _failed:
		print("  FAILED: ", f)
	quit(0 if _failed.is_empty() and _passed > 0 else 1)


func report(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("  ok    ", what)
	else:
		_failed.append(what)
		print("  FAIL  ", what, "" if detail == "" else "\n       " + detail)
