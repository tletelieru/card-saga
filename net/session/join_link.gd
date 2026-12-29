class_name JoinLink
extends RefCounted

const PREFIX := "cardsaga://join?"
const MAX_HOSTS := 3

var hosts: Array[String] = []
var port := WebSocketHost.FIRST_PORT
var code := ""


static func create(addresses: Array[String], port_number: int, room_code: String) -> JoinLink:
	var link := JoinLink.new()
	link.hosts = addresses.slice(0, MAX_HOSTS)
	link.port = port_number
	link.code = room_code
	return link


static func parse(text: String) -> JoinLink:
	if not text.begins_with(PREFIX):
		return null
	var link := JoinLink.new()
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
	var valid := (
		not link.hosts.is_empty()
		and link.hosts.size() <= MAX_HOSTS
		and link.port > 0
		and link.port < 65536
		and link.code.length() == RoomCode.LENGTH
	)
	return link if valid else null


func _to_string() -> String:
	return "%sh=%s&p=%d&c=%s" % [PREFIX, ",".join(hosts), port, code]
