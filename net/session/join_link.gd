class_name JoinLink
extends RefCounted

const PREFIX := "cardsaga://join?"
const PATH := "/j/"
const MAX_HOSTS := 3

var hosts: Array[String] = []
var port := WebSocketHost.FIRST_PORT
var code := ""
var server := ""


static func create(addresses: Array[String], port_number: int, room_code: String) -> JoinLink:
	var link := JoinLink.new()
	link.hosts = addresses.slice(0, MAX_HOSTS)
	link.port = port_number
	link.code = room_code
	return link


static func online(server_address: String, room_code: String) -> JoinLink:
	var link := JoinLink.new()
	link.server = server_address
	link.code = room_code
	return link


static func parse(text: String) -> JoinLink:
	if text.begins_with("http"):
		return _parse_web(text)
	if not text.begins_with(PREFIX):
		return null
	var link := JoinLink.new()
	var named := false
	for pair in text.trim_prefix(PREFIX).split("&", false):
		var parts := pair.split("=")
		if parts.size() != 2:
			return null
		match parts[0]:
			"h":
				for address in parts[1].split(",", false):
					if address.is_valid_ip_address():
						link.hosts.append(address)
			"p":
				link.port = parts[1].to_int()
			"c":
				link.code = RoomCode.clean(parts[1])
			"s":
				named = true
				link.server = ServerAddress.clean(parts[1].uri_decode())
	return link if link._is_valid(named) else null


func is_online() -> bool:
	return not server.is_empty()


static func _parse_web(text: String) -> JoinLink:
	var at := text.find(PATH, 8)
	if at < 0:
		return null
	var link := online(ServerAddress.clean(text.left(at)), "")
	link.code = RoomCode.clean(text.substr(at + PATH.length()).get_slice("?", 0))
	return link if link._is_valid(true) else null


func _is_valid(named: bool) -> bool:
	if code.length() != RoomCode.LENGTH:
		return false
	if named:
		return is_online()
	return not hosts.is_empty() and hosts.size() <= MAX_HOSTS and port > 0 and port < 65536


func _to_string() -> String:
	if is_online():
		return server + PATH + code
	return "%sh=%s&p=%d&c=%s" % [PREFIX, ",".join(hosts), port, code]
