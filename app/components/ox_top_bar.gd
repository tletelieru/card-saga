class_name OxTopBar
extends HBoxContainer

signal back_pressed

var _title := OxLabel.create("", &"OxTitle")
var _back := OxButton.create("", Callable(), OxButton.Kind.GHOST)


static func create(title: String, show_back: bool, actions: Array[Control] = []) -> OxTopBar:
	var bar := OxTopBar.new()
	bar._title.text = title
	bar._back.visible = show_back
	for action in actions:
		bar.add_child(action)
	return bar


func _init() -> void:
	custom_minimum_size.y = Tokens.TOUCH
	add_theme_constant_override(&"separation", 4)
	_back.set_icon_only(&"back", "BACK", 20.0)
	_back.pressed.connect(back_pressed.emit)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_back)
	add_child(_title)
