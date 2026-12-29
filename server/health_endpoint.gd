class_name HealthEndpoint
extends RefCounted

const MAX_WAITING := 16
const LIMIT_MS := 2000
const REQUEST := "GET /health "
const REQUEST_LIMIT := 4096

var describe: Callable
var _server := TCPServer.new()
var _waiting: Array[Dictionary] = []


func listen(port: int) -> Error:
	return _server.listen(port)


func stop() -> void:
	_server.stop()
	_waiting.clear()


func poll(now_ms: int) -> void:
	while _server.is_connection_available():
		var stream := _server.take_connection()
		if _waiting.size() < MAX_WAITING:
			_waiting.append({"stream": stream, "since": now_ms, "text": ""})
	for entry in _waiting.duplicate() as Array[Dictionary]:
		if _answer(entry) or now_ms - (entry["since"] as int) > LIMIT_MS:
			(entry["stream"] as StreamPeerTCP).disconnect_from_host()
			_waiting.erase(entry)


func _answer(entry: Dictionary) -> bool:
	var stream: StreamPeerTCP = entry["stream"]
	stream.poll()
	if stream.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return true
	var available := stream.get_available_bytes()
	if available > 0:
		entry["text"] += stream.get_string(mini(available, REQUEST_LIMIT))
	var text: String = entry["text"]
	if text.length() > REQUEST_LIMIT:
		return true
	if not text.contains("\r\n\r\n"):
		return false
	var found := text.begins_with(REQUEST)
	var body := JSON.stringify(describe.call()) if found else "{}"
	var head := (
		"HTTP/1.1 %s\r\nContent-Type: application/json\r\n"
		% ("200 OK" if found else "404 Not Found")
	)
	head += (
		"Cache-Control: no-store\r\nConnection: close\r\nContent-Length: %d\r\n\r\n" % body.length()
	)
	stream.put_data((head + body).to_utf8_buffer())
	return true
