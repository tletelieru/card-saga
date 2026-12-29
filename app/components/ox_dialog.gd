class_name OxDialog
extends Panel

signal action(id: StringName)

const MAX_WIDTH := 400.0

var _box := OxPanel.create()


static func create(title: String, body: String, actions: Array[OxButton]) -> OxDialog:
	var dialog := OxDialog.new()
	dialog._box.content.add_child(OxLabel.create(title, &"OxTitle", true))
	dialog._box.content.add_child(OxLabel.create(body, &"OxMuted", true))
	for button in actions:
		button.pressed.connect(dialog._choose.bind(StringName(button.name)))
		dialog._box.content.add_child(button)
	return dialog


func _init() -> void:
	theme_type_variation = &"OxScrim"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(_box)
	add_child(center)
	resized.connect(_fit)


func _ready() -> void:
	_fit()
	OxMotion.fade_in(self, OxMotion.QUICK)
	var first := _box.find_next_valid_focus()
	if first != null:
		first.grab_focus()


func _fit() -> void:
	_box.custom_minimum_size.x = minf(size.x - Tokens.PAGE_MARGIN * 2, MAX_WIDTH)


func _choose(id: StringName) -> void:
	action.emit(id)
	queue_free()
