extends OxScreen


func _init() -> void:
	super()
	game = Session.game()


func _build() -> void:
	var view := Session.view()
	var score: Dictionary = view["score"]
	var points: PackedInt32Array = score["points"]
	var winners: PackedInt32Array = score["winners"]
	var won := winners.has(Session.my_seat)
	var tied := won and Standing.is_tied(score)
	var title := "RESULT_LOST"
	var sound := &"lose"
	if tied:
		title = "RESULT_TIED"
		sound = &"chime"
	elif won:
		title = "RESULT_WON"
		sound = &"win"
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(OxIcon.create(&"crown", 90.0, &"gold" if won else &"mute"))
	body.add_child(OxLabel.create(title, &"OxHuge").centered())
	body.add_child(OxLabel.literal(_line(points[Session.my_seat]), &"OxMuted", true).centered())
	if score["tiebreak"]:
		body.add_child(OxLabel.create("TIEBREAK", &"OxMuted", true).centered())
	if score.has("note"):
		body.add_child(OxLabel.create(score["note"] as String, &"OxMuted", true).centered())
	var low: bool = score.get("low_wins", false)
	var order := Array(range(points.size()))
	order.sort_custom(
		func(a: int, b: int) -> bool:
			if winners.has(a) != winners.has(b):
				return winners.has(a)
			return points[a] < points[b] if low else points[a] > points[b]
	)
	var box := OxPanel.create()
	var teams := Standing.teams(score)
	var shown := {}
	for seat: int in order:
		if shown.has(teams[seat]):
			continue
		shown[teams[seat]] = true
		if box.content.get_child_count() > 0:
			box.content.add_child(HSeparator.new())
		box.content.add_child(_row(seat, score))
	body.add_child(box)
	footer.add_child(OxButton.create("REMATCH", _on_rematch, OxButton.Kind.PRIMARY))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	for option: Array in [["CHANGE_SETUP", _on_setup], ["HOME", _on_home]]:
		var button := OxButton.create(option[0] as String, option[1] as Callable)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	footer.add_child(row)
	if Session.is_remote():
		add_child(OxConnectionGuard.new())
	add_child(OxOutcome.create(won))
	OxMusic.play(TrackMap.outcome(won), true)
	OxSfx.play(sound)


func _row(seat: int, score: Dictionary) -> OxListRow:
	var player := _names(seat, Standing.teams(score))
	var parts: Array[String] = []
	var breakdown: Dictionary = score["breakdown"][seat]
	for part: String in breakdown:
		if breakdown[part] != 0:
			parts.append("%s %d" % [tr("PART_%s" % part.to_upper()), breakdown[part]])
	if score["tiebreak"]:
		parts.append("%s %d" % [tr("PART_MONOS"), score["monos"][seat]])
	var detail := tr("NO_POINTS") if parts.is_empty() else ", ".join(parts)
	var total := OxLabel.literal(str(score["points"][seat]), &"OxTitle")
	var winner: bool = (score["winners"] as PackedInt32Array).has(seat)
	if winner:
		total.theme_type_variation = &"OxGoldTitle"
	return OxListRow.create(
		OxAvatar.create(Session.seat_name(seat), Session.is_bot(seat)), player, detail, total
	)


func _names(seat: int, teams: PackedInt32Array) -> String:
	var names: Array[String] = []
	for other in teams.size():
		if teams[other] == teams[seat]:
			names.append(Session.seat_name(other))
	if names.size() == 1:
		return names[0]
	return tr("PAIR_NAMES").format({"first": names[0], "second": names[1]})


func _line(points: int) -> String:
	return tr("RESULT_POINTS").format({"points": points})


func handle_back() -> bool:
	_on_home()
	return true


func _on_rematch() -> void:
	if Session.is_remote():
		Lobby.client.set_ready(true)
		Router.open_lobby()
		return
	Session.rematch()
	Router.open_table()


func _on_setup() -> void:
	if Session.is_remote():
		Router.open_lobby()
		return
	Router.game = game
	Session.leave()
	Router.reset(&"home")
	Router.go(&"setup")


func _on_home() -> void:
	Session.quit()
	Router.reset(&"home")
