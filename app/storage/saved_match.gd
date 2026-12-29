class_name SavedMatch
extends RefCounted

const VERSION := 1

static var path := "user://match.save"


static func write(host: MatchHost, details: Dictionary) -> Error:
	var data := {"version": VERSION, "details": details, "match": host.snapshot()}
	return SafeFile.write_bytes(path, var_to_bytes(data))


static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = bytes_to_var(FileAccess.get_file_as_bytes(path))
	if data is Dictionary and (data as Dictionary).get("version") == VERSION:
		var stored: Variant = (data as Dictionary).get("match")
		if stored is Dictionary:
			var host := MatchHost.restore(stored as Dictionary)
			if host != null:
				return {"host": host, "details": data["details"]}
	SafeFile.set_aside(path)
	return {}


static func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
