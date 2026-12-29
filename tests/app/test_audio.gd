class_name TestAudio
extends GdUnitTestSuite

const TRACKS_FOLDER := "res://tools/music/tracks/"


func test_every_track_exists_and_lasts_what_its_notes_say() -> void:
	for id in TrackMap.all():
		var parts := id.split("/")
		var text := FileAccess.get_file_as_string("%s%s.json" % [TRACKS_FOLDER, parts[0]])
		var notes: Dictionary = (JSON.parse_string(text) as Dictionary)[parts[1]]
		var steps := (
			(notes["chords"] as Array).size() * (12 if notes.get("rhythm") == "swing" else 16)
		)
		var stream: AudioStream = load(TrackMap.path(id))
		assert_float(stream.get_length()).is_equal_approx(steps * 30.0 / notes["bpm"], 0.05)


func test_every_game_has_music_for_each_part() -> void:
	for game in GameRegistry.ids():
		for part: StringName in [&"setup", &"match", &"special"]:
			assert_str(TrackMap.track(game, part)).starts_with(String(game))


func test_a_result_does_not_wait_for_the_bar() -> void:
	var before := Settings.flag(&"music")
	Settings.get(&"_values")[&"music"] = true
	OxMusic.stop()
	OxMusic.play("brisca/intro")
	OxMusic.play(TrackMap.outcome(false), true)
	assert_str(OxMusic.get(&"_pending") as String).is_empty()
	assert_str(OxMusic.track).is_equal(TrackMap.LOST)
	OxMusic.stop()
	Settings.get(&"_values")[&"music"] = before


func test_every_effect_loads() -> void:
	for effect: StringName in OxSfx.EFFECTS:
		assert_bool(ResourceLoader.exists(OxSfx.path(effect))).is_true()


func test_the_same_track_is_not_restarted_and_a_new_one_waits_for_the_bar() -> void:
	var before := Settings.flag(&"music")
	Settings.get(&"_values")[&"music"] = true
	OxMusic.stop()
	OxMusic.play("brisca/intro")
	OxMusic.set(&"_elapsed", 1.0)
	OxMusic.play("brisca/intro")
	assert_float(OxMusic.get(&"_elapsed") as float).is_equal(1.0)
	OxMusic.play("brisca/match")
	assert_str(OxMusic.get(&"_pending") as String).is_equal("brisca/match")
	assert_float(OxMusic.bar_left()).is_equal_approx(1.4, 0.05)
	OxMusic.stop()
	assert_bool(OxMusic.is_playing()).is_false()
	Settings.get(&"_values")[&"music"] = before
