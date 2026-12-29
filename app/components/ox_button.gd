class_name OxButton
extends Button

enum Kind { NORMAL, PRIMARY, DANGER, SMALL, GHOST }

const VARIATIONS: Dictionary[Kind, StringName] = {
	Kind.NORMAL: &"",
	Kind.PRIMARY: &"OxPrimary",
	Kind.DANGER: &"OxDanger",
	Kind.SMALL: &"OxSmall",
	Kind.GHOST: &"OxGhost",
}
const SMALL_HEIGHT := 34

@export var kind := Kind.NORMAL:
	set(value):
		kind = value
		theme_type_variation = VARIATIONS[kind]
		custom_minimum_size.y = SMALL_HEIGHT if kind == Kind.SMALL else Tokens.TOUCH


static func create(
	key: String, action: Callable = Callable(), button_kind: Kind = Kind.NORMAL
) -> OxButton:
	var button := OxButton.new()
	button.text = key
	button.kind = button_kind
	if action.is_valid():
		button.pressed.connect(action)
	return button


func _init() -> void:
	kind = Kind.NORMAL


func set_icon_only(shape: StringName, label_key: String, side: float = 24.0) -> void:
	text = ""
	tooltip_text = label_key
	accessibility_name = label_key
	custom_minimum_size = Vector2(Tokens.TOUCH, Tokens.TOUCH)
	var image := OxIcon.create(shape, side)
	add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
