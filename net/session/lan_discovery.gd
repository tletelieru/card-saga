class_name LanDiscovery
extends RefCounted

signal changed

const PORT := 47771
const EVERY_MS := 1000
const EXPIRE_MS := 4000
const MAX_FOUND := 20
const MAX_PACKET := 512
const BROADCAST := "255.255.255.255"
const VIRTUAL := (
	"vethernet|wsl|docker|virtualbox|vmware|hyper-v|tailscale|loopback|bluetooth"
	+ "|rmnet|ccmni|tun|dummy|br-|veth"
)
const FIELDS: Dictionary[String, int] = {
	"app": TYPE_STRING,
	"id": TYPE_STRING,
	"protocol": TYPE_INT,
	"port": TYPE_INT,
	"name": TYPE_STRING,
	"game": TYPE_STRING,
	"taken": TYPE_INT,
	"seats": TYPE_INT,
}
const APP := "card-saga"

var port := PORT
var found: Dictionary[String, Dictionary] = {}
var _socket := PacketPeerUDP.new()
var _message := PackedByteArray()
var _next := 0


static func addresses() -> Array[String]:
	var good: Array[String] = []
	var rest: Array[String] = []
	var virtual := RegEx.create_from_string(VIRTUAL)
	for card: Dictionary in IP.get_local_interfaces():
		var label := ("%s %s" % [card["name"], card["friendly"]]).to_lower()
		for address: String in card["addresses"]:
			if not is_private(address):
				continue
			if virtual.search(label) != null:
				rest.append(address)
			elif address.begins_with("192.168."):
				good.push_front(address)
			else:
				good.append(address)
	return good if not good.is_empty() else rest


static func is_private(address: String) -> bool:
	if address.contains(":"):
		return false
	var parts := address.split(".")
	if parts.size() != 4:
		return false
	var second := parts[1].to_int()
	return (
		parts[0] == "10"
		or (parts[0] == "192" and second == 168)
		or (parts[0] == "172" and second >= 16 and second < 32)
	)


func listen() -> Error:
	return _socket.bind(port)


func announce(details: Dictionary) -> void:
	var fields := details.duplicate()
	fields["app"] = APP
	fields["protocol"] = ProtocolVersion.CURRENT
	_message = JSON.stringify(fields).to_utf8_buffer()


func stop() -> void:
	_socket.close()
	_message.clear()


func poll(now_ms: int) -> void:
	if not _message.is_empty():
		if now_ms >= _next:
			_next = now_ms + EVERY_MS
			_shout()
		return
	var before := found.size()
	var dirty := false
	while _socket.get_available_packet_count() > 0:
		var data := _socket.get_packet()
		dirty = _note(data, _socket.get_packet_ip(), now_ms) or dirty
	for id: String in found.keys():
		if now_ms - (found[id]["seen"] as int) > EXPIRE_MS:
			found.erase(id)
	if dirty or found.size() != before:
		changed.emit()


func _shout() -> void:
	_socket.set_broadcast_enabled(true)
	var targets: Array[String] = [BROADCAST]
	for address in addresses():
		targets.append("%s.255" % address.get_basename())
	for target in targets:
		if _socket.set_dest_address(target, port) == OK:
			_socket.put_packet(_message)


func _note(data: PackedByteArray, address: String, now_ms: int) -> bool:
	if data.size() > MAX_PACKET:
		return false
	var json := JSON.new()
	if json.parse(data.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return false
	var table := _clean(json.data as Dictionary)
	if table.is_empty():
		return false
	var id: String = table["id"]
	if not found.has(id) and found.size() >= MAX_FOUND:
		return false
	table["address"] = address.trim_prefix("::ffff:")
	table["seen"] = now_ms
	var before: Dictionary = found.get(id, {})
	found[id] = table
	return ["name", "game", "taken", "seats", "address", "port"].any(
		func(field: String) -> bool: return before.get(field) != table[field]
	)


func _clean(raw: Dictionary) -> Dictionary:
	var table: Dictionary = {}
	for field in FIELDS:
		var value: Variant = raw.get(field)
		if FIELDS[field] == TYPE_INT and value is float:
			value = int(value as float)
		if typeof(value) != FIELDS[field]:
			return {}
		if value is String and (value as String).length() > Message.TEXT_LIMIT:
			return {}
		table[field] = value
	if table["app"] != APP or table["port"] <= 0 or table["port"] > 65535:
		return {}
	return table
