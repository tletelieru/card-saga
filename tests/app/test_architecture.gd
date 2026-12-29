class_name TestArchitecture
extends GdUnitTestSuite

const FORBIDDEN: Dictionary[String, Array] = {
	"core": ["net", "server", "app"],
	"net": ["server", "app"],
	"server": ["app"],
	"app": ["server"],
}
const SHARED: Array[String] = [
	"res://app/components/", "res://app/table/shared/", "res://app/theme/"
]
const PREFIXED: Array[String] = ["res://app/components/", "res://app/table/shared/"]
const NATIVE := (
	"Button|CheckBox|CheckButton|OptionButton|MenuButton|LinkButton|TextureButton|Panel"
	+ "|PanelContainer|LineEdit|TextEdit|ColorRect|TabBar|TabContainer|Popup|PopupPanel"
	+ "|AcceptDialog|ConfirmationDialog|Label|RichTextLabel|ItemList|Tree|HSlider|VSlider"
)


func test_folders_only_use_allowed_folders() -> void:
	var owners := _class_owners()
	var found: Array[String] = []
	for folder: String in FORBIDDEN:
		for path in _files("res://%s/" % folder, ["gd", "tscn"]):
			var source := FileAccess.get_file_as_string(path)
			for blocked: String in FORBIDDEN[folder]:
				if source.contains("res://%s/" % blocked):
					found.append("%s -> %s" % [path, blocked])
				for type: String in owners:
					if owners[type] == blocked and _matches(source, "\\b%s\\b" % type):
						found.append("%s -> %s" % [path, type])
	assert_array(found).is_empty()


func test_core_does_not_touch_nodes() -> void:
	var found: Array[String] = []
	for path in _files("res://core/", ["gd"]):
		if _matches(
			FileAccess.get_file_as_string(path),
			"extends (Node|Control|CanvasItem|Node2D)|FileAccess|DirAccess|get_tree\\("
		):
			found.append(path)
	assert_array(found).is_empty()


func test_only_shared_folders_own_visuals() -> void:
	var found: Array[String] = []
	for path in _files("res://app/", ["gd", "tscn"]):
		if not _is_shared(path):
			for problem in visual_problems(FileAccess.get_file_as_string(path)):
				found.append("%s: %s" % [path, problem])
	assert_array(found).is_empty()


func test_the_visual_check_catches_each_case() -> void:
	assert_array(visual_problems("var b := Button.new()")).is_not_empty()
	assert_array(visual_problems("extends PanelContainer")).is_not_empty()
	assert_array(visual_problems('[node name="B" type="Button"]')).is_not_empty()
	assert_array(visual_problems("create_tween()")).is_not_empty()
	assert_array(visual_problems('var c := Color("#fff")')).is_not_empty()
	assert_array(visual_problems("var c := Color.RED")).is_not_empty()
	assert_array(visual_problems("var b := OxButton.create(KEY)")).is_empty()


func test_shared_classes_have_the_ox_prefix() -> void:
	var found: Array[String] = []
	for folder in PREFIXED:
		for path in _files(folder, ["gd"]):
			if not path.get_file().begins_with("ox_"):
				found.append(path)
			if not _matches(FileAccess.get_file_as_string(path), "(?m)^class_name Ox[A-Z]"):
				found.append(path)
	assert_array(found).is_empty()


func test_only_the_shared_players_make_sound() -> void:
	var found: Array[String] = []
	for path in _files("res://app/", ["gd", "tscn"]):
		if path.get_file() in ["ox_music.gd", "ox_sfx.gd"]:
			continue
		if FileAccess.get_file_as_string(path).contains("AudioStreamPlayer"):
			found.append(path)
	assert_array(found).is_empty()


func visual_problems(source: String) -> Array[String]:
	var rules: Dictionary[String, String] = {
		"native control": "\\b(%s)\\.new\\(" % NATIVE,
		"extends a native control": "(?m)^extends (%s)\\s*$" % NATIVE,
		"native control in a scene": 'type="(%s)"' % NATIVE,
		"own animation": "create_tween|\\bTween\\b|AnimationPlayer",
		"hard-coded color": '\\bColor\\(|\\bColor\\.[A-Z]|"#[0-9a-fA-F]{3,8}"',
	}
	var problems: Array[String] = []
	for name: String in rules:
		if _matches(source, rules[name]):
			problems.append(name)
	return problems


func _is_shared(path: String) -> bool:
	return SHARED.any(func(folder: String) -> bool: return path.begins_with(folder))


func _matches(source: String, pattern: String) -> bool:
	return RegEx.create_from_string(pattern).search(source) != null


func _class_owners() -> Dictionary[String, String]:
	var owners: Dictionary[String, String] = {}
	for folder: String in FORBIDDEN:
		for path in _files("res://%s/" % folder, ["gd"]):
			var found := RegEx.create_from_string("(?m)^class_name (\\w+)").search(
				FileAccess.get_file_as_string(path)
			)
			if found != null:
				owners[found.get_string(1)] = folder
	return owners


func _files(folder: String, extensions: Array[String]) -> Array[String]:
	var found: Array[String] = []
	if not DirAccess.dir_exists_absolute(folder):
		return found
	for name in DirAccess.get_files_at(folder):
		if name.get_extension() in extensions:
			found.append(folder + name)
	for name in DirAccess.get_directories_at(folder):
		found.append_array(_files("%s%s/" % [folder, name], extensions))
	return found
