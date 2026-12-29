class_name TestSettings
extends GdUnitTestSuite

const PATH := "user://test_settings.cfg"
const SCRIPT := preload("res://app/autoload/settings.gd")


func before_test() -> void:
	for path: String in [PATH, PATH + ".bad", PATH + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func after() -> void:
	before_test()
	Settings.call(&"_apply")


func test_values_survive_a_restart() -> void:
	var first := _create()
	first.call(&"update", &"player_name", "Rocío")
	first.call(&"update", &"text_size", 2)
	first.call(&"update", &"music", false)
	var second := _create()
	second.call(&"load_file")
	assert_str(second.call(&"text", &"player_name")).is_equal("Rocío")
	assert_int(second.call(&"index", &"text_size")).is_equal(2)
	assert_bool(second.call(&"flag", &"music")).is_false()


func test_a_broken_file_is_set_aside() -> void:
	SafeFile.write_text(PATH, "[settings\nversion=")
	var settings := _create()
	settings.call(&"load_file")
	assert_int(settings.call(&"index", &"theme")).is_equal(0)
	assert_bool(FileAccess.file_exists(PATH + ".bad")).is_true()
	assert_bool(FileAccess.file_exists(PATH)).is_false()


func test_out_of_range_and_wrong_types_fall_back() -> void:
	SafeFile.write_text(PATH, '[settings]\nversion=1\ntext_size=99\nmusic="no"\n')
	var settings := _create()
	settings.call(&"load_file")
	assert_int(settings.call(&"index", &"text_size")).is_equal(2)
	assert_bool(settings.call(&"flag", &"music")).is_true()


func test_the_name_is_trimmed_and_limited() -> void:
	var settings := _create()
	settings.call(&"update", &"player_name", "   un nombre demasiado largo ")
	assert_int((settings.call(&"text", &"player_name") as String).length()).is_equal(14)


func _create() -> Node:
	var settings: Node = auto_free(SCRIPT.new())
	settings.set(&"path", PATH)
	return settings
