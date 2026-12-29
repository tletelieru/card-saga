class_name RoomCode
extends RefCounted

const ALPHABET := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const LENGTH := 4


static func create() -> String:
	var code := ""
	for index in LENGTH:
		code += ALPHABET[randi() % ALPHABET.length()]
	return code


static func clean(raw: String) -> String:
	var code := ""
	for letter in raw.to_upper():
		if ALPHABET.contains(letter):
			code += letter
	return code


static func create_token() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()
