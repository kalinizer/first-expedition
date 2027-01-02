extends Node3D
## Switches between the base and the Tower, and passes gestures to GameState. It decides which screen
## is open and nothing about the rules.

const CITADEL: PackedScene = preload("res://render/citadel/ThreeTerraceCitadel.tscn")
const HUD: PackedScene = preload("res://ui/hud/MasterCommandHUD.tscn")
const DOSSIER: PackedScene = preload("res://ui/dossier/HeroDossierPanel.tscn")
const LIST_ROOM: float = 3.0           # how far the camera looks past a ward, so the list of the living does not cover it
const ORDER_REACH: float = 58.0         # a drag that starts this near to one of the squad, in interface units, is an order
const SLOW_TAP_MS: int = 600           # still a touch, in milliseconds

var camera: MasterCamera
var gestures: GestureReader
var ui: CanvasLayer
var root_control: Control
var citadel: ThreeTerraceCitadel
var crowd: CitadelCrowd
var hud: MasterCommandHUD
var dossier: HeroDossierPanel
var ears: Soundscape
var arena: ArenaView
var swipe: TacticalSwipeOverlay
var combat_hud: CombatHUD
var rewatch: RewatchHUD                # in place of combat_hud while an old fight is looked at
var _parted: bool = false              # the pages for the dead of this report have been turned
var door: DoorScreen                 # in front of the Tower while it is being put together
var lost: LineLost                   # over everything while a server is out of reach
var screen: Control                  # the one overlay that may be open
var picture_folders: Array = HousePicture.places()
var yard: OnlyTheYard                   # open while nothing but the base is on the screen
var photo: PhotoMode                     # open while everybody holds still
var _here_since: int = 0                 # when somebody sat down, in msec
var _sent_off: bool = false              # a good place to stop was named, once a sitting
var _lifted: String = ""
var _land_out: Array = []              # and the land won outside the wall
var _garden_out: Array = []            # and what lay between the buildings
var _laid_out: Dictionary = {}         # the layout the citadel was last dressed in
var _held_at: Vector2
var _carried_to: Vector2 = Vector2.ZERO
var _ward: int = 0                    # the ward the camera was last in, and whether it is over the whole island
var _whole: bool = false
var _quit_until: int = 0
var _pad: String = ""
var _pad_label: Label
var _sky_hour: float = 9.0
var _sky_goal: float = 9.0
var _ending: float = -1.0
var _page_over: LastPage
var _drawing: bool = false


func _ready() -> void:
	add_to_group("main")
	if OS.get_cmdline_user_args().has("--replay-proof"):
		load("res://tests/ReplayFights.gd").new().print_all()
		get_tree().quit()
		return
	get_window().title = "%s, test build %s" % [Tables.word("game_title"), Report.build()]      # the project keeps its old name: the saves lie in a folder called that
	get_window().size_changed.connect(_fit_window)
	_fit_window()
	Sound.setup(self)
	UiKit.watch(get_tree())
	SettingsOverlay.load_client()
	ears = Soundscape.new()
	ears.main = self
	add_child(ears)
	camera = MasterCamera.new()
	add_child(camera)
	camera.make_current()
	gestures = GestureReader.new()
	add_child(gestures)
	add_child(Pace.new())
	_mend_picture()
	gestures.tapped.connect(_on_tap)
	gestures.held.connect(_on_hold)
	gestures.swiped.connect(_on_swipe)
	gestures.dragged.connect(_on_drag)
	gestures.dropped.connect(_on_drop)
	gestures.cancelled.connect(_on_cancel)
	gestures.panned.connect(_on_pan)
	gestures.flung.connect(_on_fling)
	gestures.pinched.connect(func(f: float) -> void:
		camera.zoom_by(f)
		if _in_base():
			_whole = camera.goal_distance > ThreeTerraceCitadel.OVERVIEW_FROM)
	ui = CanvasLayer.new()
	add_child(ui)
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root_control)
	_fit_window()
	EventBus.state_changed.connect(_on_change)
	EventBus.order_taken.connect(_on_order_taken)
	EventBus.hero_summoned.connect(_on_arrival)
	EventBus.film_asked.connect(_show_life)
	EventBus.rewatch_asked.connect(func() -> void: _watch_again.call_deferred())
	_show_title()


func _on_order_taken() -> void:
	Buzz.feel("order")


func _on_arrival(_who: HeroData) -> void:
	Buzz.feel("arrival")


## One interface unit = one dp on phones. On a computer, whatever makes the window about 420 units tall.
func _fit_window() -> void:
	var w: Window = get_window()
	var factor: float = w.size.y / 420.0
	if OS.has_feature("mobile"):
		var dpi: float = DisplayServer.screen_get_dpi()
		factor = dpi / 160.0
		if w.size.y / factor > 700.0:      # tablets are held further away
			factor *= 1.35
	# Never let the layout get smaller than it was drawn for. Held upright it is as wide as five people and their keys
	if w.size.y > w.size.x and arena != null:
		factor = minf(factor, w.size.x / CombatHUD.UPRIGHT) if OS.has_feature("mobile") else w.size.x / CombatHUD.UPRIGHT
	else:
		factor = clampf(factor, 0.5, minf(w.size.y / 360.0, w.size.x / 740.0))
	w.content_scale_factor = maxf(factor, 0.5)
	if root_control != null and OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		root_control.offset_left = safe.position.x / factor
		root_control.offset_right = -maxf(0.0, w.size.x - safe.end.x) / factor
		root_control.offset_top = safe.position.y / factor
		root_control.offset_bottom = -maxf(0.0, w.size.y - safe.end.y) / factor


# ------------------------------------------------------------------ screens

func _show_title() -> void:
	_open_citadel_world()
	crowd.visible = false
	camera.goal_focus = ThreeTerraceCitadel.ISLAND_FOCUS
	camera.goal_distance = 134.0
	camera.snap()
	citadel.open_for([] as Array[Vector3], camera.global_position)      # or the haze is set for a camera down in a ward, and the island is lost in it
	citadel.set_hour(21.0)          # there is no account yet to say what time it is, and the lamps are lit
	var t: TitleScreen = TitleScreen.new()
	screen = t
	root_control.add_child(t)
	_rest_behind(t)
	Warm.begin()
	t.started.connect(func() -> void:
		t.queue_free()
		screen = null
		if GameState.session.raid != null:
			_leave_base()          # the title stands in front of the settlement, and the fight must not
			_through_the_door()
		else:
			_enter_base())


## An Adreno 825 tears a full picture into bands of blocks, on the title and behind every menu. Not with smoothed edges, which cost
## 80 MB at the size of a tablet: so only where it is needed.
func _mend_picture() -> void:
	if OS.has_feature("mobile") and Quality.tears(RenderingServer.get_video_adapter_name()):
		get_viewport().msaa_2d = Viewport.MSAA_2X


## Nobody sees the settlement behind the title. It is drawn for a moment, so that its shaders are ready, and then not until somebody goes in.
func _rest_behind(t: TitleScreen) -> void:
	var view: Viewport = get_viewport()
	t.tree_exiting.connect(func() -> void: view.disable_3d = false)
	await get_tree().create_timer(2.0).timeout
	var whole: bool = root_control.get_global_rect().encloses(get_viewport().get_visible_rect())      # not beside a camera notch
	if is_instance_valid(t) and t.is_inside_tree() and not t.is_queued_for_deletion() and whole:
		view.disable_3d = true


func _open_citadel_world() -> void:
	if citadel == null:
		citadel = CITADEL.instantiate()
		add_child(citadel)
		crowd = CitadelCrowd.new()
		add_child(crowd)


## The hour the sky shows, counted from day 1: weather and the year need to know which day it is. The very first morning is a bright one, whatever the clock says: a base nobody can make out is a poor welcome.
func _daylight() -> float:
	var c: DilationClock = GameState.session.clock
	return maxf(c.smooth_hour(), 9.0) if c.day() <= 1 else float(c.hours - c.hour_of_day()) + c.smooth_hour()


func _enter_base() -> void:
	_open_citadel_world()
	citadel.fit_layout()           # before anything reads where the wards are
	crowd.visible = true
	crowd.settle()
	camera.limits = ThreeTerraceCitadel.CAMERA_LIMITS
	camera.min_distance = ThreeTerraceCitadel.CAMERA_NEAR
	camera.max_distance = ThreeTerraceCitadel.CAMERA_FAR
	_wide_shot()
	camera.snap()
	hud = HUD.instantiate()
	root_control.add_child(hud)
	hud.open_requested.connect(open_screen)
	hud.ward_requested.connect(show_ward)
	hud.person_requested.connect(_open_dossier)
	hud.officer_asked.connect(_on_dossier_action)
	hud.place_requested.connect(open_place)
	hud.event_requested.connect(look_at_event)
	dossier = DOSSIER.instantiate()
	root_control.add_child(dossier)
	dossier.action_requested.connect(_on_dossier_action)
	dossier.closed.connect(func() -> void:
		if screen is RosterOverlay:
			(screen as RosterOverlay).let_go()
		hud.step_aside(false)
		crowd.selected = ""
		camera.side_shift = 0.0)
	_pad_label = UiKit.label("", 17, UiKit.MARK, "strong")
	_pad_label.visible = false
	root_control.add_child(_pad_label)
	if _here_since == 0:
		_here_since = Time.get_ticks_msec()
	_sky_goal = _daylight()
	_sky_hour = _sky_goal
	var s: GameSession = GameState.session
	_dress_citadel()
	hud.refresh()                  # after the houses stand: open ground somebody has built on has no sign
	if not s.report.is_empty():
		_show_debrief()
	elif not s.trial.is_empty():
		open_screen("promotion")
	elif not s.decision.is_empty():
		open_screen("decision")
	elif GameState.away_hours > 0:
		if OpenEnds.worth_it(s, GameState.away_hours):
			var back: ReturnCard = ReturnCard.make(GameState.away_hours)
			back.wanted.connect(_see_to)
			_push(back)
		else:
			hud.say(hud.opening("You were gone %d hours, by our clock." % GameState.away_hours))
		GameState.away_hours = 0
	elif GoingHome.closed(s):
		hud.say(str(GoingHome.table()["shut"]) + ".")
	elif GoingHome.closed(s):
		hud.say(str(GoingHome.table()["shut"]) + ".")
	elif s.heroes.is_empty():
		hud.say("I am %s. %s Press Summoning Plaza when you are ready to meet someone." % [Tables.word("fairy"), s.home["fairy_lines"]["welcome"]])
	else:
		hud.say(hud.opening("Day %d." % s.clock.day()))


## What somebody chose to do first, back after hours: the door to that floor, or the page of whoever wants it.
func _see_to(goal: Dictionary) -> void:
	if int(goal["floor"]) > 0:
		_next(func() -> void:
			open_screen("expedition")
			if screen is ExpeditionOverlay:
				(screen as ExpeditionOverlay)._choose_floor(int(goal["floor"])))
	elif GameState.session.hero(str(goal["who"])) != null:
		_next(func() -> void: dossier.show_hero(str(goal["who"])))


## The base shows what the session says: what is built, dug out and remembered, and whose sky it is.
## An hour that merely went by is drawn a frame later, so that living it, saving it and drawing it do not all fall into one frame.
func _on_change() -> void:
	if GameState.by_itself:              # the hour struck: that is work enough for one frame
		await get_tree().process_frame
		if _in_base():
			var stop: String = _good_place(false)
			if stop != "":
				hud.say(stop)
			elif screen == null and GameState.link == null and GameState.session.busy() == "" and FourQuestions.due((Time.get_ticks_msec() - _here_since) / 1000.0):
				_push(FourQuestions.new())
	_dress_citadel()


func _dress_citadel() -> void:
	if citadel == null or GameState.session == null:
		return
	var s: GameSession = GameState.session
	var stood: Array = [ThreeTerraceCitadel.WARDS.duplicate(), _laid_out, _garden_out, _land_out]
	_laid_out = s.citadel.laid.duplicate(true)
	_garden_out = s.citadel.garden.duplicate(true)
	_land_out = s.citadel.land.map(func(l: Dictionary) -> Array: return [l["way"], l["done"], l["use"]])
	citadel.fit_layout()                       # a ward that was won back is a different place
	if stood != [ThreeTerraceCitadel.WARDS, _laid_out, _garden_out, _land_out] and crowd != null:
		crowd.settle()
	citadel.show_relics(s.memorial.relics.size())
	citadel.show_lost(s.memorial.fallen.size())
	var folk: Array[int] = []
	folk.assign(Village.lived_in(s).map(func(id: String) -> int: return int(s.village[id]["folk"])))
	citadel.show_village(folk)
	citadel.show_climb(s.floors_cleared)
	var spots: Dictionary = {}
	for id: String in ThreeTerraceCitadel.GROUND:
		spots[id] = s.citadel.spot_of(id)
	citadel.show_built(s.citadel.levels, spots, s.citadel.dress, s.citadel.inside)
	citadel.show_ruins(s.ruin_sites())
	if citadel.sky != Course.sky(s):
		citadel.set_sky(Course.sky(s))


func _leave_base() -> void:
	for n: Node in [hud, dossier, _pad_label, citadel, crowd]:
		if n != null:
			n.queue_free()
	hud = null
	dossier = null
	citadel = null
	crowd = null
	_pad_label = null
	camera.side_shift = 0.0


func open_screen(which: String) -> void:
	if screen != null:
		return
	if dossier != null and dossier.hero_id != "":
		dossier.dismiss()
	match which:
		"summon":
			var o: SummonOverlay = SummonOverlay.new()
			_push(o)
			camera.goal_focus = ThreeTerraceCitadel.PADS["plaza"]["at"] + Vector3(0.1, 0, -0.4)
			camera.goal_distance = 15.0
			camera.side_shift = -1.0
			o.summoned.connect(func(h: HeroData) -> void: crowd.welcome(h.hero_id))
			o.framed.connect(func(shift: float) -> void:
				if shift < 0.0:
					crowd.let_go())
			o.framed.connect(func(shift: float) -> void: camera.side_shift = shift * (1.0 if shift < 0.0 else 1.35))
			o.closed.connect(func() -> void:
				camera.side_shift = 0.0
				_wide_shot())
		"people":
			var who: RosterOverlay = RosterOverlay.new()
			_push(who)
			who.chosen.connect(_meet_beside)
			who.closed.connect(func() -> void:
				if dossier.hero_id != "":
					dossier.dismiss()
				_wide_shot())
			who.summon_requested.connect(func() -> void: _next(open_screen.bind("summon")))
			who.market_requested.connect(func() -> void: _next(func() -> void: _beside(MarketOverlay.new(), "gifts" if GameState.session.citadel.built("gifts") else "barracks")))
		"build":
			_open_build()
		"archive", "ranking", "home":
			var a: ArchiveOverlay = ArchiveOverlay.new()
			a.tab = {"archive": "memorial", "ranking": "ranking", "home": "base"}[which]
			_push(a)
			a.weekly_begun.connect(func() -> void:
				screen = null
				a.queue_free()
				_leave_base()
				_through_the_door())
			a.house_closed.connect(func() -> void:
				a.close()
				_next(_close_house))
			camera.side_shift = -1.0
			a.closed.connect(func() -> void: camera.side_shift = 0.0)
		"lost":
			_remember(GameState.session.memorial.fallen.size() - 1)
		"expedition":
			if GameState.session.busy() != "":
				hud.say(GameState.session.busy() + ".")
				return
			var e: ExpeditionOverlay = ExpeditionOverlay.new()
			_push(e)
			e.departed.connect(func() -> void:
				screen = null
				_leave_base()
				_through_the_door())
		"promotion":
			var p: PromotionOverlay = PromotionOverlay.new()
			_push(p)
			p.finished.connect(func() -> void: crowd.settle())
		"synthesis":
			_open_pad("")
		"house":
			_push(HouseOverlay.new())
		"settings":
			_push(SettingsOverlay.new())
		"table":
			var shut: String = SupperTable.problem(GameState.session)
			if shut == "":
				_push(TableOverlay.new())
			else:
				hud.say(shut + ".")
		"decision":
			if not GameState.session.decision.is_empty():
				var asked: DecisionOverlay = DecisionOverlay.new()
				var before: String = LastDoor.chosen(GameState.session)
				_push(asked)
				asked.decided.connect(func() -> void:
					if LastDoor.chosen(GameState.session) != before:
						_next(func() -> void: _push(EndingOverlay.new())))
		"dawn":
			var r: Dictionary = GameState.wait_until_dawn()
			if r["ok"]:
				_sky_goal = _daylight()
				crowd.settle()
				hud.say(" ".join(["Day %d." % GameState.session.clock.day(), Traits.this_morning(GameState.session), Today.words(GameState.session), hud._advice()].filter(func(t: String) -> bool: return t != "")))
			else:
				hud.say(r["reason"] + ".")
		"levy":
			var l: Dictionary = GameState.emergency_levy()
			if l["ok"]:
				crowd.welcome(l["hero"].hero_id)
				hud.say("%s came because the alternative was worse. They brought a %s." % [l["hero"].given_name(), str(l["hero"].weapon["name"]).to_lower()])


func _open_build(focus: String = "", tab: String = "buildings") -> void:
	var b: BuildOverlay = BuildOverlay.new()
	if focus != "":
		b.picked = focus
		b.listed = false
	b.tab = tab
	b.looked_at.connect(func(id: String) -> void:
		_offer_ground(id)
		_look_beside(id, 0.55 if b.panel.anchor_right > 0.5 else 0.4))
	b.closed.connect(func() -> void:
		_offer_ground("")
		camera.side_shift = 0.0
		_wide_shot())
	_push(b)
	b.forge_requested.connect(func() -> void: _next(_open_forge))
	b.layout_requested.connect(func(id: String) -> void: _next(open_layout.bind(id)))
	b.room_requested.connect(func(id: String) -> void: _next(open_room.bind(id)))
	b.inside_requested.connect(func(id: String) -> void: _next(open_inside.bind(id)))
	b.garden_requested.connect(func() -> void: _next(open_garden))
	b.land_requested.connect(func() -> void: _next(open_land))
	b.picture_wanted.connect(take_picture)


## The whole house from above, as a file. Where there is a desktop, it is shown there.
func take_picture(told: Callable = Callable()) -> void:
	var path: String = await HousePicture.take(citadel, camera.limits, GameState.session, picture_folders)
	if told.is_valid():
		told.call(path)
	if path != "" and not path.begins_with("user://") and not OS.has_feature("mobile"):
		OS.shell_show_in_file_manager(ProjectSettings.globalize_path(path))


## Everybody holds still. From Settings, in the base and in a fight.
func hold_still() -> void:
	if photo != null or citadel == null and arena == null or door != null or arena == null and screen != null:
		return
	photo = PhotoMode.open_on(self)
	if arena == null:
		if dossier != null and dossier.hero_id != "":
			dossier.dismiss()
		_push(photo)
	else:
		root_control.add_child(photo)
	photo.closed.connect(func() -> void: photo = null)


## Nothing but the base, and time goes on.
func only_the_yard() -> void:
	if not _in_base():
		return
	if dossier != null and dossier.hero_id != "":
		dossier.dismiss()
	yard = OnlyTheYard.new()
	_push(yard)
	yard.closed.connect(func() -> void: yard = null)


## One looks around and touches nothing.
func _looking() -> bool:
	return photo != null or yard != null


## The end of an account that ends well, and the page about it.
func _close_house() -> void:
	var done: Dictionary = GameState.close_house()
	if not done["ok"]:
		hud.say(done["reason"] + ".")
		return
	if crowd != null:
		crowd.settle()
	var page: EndingOverlay = EndingOverlay.new()
	page.lines = GameState.session.ending["last_page"]
	_push(page)


## Once in a sitting: that this is a moment to leave. "" when it is not, or was said.
func _good_place(after_fight: bool) -> String:
	if _sent_off or _here_since == 0:
		return ""
	var words: String = Today.stop_here(GameState.session, (Time.get_ticks_msec() - _here_since) / 1000.0, after_fight)
	_sent_off = words != ""
	return " ".join([words, OpenEnds.question(GameState.session)]).strip_edges() if _sent_off else ""


## Paths, fences, lamps and flowers, laid with the finger.
func open_garden() -> void:
	if screen != null or citadel == null or not HomeDimension.planned(GameState.session.citadel.dimension):
		return
	if dossier != null and dossier.hero_id != "":
		dossier.dismiss()
	var o: GardenOverlay = GardenOverlay.make(citadel, camera, gestures)
	camera.side_shift = 0.0
	_push(o)
	var marked: int = Garden.marks(GameState.session.citadel)
	o.closed.connect(func() -> void:
		_dress_citadel()
		if Garden.marks(GameState.session.citadel) > marked:      # somebody has to do it
			_next(open_land))


## The furniture of one building, on a drawing of its floor.
func open_inside(id: String) -> void:
	if screen != null or citadel == null or not Inside.has(id) or not HomeDimension.planned(GameState.session.citadel.dimension):
		return
	var o: InsideOverlay = InsideOverlay.make(id)
	o.changed.connect(func() -> void:
		_dress_citadel()
		if crowd != null:
			crowd.settle())
	_beside(o, id)


## Land outside the wall, and ground that is to be cleared: what the people with shovels are at when it is no ruin.
func open_land() -> void:
	if screen != null or citadel == null or not HomeDimension.planned(GameState.session.citadel.dimension):
		return
	if dossier != null and dossier.hero_id != "":
		dossier.dismiss()
	var o: LandOverlay = LandOverlay.make(citadel)
	o.looked_at.connect(func(at: Vector3) -> void:
		camera.goal_focus = at
		camera.goal_distance = 44.0
		camera.side_shift = -1.0)
	o.changed.connect(_dress_citadel)
	_push(o)
	o.closed.connect(func() -> void:
		camera.side_shift = 0.0
		_dress_citadel()
		_wide_shot())


## Carrying the buildings about. placing: one that is not up yet and is to be put somewhere.
func open_layout(placing: String = "") -> void:
	if screen != null or citadel == null or not HomeDimension.planned(GameState.session.citadel.dimension):
		return
	if dossier != null and dossier.hero_id != "":
		dossier.dismiss()
	var o: LayoutOverlay = LayoutOverlay.make(citadel, camera, gestures, placing)
	camera.side_shift = 0.0
	_push(o)
	o.closed.connect(func() -> void:
		_dress_citadel()
		_wide_shot())
	o.built.connect(func(id: String) -> void: _next(_open_build.bind(id)))


## The inside of one building. hero is someone already chosen for it, or "".
func open_room(id: String, hero: String = "") -> void:
	if screen != null:
		return
	if dossier != null and dossier.hero_id != "":
		dossier.dismiss()
	match id:
		"plaza":
			open_screen("summon")
		"memorial":
			open_screen("archive")
		"promotion", "synthesis":
			open_screen(id)
		"altar":
			_beside(AltarOverlay.new(), id)
		"workshop":
			_beside(WorkshopOverlay.new(), id)
		"gifts":
			var g: GiftOverlay = GiftOverlay.new()
			g.hero_id = hero
			_beside(g, id if GameState.session.citadel.built(id) else "barracks")
		"quarters", "barracks":
			_push(QuartersOverlay.new())
		"arena":
			var p: SparOverlay = SparOverlay.new()
			p.left_id = hero
			_push(p)
		"bloodline":
			_push(BloodlineOverlay.new())
		_:
			if id.begins_with("arrival:"):
				open_screen("summon")
				(screen as SummonOverlay).show_arrival(GameState.session.hero(id.get_slice(":", 1)))


## Puts the camera on a building so that it shows in what is left of the screen beside a panel.
func _offer_ground(id: String) -> void:
	if citadel == null:
		return
	var c: CitadelState = GameState.session.citadel
	var offers: Dictionary = {}
	if HomeDimension.planned(c.dimension) and CitadelState.rows().has(id) and GameState.session.build_lock(id) == "":
		for plot: String in c.spots_for(id):
			var lines: PackedStringArray = ["Plot %d" % (offers.size() + 1), {"stairs": "Near Stairs: -15% cost", "far": "Quiet Edge: -Stress", "": "Open ground"}[c.side_at(plot)]]
			if not Neighbours.would(c, id, plot).is_empty():
				lines.append("Adjacency Bonus")
			offers[plot] = "\n".join(lines)
	citadel.show_offers(offers)
	if not offers.is_empty():
		var ward: int = c.plan()["plots"][offers.keys()[0]]["ward"]
		camera.goal_focus = ThreeTerraceCitadel.WARD_VIEW[ward]
		camera.goal_distance = ThreeTerraceCitadel.WARD_FAR[ward] * 1.3      # the panel takes part of the picture
		camera.side_shift = -1.45


func _look_beside(pad: String, room: float) -> void:
	if ThreeTerraceCitadel.PADS.has(pad) and ThreeTerraceCitadel.PADS[pad]["at"].y > -10.0:
		camera.goal_focus = ThreeTerraceCitadel.PADS[pad]["at"] + Vector3(0, 0, 0.6)
		camera.goal_distance = 17.0 if room > 0.5 else 22.0
		camera.side_shift = -1.0 if room > 0.5 else -1.45


## A panel on the left, with the camera on the building so it shows on the right.
func _beside(p: SidePanel, pad: String) -> void:
	_push(p)
	_look_beside(pad, 0.55)
	p.closed.connect(func() -> void:
		camera.side_shift = 0.0
		_wide_shot())


## The pad lies in the middle of the screen, with a column on either side.
func _open_pad(host: String) -> void:
	var o: SynthesisOverlay = SynthesisOverlay.new()
	o.host_id = host
	_push(o)
	camera.side_shift = 0.0
	camera.goal_focus = ThreeTerraceCitadel.PADS["synthesis"]["at"] + Vector3(0, 0, -0.1)
	camera.goal_distance = 13.0
	o.closed.connect(_wide_shot)


func _open_forge() -> void:
	camera.goal_focus = ThreeTerraceCitadel.PADS["smithy"]["at"] + Vector3(0, 0, 2.2)
	camera.goal_distance = 16.0
	var f: ForgeOverlay = ForgeOverlay.new()
	_push(f)
	f.closed.connect(_wide_shot)


func _wide_shot() -> void:
	if _whole:
		camera.goal_focus = ThreeTerraceCitadel.ISLAND_FOCUS
		camera.goal_distance = ThreeTerraceCitadel.ISLAND_DISTANCE
	else:
		camera.goal_focus = ThreeTerraceCitadel.WARD_VIEW[_ward] + (Vector3(LIST_ROOM, 0, 0) if not GameState.session.heroes.is_empty() else Vector3.ZERO)
		camera.goal_distance = ThreeTerraceCitadel.WARD_FAR[_ward]


## ward 0 to 2, or -1 for the whole island.
func show_ward(ward: int) -> void:
	_whole = ward < 0
	if not _whole:
		_ward = ward
	if dossier != null and dossier.hero_id != "":
		dossier.dismiss()
	_wide_shot()


## Opens something once the page in front has really gone. A page still counts as open until the end of the frame it is
## closed in, and nothing opens over it.
func _next(what: Callable) -> void:
	if screen == null:
		what.call_deferred()
	else:
		screen.tree_exited.connect(func() -> void: what.call_deferred(), CONNECT_ONE_SHOT)


func _push(c: Control) -> void:
	screen = c
	if hud != null:
		hud.visible = false
	root_control.add_child(c)
	c.tree_exited.connect(func() -> void:
		if screen == c:
			screen = null
			if hud != null:
				hud.visible = true
				hud.refresh())


func _on_dossier_action(action: String, id: String) -> void:
	if GameState.session.hero(id) == null:
		return                      # the panel is still sliding out after they were sent away, and its buttons with it
	if screen is RosterOverlay and action in ["face", "wardrobe", "promote", "synthesis", "gift"]:      # these need the list out of the way
		_next(_on_dossier_action.bind(action, id))
		(screen as RosterOverlay).close()
		return
	var r: Dictionary = {"ok": true, "reason": ""}
	match action:
		"tonic", "brace":
			r = GameState.treat(id, action)
		"repair":
			r = GameState.repair(id)
		"dismiss":
			var who: String = GameState.session.hero(id).hero_name
			r = GameState.dismiss(id)
			if r["ok"]:
				Notice.tell(root_control, "%s has been sent away" % who)
		"face" when FaceDesigner.here():
			dossier.dismiss()
			var f: FaceDesigner = FaceDesigner.make(id)
			_push(f)
			f.closed.connect(func() -> void: _next(func() -> void: dossier.show_hero(id)))
			return
		"wardrobe":
			dossier.dismiss()
			var w: Wardrobe = Wardrobe.make(id)
			_push(w)
			w.closed.connect(func() -> void: _next(func() -> void: dossier.show_hero(id)))
			return
		"promote":
			var p: PromotionOverlay = PromotionOverlay.new()
			p.preselected = id
			dossier.dismiss()
			_push(p)
			p.finished.connect(func() -> void: crowd.settle())
		"synthesis":
			dossier.dismiss()
			_open_pad(id)
		"gift":
			open_room("gifts", id)
		_:
			if action.begins_with("station:"):
				r = GameState.assign_hero_to_station(id, action.get_slice(":", 1))
			elif action.begins_with("terrace:"):
				r = GameState.assign_terrace(id, int(action.get_slice(":", 1)))
			elif action.begins_with("item:"):
				r = GameState.use_item(id, action.get_slice(":", 1))
	if not r["ok"]:
		if screen != null:             # the fairy is out of sight behind a list
			Notice.tell(root_control, r["reason"] + ".")
		else:
			hud.say(r["reason"] + ".", "bad")


# ------------------------------------------------------------------ the Tower

## Putting the Tower together takes about a second. One of those going stands in front of it, and the fight waits.
func _through_the_door() -> void:
	var s: GameSession = GameState.session
	var h: HeroData = s.hero(s.raid_squad[int(s.cursors.get("RAID", 0)) % s.raid_squad.size()]) if not s.raid_squad.is_empty() else null
	GameState.paused = true
	var arc: Dictionary = Arcs.door(s, s.raid_squad, s.raid.bp.floor_number)          # whoever this floor means something to goes first
	if not arc.is_empty():
		h = s.hero(arc["hero"])
	door = DoorScreen.make(h, s.raid.bp.floor_number, s.raid.bp.floor_name)
	door.arc = str(arc.get("text", ""))
	root_control.add_child(door)
	door.opened.connect(func() -> void:
		door = null
		GameState.paused = false)
	for i: int in 2:                          # it has to be on the screen before the work begins
		await get_tree().process_frame
	_enter_tower()
	root_control.move_child(door, -1)
	door.ready_behind()


func _enter_tower() -> void:
	swipe = TacticalSwipeOverlay.new()
	root_control.add_child(swipe)
	arena = ArenaView.new()
	add_child(arena)
	swipe.view = arena
	_hold_it(UiKit.upright)
	arena.open(GameState.session.raid, camera, swipe)
	combat_hud = CombatHUD.new()
	root_control.add_child(combat_hud)
	combat_hud.open(GameState.session.raid, arena)
	if GameState.link == null:
		arena.before_the_start(true)
	swipe.keep_clear = combat_hud.covered
	combat_hud.settings_requested.connect(func() -> void: root_control.add_child(SettingsOverlay.new()))
	_ending = -1.0


## Fights may be held upright, see Settings. The base and its pages are made to lie on their side.
func _hold_it(upright: bool) -> void:
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_PORTRAIT if upright else DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	_fit_window()


func _heard_at_the_gate() -> void:
	var s: GameSession = GameState.session
	if s == null or s.report.is_empty() or s.report.get("mock", false):
		return
	var back: Array[HeroData] = []
	for id: String in s.report.get("survivors", []):
		if s.hero(id) != null:
			back.append(s.hero(id))
	ears.came_home(back, (s.report.get("dead", []) as Array).size())


func _leave_tower() -> void:
	GameState.paused = false
	var seen: Array[String] = []
	if GameState.link != null and combat_hud.watching != null and Salin.in_fight(combat_hud.sim, "oath"):
		seen = combat_hud.watching.spans()
	GameState.finish_expedition()
	_heard_at_the_gate()
	if not seen.is_empty():
		GameState.watched_fight(seen)
	for n: Node in [arena, swipe, combat_hud]:
		n.queue_free()
	arena = null
	swipe = null
	combat_hud = null
	_hold_it(false)
	_enter_base()
	if _page_over != null:                 # it lay over everything while the base was put back
		_page_over.leaving = true
		_page_over = null


## The last expedition once more, from the base or from the debrief, and back to where it was asked for.
func _watch_again() -> void:
	if arena != null or not GameState.watch_again()["ok"]:
		return
	for page: Node in find_children("*", "ChroniclePage", true, false):
		page.queue_free()
	if screen != null:
		screen.queue_free()
		screen = null
	_leave_base()
	_see_replay({})


func _see_replay(moment: Dictionary) -> void:
	swipe = TacticalSwipeOverlay.new()
	root_control.add_child(swipe)
	arena = ArenaView.new()
	add_child(arena)
	swipe.view = arena
	arena.open(GameState.replay, camera, swipe)
	rewatch = RewatchHUD.make(GameState.replay)
	rewatch.arena = arena
	rewatch.moment = moment
	root_control.add_child(rewatch)
	swipe.keep_clear = rewatch.covered
	rewatch.closed.connect(_stop_watching)
	rewatch.last_asked.connect(_watch_last)
	rewatch.fight_asked.connect(_fight_on)


## The same fight from its beginning to just before the last of them fell, behind a dark page, and then from beside a friend.
func _watch_last() -> void:
	var fall: Dictionary = Rewatch.last_fall(GameState.session)
	if fall.is_empty():
		return
	for n: Node in [arena, swipe, rewatch]:
		n.queue_free()
	arena = null
	swipe = null
	rewatch = null
	GameState.watch_again()
	GameState.paused = true
	var page: ColorRect = ColorRect.new()
	page.color = UiKit.SLATE
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(page)
	var words: Label = UiKit.label(str(fall["name"]), 30, UiKit.TEXT, "title")
	words.set_anchors_preset(Control.PRESET_CENTER)
	words.grow_horizontal = Control.GROW_DIRECTION_BOTH
	page.add_child(words)
	await get_tree().process_frame
	while not GameState.skip_replay(float(fall["at"]) - Rewatch.LAST, 24):
		await get_tree().process_frame
	page.queue_free()
	GameState.paused = false
	_see_replay(fall)


## From looking at it to doing it: practice, from the very moment that was on the screen.
func _fight_on() -> void:
	var from: int = GameState.replay.ticks
	GameState.stop_watching()
	arena.leave_beside()
	for n: Node in [arena, swipe, rewatch]:
		n.queue_free()
	arena = null
	swipe = null
	rewatch = null
	if GameState.fight_from(from)["ok"]:
		_enter_tower()
	else:
		_enter_base()


## Over everything else: the pages stay open under it, out of sight, and are there again afterwards.
func _show_life(lost: Dictionary) -> void:
	if lost.is_empty() or not find_children("*", "LifeFilm", true, false).is_empty():
		return
	var film: LifeFilm = LifeFilm.make(lost, citadel if arena == null else null, camera, crowd if arena == null else null)
	var hidden: Array[CanvasItem] = []
	for c: Node in root_control.get_children():
		if c is CanvasItem and (c as CanvasItem).visible:
			hidden.append(c)
			(c as CanvasItem).visible = false
	root_control.add_child(film)
	film.closed.connect(func() -> void:
		for c: CanvasItem in hidden:
			if is_instance_valid(c):
				c.visible = true)


func _stop_watching() -> void:
	GameState.stop_watching()
	arena.leave_beside()
	for n: Node in [arena, swipe, rewatch]:
		n.queue_free()
	arena = null
	swipe = null
	rewatch = null
	_enter_base()


func _show_debrief() -> void:
	if GameState.session.report.get("mock", false):
		_show_mock_result()
		return
	var d: DebriefOverlay = DebriefOverlay.make(GameState.session.report)
	var end_of_climb: bool = bool(d.report.get("first_clear", false)) and int(d.report.get("floor", 0)) >= 3
	_push(d)
	if not _parted:
		d.say_goodbye()
	_parted = true
	d.again.connect(func() -> void: _watch_again.call_deferred())
	d.onward.connect(func() -> void:
		_parted = false
		screen = null
		_leave_base()
		_through_the_door())
	d.done.connect(func() -> void:
		_parted = false
		screen = null
		if not GameState.session.decision.is_empty():
			open_screen.call_deferred("decision")
		elif hud != null:
			hud.visible = true
			var stop: String = _good_place(true)
			hud.say(stop if stop != "" else hud._advice())
		if end_of_climb:               # over whatever comes next, once: the last floor is where the run is told back
			(func() -> void: ChroniclePage.open_on(root_control)).call_deferred())


func _show_mock_result() -> void:
	var m: MockResultOverlay = MockResultOverlay.make(GameState.session.report)
	_push(m)
	m.done.connect(func() -> void:
		screen = null           # so the page leaving the tree will not do this for us
		if hud != null:
			hud.visible = true
			hud.refresh())
	m.again.connect(func() -> void:
		screen = null
		open_screen.call_deferred("expedition"))


## The game stands still while the server is away. If it does not want this device any more, the title screen says why.
func _watch_line() -> void:
	var l: ServerLink = GameState.link
	if l != null and l.state == ServerLink.OVER:
		_leave_server(l.why)
	elif l != null and l.held() and lost == null:
		lost = LineLost.new()
		lost.given_up.connect(func() -> void: _leave_server(""))
		root_control.add_child(lost)
	elif lost != null and (l == null or not l.held()):
		lost.queue_free()
		lost = null


## The client opens anew, as after a start.
func _leave_server(why: String) -> void:
	GameState.go_offline()
	GameState.parting = why
	set_process(false)
	var tree: SceneTree = get_tree()
	var again: Node = load("res://Main.tscn").instantiate()
	queue_free()
	get_parent().add_child.call_deferred(again)
	if tree.current_scene == self:
		tree.set_deferred("current_scene", again)


func _process(delta: float) -> void:
	_watch_line()
	Warm.take()
	if is_queued_for_deletion():
		return
	GameState.covered = screen != null
	if arena != null:
		if arena.sim.outcome != "" and rewatch == null:
			_ending = _ending + delta if _ending >= 0.0 else 0.0
			var stays: float = 3.6 if UiKit.motion and arena.last_one() != null else 1.8
			if _ending > stays - LastPage.TAKES and _page_over == null and arena.sim.outcome == "wipe":
				_page_over = LastPage.over(root_control)
			if _ending > stays:
				_leave_tower()
		return
	if citadel != null and GameState.session != null:
		var now: float = _daylight()
		if _sky_goal > _sky_hour + 0.05:
			_sky_hour = move_toward(_sky_hour, _sky_goal, delta * 7.0)      # a skipped night passes in a couple of seconds
		else:
			_sky_goal = now
			_sky_hour = now
		citadel.show_weather(_sky_hour)
		if not _drawing and screen == null and hud != null and HousePicture.album_waits(GameState.session):      # from the wall, every tenth evening
			_drawing = true
			await HousePicture.for_the_album(citadel, camera.limits, GameState.session)
			_drawing = false
			return
		citadel.set_hour(fmod(_sky_hour, 24.0))
	if _lifted != "" and crowd != null:            # the camera may still be moving under a finger that is not
		_carry(_carried_to)
	if hud != null:
		hud.show_ward(-1 if _whole else _ward)


# ------------------------------------------------------------------ gestures

func _in_base() -> bool:
	return arena == null and screen == null and hud != null


## Android's back button takes one step back. It never closes the game in the middle of something.
func _exit_tree() -> void:
	Warm.finish()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _go_back() -> void:
	if door != null:
		return
	if photo != null:
		photo.close()
		return
	if yard != null:
		yard.close()
		return
	for c: Node in root_control.get_children():
		if c is SettingsOverlay:
			for over_it: Node in c.get_children():
				if over_it is TermsPage:
					(over_it as TermsPage).close()
					return
			(c as SettingsOverlay).close()
			return
	var told: Array[Node] = find_children("*", "MeshPage", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	if not told.is_empty():
		(told[-1] as MeshPage).close()
		return
	var written: Array[Node] = find_children("*", "ChroniclePage", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	if not written.is_empty():          # it lies over whatever opened it
		(written[-1] as ChroniclePage).close()
		return
	var paper: Array[Node] = find_children("*", "LostPage", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	if not paper.is_empty():            # back to the list it was opened from
		(paper[-1] as LostPage).closed.emit()
		return
	if screen != null:          # something opened on top of a page: Settings over the title, the war table over the doors
		var pages: Array[Node] = screen.get_children().filter(func(c: Node) -> bool: return c is FarewellPage)
		if not pages.is_empty():
			(pages[0] as FarewellPage).turn()
			return
		var over: Array[Node] = screen.get_children().filter(func(c: Node) -> bool: return c is Sheet)
		if not over.is_empty():
			if (over[-1] as Sheet).closable or over[-1] is TacticsOverlay:
				(over[-1] as Sheet).close()
			return
	if rewatch != null:
		_stop_watching()
		return
	if arena != null:
		if arena.sim.outcome == "":
			combat_hud._toggle_pause()
	elif screen is TitleScreen or hud == null:
		get_tree().quit()
	elif screen is Sheet:
		if (screen as Sheet).closable:
			(screen as Sheet).close()
	elif screen is SidePanel:
		(screen as SidePanel).close()
	elif screen is TableOverlay:
		(screen as TableOverlay).close()
	elif screen is ForgeOverlay:              # not a sheet or a side panel, so it needs its own way out
		(screen as ForgeOverlay).closed.emit()
		screen.queue_free()
	elif dossier.hero_id != "":
		dossier.dismiss()
	elif not _whole:
		show_ward(-1)
	else:
		_on_quit_asked()


## Nothing left to step back from. The first press says so, the second one within three seconds leaves.
func _on_quit_asked() -> void:
	if Time.get_ticks_msec() < _quit_until:
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
		get_tree().quit()
		return
	_quit_until = Time.get_ticks_msec() + 3000
	hud.say("Press back again to leave. Everything is saved.")


## Where a finger meets the field, up on a rise too.
func _field_point(at: Vector2) -> Vector3:
	var p: Vector3 = camera.ground_point(at)
	for i: int in 4:
		p = camera.ground_point(at, ArenaView.to3(Vector2(p.x, p.z)).y)
	return p


func _on_tap(at: Vector2) -> void:
	if yard != null:
		yard.close()
		return
	if rewatch != null or _looking():
		return
	if arena != null:
		if arena.looking > 0.0:                  # a touch ends the look over the field
			arena.stop_looking()
			return
		var p: Vector3 = _field_point(at)
		if not combat_hud.placing.is_empty():
			combat_hud.place(Vector2(p.x, p.z))
			swipe.placing = {}
			return
		var r: Dictionary = GameState.rally_flare(Vector2(p.x, p.z))
		if not r["ok"]:
			combat_hud.flash_reason(r["reason"])
		return
	if not _in_base():
		return
	if camera.goal_distance > ThreeTerraceCitadel.OVERVIEW_FROM:
		show_ward(ThreeTerraceCitadel.terrace_of(_terrace_point(at)))
		return
	var id: String = crowd.pick(camera, at, 34.0)
	if id != "":
		_open_dossier(id)
	elif dossier.hero_id != "":
		dossier.dismiss()
	elif crowd.household.wall_near(camera, at, 30.0):
		_push(WallOverlay.new())
	elif citadel.lantern_near(camera, at, 26.0) >= 0:
		_remember(citadel.lantern_near(camera, at, 26.0))
	else:
		open_place(_pad_at(at))


## The menu that belongs to a place, whether its pin was touched or the place itself.
func open_place(id: String) -> void:
	if not _in_base():
		return
	if dossier.hero_id != "":
		dossier.dismiss()
	match id:
		"plaza":
			open_screen("summon")
		"barracks":
			open_screen("people")
		"smithy", "yard", "mess", "tactics", "infirmary":
			_open_build("mess" if id == "infirmary" else id)
		"workshop", "altar", "arena", "quarters", "gifts":
			if GameState.session.citadel.built(id):
				open_room(id)
			elif Onboarding.revealed(GameState.session, id) or Onboarding.been_up(GameState.session):
				_open_build(id)
		"dig":
			if GameState.session.crew_job() in ["land", "clear"]:
				open_land()
			elif Onboarding.revealed(GameState.session, "dig"):
				_open_build("", "ruins")
		_ when id.begins_with("plot:"):
			_open_build()
		"ward2", "ward3":
			if Onboarding.revealed(GameState.session, id):
				var w: WardOverlay = WardOverlay.new()
				w.ward = int(id.right(1))
				_push(w)
				camera.goal_focus = ThreeTerraceCitadel.places()[id]["at"]
				camera.goal_distance = 26.0
				camera.side_shift = -1.0
				w.closed.connect(func() -> void:
					camera.side_shift = 0.0
					_wide_shot())
		"synthesis":
			open_screen("synthesis")
		"promotion":
			open_screen("promotion")
		"memorial":
			open_screen("archive")


## A lantern on the plaza is one person. Touching it opens the page for the dead at their name.
func _remember(index: int) -> void:
	var a: ArchiveOverlay = ArchiveOverlay.new()
	a.lost = index
	_push(a)
	camera.side_shift = -1.0
	a.closed.connect(func() -> void: camera.side_shift = 0.0)


## The list stays on the left, their page opens on the right, and they stand in between.
func _meet_beside(id: String) -> void:
	var there: Dictionary = crowd.actors.get(id, {})
	if there.has("pos"):
		camera.goal_focus = there["pos"]
		camera.goal_distance = 20.0
	crowd.selected = id
	dossier.show_hero(id)


## Where something happened: the person it is about, or the building.
func look_at_event(about: String) -> void:
	var at: Vector3 = crowd.position_of(about) if crowd.actors.has(about) else ThreeTerraceCitadel.PADS[about]["at"] if ThreeTerraceCitadel.PADS.has(about) else Vector3.INF
	if at == Vector3.INF or at.y < -10.0:
		return
	_whole = false
	_ward = ThreeTerraceCitadel.terrace_of(at)
	camera.goal_focus = at
	camera.goal_distance = 20.0
	crowd.selected = about if crowd.actors.has(about) else ""


func _open_dossier(id: String) -> void:
	crowd.selected = id
	dossier.show_hero(id)
	hud.step_aside(true)
	camera.side_shift = 1.0


func _on_hold(at: Vector2) -> void:
	_held_at = at
	if _looking():
		return
	if arena != null:
		var foe: CombatUnit = arena.foe_at(at, ORDER_REACH) if rewatch == null and combat_hud.placing.is_empty() else null
		if foe != null:                          # held on an enemy: what they can do, not an order
			combat_hud.read_enemy(foe, at)
			return
		_begin_arrow(at)
	elif _in_base():
		_lifted = crowd.pick(camera, at, 38.0)
		if _lifted != "":
			crowd.lifted = _lifted
			hud.step_aside(true)             # stations lie under the buttons and the ward map
			# Step back until every station of all three wards is on the screen, whichever one they came from
			camera.goal_focus = ThreeTerraceCitadel.CARRY_FOCUS
			camera.goal_distance = maxf(camera.goal_distance, ThreeTerraceCitadel.CARRY_DISTANCE)
			_carry(at)
			Sound.play("tap")


## A finger that moves at once looks around. In a fight it gives an order if it started at the squad; from anywhere else an order
## begins with holding still for a moment.
func _on_swipe(from: Vector2, at: Vector2) -> void:
	if arena != null and rewatch == null and not _looking() and (not combat_hud.placing.is_empty() or arena.on_squad(from, ORDER_REACH)):
		_begin_arrow(from)
		_on_drag(at)
	elif arena != null or _in_base() or _looking():
		gestures.look_around()
		_on_pan(at - from)


func _begin_arrow(at: Vector2) -> void:
	if rewatch != null or arena.sim.outcome != "" or arena.sim.ctl.evac_called:
		return
	if not combat_hud.placing.is_empty():
		swipe.placing = combat_hud.placing
		arena.follow = false
		_on_drag(at)
		return
	if GameState.paused:
		combat_hud.flash_reason("Resume first")
		return
	var why: String = GameState.begin_aim()
	if why != "":
		combat_hud.flash_reason(why)
		return
	var p: Vector3 = _field_point(at)
	swipe.from_point = Vector2(p.x, p.z)
	swipe.to_point = swipe.from_point
	swipe.aiming = true
	arena.follow = false


func _on_drag(at: Vector2) -> void:
	if (rewatch != null or _looking() or _in_base() and _lifted == "") and at.distance_to(_held_at) > GestureReader.TAP_SLOP:
		gestures.look_around()                   # held on nobody: then it is only a slow drag
		_on_pan(at - _held_at)
		return
	if rewatch != null or _looking():
		return
	if arena != null:
		if swipe.aiming or not swipe.placing.is_empty():
			var p: Vector3 = _field_point(at)
			swipe.to_point = Vector2(p.x, p.z).clamp(Vector2(1, 1), arena.sim.bp.size - Vector2(1, 1))
			swipe.part = CombatRules.part_at(arena.sim, Vector2(p.x, p.z)) if swipe.aiming and arena.sim.mock_side != "monsters" else ""
	elif _lifted != "":
		_carry(at)


func _on_drop(at: Vector2) -> void:
	if rewatch != null or _looking():
		return
	if arena != null and combat_hud.reading != null:
		combat_hud.close_reading()
		return
	if arena != null:
		if not swipe.placing.is_empty():
			_on_drag(at)
			swipe.placing = {}
			arena.follow = true
			combat_hud.place(swipe.to_point)
		elif swipe.aiming:
			_on_drag(at)
			swipe.aiming = false
			arena.follow = true
			GameState.stop_slow()
			if swipe.from_point.distance_to(swipe.to_point) > 1.0:
				var r: Dictionary = GameState.issue_tactical_arrow(swipe.from_point, swipe.to_point, swipe.part)
				if not r["ok"]:
					combat_hud.flash_reason(r["reason"])
		return
	if at.distance_to(_held_at) < GestureReader.TAP_SLOP and Time.get_ticks_msec() - gestures.started_ms < SLOW_TAP_MS:
		var whom: String = _lifted               # a slow touch is still a touch
		_on_cancel()
		if whom != "":
			_open_dossier(whom)
		else:
			_on_tap(at)
		return
	if _lifted == "":
		return
	var id: String = _lifted
	var pad: String = _pad
	_on_cancel()
	match pad:
		"":
			pass
		"synthesis":
			_on_dossier_action("synthesis", id)
		"promotion":
			_on_dossier_action("promote", id)
		"plaza", "memorial":
			hud.say("Nobody works there, Master.")
		"gifts":
			open_room("gifts", id)
		"quarters":
			_on_dossier_action("terrace:3", id)
		_:
			var r: Dictionary = GameState.assign_hero_to_station(id, pad)
			if r["ok"]:
				hud.say("%s: %s." % [GameState.session.hero(id).given_name(), {"infirmary": "the cots", "barracks": "rest", "dig": "digging"}.get(pad, CitadelState.rows().get(pad, {}).get("name", pad))])
			else:
				hud.say(r["reason"] + ".", "bad")


func _on_cancel() -> void:
	if rewatch != null:
		return
	if arena != null:
		combat_hud.close_reading()
	if arena != null:
		swipe.placing = {}
		swipe.aiming = false
		arena.follow = true
		GameState.stop_slow()
		return
	if _lifted != "" and crowd != null:
		var a: Dictionary = crowd.actors.get(_lifted, {})
		if not a.is_empty():
			a["pos"] = crowd.lifted_at
			a["goal"] = ""
	if _lifted != "" and _in_base():
		hud.step_aside(dossier.hero_id != "")
		_wide_shot()
	_lifted = ""
	_pad = ""
	if crowd != null:
		crowd.lifted = ""
	if _pad_label != null:
		_pad_label.visible = false


func _on_pan(d: Vector2) -> void:
	var went: Vector3 = camera.pan_pixels(d, true)
	if _in_base() and not _whole:
		_ward = ThreeTerraceCitadel.terrace_of(camera.goal_focus)
	if arena != null:
		arena.pan_by(went)


func _on_fling(speed: Vector2) -> void:
	var was: Vector3 = camera.goal_focus
	camera.fling(speed)
	if arena != null:
		arena.pan_by(camera.goal_focus - was)
	elif _in_base() and not _whole:
		_ward = ThreeTerraceCitadel.terrace_of(camera.goal_focus)


## Where a finger touches the terraces: try the highest level first.
func _terrace_point(at: Vector2) -> Vector3:
	for ward: int in [2, 1, 0]:
		var p: Vector3 = camera.ground_point(at, ThreeTerraceCitadel.FLOOR[ward])
		if ThreeTerraceCitadel.on_ward(p, ward):
			return p
	return camera.ground_point(at, 0.0)


func _pad_at(at: Vector2) -> String:
	var p: Vector3 = _terrace_point(at)
	var best: String = ""
	var top: float = 1.0
	var near: float = maxf(1.0, camera.distance / 60.0)      # from far off a station is a smaller target, so it reaches further
	for id: String in ThreeTerraceCitadel.places():
		var pad: Dictionary = ThreeTerraceCitadel.places()[id]
		var d: float = Vector2(p.x - pad["at"].x, p.z - pad["at"].z).length() / (float(pad["radius"]) * near)
		if absf(p.y - pad["at"].y) < 0.5 and d < top:
			top = d
			best = id
	return best


func _carry(at: Vector2) -> void:
	_carried_to = at
	crowd.lifted_at = _terrace_point(at)
	_pad = _pad_at(at)
	_pad_label.visible = true
	_pad_label.text = {"": "", "infirmary": "Cots", "dig": "Dig"}.get(_pad, CitadelState.rows().get(_pad, {}).get("name", ""))
	_pad_label.reset_size()
	_pad_label.global_position = at + Vector2(-_pad_label.size.x / 2.0, -74)
