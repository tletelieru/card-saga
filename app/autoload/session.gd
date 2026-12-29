extends Node

signal view_changed(view: Dictionary)
signal refused(reason: StringName)
signal closed

const MY_SEAT := 0

var paused := false
var fresh := false
var mode := &"bots"
var level := &"medium"
var hints := false
var _host: MatchHost
var _action_id := 0


func _process(_delta: float) -> void:
	if _host != null and not paused:
		_host.advance(Time.get_ticks_msec())


func is_active() -> bool:
	return _host != null


func game() -> StringName:
	return &"" if _host == null else _host.config.game


func start(
	game_id: StringName, players: int, bot_level: StringName, with_hints: bool, seed_value: int = -1
) -> void:
	leave()
	level = bot_level
	hints = with_hints and bot_level == &"easy"
	fresh = true
	var seats: Array[Seat] = [Seat.person(Settings.text(&"player_name"))]
	for index in range(1, players):
		seats.append(Seat.bot(tr("BOT_NAME").format({"number": index}), bot_level))
	_host = MatchHost.new()
	_connect_host()
	_host.start(
		MatchConfig.create(game_id, players), seats, randi() if seed_value < 0 else seed_value
	)


func rematch() -> void:
	start(_host.config.game, _host.config.players, level, hints)


func resume() -> bool:
	var saved := SavedMatch.read()
	if saved.is_empty():
		return false
	leave()
	var details: Dictionary = saved["details"]
	level = details["level"]
	hints = details["hints"]
	fresh = false
	_host = saved["host"]
	_host.seats[MY_SEAT].player_name = Settings.text(&"player_name")
	_connect_host()
	return true


func leave() -> void:
	paused = false
	if _host == null:
		return
	_host.stop()
	_host = null
	closed.emit()


func view() -> Dictionary:
	return _host.view_of(MY_SEAT)


func seat_name(seat: int) -> String:
	return _host.seats[seat].player_name


func is_bot(seat: int) -> bool:
	return _host.seats[seat].is_bot


func submit(action: Dictionary) -> void:
	_action_id = _host.seq + 1
	_host.submit(MY_SEAT, _action_id, action)


func _connect_host() -> void:
	_host.view_ready.connect(_on_view_ready)
	_host.rejected.connect(_on_rejected)
	_host.match_over.connect(_on_match_over)


func _on_view_ready(seat: int, _seq: int, view_data: Dictionary) -> void:
	if seat != MY_SEAT:
		return
	if not _host.is_over():
		var error := SavedMatch.write(_host, {"level": level, "hints": hints})
		if error != OK:
			push_error("Match not saved: %s" % error_string(error))
	view_changed.emit(view_data)


func _on_rejected(_seat: int, _id: int, reason: StringName) -> void:
	refused.emit(reason)


func _on_match_over(result: Dictionary) -> void:
	SavedMatch.clear()
	var points: PackedInt32Array = result["points"]
	var winners: PackedInt32Array = result["winners"]
	var place := 1
	if not winners.has(MY_SEAT):
		for seat in points.size():
			if seat != MY_SEAT and (points[seat] > points[MY_SEAT] or winners.has(seat)):
				place += 1
	var error := (
		HistoryStore
		. add(
			{
				"at": int(Time.get_unix_time_from_system()),
				"game": game(),
				"mode": mode,
				"place": place,
				"tied": winners.has(MY_SEAT) and winners.size() > 1,
				"points": points[MY_SEAT],
			}
		)
	)
	if error != OK:
		push_error("History not saved: %s" % error_string(error))
