class_name Codec
extends RefCounted

const LIMIT := 65536
const HEADER := 4
const MODE := FileAccess.COMPRESSION_ZSTD


static func encode(kind: StringName, fields: Dictionary = {}) -> PackedByteArray:
	assert(Message.is_valid(kind, fields))
	var raw := var_to_bytes([String(kind), fields])
	var data := PackedByteArray()
	data.resize(HEADER)
	data.encode_u32(0, raw.size())
	data.append_array(raw.compress(MODE))
	return data


static func decode(data: PackedByteArray) -> Dictionary:
	if data.size() <= HEADER or data.size() > LIMIT:
		return {}
	var size := data.decode_u32(0)
	if size == 0 or size > LIMIT:
		return {}
	var raw := data.slice(HEADER).decompress(size, MODE)
	if raw.size() != size:
		return {}
	var parts: Variant = bytes_to_var(raw)
	if not parts is Array or (parts as Array).size() != 2:
		return {}
	if not (parts[0] is String and parts[1] is Dictionary):
		return {}
	var kind := StringName(parts[0] as String)
	var fields: Dictionary = parts[1]
	if not Message.is_valid(kind, fields):
		return {}
	return {"kind": kind, "fields": fields}
