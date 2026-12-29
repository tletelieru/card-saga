class_name Message
extends RefCounted

const HELLO := &"hello"
const WELCOME := &"welcome"
const REFUSED := &"refused"
const ROOM := &"room"
const READY := &"ready"
const CONFIGURE := &"configure"
const START := &"start"
const COVER := &"cover"
const VIEW := &"view"
const ACTION := &"action"
const REJECTED := &"rejected"
const PING := &"ping"
const PONG := &"pong"
const LEAVE := &"leave"
const CLOSED := &"closed"
const LOGIN := &"login"
const GRANTED := &"granted"

const TEXT_LIMIT := 64
const FIELDS: Dictionary[StringName, Dictionary] = {
	HELLO:
	{
		"protocol": TYPE_INT,
		"app_version": TYPE_STRING,
		"name": TYPE_STRING,
		"room_code": TYPE_STRING,
		"resume_token": TYPE_STRING,
		"user": TYPE_STRING,
		"password": TYPE_STRING,
		"create": TYPE_DICTIONARY,
	},
	LOGIN:
	{
		"protocol": TYPE_INT,
		"app_version": TYPE_STRING,
		"user": TYPE_STRING,
		"password": TYPE_STRING,
	},
	GRANTED: {},
	WELCOME: {"player_id": TYPE_INT, "resume_token": TYPE_STRING, "room": TYPE_DICTIONARY},
	REFUSED: {"reason": TYPE_STRING},
	ROOM: {"room": TYPE_DICTIONARY},
	READY: {"value": TYPE_BOOL},
	CONFIGURE:
	{
		"players": TYPE_INT,
		"level": TYPE_STRING,
		"options": TYPE_DICTIONARY,
		"turn_seconds": TYPE_INT,
	},
	START: {},
	COVER: {"seat": TYPE_INT},
	VIEW: {"seq": TYPE_INT, "view": TYPE_DICTIONARY, "left_ms": TYPE_INT, "round": TYPE_INT},
	ACTION: {"action_id": TYPE_INT, "seq": TYPE_INT, "action": TYPE_DICTIONARY},
	REJECTED: {"action_id": TYPE_INT, "reason": TYPE_STRING},
	PING: {"t": TYPE_INT},
	PONG: {"t": TYPE_INT},
	LEAVE: {},
	CLOSED: {"reason": TYPE_STRING},
}


static func is_other_version(kind: StringName, fields: Dictionary) -> bool:
	if not kind in [HELLO, LOGIN]:
		return false
	var version: Variant = fields.get("protocol")
	return version is int and version != ProtocolVersion.CURRENT


static func is_valid(kind: StringName, fields: Dictionary) -> bool:
	if not FIELDS.has(kind):
		return false
	if is_other_version(kind, fields):
		return true
	var expected := FIELDS[kind]
	if fields.size() != expected.size():
		return false
	for name: String in expected:
		if not fields.has(name) or typeof(fields[name]) != expected[name]:
			return false
		if fields[name] is String and (fields[name] as String).length() > TEXT_LIMIT:
			return false
	return true
