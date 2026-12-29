extends Node

const PORT := 47780
const HEALTH_PORT := 47781
const MAX_PEERS := 700
const FRAMES := 40
const INBOUND := 16384
const OUTBOUND := 131072
const SLOW_MS := 100
const ROOMS := "user://rooms"

var _gate := RoomGate.new()
var _registry: RoomRegistry
var _transport := WebSocketHost.new()
var _health := HealthEndpoint.new()
var _slowest := 0


func _ready() -> void:
	Engine.max_fps = FRAMES
	get_tree().auto_accept_quit = false
	var access := ServerAccess.create(
		OS.get_environment("CARD_SAGA_USER"), OS.get_environment("CARD_SAGA_PASSWORD")
	)
	if access == null:
		_fail("CARD_SAGA_USER and CARD_SAGA_PASSWORD (8 characters or more) are required")
		return
	_registry = RoomRegistry.create(access, ROOMS)
	_registry.event.connect(_log_room)
	_registry.load_saved()
	_gate.find_room = _registry.find
	_gate.check_login = _registry.login
	_transport.behind_proxy = OS.get_environment("CARD_SAGA_PROXY") == "1"
	_transport.inbound = INBOUND
	_transport.outbound = OUTBOUND
	_gate.add_transport(_transport)
	_health.describe = _describe
	var port := _number("CARD_SAGA_PORT", PORT)
	if _transport.listen(port, 1, MAX_PEERS) != OK:
		_fail("Port %d is taken" % port)
		return
	if _health.listen(_number("CARD_SAGA_HEALTH_PORT", HEALTH_PORT)) != OK:
		_fail("The health port is taken")
		return
	_log({"event": "started", "port": port, "rooms": _registry.rooms.size()})


func _process(_delta: float) -> void:
	if _registry == null:
		return
	var now := Time.get_ticks_msec()
	_registry.tick(_gate.poll(now))
	_health.poll(now)
	var spent := Time.get_ticks_msec() - now
	_slowest = maxi(_slowest, spent)
	if spent > SLOW_MS:
		_log({"event": "slow_step", "ms": spent})


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _registry != null:
		_registry.save()
		_log({"event": "stopped", "rooms": _registry.rooms.size()})
		get_tree().quit()


func _describe() -> Dictionary:
	var slowest := _slowest
	_slowest = 0
	return {
		"status": "ok",
		"version": ProjectSettings.get_setting("application/config/version"),
		"protocol": ProtocolVersion.CURRENT,
		"rooms": _registry.rooms.size(),
		"people": _registry.people(),
		"slowest_step_ms": slowest,
	}


func _log_room(name: String, room: Room) -> void:
	_log({"event": name, "room": room.code, "game": room.game, "rooms": _registry.rooms.size()})


func _log(entry: Dictionary) -> void:
	entry["at"] = Time.get_datetime_string_from_system(true)
	print(JSON.stringify(entry))


func _number(name: String, fallback: int) -> int:
	var text := OS.get_environment(name)
	return text.to_int() if text.is_valid_int() else fallback


func _fail(reason: String) -> void:
	printerr(reason)
	get_tree().quit(1)
