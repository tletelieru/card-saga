extends Node

const FADE_SECONDS := 0.5
const SILENT_DB := -60.0
const BARS := 8.0

var track := ""
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _elapsed := 0.0
var _bar := 0.0
var _fade := 1.0
var _pending := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for index in 2:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	Settings.changed.connect(_on_settings_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_set_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_set_paused(false)


func _process(delta: float) -> void:
	if _players[_active].playing:
		_elapsed += delta
	if not _pending.is_empty() and bar_left() <= delta:
		_start(_pending)
	if _fade < 1.0:
		_fade = minf(_fade + delta / FADE_SECONDS, 1.0)
		_players[_active].volume_db = linear_to_db(maxf(_fade, 0.001))
		_players[1 - _active].volume_db = linear_to_db(maxf(1.0 - _fade, 0.001))
		if _fade >= 1.0:
			_players[1 - _active].stop()


func play(track_id: String, at_once: bool = false) -> void:
	if track_id == track:
		return
	track = track_id
	if not Settings.flag(&"music"):
		return
	if _players[_active].playing and not at_once:
		_pending = track_id
	else:
		_start(track_id)


func stop() -> void:
	track = ""
	_halt()


func is_playing() -> bool:
	return _players[_active].playing


func bar_left() -> float:
	return 0.0 if _bar <= 0.0 else _bar - fmod(_elapsed, _bar)


func _start(track_id: String) -> void:
	_pending = ""
	var stream: AudioStreamOggVorbis = load(TrackMap.path(track_id))
	stream.loop = true
	var fading := _players[_active].playing
	_active = 1 - _active
	_players[_active].stream = stream
	_players[_active].volume_db = SILENT_DB if fading else 0.0
	_players[_active].play()
	_fade = 0.0 if fading else 1.0
	_elapsed = 0.0
	_bar = stream.get_length() / BARS


func _halt() -> void:
	_pending = ""
	_fade = 1.0
	for player in _players:
		player.stop()


func _set_paused(paused: bool) -> void:
	for player in _players:
		player.stream_paused = paused


func _on_settings_changed() -> void:
	if not Settings.flag(&"music"):
		_halt()
	elif not track.is_empty() and not is_playing():
		_start(track)
