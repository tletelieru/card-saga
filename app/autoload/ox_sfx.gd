extends Node

const VOICES := 4
const EFFECTS: Array[StringName] = [
	&"tick", &"card", &"draw", &"knock", &"sweep", &"chime", &"one", &"win", &"lose"
]
const TURN_MS := 20
const KNOCK_MS := 60

var _streams: Dictionary[StringName, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for effect in EFFECTS:
		_streams[effect] = load(path(effect))
	for index in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func path(effect: StringName) -> String:
	return "res://assets/audio/sfx/%s.ogg" % effect


func play(effect: StringName) -> void:
	if effect == &"knock":
		buzz(KNOCK_MS)
	if not Settings.flag(&"effects"):
		return
	_players[_next].stream = _streams[effect]
	_players[_next].play()
	_next = (_next + 1) % VOICES


func buzz(milliseconds: int) -> void:
	if Settings.flag(&"vibration"):
		Input.vibrate_handheld(milliseconds)
