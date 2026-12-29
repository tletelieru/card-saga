class_name OxTableScreen
extends OxScreen

const SIDE_WIDTH := 310.0
const ACTIONS_WIDTH := 460.0
const STATUS_LINES := 2
const RECENT := 4
const RESULT_WAIT := 0.8

var view: Dictionary = {}
var header := OxMatchHeader.new()
var hand := OxHand.new()
var hand_row := HBoxContainer.new()
var area: Control
var actions := HBoxContainer.new()
var layer := Control.new()
var _split := HBoxContainer.new()
var _main := VBoxContainer.new()
var _opponents := HBoxContainer.new()
var _badges: Dictionary[int, OxSeatBadge] = {}
var _status := OxLabel.literal("", &"OxGold", true).centered()
var _side := OxPanel.create()
var _side_scores := MarginContainer.new()
var _recent := VBoxContainer.new()
var _queue: Array[Dictionary] = []
var _busy := false
var _status_text := ""
var _timed := false
var _away: OxAwayBanner
var _round_dialog: OxDialog
var _sent := false


func _build() -> void:
	full_width = true
	fix_body()
	view = Session.view()
	area = _build_area()
	area.clip_contents = false
	_build_layout()
	add_child(layer)
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.exit_pressed.connect(ask_exit)
	header.scores_pressed.connect(_show_scores)
	hand.card_selected.connect(_on_card_selected)
	hand.card_confirmed.connect(_on_card_confirmed)
	Session.view_changed.connect(_on_view_changed)
	Session.refused.connect(_on_refused)
	Session.closed.connect(_on_closed, CONNECT_ONE_SHOT)
	Lobby.room_changed.connect(_on_room_changed)
	OxMusic.play(TrackMap.track(game, _music_part(view)))
	if Session.is_remote():
		_away = OxAwayBanner.new()
		_away.over = area
		add_child(_away)
		add_child(OxConnectionGuard.new())
	_open.call_deferred()


func _build_area() -> Control:
	return Control.new()


func _pile_beside_hand() -> OxPile:
	return null


func _build_actions() -> void:
	pass


func _music_part(_view: Dictionary) -> StringName:
	return &"match"


func _sorter() -> Callable:
	return func(a: int, b: int) -> bool: return a < b


func _deal_packets() -> PackedInt32Array:
	return []


func _table_deck() -> OxDeckPile:
	return null


func _table_cards(_dealt: Dictionary) -> PackedInt32Array:
	return []


func _deal_table(_cards_to_deal: PackedInt32Array) -> void:
	pass


func _play_change(_before: Dictionary, _after: Dictionary) -> void:
	pass


func _render() -> void:
	pass


func _seat_detail(_seat: int) -> String:
	return ""


func _turn_text() -> String:
	return tr("YOUR_TURN")


func _score_rows() -> Array[Array]:
	return []


func _score_head() -> Array[String]:
	return []


func _score_note() -> String:
	return ""


func _score_extra(_content: VBoxContainer) -> void:
	pass


func _highlighted_row(rows: Array[Array]) -> int:
	for index in rows.size():
		if rows[index][0] == tr("YOU"):
			return index
	return -1


func _round_title() -> String:
	return ""


func _round_content() -> Control:
	return Control.new()


func _won_round() -> bool:
	return false


func _shows_last_round() -> bool:
	return false


func _clear_area() -> void:
	pass


func _update_actions() -> void:
	pass


func _recent_plays() -> Array[String]:
	return []


func _on_card_selected(_card: int) -> void:
	pass


func _on_card_confirmed(_card: int) -> void:
	pass


func _on_refused(reason: StringName) -> void:
	_sent = false
	_update_actions()
	set_status(tr("TOO_LATE" if reason == &"stale" else "NOT_ALLOWED"), true)


func handle_back() -> bool:
	if super():
		return true
	ask_exit()
	return true


func my_turn() -> bool:
	return is_open() and view["turn"] == Session.my_seat


func is_open() -> bool:
	return not (_busy or _sent or view["over"] or view.get("round_over", false))


func submit(action: Dictionary) -> void:
	_sent = true
	Session.submit(action)


func seat_name(seat: int) -> String:
	return tr("YOU") if seat == Session.my_seat else Session.seat_name(seat)


func seat_rect(seat: int) -> Rect2:
	if seat == Session.my_seat:
		return hand.middle_rect(OxCard.SMALL)
	return _badges[seat].card_rect()


func take_from(seat: int, card: int) -> Rect2:
	if seat != Session.my_seat:
		var from := _badges[seat].card_rect()
		_badges[seat].drop_card()
		return from
	var place := hand.card_rect(card)
	var rest := hand.cards().duplicate()
	rest.remove_at(rest.find(card))
	hand.set_cards(rest, _sorter())
	return place


func _deal_place(seat: int, index: int) -> Rect2:
	var total := _cards_each()
	if seat == Session.my_seat:
		return hand.slot_rect(index, total)
	return _badges[seat].slot_rect(index, total)


func _expect(count: int) -> void:
	hand.expected = count
	for seat in _badges:
		_badges[seat].expect(count)


func set_status(text: String, wrong: bool = false) -> void:
	_timed = false
	_status_text = text
	_status.text = text
	_status.theme_type_variation = &"OxBad" if wrong else &"OxGold"


func add_action(key: String, action: Callable) -> OxButton:
	var button := OxButton.create(key, action)
	button.theme_type_variation = &"OxAction"
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(button)
	return button


func ask_exit() -> void:
	var leave := OxButton.create("EXIT", Callable(), OxButton.Kind.PRIMARY)
	leave.name = "leave"
	var stay := OxButton.create("KEEP_PLAYING")
	stay.name = "stay"
	var dialog := OxDialog.create("EXIT_TITLE", _exit_text(), [stay, leave])
	dialog.action.connect(
		func(id: StringName) -> void:
			if id == &"leave":
				Session.quit()
				Router.reset(&"home")
	)
	add_child(dialog)


func _exit_text() -> String:
	if not Session.is_remote():
		return "EXIT_BODY"
	return "EXIT_BODY_CREATOR" if Lobby.is_host() else "EXIT_BODY_GUEST"


func show_panel(title: String, content: Control) -> void:
	var close := OxButton.create("CLOSE")
	close.name = "close"
	add_child(OxDialog.with_content(title, content, [close]))


func _build_layout() -> void:
	_split.add_theme_constant_override(&"separation", 18)
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main.add_theme_constant_override(&"separation", 6)
	_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opponents.add_theme_constant_override(&"separation", 6)
	var players: int = view["players"]
	for offset in range(players - 1, 0, -1):
		var seat := (Session.my_seat + offset) % players
		var badge := OxSeatBadge.for_player(Session.seat_name(seat))
		_badges[seat] = badge
		_opponents.add_child(badge)
	actions.add_theme_constant_override(&"separation", 6)
	_build_actions()
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.max_lines_visible = STATUS_LINES
	_build_hand_row()
	for part: Control in [header, _opponents, area, actions, _status, hand_row]:
		_main.add_child(part)
	_side.size_flags_horizontal = Control.SIZE_FILL
	_side.custom_minimum_size.x = SIDE_WIDTH
	_side.content.add_child(_side_scores)
	_side.content.add_child(OxLabel.create("RECENT_PLAYS", &"OxMuted"))
	_recent.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.content.add_child(_recent)
	_side.content.add_child(OxButton.create("EXIT", ask_exit))
	_split.add_child(_main)
	_split.add_child(_side)
	body.add_child(_split)


func _build_hand_row() -> void:
	hand_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_row.add_theme_constant_override(&"separation", 6)
	hand_row.add_child(hand)
	var pile := _pile_beside_hand()
	if pile == null:
		return
	var place := OxPileRow.create([pile])
	place.size_flags_horizontal = Control.SIZE_FILL
	place.custom_minimum_size.x = OxPile.WIDTH
	hand_row.add_child(place)


func _resized() -> void:
	var wide := is_wide()
	_side.visible = wide
	header.show_buttons(not wide)
	var home: Control = _side.content if wide else _main
	if header.get_parent() != home:
		header.reparent(home, false)
		home.move_child(header, 0)
	actions.custom_minimum_size.x = ACTIONS_WIDTH if wide else 0.0
	actions.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_EXPAND_FILL
	var line := _status.get_theme_font(&"font").get_height(
		_status.get_theme_font_size(&"font_size")
	)
	_status.custom_minimum_size.y = ceilf(line) * (1 if wide else STATUS_LINES)
	hand.reserve(_most_cards(), wide)


func _most_cards() -> int:
	return _cards_each()


func _cards_each() -> int:
	var total := 0
	for packet in _deal_packets():
		total += packet
	return total


func _open() -> void:
	if Session.fresh:
		Session.fresh = false
		await _deal(view)
		if not Session.is_active():
			return
	_refresh()
	if not _queue.is_empty():
		_drain()
	elif view.get("round_over", false):
		_show_round()


func _deal(dealt: Dictionary) -> void:
	_set_busy(true)
	var dealer: int = dealt["dealer"]
	var dealing_key := "DEALING_YOU" if dealer == Session.my_seat else "DEALING"
	set_status(tr(dealing_key).format({"name": seat_name(dealer)}))
	for seat in _badges:
		_badges[seat].set_count(0)
	_expect(_cards_each())
	var on_table := _table_cards(dealt)
	var fixed := _table_deck()
	var deck := _passing_deck() if fixed == null else fixed
	var hands := _cards_each() * (dealt["players"] as int)
	deck.count = dealt.get("deck_count", 0) + hands + on_table.size()
	await get_tree().process_frame
	var dealing := OxDealAnimation.new()
	add_child(dealing)
	var mine: PackedInt32Array = dealt["hand"]
	dealing.landed.connect(
		func(seat: int, count: int) -> void:
			if seat == Session.my_seat:
				hand.set_cards(mine.slice(0, count), _sorter())
			else:
				_badges[seat].set_count(count)
	)
	var players: int = dealt["players"]
	await dealing.run(dealt["leader"] as int, _deal_packets(), players, _deal_place, deck)
	dealing.queue_free()
	_expect(0)
	hand.sort(_sorter())
	await _deal_table(on_table)
	if fixed == null:
		deck.queue_free()
		area.modulate.a = 1.0
	_set_busy(false)


func _passing_deck() -> OxDeckPile:
	var deck := OxDeckPile.new()
	layer.add_child(deck)
	area.modulate.a = 0.0
	deck.fit(area.size.y)
	deck.size = deck.custom_minimum_size
	deck.global_position = (area.get_global_rect().get_center() - deck.size / 2.0).round()
	return deck


func _set_busy(busy: bool) -> void:
	_busy = busy
	Session.paused = busy


func _on_closed() -> void:
	_queue.clear()
	Session.view_changed.disconnect(_on_view_changed)
	Session.refused.disconnect(_on_refused)
	Lobby.room_changed.disconnect(_on_room_changed)


func _on_view_changed(next: Dictionary, jumped: bool) -> void:
	if jumped:
		_queue.clear()
	_queue.append({"view": next, "jumped": jumped})
	if not _busy:
		_drain()


func _drain() -> void:
	_set_busy(true)
	while not _queue.is_empty():
		var change: Dictionary = _queue.pop_front()
		var next: Dictionary = change["view"]
		_sent = false
		if change["jumped"]:
			_close_round()
		elif next.get("round", 1) != view.get("round", 1):
			await _start_round(next)
		elif not view.get("round_over", false):
			await _play_change(view, next)
			if not OxMotion.reduced:
				await OxMotion.pause(self, OxMotion.SETTLE)
		if not Session.is_active():
			return
		view = next
		_refresh()
	_set_busy(false)
	_refresh()
	if view["over"]:
		await OxMotion.pause(self, RESULT_WAIT)
		if not Session.is_active():
			return
		if _shows_last_round():
			_show_last_round()
		else:
			Router.reset(&"result")
	elif view.get("round_over", false):
		_show_round()
	elif my_turn():
		OxSfx.buzz(OxSfx.TURN_MS)


func _start_round(next: Dictionary) -> void:
	_close_round()
	_clear_area()
	OxMusic.play(TrackMap.track(game, _music_part(next)), true)
	hand.set_cards(PackedInt32Array(), _sorter())
	await _deal(next)


func _close_round() -> void:
	if is_instance_valid(_round_dialog):
		_round_dialog.queue_free()
	_round_dialog = null


func _show_round() -> void:
	if not (view["waiting"] as PackedInt32Array).has(Session.my_seat):
		_close_round()
		return
	if is_instance_valid(_round_dialog):
		return
	_open_round("NEXT_ROUND", func() -> void: Session.submit({"type": MatchHost.NEXT}))


func _show_last_round() -> void:
	_open_round("SEE_RESULT", func() -> void: Router.reset(&"result"))


func _open_round(key: String, continued: Callable) -> void:
	var next := OxButton.create(key, Callable(), OxButton.Kind.PRIMARY)
	next.name = "next"
	_round_dialog = OxDialog.with_content(_round_title(), _round_content(), [next])
	_round_dialog.locked = true
	_round_dialog.action.connect(func(_id: StringName) -> void: continued.call())
	add_child(_round_dialog)
	var won := _won_round()
	_round_dialog.show_outcome(won)
	OxSfx.play(&"win" if won else &"lose")
	OxMusic.play(TrackMap.outcome(won), true)


func _waiting_text() -> String:
	var names: Array[String] = []
	for seat: int in view["waiting"]:
		if seat != Session.my_seat:
			names.append(seat_name(seat))
	return "" if names.is_empty() else tr("WAITING_FOR").format({"names": ", ".join(names)})


func _refresh() -> void:
	var counts: PackedInt32Array = view["hand_counts"]
	var playing: bool = not (view["over"] or view.get("round_over", false))
	for seat in _badges:
		_badges[seat].highlighted = playing and view["turn"] == seat
		_badges[seat].set_count(counts[seat])
		_badges[seat].set_detail(_seat_detail(seat) if _is_near(seat) else tr("NO_SIGNAL"))
	hand.set_cards(view["hand"] as PackedInt32Array, _sorter())
	if not playing:
		set_status("" if view["over"] else _waiting_text())
	elif view["turn"] == Session.my_seat:
		set_status(_turn_text())
		_timed = true
	else:
		set_status(tr("TURN_OF").format({"name": seat_name(view["turn"] as int)}))
		_timed = true
	_show_time()
	if playing:
		OxMusic.play(TrackMap.track(game, _music_part(view)))
	_render()
	_fill_side()


func _process(_delta: float) -> void:
	_show_time()


func _show_time() -> void:
	var seconds := Session.seconds_left() if _timed else -1
	if seconds >= 0:
		_status.text = tr("WITH_TIME").format({"text": _status_text, "seconds": seconds})


func _is_near(seat: int) -> bool:
	return not Session.is_remote() or Lobby.client.seat(seat)["online"]


func _on_room_changed() -> void:
	for seat in _badges:
		_badges[seat].set_detail(_seat_detail(seat) if _is_near(seat) else tr("NO_SIGNAL"))


func _fill_side() -> void:
	for box: Control in [_side_scores, _recent]:
		for child in box.get_children():
			child.queue_free()
	_side_scores.add_child(_score_table())
	for text in _recent_plays():
		_recent.add_child(OxLabel.literal(text, &"", true))


func _score_table() -> OxScoreTable:
	var rows := _score_rows()
	return OxScoreTable.create(_score_head(), rows, _highlighted_row(rows))


func _show_scores() -> void:
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", Tokens.GAP)
	content.add_child(_score_table())
	var note := _score_note()
	if not note.is_empty():
		content.add_child(OxLabel.literal(note, &"OxMuted", true))
	_score_extra(content)
	show_panel("SCORES", content)
