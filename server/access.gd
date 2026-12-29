class_name ServerAccess
extends RefCounted

const MIN_PASSWORD := 8

var _user: PackedByteArray
var _password: PackedByteArray


static func create(user: String, password: String) -> ServerAccess:
	if user.is_empty() or password.length() < MIN_PASSWORD:
		return null
	var access := ServerAccess.new()
	access._user = user.sha256_buffer()
	access._password = password.sha256_buffer()
	return access


func allows(fields: Dictionary) -> bool:
	var crypto := Crypto.new()
	var user := (fields["user"] as String).sha256_buffer()
	var password := (fields["password"] as String).sha256_buffer()
	var user_matches := crypto.constant_time_compare(_user, user)
	var password_matches := crypto.constant_time_compare(_password, password)
	return user_matches and password_matches
