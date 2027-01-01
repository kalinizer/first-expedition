class_name LandOverlay extends SidePanel
## Land outside the wall: where the next piece is taken in, who is at it, and what is made of it. The ground that is to be
## cleared is here too, because the same people do it. See Outland and Garden.to_clear.

signal looked_at(at: Vector3)
signal changed

var citadel: ThreeTerraceCitadel
var way: int = -1                           # the side that is looked at
var _said: Label
var _shape: MeshInstance3D
var _mesh: ImmediateMesh = ImmediateMesh.new()


static func make(of: ThreeTerraceCitadel) -> LandOverlay:
	var o: LandOverlay = LandOverlay.new()
	o.citadel = of
	return o


func _ready() -> void:
	setup("Which land next?", "shovel", 0.38)
	_said = UiKit.para("", 15, UiKit.GOLD)
	_shape = MeshInstance3D.new()
	_shape.mesh = _mesh
	_shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shape.material_override = LiftedHouses._paint(true)
	citadel.get_parent().add_child(_shape)
	_refresh()


func _exit_tree() -> void:
	if is_instance_valid(_shape):
		_shape.queue_free()


func _refresh() -> void:
	UiKit.clear(body)
	for c: Node in foot.get_children():
		foot.remove_child(c)
		if c != _said:
			c.queue_free()
	_mesh.clear_surfaces()
	var s: GameSession = GameState.session
	var at: Dictionary = Outland.site(s.citadel)
	var marks: int = Garden.marks(s.citadel)
	if not at.is_empty():
		var need: float = Outland.hours(s.citadel, at)
		body.add_child(UiKit.para("The new wall goes round a piece of ground %s." % Outland.where(at["way"]).to_lower(), 15))
		body.add_child(Meter.make("Done", float(at["hours"]) / need * 100.0, 100, UiKit.GOLD, "%d%%" % int(float(at["hours"]) / need * 100.0)))
		looked_at.emit(OutlandBuilder.dig_at(at["way"]))      # its stakes show where
		_crew(s, ceili(need - float(at["hours"])))
	elif marks > 0:
		body.add_child(UiKit.para("%s to be cleared. Whatever grows or lies there goes." % ("One spot is" if marks == 1 else "%d spots are" % marks), 15))
		_crew(s, ceili(marks * float(Garden.table()["clear"]["hours"]) - s.citadel.cleared_hours))
	for i: int in s.citadel.land.size():
		if s.citadel.land[i]["done"]:
			_piece(s, i)
	if at.is_empty():
		_next_piece(s)
	foot.add_child(_said)
	_said.visible = _said.text != ""


## The next piece: which side, what it costs, and what is in the way of it.
func _next_piece(s: GameSession) -> void:
	var why: String = Outland.problem(s)
	var sides: Array[int] = Outland.sides(s.citadel)
	body.add_child(UiKit.section("Another piece" if not s.citadel.land.is_empty() else "Outside the wall"))
	if s.citadel.land.size() >= Outland.allowed(s) or sides.is_empty() or not HomeDimension.planned(s.citadel.dimension):
		body.add_child(UiKit.para(why + ".", 15, UiKit.SOFT))
		return
	body.add_child(UiKit.para("The wall is moved out and the ground behind it is the base's for good. Build on it, lay it out, or make a field of it.", 15, UiKit.SOFT))
	if not sides.has(way):
		way = -1
	var shelf: HFlowContainer = HFlowContainer.new()
	shelf.add_theme_constant_override("h_separation", 4)
	for w: int in sides:
		shelf.add_child(UiKit.tab(Outland.where(w), w == way, func() -> void:
			way = w
			_refresh()))
	body.add_child(shelf)
	var cost: int = Outland.price(s.citadel)
	body.add_child(WardOverlay._need("Gold", "%s / %s" % [UiKit.commas(s.citadel.gold), UiKit.commas(cost)], s.citadel.gold >= cost))
	body.add_child(WardOverlay._need("Work", "%d hours" % int(Outland.table()["hours"][s.citadel.land.size()]), true))
	if way >= 0:
		_look(way)
	var go: Button = UiKit.button("Move the wall out", "main" if Garden.marks(s.citadel) == 0 else "", func() -> void: _told(GameState.take_land(way), "block"))
	go.disabled = why != "" or way < 0
	go.custom_minimum_size.y = 48
	if why != "":
		foot.add_child(UiKit.para(why + ".", 15, UiKit.GOLD))
	elif way < 0:
		foot.add_child(UiKit.para("Choose a side first.", 15, UiKit.SOFT))
	foot.add_child(go)


## One piece that was won, and what can be made of it.
func _piece(s: GameSession, i: int) -> void:
	var l: Dictionary = s.citadel.land[i]
	body.add_child(UiKit.section(Outland.where(l["way"])))
	if l["use"] != "":
		var row: Dictionary = Outland.uses()[l["use"]]
		body.add_child(UiKit.named(str(row["name"]), 18))
		body.add_child(UiKit.para(row["text"], 15, UiKit.SOFT))
		body.add_child(UiKit.button("Make it open ground again", "", func() -> void: _told(GameState.use_land(i, "open"), "tap")))
		return
	body.add_child(UiKit.para("Open ground.", 15, UiKit.SOFT))
	for use: String in Outland.offers(s.citadel):
		var row: Dictionary = Outland.uses()[use]
		var why: String = Outland.use_problem(s, i, use)
		var b: Button = UiKit.button("%s, %d Gold" % [row["name"], int(row["gold"])], "", func() -> void: _told(GameState.use_land(i, use), "block"))
		b.disabled = why != ""
		body.add_child(b)
		body.add_child(UiKit.para(row["text"] if why == "" else why + ".", 13, UiKit.SOFT if why == "" else UiKit.GOLD))


func _crew(s: GameSession, left: int) -> void:
	var crew: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.station == "dig")
	body.add_child(UiKit.para("%d hours of work left%s." % [left, ", about %d with these %d" % [ceili(float(left) / crew.size()), crew.size()] if crew.size() > 1 else "" if crew.size() == 1 else ", and nobody is at it"], 15))
	for h: HeroData in crew:
		body.add_child(PersonRow.make(h, false, func() -> void: _told(GameState.assign_hero_to_station(h.hero_id, "barracks"), "tap"), "Press to call back", UiKit.FAINT))
	if crew.size() < GameSession.DIG_SLOTS:
		var send: Button = UiKit.button("Send someone", "main", _send, "shovel")
		send.custom_minimum_size.y = 48
		send.disabled = WardOverlay._free(s).is_empty()
		foot.add_child(send)


func _send() -> void:
	var r: Dictionary = GameSession.no("Nobody is free")
	for h: HeroData in WardOverlay._free(GameState.session):
		r = GameState.assign_hero_to_station(h.hero_id, "dig")
		if r["ok"]:
			break
	_told(r, "tap")


func _told(r: Dictionary, sound: String) -> void:
	_said.text = "" if r["ok"] else str(r["reason"]) + "."
	Sound.play(sound if r["ok"] else "refuse", -6.0)
	if r["ok"]:
		changed.emit()
	_refresh()


## Shows the piece on the ground and turns the view to it.
func _look(to: int) -> void:
	var middle: Vector2 = Vector2(ThreeTerraceCitadel.SEED_RING[0].x, ThreeTerraceCitadel.SEED_RING[0].y)
	var line: PackedVector2Array = ThreeTerraceCitadel.SEED_OUTLINE[0]
	if line.is_empty():
		return
	var y: float = ThreeTerraceCitadel.FLOOR[0] + 0.12
	var at: PackedVector2Array = Outland.piece(line, middle, to)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in Geometry2D.triangulate_polygon(at):
		_mesh.surface_set_color(Color(LiftedHouses.STILL, 0.3))
		_mesh.surface_add_vertex(Vector3(at[i].x, y, at[i].y))
	_mesh.surface_end()
	looked_at.emit(Vector3(line[to].x, 0, line[to].y))
