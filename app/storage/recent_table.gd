class_name RecentTable
extends RefCounted

const VERSION := 2
const SECTION := "table"
const KEEP_SECONDS := 600
const FIELDS: Dictionary[String, int] = {
	"hosts": TYPE_ARRAY,
	"port": TYPE_INT,
	"server": TYPE_STRING,
	"code": TYPE_STRING,
	"token": TYPE_STRING,
	"game": TYPE_STRING,
	"owner": TYPE_STRING,
	"at": TYPE_INT,
}

static var path := "user://rooms.cfg"


static func write(table: Dictionary) -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "version", VERSION)
	for field in FIELDS:
		file.set_value(SECTION, field, table[field])
	var error := SafeFile.write_text(path, file.encode_to_text())
	if error != OK:
		push_error("Table not saved: %s" % error_string(error))


static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := ConfigFile.new()
	if file.load(path) != OK or file.get_value(SECTION, "version", 0) != VERSION:
		SafeFile.set_aside(path)
		return {}
	var table: Dictionary = {}
	for field in FIELDS:
		var value: Variant = file.get_value(SECTION, field)
		if typeof(value) != FIELDS[field]:
			SafeFile.set_aside(path)
			return {}
		table[field] = value
	if Time.get_unix_time_from_system() - (table["at"] as int) > KEEP_SECONDS:
		clear()
		return {}
	return table


static func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
