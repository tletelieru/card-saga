class_name MatchHost
extends RefCounted

signal view_ready(seat: int, seq: int, view: Dictionary)
signal rejected(seat: int, action_id: int, reason: StringName)
signal match_over(result: Dictionary)

const VERSION := 1
const BUDGETS_MS: Dictionary[StringName, int] = {&"easy": 20, &"medium": 100, &"hard": 600}
const DEFAULT_BOT_DELAY_MS := 1000
const NEXT := &"next"

var bot_delay_ms := DEFAULT_BOT_DELAY_MS
var reaction_scale := 1.0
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
var _ready: Dictionary[int, bool] = {}
var _window_ms := 0
var _window_since := -1
var _reaction: Dictionary = {}
var _pace := 1.0
var _deferred: Dictionary = {}


func start(match_config: MatchConfig, match_seats: Array[Seat], seed_value: int) -> void:
	assert(match_seats.size() == match_config.players)
	config = match_config
	seats = match_seats
	_module = GameRegistry.module(config.game)
	_state = _module.create_match(config, seed_value)
	_bot_rng = Rng.new(hash([seed_value, "bots"]))
	_open_window()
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
	if _state.is_round_over():
		_ready[seat] = true
		_publish()
	elif _must_wait(seat, action):
		_deferred = {"seat": seat, "action_id": action_id, "action": action}
	else:
		_apply(seat, action)


func advance(now_ms: int) -> void:
	if _state == null or _state.is_over():
		return
	if _state.is_round_over():
		if acting_seats().is_empty():
			_next_round()
		return
	if _is_window_open(now_ms):
		return
	if not _deferred.is_empty():
		_apply(_deferred["seat"] as int, _deferred["action"] as Dictionary)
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
	if seats[seat].is_bot or not seat in acting_seats():
		return
	if _state.is_round_over():
		_ready[seat] = true
	else:
		_covered[seat] = level


func restore_player(seat: int) -> void:
	if not _replaced.has(seat):
		return
	seats[seat] = _replaced[seat]
	_replaced.erase(seat)
	if _bot_seat == seat:
		_stop_bot()


func acting_seats() -> PackedInt32Array:
	if not _state.is_round_over():
		return _module.acting_seats(_state)
	var waiting := PackedInt32Array()
	for seat in seats.size():
		if not seats[seat].is_bot and not _ready.has(seat):
			waiting.append(seat)
	return waiting


func view_of(seat: int) -> Dictionary:
	var view := _module.view_for(_state, seat)
	view["waiting"] = acting_seats() if _state.is_round_over() else PackedInt32Array()
	return view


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
		"ready": _ready.keys(),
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
	for seat: int in data.get("ready", []):
		host._ready[seat] = true
	host._open_window()
	return host


func _refusal(seat: int, action: Dictionary) -> StringName:
	if _state.is_over():
		return &"over"
	var acts := seat in acting_seats()
	if _state.is_round_over():
		return &"" if acts and action.get("type") == NEXT else &"illegal"
	if _module.is_legal(_state, _signed(seat, action)):
		return &""
	return &"illegal" if acts else &"not_your_turn"


func _signed(seat: int, action: Dictionary) -> Dictionary:
	var signed := action.duplicate()
	signed["seat"] = seat
	return signed


func _apply(seat: int, action: Dictionary) -> void:
	_stop_bot()
	_covered.clear()
	var beaten := _deferred
	_deferred = {}
	_state = _module.apply_action(_state, _signed(seat, action))
	_open_window()
	_publish()
	if not beaten.is_empty() and beaten["action"] != action:
		rejected.emit(beaten["seat"] as int, beaten["action_id"] as int, &"stale")
	if _state.is_over():
		match_over.emit(_module.score(_state))


func _next_round() -> void:
	_ready.clear()
	_state = _module.next_round(_state)
	_open_window()
	_publish()


func _must_wait(seat: int, action: Dictionary) -> bool:
	if _window_ms == 0 or action["type"] in _module.reaction_types():
		return false
	for other in seats.size():
		if other != seat and not _module.reactions(_state, other).is_empty():
			return true
	return false


func _open_window() -> void:
	_pace = reaction_scale * (_module.easy_reaction_pace() if _person_needs_time() else 1.0)
	_window_ms = roundi(_module.reaction_window_ms(_state) * _pace)
	_window_since = -1
	_reaction = {}


func _person_needs_time() -> bool:
	var bots := seats.filter(func(seat: Seat) -> bool: return seat.is_bot)
	if bots.is_empty() or bots.any(func(bot: Seat) -> bool: return bot.level != &"easy"):
		return false
	for seat in seats.size():
		if not seats[seat].is_bot and not _module.reactions(_state, seat).is_empty():
			return true
	return false


func _is_window_open(now_ms: int) -> bool:
	if _window_ms == 0:
		return false
	if _window_since < 0:
		_window_since = now_ms
		_reaction = _fastest_reaction()
	var elapsed := now_ms - _window_since
	if not _reaction.is_empty() and elapsed >= _reaction["delay_ms"] * _pace:
		_apply(_reaction["seat"] as int, _reaction["action"] as Dictionary)
		return true
	if elapsed < _window_ms:
		return true
	_window_ms = 0
	return false


func _fastest_reaction() -> Dictionary:
	var fastest := {}
	for seat in seats.size():
		if not seats[seat].is_bot:
			continue
		var actions := _module.reactions(_state, seat)
		if actions.is_empty():
			continue
		var bot := _module.create_bot(seats[seat].level)
		var claim := bot.react(_bot_view(seat), actions, _bot_rng.below(Rng.MASK))
		if claim.is_empty():
			continue
		if fastest.is_empty() or claim["delay_ms"] < fastest["delay_ms"]:
			fastest = claim
			fastest["seat"] = seat
	return fastest


func _begin_bot(now_ms: int) -> void:
	for seat in _module.acting_seats(_state):
		if not seats[seat].is_bot and not _covered.has(seat):
			continue
		var level := seats[seat].level if seats[seat].is_bot else _covered[seat]
		_bot_seat = seat
		_bot_since = now_ms
		_runner.start(
			_module.create_bot(level),
			_bot_view(seat),
			_module.legal_actions(_state, seat),
			_bot_rng.below(Rng.MASK),
			BUDGETS_MS[level]
		)
		return


func _bot_view(seat: int) -> Dictionary:
	var view := _module.view_for(_state, seat)
	var people := PackedInt32Array()
	for other in seats.size():
		if not seats[other].is_bot:
			people.append(other)
	view["people"] = people
	return view


func _stop_bot() -> void:
	_runner.cancel()
	_bot_seat = -1


func _publish() -> void:
	seq += 1
	for seat in seats.size():
		view_ready.emit(seat, seq, view_of(seat))
