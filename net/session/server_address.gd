class_name ServerAddress
extends RefCounted

const PATH := "/ws"
const LENGTH := 120


static func clean(raw: String) -> String:
	var text := raw.strip_edges().to_lower().left(LENGTH)
	var scheme := "https"
	for option: String in ["https", "http"]:
		if text.begins_with(option + "://"):
			scheme = option
			text = text.trim_prefix(option + "://")
			break
	text = text.get_slice("/", 0)
	var pattern := RegEx.create_from_string("^[a-z0-9]([a-z0-9.-]*[a-z0-9])?(:[0-9]{1,5})?$")
	if pattern.search(text) == null:
		return ""
	var name := text.get_slice(":", 0)
	if scheme == "http" and not _is_near(name):
		return ""
	if name != "localhost" and not name.contains("."):
		return ""
	return "%s://%s" % [scheme, text]


static func _is_near(name: String) -> bool:
	if name in ["localhost", "127.0.0.1"]:
		return true
	return name.is_valid_ip_address() and LanDiscovery.is_private(name)


static func socket_url(server: String) -> String:
	return "ws" + server.trim_prefix("http") + PATH


static func name_of(server: String) -> String:
	return server.get_slice("://", 1)
