class_name OxMatchHeader
extends HBoxContainer

signal exit_pressed
signal scores_pressed

const BUTTONS_WIDTH := 84.0

var _card_box := CenterContainer.new()
var _title := OxLabel.literal("").one_line()
var _subtitle := OxLabel.literal("", &"OxMuted").one_line()
var _buttons := VBoxContainer.new()
var _panel := OxPanel.create()


func _init() -> void:
	add_theme_constant_override(&"separation", 8)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 9)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_card_box)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override(&"separation", 0)
	texts.add_child(_title)
	texts.add_child(_subtitle)
	row.add_child(texts)
	_panel.theme_type_variation = &"OxTight"
	_panel.content.add_child(row)
	add_child(_panel)
	_buttons.add_theme_constant_override(&"separation", 4)
	_buttons.custom_minimum_size.x = BUTTONS_WIDTH
	_buttons.add_child(OxButton.create("EXIT", exit_pressed.emit, OxButton.Kind.SMALL))
	_buttons.add_child(OxButton.create("SCORES", scores_pressed.emit, OxButton.Kind.SMALL))
	add_child(_buttons)


func show_buttons(shown: bool) -> void:
	_buttons.visible = shown


func set_texts(title: String, subtitle: String) -> void:
	_title.text = title
	_subtitle.shrink_to_fit(subtitle)


func set_card(card: Control) -> void:
	for child in _card_box.get_children():
		child.queue_free()
	_card_box.custom_minimum_size = OxCard.SMALL
	if card != null:
		_card_box.add_child(card)
