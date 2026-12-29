extends Node

signal view_changed(view: Dictionary, jumped: bool)
signal refused(reason: StringName)
signal closed

var my_seat := 0
var paused := false
var fresh := false
var mode := &"bots"
var level := &"medium"
var hints := false
var _host: MatchHost
var _client: RoomClient
var _seq := 0
var _recorded := ""
var _action_id := 0


func _process(_delta: float) -> void:
	if _host != null and not paused:
		_host.advance(Time.get_ticks_msec())


func is_active() -> bool:
	return _host != null or _client != null


func game() -> StringName:
	if _client != null:
		return StringName(_client.room["game"] as String)
	return &"" if _host == null else _host.config.game


func start(
	game_id: StringName, players: int, bot_level: StringName, with_hints: bool, seed_value: int = -1
) -> void:
	leave()
	mode = &"bots"
	my_seat = 0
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


func follow(client: RoomClient) -> void:
	leave()
	_client = client
	mode = &"online" if Lobby.is_online() else &"local"
	my_seat = client.my_seat()
	hints = false
	fresh = client.seq == 1
	_seq = client.seq


func receive() -> void:
	if _client == null:
		return
	var jumped := _client.seq != _seq + 1
	_seq = _client.seq
	if _client.view["over"]:
		_record_once()
	view_changed.emit(_client.view, jumped)


func rematch() -> void:
	start(_host.config.game, _host.config.players, level, hints)


func resume() -> bool:
	var saved := SavedMatch.read()
	if saved.is_empty():
		return false
	leave()
	mode = &"bots"
	my_seat = 0
	var details: Dictionary = saved["details"]
	level = details["level"]
	hints = details["hints"]
	fresh = false
	_host = saved["host"]
	_host.seats[my_seat].player_name = Settings.text(&"player_name")
	_connect_host()
	return true


func leave() -> void:
	paused = false
	if not is_active():
		return
	if _host != null:
		_host.stop()
	_host = null
	_client = null
	closed.emit()


func quit() -> void:
	leave()
	Lobby.leave()


func is_remote() -> bool:
	return _client != null


func seconds_left() -> int:
	return -1 if _client == null or _client.left_ms < 0 else ceili(_client.left_ms / 1000.0)


func view() -> Dictionary:
	if _client != null:
		return _client.view
	return _host.view_of(my_seat)


func seat_name(seat: int) -> String:
	return _client.seat(seat)["name"] if _client != null else _host.seats[seat].player_name


func is_bot(seat: int) -> bool:
	return _client.seat(seat)["bot"] if _client != null else _host.seats[seat].is_bot


func submit(action: Dictionary) -> void:
	if _client != null:
		_client.submit(action)
		return
	_action_id = _host.seq + 1
	_host.submit(my_seat, _action_id, action)


func _connect_host() -> void:
	_host.view_ready.connect(_on_view_ready)
	_host.rejected.connect(_on_rejected)
	_host.match_over.connect(_on_match_over)


func refuse(reason: StringName) -> void:
	refused.emit(reason)


func _on_view_ready(seat: int, _seq: int, view_data: Dictionary) -> void:
	if seat != my_seat:
		return
	if not _host.is_over():
		var error := SavedMatch.write(_host, {"mode": mode, "level": level, "hints": hints})
		if error != OK:
			push_error("Match not saved: %s" % error_string(error))
	view_changed.emit(view_data, false)


func _on_rejected(_seat: int, _id: int, reason: StringName) -> void:
	refused.emit(reason)


func _on_match_over(result: Dictionary) -> void:
	SavedMatch.clear()
	_record(result)


func _record_once() -> void:
	var key := "%s %d" % [_client.room["id"], _client.round_number]
	if key != _recorded:
		_recorded = key
		_record(_client.view["score"] as Dictionary)


func _record(result: Dictionary) -> void:
	var points: PackedInt32Array = result["points"]
	var winners: PackedInt32Array = result["winners"]
	var place := 1
	if not winners.has(my_seat):
		for seat in points.size():
			if seat != my_seat and (points[seat] > points[my_seat] or winners.has(seat)):
				place += 1
	var error := (
		HistoryStore
		. add(
			{
				"at": int(Time.get_unix_time_from_system()),
				"game": game(),
				"mode": mode,
				"place": place,
				"tied": winners.has(my_seat) and winners.size() > 1,
				"points": points[my_seat],
			}
		)
	)
	if error != OK:
		push_error("History not saved: %s" % error_string(error))
