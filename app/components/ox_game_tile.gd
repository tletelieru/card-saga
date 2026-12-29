class_name OxGameTile
extends Button

const STRIPE := 5.0
const MIN_HEIGHT := 96.0
const FADED := 0.55

var game: StringName
var _content := MarginContainer.new()


static func create(
	game_id: StringName, title: String, summary: String, detail: String, icon: StringName
) -> OxGameTile:
	var tile := OxGameTile.new()
	tile.game = game_id
	tile.accessibility_name = title
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 7)
	var image := OxIcon.create(icon, 20.0)
	image.game = game_id
	head.add_child(image)
	head.add_child(OxLabel.create(title, &"", true))
	var body := VBoxContainer.new()
	body.add_theme_constant_override(&"separation", 0)
	body.add_child(head)
	body.add_child(OxLabel.create(summary, &"OxMuted", true))
	body.add_child(OxLabel.create(detail, &"OxMuted", true))
	tile._content.add_child(body)
	tile._ignore_mouse(tile._content)
	return tile


func _init() -> void:
	theme_type_variation = &"OxTile"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top"]:
		_content.add_theme_constant_override(side, 10)
	_content.add_theme_constant_override(&"margin_bottom", 14)
	add_child(_content)
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.minimum_size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	custom_minimum_size.y = maxf(_content.get_combined_minimum_size().y, MIN_HEIGHT)


func _draw() -> void:
	_content.modulate.a = FADED if disabled else 1.0
	var color := GamePalettes.accent(game, Settings.is_dark())
	color.a = FADED if disabled else 1.0
	var inset := float(Tokens.PIXEL)
	draw_rect(Rect2(inset, size.y - STRIPE, size.x - inset * 2.0, STRIPE), color)


func _ignore_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in node.get_children():
		if child is Control:
			_ignore_mouse(child as Control)
