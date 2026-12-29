class_name MatchHost
extends RefCounted

signal view_ready(seat: int, seq: int, view: Dictionary)
signal rejected(seat: int, action_id: int, reason: StringName)
signal match_over(result: Dictionary)

const VERSION := 1
const BUDGETS_MS: Dictionary[StringName, int] = {&"easy": 20, &"medium": 100, &"hard": 600}
const DEFAULT_BOT_DELAY_MS := 700

var bot_delay_ms := DEFAULT_BOT_DELAY_MS
var seq := 0
var seats: Array[Seat] = []
var config: MatchConfig
var _module: GameModule
var _state: GameState
var _bot_rng: Rng
var _replaced: Dictionary[int, Seat] = {}
var _covered: Dictionary[int, StringName] = {}
var _last_ids: Dictionary[int, int] = {}
var _runner := BotRunner.new()
var _bot_seat := -1
var _bot_since := -1


func start(match_config: MatchConfig, match_seats: Array[Seat], seed_value: int) -> void:
	assert(match_seats.size() == match_config.players)
	config = match_config
	seats = match_seats
	_module = GameRegistry.module(config.game)
	_state = _module.create_match(config, seed_value)
	_bot_rng = Rng.new(hash([seed_value, "bots"]))
	_publish()


func submit(seat: int, action_id: int, action: Dictionary) -> void:
	if action_id <= _last_ids.get(seat, 0):
		return
	if seat < 0 or seat >= seats.size() or seats[seat].is_bot:
		rejected.emit(seat, action_id, &"not_seated")
		return
	var reason := _refusal(seat, action)
	if reason != &"":
		rejected.emit(seat, action_id, reason)
		return
	_last_ids[seat] = action_id
	_apply(seat, action)


func advance(now_ms: int) -> void:
	if _state == null or _state.is_over():
		return
	if _bot_seat < 0:
		_begin_bot(now_ms)
		return
	if not _runner.poll() or now_ms - _bot_since < bot_delay_ms:
		return
	var seat := _bot_seat
	var action := _runner.take()
	_bot_seat = -1
	_apply(seat, action)


func replace_with_bot(seat: int, level: StringName) -> void:
	if seats[seat].is_bot:
		return
	_replaced[seat] = seats[seat]
	seats[seat] = Seat.bot(seats[seat].player_name, level)


func play_for(seat: int, level: StringName) -> void:
	if not seats[seat].is_bot and seat in acting_seats():
		_covered[seat] = level


func restore_player(seat: int) -> void:
	if not _replaced.has(seat):
		return
	seats[seat] = _replaced[seat]
	_replaced.erase(seat)
	if _bot_seat == seat:
		_stop_bot()


func acting_seats() -> PackedInt32Array:
	return _module.acting_seats(_state)


func view_of(seat: int) -> Dictionary:
	return _module.view_for(_state, seat)


func publish() -> void:
	_publish()


func legal_actions(seat: int) -> Array[Dictionary]:
	return _module.legal_actions(_state, seat)


func is_over() -> bool:
	return _state.is_over()


func stop() -> void:
	_stop_bot()


func snapshot() -> Dictionary:
	var replaced := {}
	for seat in _replaced:
		replaced[seat] = _replaced[seat].to_data()
	return {
		"version": VERSION,
		"seq": seq,
		"config": config.to_data(),
		"seats": seats.map(func(seat: Seat) -> Dictionary: return seat.to_data()),
		"replaced": replaced,
		"bot_rng": _bot_rng.state,
		"state": _state.to_data(),
	}


static func restore(data: Dictionary) -> MatchHost:
	if data.get("version") != VERSION:
		return null
	var host := MatchHost.new()
	host.config = MatchConfig.from_data(data["config"] as Dictionary)
	if not GameRegistry.has(host.config.game):
		return null
	host.seq = data["seq"]
	for seat: Dictionary in data["seats"]:
		host.seats.append(Seat.from_data(seat))
	var replaced: Dictionary = data["replaced"]
	for seat: int in replaced:
		host._replaced[seat] = Seat.from_data(replaced[seat] as Dictionary)
	host._bot_rng = Rng.new(data["bot_rng"] as int)
	host._module = GameRegistry.module(host.config.game)
	host._state = host._module.load_state(data["state"] as Dictionary)
	return host


func _refusal(seat: int, action: Dictionary) -> StringName:
	if _state.is_over():
		return &"over"
	if not seat in _module.acting_seats(_state):
		return &"not_your_turn"
	if not _module.is_legal(_state, _signed(seat, action)):
		return &"illegal"
	return &""


func _signed(seat: int, action: Dictionary) -> Dictionary:
	var signed := action.duplicate()
	signed["seat"] = seat
	return signed


func _apply(seat: int, action: Dictionary) -> void:
	_stop_bot()
	_covered.clear()
	_state = _module.apply_action(_state, _signed(seat, action))
	_publish()
	if _state.is_over():
		match_over.emit(_module.score(_state))


func _begin_bot(now_ms: int) -> void:
	for seat in _module.acting_seats(_state):
		if not seats[seat].is_bot and not _covered.has(seat):
			continue
		var level := seats[seat].level if seats[seat].is_bot else _covered[seat]
		_bot_seat = seat
		_bot_since = now_ms
		_runner.start(
			_module.create_bot(level),
			_module.view_for(_state, seat),
			_module.legal_actions(_state, seat),
			_bot_rng.below(Rng.MASK),
			BUDGETS_MS[level]
		)
		return


func _stop_bot() -> void:
	_runner.cancel()
	_bot_seat = -1


func _publish() -> void:
	seq += 1
	for seat in seats.size():
		view_ready.emit(seat, seq, _module.view_for(_state, seat))
