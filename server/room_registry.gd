class_name RoomRegistry
extends RefCounted

signal event(name: String, room: Room)

const MAX_ROOMS := 200
const ROOMS_PER_ADDRESS := 5
const EMPTY_AFTER_MS := 600000
const SAVE_EVERY_MS := 1000
const EXTENSION := "room"

var rooms: Dictionary[String, Room] = {}
var folder := ""
var _access: ServerAccess
var _owners: Dictionary[String, String] = {}
var _empty: Dictionary[String, int] = {}
var _to_save := SAVE_EVERY_MS


static func create(access: ServerAccess, save_folder: String = "") -> RoomRegistry:
	var registry := RoomRegistry.new()
	registry._access = access
	registry.folder = save_folder
	if not save_folder.is_empty():
		DirAccess.make_dir_recursive_absolute(save_folder)
	return registry


func login(fields: Dictionary) -> StringName:
	return &"" if _access.allows(fields) else &"bad_login"


func find(fields: Dictionary, address: String) -> Variant:
	if not _access.allows(fields):
		return &"bad_login"
	var request: Dictionary = fields["create"]
	if request.is_empty():
		return rooms.get(fields["room_code"], &"not_found")
	if rooms.size() >= MAX_ROOMS:
		return &"busy"
	if not address.is_empty() and _owned_by(address) >= ROOMS_PER_ADDRESS:
		return &"too_many_rooms"
	var room := Room.from_request(request)
	if room == null:
		return &"version"
	while rooms.has(room.code):
		room.code = RoomCode.create()
	_owners[room.code] = address
	_add(room)
	event.emit("room_created", room)
	return room


func tick(delta_ms: int) -> void:
	for code: String in rooms.keys():
		var room := rooms[code]
		room.tick(delta_ms)
		if room.online_people() > 0:
			_empty[code] = 0
			continue
		_empty[code] += delta_ms
		if room.people() == 0 or _empty[code] >= EMPTY_AFTER_MS:
			_remove(code)
	_to_save -= delta_ms
	if _to_save <= 0:
		_to_save = SAVE_EVERY_MS
		save()


func save() -> void:
	if folder.is_empty():
		return
	for code in rooms:
		var room := rooms[code]
		if not room.dirty:
			continue
		var temporary := _path(code) + ".tmp"
		var file := FileAccess.open(temporary, FileAccess.WRITE)
		if file == null:
			push_error("Room not saved: %s" % error_string(FileAccess.get_open_error()))
			return
		file.store_buffer(var_to_bytes(room.to_data()))
		var error := file.get_error()
		file.close()
		if error == OK:
			error = DirAccess.rename_absolute(temporary, _path(code))
		if error != OK:
			push_error("Room not saved: %s" % error_string(error))
			return
		room.dirty = false


func load_saved() -> void:
	if folder.is_empty():
		return
	for name in DirAccess.get_files_at(folder):
		if name.get_extension() != EXTENSION:
			continue
		var path := folder.path_join(name)
		var data: Variant = bytes_to_var(FileAccess.get_file_as_bytes(path))
		var room: Room = null
		if data is Dictionary:
			room = Room.from_data(data as Dictionary)
		if room == null:
			DirAccess.rename_absolute(path, path + ".bad")
			continue
		_add(room)
		room.dirty = false
		event.emit("room_restored", room)


func people() -> int:
	var total := 0
	for code in rooms:
		total += rooms[code].online_people()
	return total


func _add(room: Room) -> void:
	room.creator_gone_closes = false
	rooms[room.code] = room
	_empty[room.code] = 0


func _remove(code: String) -> void:
	var room := rooms[code]
	rooms.erase(code)
	_owners.erase(code)
	_empty.erase(code)
	room.close(&"empty")
	if not folder.is_empty() and FileAccess.file_exists(_path(code)):
		DirAccess.remove_absolute(_path(code))
	event.emit("room_closed", room)


func _owned_by(address: String) -> int:
	return _owners.values().count(address)


func _path(code: String) -> String:
	return folder.path_join("%s.%s" % [code, EXTENSION])
