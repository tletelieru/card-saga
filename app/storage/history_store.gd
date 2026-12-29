class_name HistoryStore
extends RefCounted

const VERSION := 1
const LIMIT := 500
const FIELDS: Array[String] = ["at", "game", "mode", "place", "tied", "points"]

static var path := "user://history.json"


static func read() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return entries
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or int((data as Dictionary).get("version", 0) as float) != VERSION:
		SafeFile.set_aside(path)
		return entries
	for entry: Variant in (data as Dictionary).get("matches", []):
		if entry is Dictionary and (entry as Dictionary).has_all(FIELDS):
			entries.append(entry as Dictionary)
	return entries


static func add(entry: Dictionary) -> Error:
	var entries := read()
	entries.push_front(entry)
	if entries.size() > LIMIT:
		entries.resize(LIMIT)
	return SafeFile.write_text(path, JSON.stringify({"version": VERSION, "matches": entries}))
