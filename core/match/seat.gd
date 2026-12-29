class_name Seat
extends RefCounted

var player_name: String
var is_bot: bool
var level: StringName


static func person(name: String) -> Seat:
	var seat := Seat.new()
	seat.player_name = name
	return seat


static func bot(name: String, bot_level: StringName) -> Seat:
	var seat := person(name)
	seat.is_bot = true
	seat.level = bot_level
	return seat


static func from_data(data: Dictionary) -> Seat:
	var seat := person(data["name"] as String)
	seat.is_bot = data["is_bot"]
	seat.level = data["level"]
	return seat


func to_data() -> Dictionary:
	return {"name": player_name, "is_bot": is_bot, "level": level}
