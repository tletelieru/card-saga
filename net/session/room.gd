class_name Room
extends RefCounted

signal match_changed(host: MatchHost)
signal match_ended
signal finished(reason: StringName)

const VERSION := 1
const LOBBY := &"lobby"
const PLAYING := &"playing"
const OVER := &"over"
const CLOSED := &"closed"
const COVER_AFTER_MS := 30000
const FORGET_AFTER_MS := 600000
const START_GRACE_MS := 4500
const BOT_DELAY_MS := 1200
const COVER_LEVEL := &"medium"
const NAME_LENGTH := 14
const TURN_OPTIONS: Array[int] = [30, 45, 90, 0]

var code := RoomCode.create()
var id := RoomCode.create_token().left(8)
var game: StringName
var players: int
var level := &"medium"
var options: Dictionary = {}
var turn_seconds := 45
var phase := LOBBY
var host: MatchHost
var bot_name := "Bot {number}"
var dirty := true
var creator_gone_closes := true
var _members: Dictionary[int, RoomMember] = {}
var _creator := 0
var _next_id := 1
var _round := 0
var _match_round := 1
var _clock := TurnClock.new()
var _now := 0
var _grace := 0
var _acting := PackedInt32Array()


static func create(game_id: StringName, player_count: int, bot_level: StringName) -> Room:
	var room := Room.new()
	room.game = game_id
	room.players = player_count
	room.level = bot_level
	room.options = GameRegistry.module(game_id).clean_options({})
	return room


static func continue_match(saved: MatchHost) -> Room:
	var config := saved.config
	var room := create(config.game, config.players, COVER_LEVEL)
	room.options = config.options
	room.host = saved
	for seat in config.players:
		saved.restore_player(seat)
		if saved.seats[seat].is_bot:
			room.level = saved.seats[seat].level
		else:
			room._add_member(seat, saved.seats[seat].player_name)
	return room


static func from_request(request: Dictionary) -> Room:
	var id: Variant = request.get("game")
	var count: Variant = request.get("players")
	var bots: Variant = request.get("level")
	var seconds: Variant = request.get("turn_seconds")
	if not (id is String and count is int and bots is String and seconds is int):
		return null
	var game_id := StringName(id as String)
	if not GameRegistry.has(game_id) or not count in GameRegistry.module(game_id).seat_options():
		return null
	if not StringName(bots as String) in GameModule.LEVELS or not seconds in TURN_OPTIONS:
		return null
	var room := create(game_id, count as int, StringName(bots as String))
	room.turn_seconds = seconds
	var wanted: Variant = request.get("options")
	if wanted is Dictionary:
		room.options = GameRegistry.module(game_id).clean_options(wanted as Dictionary)
	return room


func to_data() -> Dictionary:
	var members := {}
	for seat in _members:
		var member := _members[seat]
		members[seat] = {
			"id": member.id,
			"name": member.player_name,
			"token": member.token,
			"ready": member.ready
		}
	return {
		"version": VERSION,
		"id": id,
		"code": code,
		"game": game,
		"players": players,
		"level": level,
		"options": options,
		"turn_seconds": turn_seconds,
		"phase": phase,
		"creator": _creator,
		"next_id": _next_id,
		"round": _round,
		"members": members,
		"match": snapshot(),
	}


static func from_data(data: Dictionary) -> Room:
	if data.get("version") != VERSION or not GameRegistry.has(data["game"] as StringName):
		return null
	var room := create(
		data["game"] as StringName, data["players"] as int, data["level"] as StringName
	)
	var stored: Dictionary = data["match"]
	if not stored.is_empty():
		room.host = MatchHost.restore(stored)
		if room.host == null:
			return null
	room.id = data["id"]
	room.code = data["code"]
	room.options = data["options"]
	room.turn_seconds = data["turn_seconds"]
	room.phase = data["phase"]
	room._creator = data["creator"]
	room._next_id = data["next_id"]
	room._round = data["round"]
	var members: Dictionary = data["members"]
	for seat: int in members:
		var member := RoomMember.new()
		member.id = members[seat]["id"]
		member.player_name = members[seat]["name"]
		member.token = members[seat]["token"]
		member.ready = members[seat]["ready"]
		room._members[seat] = member
	if room.phase == PLAYING:
		room._listen()
		room._acting = room.host.acting_seats()
		room._clock.limit_ms = room.turn_seconds * 1000
		room._clock.start()
	return room


func join(link: PeerLink, player_name: String, token: String) -> StringName:
	if phase == CLOSED:
		return &"not_found"
	var clean_name := player_name.strip_edges().left(NAME_LENGTH)
	if clean_name.is_empty():
		clean_name = "?"
	var seat := _seat_of_token(token)
	if seat < 0:
		seat = _claim_seat(clean_name)
	if seat < 0:
		return &"started" if phase == PLAYING else &"full"
	var member := _members[seat]
	if member.link != null and member.link != link:
		member.link.room = null
		member.link.close()
	member.link = link
	member.away_ms = 0
	link.room = self
	link.send(
		Message.WELCOME, {"player_id": member.id, "resume_token": member.token, "room": describe()}
	)
	if phase != LOBBY:
		if phase == PLAYING:
			host.restore_player(seat)
		_send_view(seat, host.view_of(seat))
	_pass_creator()
	_sync_clock()
	_broadcast_room()
	return &""


func receive(link: PeerLink, kind: StringName, fields: Dictionary) -> void:
	var seat := _seat_of_link(link)
	if seat < 0:
		return
	match kind:
		Message.READY:
			if phase != PLAYING:
				_members[seat].ready = fields["value"]
				_broadcast_room()
		Message.CONFIGURE:
			if _is_creator(seat):
				_configure(fields)
		Message.START:
			if _is_creator(seat) and can_start():
				start()
		Message.COVER:
			if _is_creator(seat):
				_cover(fields["seat"] as int)
		Message.ACTION:
			_act(seat, fields)
		Message.LEAVE:
			leave(seat)


func drop(link: PeerLink) -> void:
	var seat := _seat_of_link(link)
	if seat < 0:
		return
	_members[seat].link = null
	_members[seat].away_ms = 0
	_sync_clock()
	_broadcast_room()


func leave(seat: int) -> void:
	var member := _members[seat]
	if member.link != null:
		member.link.room = null
		member.link.close()
		member.link = null
	if _is_creator(seat) and creator_gone_closes:
		close(&"creator_left")
		return
	member.away_ms = COVER_AFTER_MS
	if phase == PLAYING:
		_cover(seat)
	elif not is_continuing():
		_members.erase(seat)
	_pass_creator()
	_broadcast_room()


func close(reason: StringName) -> void:
	phase = CLOSED
	for seat in _members:
		var link := _members[seat].link
		if link != null:
			link.send(Message.CLOSED, {"reason": String(reason)})
			link.room = null
			link.close()
	_members.clear()
	if host != null:
		host.stop()
	finished.emit(reason)


func can_start() -> bool:
	if phase in [PLAYING, CLOSED]:
		return false
	for seat in _members:
		var member := _members[seat]
		if not _is_creator(seat) and member.is_online() and not member.ready:
			return false
	return true


func is_continuing() -> bool:
	return host != null and phase == LOBBY


func creator_token() -> String:
	for seat in _members:
		if _is_creator(seat):
			return _members[seat].token
	return ""


func start(seed_value: int = -1) -> void:
	var continuing := is_continuing()
	phase = PLAYING
	_round += 1
	_clock.limit_ms = turn_seconds * 1000
	_grace = START_GRACE_MS
	if continuing:
		_listen()
		for seat in players:
			if not _members.has(seat) or not _members[seat].is_online():
				host.replace_with_bot(seat, COVER_LEVEL)
		_broadcast_room()
		host.publish()
		return
	for seat: int in _members.keys():
		if not _members[seat].is_online():
			_members.erase(seat)
	var seats: Array[Seat] = []
	for seat in players:
		if _members.has(seat):
			seats.append(Seat.person(_members[seat].player_name))
		else:
			seats.append(Seat.bot(_bot_label(seat), level))
	_match_round = 1
	host = MatchHost.new()
	host.seats = seats
	_listen()
	_broadcast_room()
	host.start(
		MatchConfig.create(game, players, options), seats, randi() if seed_value < 0 else seed_value
	)


func tick(delta_ms: int) -> void:
	_now += delta_ms
	for seat: int in _members.keys():
		var member := _members[seat]
		if member.is_online():
			continue
		var before := member.away_ms
		member.away_ms += delta_ms
		if before < COVER_AFTER_MS and member.away_ms >= COVER_AFTER_MS:
			_give_up_waiting(seat)
		elif member.away_ms >= FORGET_AFTER_MS and not is_continuing():
			_members.erase(seat)
			_broadcast_room()
	if phase != PLAYING or online_people() == 0:
		return
	if _grace > 0:
		_grace -= delta_ms
		return
	if _clock.tick(delta_ms):
		for seat in host.acting_seats():
			host.play_for(seat, COVER_LEVEL)
	host.advance(_now)


func describe() -> Dictionary:
	var seats: Array[Dictionary] = []
	for seat in players:
		if not _members.has(seat):
			(
				seats
				. append(
					{
						"name": _name_at(seat),
						"player": 0,
						"bot": true,
						"ready": true,
						"online": true,
						"away_ms": 0,
					}
				)
			)
			continue
		var member := _members[seat]
		(
			seats
			. append(
				{
					"name": member.player_name,
					"player": member.id,
					"bot": phase == PLAYING and host.seats[seat].is_bot,
					"ready": member.ready or _is_creator(seat),
					"online": member.is_online(),
					"away_ms": member.away_ms,
				}
			)
		)
	return {
		"id": id,
		"code": code,
		"game": game,
		"players": players,
		"level": level,
		"options": options,
		"turn_seconds": turn_seconds,
		"phase": phase,
		"creator": _creator,
		"round": _round,
		"continuing": is_continuing(),
		"seats": seats,
	}


func people() -> int:
	return _members.size()


func online_people() -> int:
	var total := 0
	for seat in _members:
		total += 1 if _members[seat].is_online() else 0
	return total


func snapshot() -> Dictionary:
	return {} if host == null else host.snapshot()


func _listen() -> void:
	host.bot_delay_ms = BOT_DELAY_MS
	host.view_ready.connect(_on_view_ready)
	host.rejected.connect(_on_rejected)
	host.match_over.connect(_on_match_over)


func _configure(fields: Dictionary) -> void:
	if phase == PLAYING or is_continuing():
		return
	var count: int = fields["players"]
	if count in GameRegistry.module(game).seat_options() and _fit_people(count):
		players = count
	if StringName(fields["level"] as String) in GameModule.LEVELS:
		level = StringName(fields["level"] as String)
	if fields["turn_seconds"] in TURN_OPTIONS:
		turn_seconds = fields["turn_seconds"]
	options = GameRegistry.module(game).clean_options(fields["options"] as Dictionary)
	_broadcast_room()


func _fit_people(count: int) -> bool:
	if _members.size() > count:
		return false
	var moved: Dictionary[int, RoomMember] = {}
	var next := 0
	var seats := _members.keys()
	seats.sort()
	for seat: int in seats:
		moved[next if count < players else seat] = _members[seat]
		next += 1
	_members = moved
	return true


func _act(seat: int, fields: Dictionary) -> void:
	if phase != PLAYING:
		return
	var action_id: int = fields["action_id"]
	var action: Dictionary = fields["action"]
	if fields["seq"] != host.seq and action.get("type") != MatchHost.NEXT:
		_on_rejected(seat, action_id, &"stale")
		return
	host.submit(seat, action_id, action)


func _cover(seat: int) -> void:
	if phase != PLAYING or not _members.has(seat) or _members[seat].is_online():
		return
	if host.seats[seat].is_bot:
		return
	host.replace_with_bot(seat, COVER_LEVEL)
	_broadcast_room()


func _give_up_waiting(seat: int) -> void:
	if phase == PLAYING:
		_cover(seat)
	elif not is_continuing():
		_members.erase(seat)
	_pass_creator()
	_broadcast_room()


func _is_creator(seat: int) -> bool:
	return _members.has(seat) and _members[seat].id == _creator


func _pass_creator() -> void:
	if creator_gone_closes:
		return
	for seat in _members:
		if _is_creator(seat) and _members[seat].away_ms < COVER_AFTER_MS:
			return
	for seat in _members:
		if _members[seat].is_online():
			_creator = _members[seat].id
			return


func _on_view_ready(seat: int, _seq: int, view: Dictionary) -> void:
	if seat == 0:
		dirty = true
		_acting = host.acting_seats()
		var current: int = view.get("round", 1)
		if current != _match_round:
			_match_round = current
			_grace = START_GRACE_MS
		_clock.start()
		_sync_clock()
		match_changed.emit(host)
	_send_view(seat, view)


func _send_view(seat: int, view: Dictionary) -> void:
	if not _members.has(seat) or not _members[seat].is_online():
		return
	var left := _clock.left_ms()
	if left >= 0:
		left += maxi(_grace, 0)
	_members[seat].link.send(
		Message.VIEW, {"seq": host.seq, "view": view, "left_ms": left, "round": _round}
	)


func _on_rejected(seat: int, action_id: int, reason: StringName) -> void:
	if _members.has(seat) and _members[seat].is_online():
		_members[seat].link.send(
			Message.REJECTED, {"action_id": action_id, "reason": String(reason)}
		)


func _on_match_over(_result: Dictionary) -> void:
	phase = OVER
	_clock.stop()
	for seat in _members:
		_members[seat].ready = false
	match_ended.emit()
	_broadcast_room()


func _sync_clock() -> void:
	if phase != PLAYING or host == null:
		return
	var waiting := false
	for seat in _acting:
		if _members.has(seat) and not _members[seat].is_online() and not host.seats[seat].is_bot:
			waiting = true
	_clock.hold(waiting)


func _broadcast_room() -> void:
	dirty = true
	var room := describe()
	for seat in _members:
		if _members[seat].is_online():
			_members[seat].link.send(Message.ROOM, {"room": room})


func _claim_seat(player_name: String) -> int:
	if host != null and phase != OVER:
		var free := -1
		for seat in _members:
			if _members[seat].is_online() or not _is_abandoned(seat):
				continue
			if _members[seat].player_name == player_name:
				free = seat
				break
			if phase == LOBBY and free < 0:
				free = seat
		if free >= 0 and phase == LOBBY:
			_members[free].player_name = player_name
			host.seats[free].player_name = player_name
		return free
	for seat in players:
		if not _members.has(seat):
			_add_member(seat, player_name)
			return seat
	return -1


func _is_abandoned(seat: int) -> bool:
	return phase == LOBBY or host.seats[seat].is_bot


func _add_member(seat: int, player_name: String) -> void:
	var member := RoomMember.new()
	member.id = _next_id
	_next_id += 1
	member.player_name = player_name
	member.token = RoomCode.create_token()
	_members[seat] = member
	if _creator == 0:
		_creator = member.id


func _seat_of_token(token: String) -> int:
	if not token.is_empty():
		for seat in _members:
			if _members[seat].token == token:
				return seat
	return -1


func _seat_of_link(link: PeerLink) -> int:
	for seat in _members:
		if _members[seat].link == link:
			return seat
	return -1


func _name_at(seat: int) -> String:
	return _bot_label(seat) if host == null or phase != PLAYING else host.seats[seat].player_name


func _bot_label(seat: int) -> String:
	var number := 1
	for before in seat:
		number += 0 if _members.has(before) else 1
	return bot_name.format({"number": number})
