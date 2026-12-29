class_name SafeFile
extends RefCounted


static func write_text(path: String, text: String) -> Error:
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary, path)


static func set_aside(path: String) -> Error:
	return DirAccess.rename_absolute(path, path + ".bad")
