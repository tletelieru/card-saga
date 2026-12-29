class_name MatchConfig
extends RefCounted

var game: StringName
var players: int
var options: Dictionary = {}


static func create(
	game_id: StringName, player_count: int, game_options: Dictionary = {}
) -> MatchConfig:
	var config := MatchConfig.new()
	config.game = game_id
	config.players = player_count
	config.options = game_options.duplicate(true)
	return config


static func from_data(data: Dictionary) -> MatchConfig:
	return create(data["game"] as StringName, data["players"] as int, data["options"] as Dictionary)


func to_data() -> Dictionary:
	return {"game": game, "players": players, "options": options.duplicate(true)}
