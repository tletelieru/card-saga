class_name ServerLogin
extends RefCounted

const VERSION := 1
const SECTION := "server"
const DEFAULT_FILE := "res://online.txt"

static var path := "user://server.cfg"
static var address := ""
static var user := ""
static var password := ""
static var _loaded := false


static func is_ready() -> bool:
	_load()
	return not (address.is_empty() or user.is_empty() or password.is_empty())


static func suggested_address() -> String:
	_load()
	if not address.is_empty():
		return address
	if FileAccess.file_exists(DEFAULT_FILE):
		return ServerAddress.clean(FileAccess.get_file_as_string(DEFAULT_FILE))
	return ServerAddress.clean(WebPage.origin())


static func fields() -> Dictionary:
	_load()
	return {"user": user, "password": password}


static func use(new_address: String, new_user: String, new_password: String, keep: bool) -> void:
	_loaded = true
	address = new_address
	user = new_user
	password = new_password
	if not keep:
		_erase()
		return
	var file := ConfigFile.new()
	file.set_value(SECTION, "version", VERSION)
	file.set_value(SECTION, "address", address)
	file.set_value(SECTION, "user", user)
	file.set_value(SECTION, "password", password)
	var error := SafeFile.write_text(path, file.encode_to_text())
	if error != OK:
		push_error("Login not saved: %s" % error_string(error))


static func forget() -> void:
	_loaded = true
	password = ""
	_erase()


static func reload() -> void:
	_loaded = false
	address = ""
	user = ""
	password = ""


static func _erase() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(path):
		return
	var file := ConfigFile.new()
	if file.load(path) != OK or file.get_value(SECTION, "version", 0) != VERSION:
		SafeFile.set_aside(path)
		return
	address = ServerAddress.clean(str(file.get_value(SECTION, "address", "")))
	user = str(file.get_value(SECTION, "user", ""))
	password = str(file.get_value(SECTION, "password", ""))
