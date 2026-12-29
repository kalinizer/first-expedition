class_name WardOverlay extends SidePanel
## The broken stairs to a ward: what clearing them takes, what is missing, and once it has begun who is at it.

var ward: int = 2

const GIVES: Dictionary = {
	2: "Six beds, rest +10%, loyalty +1 every two days, 10 Gold a day each. Four plots, for the Workshop and the Altar of Composition too.",
	3: "Rooms for the Vanguard Quarters, rest +20%, loyalty +2 a day, 30 Gold a day each. Four plots, for what belongs on the keep.",
}

var _said: Label


func _ready() -> void:
	setup(Wards.row(ward)["name"], "shovel", 0.36)
	panel.anchor_bottom = 0.86
	_said = UiKit.para("", 15, UiKit.GOLD)
	_refresh()


func _refresh() -> void:
	UiKit.clear(body)
	for c: Node in foot.get_children():
		foot.remove_child(c)
		if c != _said:
			c.queue_free()
	var s: GameSession = GameState.session
	var row: Dictionary = Wards.row(ward)
	match Wards.state(s.citadel, ward):
		Wards.LOCKED_RUIN:
			body.add_child(UiKit.para("The way up has come down. Nobody has been there since.", 15))
			for n: Dictionary in Wards.needs(s, ward):
				body.add_child(_need({"level": "Base level", "gold": "Gold", "scrap": "Scrap"}[n["what"]], "%s / %s" % [UiKit.commas(n["have"]), UiKit.commas(n["need"])], n["ok"]))
			body.add_child(_need("Work", "%d hours" % int(row["hours"]), true))
			body.add_child(UiKit.para(GIVES[ward], 15, UiKit.SOFT))
			var why: String = Wards.problem(s, ward)
			var go: Button = UiKit.button(row["action"], "main", func() -> void:
				var r: Dictionary = GameState.restore_ward(ward)
				_said.text = "" if r["ok"] else str(r["reason"]) + "."
				if r["ok"]:
					Sound.play("block", -6.0)
				_refresh())
			go.disabled = why != ""
			go.custom_minimum_size.y = 48
			if why != "":
				foot.add_child(UiKit.para(why + ".", 15, UiKit.GOLD))
			foot.add_child(go)
		Wards.RESTORING:
			var done: float = Wards.progress(s.citadel, ward) * 100.0
			body.add_child(Meter.make("Cleared", done, 100, UiKit.GOLD, "%d%%" % int(done)))
			var left: int = ceili(float(row["hours"]) - float(s.citadel.wards[str(ward)]["hours"]))
			var crew: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.station == "dig")
			body.add_child(UiKit.para("%d hours of work left%s." % [left, ", about %d with these %d" % [ceili(float(left) / crew.size()), crew.size()] if crew.size() > 1 else ""], 15))
			for h: HeroData in crew:
				body.add_child(PersonRow.make(h, false, func() -> void:
					GameState.assign_hero_to_station(h.hero_id, "barracks")
					_refresh(), "Press to call back", UiKit.FAINT))
			if crew.size() < GameSession.DIG_SLOTS:
				var send: Button = UiKit.button("Send someone", "main", _send, "shovel")
				send.custom_minimum_size.y = 48
				send.disabled = _free(s).is_empty()
				foot.add_child(send)
		_:
			body.add_child(UiKit.para("The stairs hold. Anybody can go up.", 15, UiKit.GOLD))
	foot.add_child(_said)
	_said.visible = _said.text != ""


static func _need(what: String, have: String, ok: bool) -> Control:
	return UiKit.row([UiKit.grow(UiKit.label(what, 15, UiKit.SOFT)), UiKit.label(have, 15, UiKit.TEXT if ok else UiKit.RED, "mono")], 8)


## Whoever could go: nobody hurt, nobody with work of their own, the least tired first.
static func _free(s: GameSession) -> Array:
	var out: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.station in ["yard", "barracks"] and h.persistent_injuries.is_empty() and not (s.raid != null and s.raid_squad.has(h.hero_id)))
	out.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.fatigue < b.fatigue)
	return out


func _send() -> void:
	var r: Dictionary = GameSession.no("Nobody is free")
	for h: HeroData in _free(GameState.session):
		r = GameState.assign_hero_to_station(h.hero_id, "dig")
		if r["ok"]:
			break
	_said.text = "" if r["ok"] else str(r["reason"]) + "."
	_refresh()
